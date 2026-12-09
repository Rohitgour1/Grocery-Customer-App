import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/sessionManager.dart';
import 'package:project/helper/utils/constant.dart';
import 'package:project/theme/kigen/kigen_primitives.dart';
import 'package:project/theme/theme_palette_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Parsing of the module-keyed `/api/theme` payload.
///
/// The shape is exercised through the warm-start cache rather than the network:
/// `refresh()` and `_loadCache()` run the same `_parse`, and the cache path is
/// the one a user actually hits first on every launch after the first.
///
/// There was no test here when the payload changed from a single top-level
/// palette to one block per module, which is exactly why every user silently
/// fell back to #FF9900 for weeks. The live payload is reproduced below so a
/// future backend shape change fails here instead of on a phone.
void main() {
  const List<String> stops = [
    "50",
    "100",
    "200",
    "300",
    "400",
    "500",
    "600",
    "700",
    "800",
    "900",
    "950",
  ];

  /// A ramp whose stops are distinguishable, with [mid] landing on 500 the way
  /// the server puts the admin's seed there.
  Map<String, String> ramp(String mid) => <String, String>{
    for (int i = 0; i < stops.length; i++)
      stops[i]: stops[i] == "500"
          ? mid
          // #0a0a0a, #141414, ... — never equal, so nothing here trips the
          // flat-neutral backstop by accident.
          : "#${((i + 1) * 10).toRadixString(16).padLeft(2, '0') * 3}",
  };

  /// What the admin gets back for `seed_neutral: #FFFFFF` — 50 through 500 all
  /// white, only the dark end usable.
  const Map<String, String> whiteNeutral = <String, String>{
    "50": "#ffffff",
    "100": "#ffffff",
    "200": "#ffffff",
    "300": "#ffffff",
    "400": "#ffffff",
    "500": "#ffffff",
    "600": "#b3b3b3",
    "700": "#6a6a6a",
    "800": "#353535",
    "900": "#141414",
    "950": "#000000",
  };

  Map<String, dynamic> moduleBlock({
    required int id,
    required String name,
    required String primaryMid,
    Map<String, String>? neutral,
    bool isDefault = false,
    bool withStatus = false,
  }) => <String, dynamic>{
    "timestamp": "2026-09-0${id}T10:52:13+05:30",
    "seed_primary": primaryMid,
    "seed_neutral": "#b06969",
    "primary": ramp(primaryMid),
    "neutral": neutral ?? ramp("#b06969"),
    if (withStatus) ...<String, dynamic>{
      "success": ramp("#27d879"),
      "error": ramp("#d52a2b"),
      "warn": ramp("#f69609"),
      "info": ramp("#0d8df2"),
    },
    "module_id": id,
    "module_name": name,
    "module_slug": name.toLowerCase(),
    "module_is_default": isDefault,
  };

  /// The live payload's shape: brand per module, status ramps carried in one
  /// block only, `module_is_default` on the block the admin picked.
  Map<String, dynamic> livePayload() => <String, dynamic>{
    "1": moduleBlock(id: 1, name: "Grocery", primaryMid: "#ba5e5e"),
    "2": moduleBlock(
      id: 2,
      name: "Pharmacy",
      primaryMid: "#ff9900",
      neutral: whiteNeutral,
    ),
    "3": moduleBlock(
      id: 3,
      name: "eCommerce",
      primaryMid: "#00a2ff",
      neutral: whiteNeutral,
    ),
    "4": moduleBlock(
      id: 4,
      name: "Food Delivery",
      primaryMid: "#22aa55",
      neutral: whiteNeutral,
      isDefault: true,
      withStatus: true,
    ),
  };

  /// Fresh prefs holding [payload] as the theme cache, plus an optional module
  /// the user has already chosen.
  Future<void> seed(Map<String, dynamic>? payload, {String? chosenModule}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    Constant.session = SessionManager(
      prefs: await SharedPreferences.getInstance(),
    );
    if (payload != null) {
      Constant.session.setData(
        SessionManager.keyThemePalette,
        json.encode(payload),
        false,
      );
    }
    if (chosenModule != null) {
      Constant.session.setModuleId(chosenModule, isRefresh: false);
    }
  }

  Color hex(String h) => Color(int.parse("FF${h.replaceAll('#', '')}", radix: 16));

  group("module-keyed payload", () {
    test("parses one ramp per module and keeps each module's own brand", () async {
      await seed(livePayload(), chosenModule: "1");
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      expect(cubit.state.byModule.keys.toSet(), {"1", "2", "3", "4"});
      expect(cubit.state.byModule["1"]!.primary500, hex("#ba5e5e"));
      expect(cubit.state.byModule["3"]!.primary500, hex("#00a2ff"));
      // The chosen module is what gets painted.
      expect(cubit.primitives.primary500, hex("#ba5e5e"));
    });

    test("status ramps are global — every module gets the one block that has them", () async {
      await seed(livePayload(), chosenModule: "1");
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      // Module 1 carries no status ramps of its own; it must still show the
      // same red as module 4, which does.
      for (final String id in const ["1", "2", "3", "4"]) {
        expect(
          cubit.state.byModule[id]!.error500,
          hex("#d52a2b"),
          reason: "module $id should share the global error ramp",
        );
      }
    });

    test("falls back to the Figma status ramps when no block carries them", () async {
      final Map<String, dynamic> payload = livePayload();
      (payload["4"] as Map<String, dynamic>).remove("success");
      (payload["4"] as Map<String, dynamic>).remove("error");
      (payload["4"] as Map<String, dynamic>).remove("warn");
      (payload["4"] as Map<String, dynamic>).remove("info");

      await seed(payload, chosenModule: "1");
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      expect(
        cubit.state.byModule["1"]!.error500,
        KigenPrimitives.fallback.error500,
      );
      // The brand is still the module's own.
      expect(cubit.state.byModule["1"]!.primary500, hex("#ba5e5e"));
    });

    test("one malformed module is skipped, the rest still parse", () async {
      final Map<String, dynamic> payload = livePayload();
      // A stop goes missing — the kind of thing a partial migration leaves.
      (payload["2"] as Map<String, dynamic>)["primary"] = <String, String>{
        "50": "#ffffff",
      };

      await seed(payload, chosenModule: "1");
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      expect(cubit.state.byModule.keys.toSet(), {"1", "3", "4"});
      expect(cubit.state.byModule["1"]!.primary500, hex("#ba5e5e"));
    });

    test("entries that are not module blocks are ignored", () async {
      final Map<String, dynamic> payload = livePayload()
        ..["total"] = 4
        ..["generated_by"] = "admin";

      await seed(payload, chosenModule: "1");
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      expect(cubit.state.byModule.keys.toSet(), {"1", "2", "3", "4"});
    });

    test("an unreadable cache leaves the fallback in place", () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      Constant.session = SessionManager(
        prefs: await SharedPreferences.getInstance(),
      );
      Constant.session.setData(
        SessionManager.keyThemePalette,
        "{not json",
        false,
      );

      final ThemePaletteCubit cubit = ThemePaletteCubit();
      expect(cubit.state.byModule, isEmpty);
      expect(cubit.primitives.primary500, KigenPrimitives.fallback.primary500);
    });
  });

  group("default module", () {
    test("is recorded and drives getModuleId when the user has not chosen", () async {
      await seed(livePayload());
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      expect(cubit.state.defaultModuleId, "4");
      // The same value has to reach X-Module-Id, not just the palette.
      expect(Constant.session.getModuleId(), "4");
      expect(cubit.primitives.primary500, hex("#22aa55"));
    });

    test("never outranks a module the user picked", () async {
      await seed(livePayload(), chosenModule: "1");
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      expect(cubit.state.defaultModuleId, "4");
      expect(Constant.session.getModuleId(), "1");
      expect(cubit.primitives.primary500, hex("#ba5e5e"));
    });

    test("an active module with no ramp falls through to the default", () async {
      final Map<String, dynamic> payload = livePayload()..remove("2");
      await seed(payload, chosenModule: "2");
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      expect(cubit.state.activeModuleId, "2");
      expect(cubit.primitives.primary500, hex("#22aa55")); // module 4
    });

    test("no modules at all falls through to #FF9900", () async {
      await seed(<String, dynamic>{"total": 0});
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      expect(cubit.primitives.primary500, KigenPrimitives.fallback.primary500);
    });
  });

  group("flat neutral backstop", () {
    test("substitutes a usable neutral and keeps the module's brand", () async {
      await seed(livePayload(), chosenModule: "2");
      final ThemePaletteCubit cubit = ThemePaletteCubit();
      final KigenPrimitives pharmacy = cubit.state.byModule["2"]!;

      // Borders and chip fills read the low stops; white-on-white is the bug.
      expect(pharmacy.neutral50, KigenPrimitives.fallback.neutral50);
      expect(pharmacy.neutral300, KigenPrimitives.fallback.neutral300);
      expect(pharmacy.neutral500, KigenPrimitives.fallback.neutral500);
      expect(pharmacy.neutral300, isNot(pharmacy.neutral500));
      // Brand and status survive the substitution.
      expect(pharmacy.primary500, hex("#ff9900"));
      expect(pharmacy.error500, hex("#d52a2b"));
    });

    test("leaves a genuinely subtle neutral alone", () async {
      await seed(livePayload(), chosenModule: "1");
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      expect(
        cubit.state.byModule["1"]!.neutral500,
        hex("#b06969"),
        reason: "module 1's neutral is low contrast but not flat",
      );
    });
  });

  group("setActiveModule", () {
    test("repaints for the new module", () async {
      await seed(livePayload(), chosenModule: "1");
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      // Cubit.stream is async — the expectation has to be established before
      // the mutation, not collected after it.
      expectLater(
        cubit.stream.map((ThemePaletteState s) => s.primitives.primary500),
        emitsInOrder(<Object>[hex("#00a2ff"), emitsDone]),
      );

      cubit.setActiveModule("3");
      await cubit.close();
    });

    test("ignores the same id and an empty one", () async {
      await seed(livePayload(), chosenModule: "1");
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      final List<ThemePaletteState> seen = <ThemePaletteState>[];
      final sub = cubit.stream.listen(seen.add);

      cubit.setActiveModule("1");
      cubit.setActiveModule("");
      await Future<void>.delayed(Duration.zero);

      expect(seen, isEmpty);
      await sub.cancel();
      await cubit.close();
    });
  });

  group("live payload", () {
    // test/fixtures/api_theme_live.json is a verbatim capture of
    // egrocer.thewrteam.in/api/theme. Asserting against the real thing is what
    // turns a backend shape change into a failing test rather than a phone
    // painting the wrong colour. Re-capture it when the contract moves on
    // purpose; a surprise failure here means it moved by accident.
    late Map<String, dynamic> data;

    setUpAll(() {
      final Map<String, dynamic> envelope =
          json.decode(
                File("test/fixtures/api_theme_live.json").readAsStringSync(),
              )
              as Map<String, dynamic>;
      expect(envelope["status"].toString(), "1");
      data = Map<String, dynamic>.from(envelope["data"] as Map);
    });

    test("every module in it parses, none is skipped", () async {
      await seed(data, chosenModule: "1");
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      final Iterable<String> moduleKeys = data.entries
          .where((MapEntry<String, dynamic> e) => e.value is Map)
          .map((MapEntry<String, dynamic> e) => e.key);
      expect(cubit.state.byModule.keys.toSet(), moduleKeys.toSet());
    });

    test("Grocery paints its own brand, not the #FF9900 fallback", () async {
      await seed(data, chosenModule: "1");
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      // The single check that proves the parser fix: module 1 is the only one
      // whose seed differs from the built-in fallback.
      expect(cubit.primitives.primary500, hex("#ba5e5e"));
      expect(
        cubit.primitives.primary500,
        isNot(KigenPrimitives.fallback.primary500),
      );
    });

    test("exactly one module is flagged default", () async {
      await seed(data);
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      final Iterable<String> flagged = data.entries
          .where(
            (MapEntry<String, dynamic> e) =>
                e.value is Map &&
                (e.value as Map)["module_is_default"] == true,
          )
          .map((MapEntry<String, dynamic> e) => e.key);
      expect(flagged.length, 1);
      expect(cubit.state.defaultModuleId, flagged.single);
      expect(Constant.session.getModuleId(), flagged.single);
    });

    test("no module is left with an invisible neutral", () async {
      await seed(data, chosenModule: "1");
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      for (final MapEntry<String, KigenPrimitives> e
          in cubit.state.byModule.entries) {
        expect(
          e.value.neutral300,
          isNot(e.value.neutral500),
          reason: "module ${e.key} would paint borders on their own background",
        );
      }
    });
  });

  group("KigenPrimitives value equality", () {
    test("two ramps parsed from the same payload compare equal", () async {
      await seed(livePayload(), chosenModule: "1");
      final ThemePaletteCubit a = ThemePaletteCubit();
      final ThemePaletteCubit b = ThemePaletteCubit();

      // Load-bearing: buildKigenTheme keys its ThemeData cache on hashCode and
      // flutter_svg puts the ramp in its picture cache key.
      expect(a.primitives, equals(b.primitives));
      expect(a.primitives.hashCode, equals(b.primitives.hashCode));
      expect(a.state, equals(b.state));
    });

    test("a different brand is a different ramp", () async {
      await seed(livePayload(), chosenModule: "1");
      final ThemePaletteCubit cubit = ThemePaletteCubit();

      expect(
        cubit.state.byModule["1"],
        isNot(equals(cubit.state.byModule["3"])),
      );
    });
  });
}
