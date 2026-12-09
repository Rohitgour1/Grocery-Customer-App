#!/usr/bin/env python3
"""Generate the Kigen Dart colour layers from the Figma export in design/.

    python3 tool/gen_kigen.py            # write lib/theme/kigen/*.dart
    python3 tool/gen_kigen.py --check    # verify the committed Dart matches

Committed on purpose. The three files it writes total ~1150 lines and are marked
"do not edit by hand" — without this script a Figma re-export means editing all
three by hand, and every naming and alias decision below becomes unrecoverable.
Re-run this after each export instead.

Input (W3C design-token JSON, one file, exported from Figma):

    design/tokens/kigen/design-tokens-2026-07-20.json

Only three of its top-level groups are read:

    Colors - Primitive    66 raw hexes, 6 hues x 11 stops
    Colors - Semantic     60 roles, each carrying BOTH modes as aliases
    Colors - Component   137 control tokens, each aliasing a semantic role

The export keeps `{Group.Path.To.Token}` alias syntax, so the links between
layers are read straight out of the file rather than recovered by matching hex.
That makes the mapping exact: all 60 semantic roles resolve to a primitive in
both modes, and 133 of 137 component tokens resolve to a semantic role. The
remaining four are handled explicitly in _component_value.

Field names are the camelCased token path, which is why they read
`brandBackgroundDefault` (Brand -> Background -> Default) rather than
`backgroundBrand`. Doc comments are the token's `$description`, verbatim.

Output is piped through `dart format`, so regenerating a file that nobody
touched produces no diff.
"""

from __future__ import annotations

import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOKENS = ROOT / "design" / "tokens" / "kigen" / "design-tokens-2026-07-20.json"
OUT = ROOT / "lib" / "theme" / "kigen"

SOURCE_NOTE = "design/tokens/kigen/design-tokens-2026-07-20.json (Figma export 2026-07-20)"

HEADER = f"""// GENERATED — do not edit by hand.
// Source: {SOURCE_NOTE}.
// Regenerate: python3 tool/gen_kigen.py. Values are verbatim from Figma.
"""

PRIMITIVE_GROUP = "Colors - Primitive"
SEMANTIC_GROUP = "Colors - Semantic"
COMPONENT_GROUP = "Colors - Component"

LIGHT_KEY = "Light mode"
DARK_KEY = "Dark Mode"

# Figma hue group -> Dart field prefix. Figma writes "Warning"/"Information";
# the API writes "warn"/"info". The Dart side follows Figma, and
# KigenPrimitives.fromApiMaps does the renaming.
HUE_ORDER = ["Primary", "Neutral", "Success", "Error", "Warning", "Information"]
STOPS = ["50", "100", "200", "300", "400", "500", "600", "700", "800", "900", "950"]


# ── token walking ────────────────────────────────────────────────────────────


def load_tokens() -> dict:
    if not TOKENS.exists():
        sys.exit(f"missing token export: {TOKENS.relative_to(ROOT)}")
    return json.loads(TOKENS.read_text())


def leaves(node, path=()):
    """Yield (path, node) for every token leaf, in document order."""
    if isinstance(node, dict):
        if "$value" in node:
            yield path, node
            return
        for key, value in node.items():
            if key.startswith("$"):
                continue
            yield from leaves(value, path + (key,))


def camel(parts) -> str:
    """('Brand','Background','On-Brand') -> 'brandBackgroundOnBrand'."""
    words = []
    for part in parts:
        words += [w for w in re.split(r"[-\s_]+", part) if w]
    out = words[0][0].lower() + words[0][1:]
    for word in words[1:]:
        out += word[0].upper() + word[1:]
    return out


def alias_field(alias: str) -> str:
    """'{Colors - Primitive.Primary.500}' -> 'primary500'."""
    inner = alias.strip()[1:-1]
    _, _, rest = inner.partition(".")
    return camel(tuple(rest.split(".")))


def is_alias(value) -> bool:
    return isinstance(value, str) and value.startswith("{") and value.endswith("}")


def dart_color(hex_value: str) -> str:
    """'#rrggbb' or '#rrggbbaa' -> 'Color(0xAARRGGBB)'. Figma writes alpha last,
    Dart wants it first, which is the whole reason this is not a string swap."""
    raw = hex_value.strip().lstrip("#")
    if len(raw) == 6:
        argb = "FF" + raw.upper()
    elif len(raw) == 8:
        argb = raw[6:8].upper() + raw[0:6].upper()
    else:
        sys.exit(f"unexpected colour literal: {hex_value}")
    return f"Color(0x{argb})"


def doc(node) -> str:
    """The token's `$description` as a Dart doc comment, or nothing."""
    text = (node.get("$description") or "").strip()
    return f"  /// {text}\n" if text else ""


# ── layer 1: primitives ──────────────────────────────────────────────────────


def gen_primitives(tokens: dict) -> str:
    group = tokens[PRIMITIVE_GROUP]
    values: dict[str, str] = {}
    for path, node in leaves(group):
        values[camel(path)] = node["$value"]

    names = [f"{hue.lower()}{stop}" for hue in HUE_ORDER for stop in STOPS]
    missing = [n for n in names if n not in values]
    if missing:
        sys.exit(f"primitive export is missing: {missing}")

    fields = "".join(f"  final Color {n};\n" for n in names)
    ctor_args = "".join(f"    required this.{n},\n" for n in names)

    api_args = []
    for hue in HUE_ORDER:
        # The API names two ramps differently from Figma.
        param = {"Warning": "warn", "Information": "info"}.get(hue, hue.lower())
        # Primary and neutral are per module and always present in a module
        # block; the four status ramps are global and the API emits them in one
        # block only, so those read leniently and fall back stop by stop.
        strict = hue in ("Primary", "Neutral")
        for stop in STOPS:
            name = f"{hue.lower()}{stop}"
            api_args.append(
                f"      {name}: req({param}, '{stop}'),"
                if strict
                else f"      {name}: opt({param}, '{stop}', fallback.{name}),"
            )
    api_body = "\n".join(api_args)

    neutral_names = [f"neutral{stop}" for stop in STOPS]
    neutral_body = "\n".join(
        f"    {n}: {'other.' if n in neutral_names else ''}{n}," for n in names
    )
    props_body = "\n".join(f"    {n}," for n in names)
    n_props = len(names)

    fallback_lines = []
    for hue in HUE_ORDER:
        fallback_lines.append(f"    // {hue}")
        for stop in STOPS:
            name = f"{hue.lower()}{stop}"
            fallback_lines.append(f"    {name}: {dart_color(values[name])},")
    fallback_body = "\n".join(fallback_lines)

    api_params = "\n".join(
        [f"    required Map<String, dynamic> {p}," for p in ["primary", "neutral"]]
        + [
            f"    Map<String, dynamic>? {p},"
            for p in ["success", "error", "warn", "info"]
        ]
    )

    return f"""{HEADER}
import 'package:flutter/material.dart';

/// Layer 1 — primitive palette: 6 hue scales x 11 stops (50-950), the raw hex an
/// admin picks. Nothing here is mode-aware; light/dark selection happens in the
/// semantic layer. [fallback] is the Figma default (brand #FF9900), used until
/// `/api/theme` answers; [fromApiMaps] builds an instance from the admin palette
/// and everything downstream follows.
@immutable
class KigenPrimitives {{
{fields}
  const KigenPrimitives({{
{ctor_args}  }});

  /// `#RRGGBB` (or `RRGGBB`) → opaque [Color]. Trims a leading `#`/whitespace.
  static Color _hex(String h) =>
      Color(int.parse('FF${{h.replaceAll('#', '').trim()}}', radix: 16));

  /// Build one module's primitive ramp from the `/api/theme` colour maps. Each
  /// map is `{{"50": "#..", .. "950": "#.."}}`; all 11 stops must be present.
  /// The API names the status ramps `warn`/`info`; they land on
  /// warning/information.
  ///
  /// `primary` and `neutral` are per module and required — a module block
  /// missing a stop throws, so the caller can skip that module rather than
  /// paint it half wrong. The four status ramps are global: the API carries
  /// them in a single module block, so they are optional here and any stop the
  /// caller cannot supply falls back to the Figma default.
  factory KigenPrimitives.fromApiMaps({{
{api_params}
  }}) {{
    Color req(Map<String, dynamic> m, String s) => _hex(m[s] as String);
    Color opt(Map<String, dynamic>? m, String s, Color fb) {{
      final Object? v = m?[s];
      return v is String ? _hex(v) : fb;
    }}

    return KigenPrimitives(
{api_body}
    );
  }}

  /// This ramp with its 11 neutral stops replaced by [other]'s.
  ///
  /// The escape hatch for a seed that expands to a flat neutral — `#FFFFFF`
  /// comes back with stops 50-500 all white, so borders, dividers and chip
  /// fills paint white on white. Swapping in a usable neutral keeps the
  /// module's own brand primary and its status ramps.
  KigenPrimitives withNeutralOf(KigenPrimitives other) => KigenPrimitives(
{neutral_body}
  );

  /// Figma default palette. Brand = #FF9900.
  static const KigenPrimitives fallback = KigenPrimitives(
{fallback_body}
  );

  /// All {n_props} stops in declaration order — the basis of [operator ==] and
  /// [hashCode].
  List<Object?> get _props => <Object?>[
{props_body}
  ];

  /// Value equality, and it is load-bearing rather than tidiness:
  /// `buildKigenTheme` keys its ThemeData cache on [hashCode], and
  /// `KigenSvgColorMapper` puts the ramp in flutter_svg's picture cache key.
  /// Identity would miss both caches every time a ramp is re-parsed.
  @override
  bool operator ==(Object other) {{
    if (identical(this, other)) return true;
    if (other is! KigenPrimitives) return false;
    final List<Object?> a = _props;
    final List<Object?> b = other._props;
    for (int i = 0; i < a.length; i++) {{
      if (a[i] != b[i]) return false;
    }}
    return true;
  }}

  @override
  int get hashCode => Object.hashAll(_props);
}}
"""


# ── layer 2: semantic ────────────────────────────────────────────────────────


def gen_semantic(tokens: dict) -> str:
    group = tokens[SEMANTIC_GROUP]
    entries = []
    for path, node in leaves(group):
        name = camel(path)
        value = node["$value"]
        if not isinstance(value, dict) or LIGHT_KEY not in value or DARK_KEY not in value:
            sys.exit(f"semantic token {name} does not carry both modes: {value!r}")
        entries.append((name, doc(node), value[LIGHT_KEY], value[DARK_KEY]))

    def mode_body(index: int) -> str:
        out = []
        for name, _, light, dark in entries:
            raw = light if index == 0 else dark
            if is_alias(raw):
                out.append(f"    {name}: p.{alias_field(raw)},")
            else:
                out.append(f"    {name}: const {dart_color(raw)},")
        return "\n".join(out)

    fields = "\n".join(f"{d}  final Color {n};" for n, d, _, _ in entries)
    ctor_args = "".join(f"    required this.{n},\n" for n, _, _, _ in entries)

    return f"""{HEADER}
import 'package:flutter/material.dart';

import 'kigen_primitives.dart';

/// Layer 2 — semantic roles. Each role reads one primitive stop, and which stop
/// differs by mode (that is the ONLY place mode lives). Built via [light]/[dark]
/// from a [KigenPrimitives], so swapping the palette reflows every role.
@immutable
class KigenSemanticColors {{
{fields}

  const KigenSemanticColors({{
{ctor_args}  }});

  factory KigenSemanticColors.light(KigenPrimitives p) => KigenSemanticColors(
{mode_body(0)}
  );

  factory KigenSemanticColors.dark(KigenPrimitives p) => KigenSemanticColors(
{mode_body(1)}
  );
}}
"""


# ── layer 3: component ───────────────────────────────────────────────────────


def _component_value(name: str, raw, semantic_names: set, component_raw: dict) -> str:
    """Right-hand side for one component field.

    133 of 137 alias a semantic role. The other four are the only judgement
    calls in this script, and each is forced by the export:

      * two transparent outline-button backgrounds and one opaque white are
        literal hexes in Figma, with no semantic token to point at;
      * `formDisabledHelper` aliases another *component* token, so it is
        followed one more hop to whatever that one resolves to.
    """
    if is_alias(raw):
        target = alias_field(raw)
        if target in semantic_names:
            return f"s.{target}"
        if target in component_raw:
            return _component_value(target, component_raw[target], semantic_names, component_raw)
        sys.exit(f"component token {name} aliases an unknown token: {raw}")
    return f"const {dart_color(raw)}"


def gen_component(tokens: dict, semantic_names: set) -> str:
    group = tokens[COMPONENT_GROUP]
    nodes = [(camel(path), node) for path, node in leaves(group)]
    raw_by_name = {n: node["$value"] for n, node in nodes}

    fields = "\n".join(f"{doc(node)}  final Color {n};" for n, node in nodes)
    ctor_args = "".join(f"    required this.{n},\n" for n, _ in nodes)
    body = "\n".join(
        f"        {n}: {_component_value(n, raw_by_name[n], semantic_names, raw_by_name)},"
        for n, _ in nodes
    )

    return f"""{HEADER}
import 'package:flutter/material.dart';

import 'kigen_semantic.dart';

/// Layer 3 — component tokens. Each aliases a semantic role (or a literal, for the
/// few transparent/fixed values Figma hard-codes). Mode is already resolved in the
/// semantic instance passed to [from], so one factory serves both modes.
@immutable
class KigenComponentColors {{
{fields}

  const KigenComponentColors({{
{ctor_args}  }});

  factory KigenComponentColors.from(KigenSemanticColors s) =>
      KigenComponentColors(
{body}
      );
}}
"""


# ── formatting + driver ──────────────────────────────────────────────────────


def dart_format(source: str, filename: str) -> str:
    """Run the generated source through `dart format`, so a regeneration of an
    untouched export produces a zero-line diff."""
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / filename
        path.write_text(source)
        result = subprocess.run(
            ["dart", "format", str(path)], capture_output=True, text=True
        )
        if result.returncode != 0:
            sys.exit(f"dart format failed for {filename}:\n{result.stderr}")
        return path.read_text()


def main() -> int:
    check = "--check" in sys.argv[1:]
    tokens = load_tokens()

    semantic_names = {camel(p) for p, _ in leaves(tokens[SEMANTIC_GROUP])}

    files = {
        "kigen_primitives.dart": gen_primitives(tokens),
        "kigen_semantic.dart": gen_semantic(tokens),
        "kigen_component.dart": gen_component(tokens, semantic_names),
    }

    failed = False
    for name, source in files.items():
        formatted = dart_format(source, name)
        target = OUT / name
        if check:
            current = target.read_text() if target.exists() else ""
            if current == formatted:
                print(f"ok      {name}")
            else:
                failed = True
                print(f"STALE   {name} — committed Dart differs from design/")
        else:
            target.write_text(formatted)
            print(f"wrote   {name}  ({len(formatted.splitlines())} lines)")

    if check and failed:
        print("\nRun: python3 tool/gen_kigen.py")
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
