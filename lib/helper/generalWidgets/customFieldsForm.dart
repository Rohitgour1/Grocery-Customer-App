import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart' show BlocBuilder;
import 'package:intl/intl.dart';
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/repositories/customFieldsRepository.dart';

/// Inputs for one module's admin-defined custom fields.
///
/// Drop it into an existing form; it fetches its own definitions through
/// [GetCustomFieldsCubit] and renders nothing at all when the module has none.
/// That is the common case, so the widget must stay invisible rather than
/// leave a heading or gap behind.
///
/// Reading the result is imperative, matching how the screens around it submit:
/// hold a `GlobalKey<CustomFieldsFormState>`, call [CustomFieldsFormState.validate]
/// on tap, then read [CustomFieldsFormState.valuesJson] and
/// [CustomFieldsFormState.fileParams].
///
/// ```dart
/// final key = GlobalKey<CustomFieldsFormState>();
/// ...
/// CustomFieldsForm(key: key, module: ApiAndParams.customFieldModuleCustomer),
/// ...
/// if (!key.currentState!.validate()) return;
/// params[ApiAndParams.customFieldValues] = key.currentState!.valuesJson;
/// ```
class CustomFieldsForm extends StatefulWidget {
  /// Which definitions to render — see
  /// [ApiAndParams.customFieldModuleCustomer].
  final String module;

  /// Values already stored against the record, for edit flows. Keyed by field
  /// id, as they arrive from the API.
  final CustomFieldValues initialValues;

  /// Optional heading above the inputs, hidden along with everything else when
  /// the module has no fields.
  ///
  /// Off by default. These fields sit at the end of a form the user is already
  /// filling in, and an admin can mark any of them required — so a heading
  /// calling them "Additional Information" would both break the flow and
  /// misdescribe a mandatory field.
  final String? headingJsonKey;

  const CustomFieldsForm({
    super.key,
    required this.module,
    this.initialValues = CustomFieldValues.empty,
    this.headingJsonKey,
  });

  @override
  State<CustomFieldsForm> createState() => CustomFieldsFormState();
}

class CustomFieldsFormState extends State<CustomFieldsForm> {
  /// Field id → entered value. Checkbox fields hold a `List<String>`, every
  /// other type a `String`.
  final Map<String, dynamic> _values = {};

  /// Field id → picked file path, for file-type fields. Kept apart from
  /// [_values] because files post as their own multipart parts.
  final Map<String, String> _files = {};

  /// Field id → validation message, shown under the offending input. Cleared
  /// as soon as the user edits that field.
  final Map<String, String> _errors = {};

  final Map<String, TextEditingController> _controllers = {};

  bool _seeded = false;

  /// Owned rather than provided, so [validate] and [valuesJson] can reach the
  /// definitions without a lookup through a context that may already be gone
  /// by the time a submit handler runs. The repository behind it caches per app
  /// run, so the register and edit-profile forms share one request.
  late final GetCustomFieldsCubit _customFieldsCubit = GetCustomFieldsCubit(
    CustomFieldsRepository(),
  );

  @override
  void initState() {
    super.initState();
    _customFieldsCubit.getCustomFields(module: widget.module).then((fields) {
      if (mounted) _seedInitialValues(fields);
    });
  }

  @override
  void dispose() {
    for (final TextEditingController controller in _controllers.values) {
      controller.dispose();
    }
    _customFieldsCubit.close();
    super.dispose();
  }

  /// Prime the inputs from [CustomFieldsForm.initialValues], falling back to
  /// each definition's default. Runs once: re-seeding after a rebuild would
  /// throw away what the user has typed.
  void _seedInitialValues(List<CustomField> fields) {
    if (_seeded) return;
    _seeded = true;

    for (final CustomField field in fields) {
      final dynamic stored = widget.initialValues[field.id];

      if (field.type == CustomFieldType.checkbox) {
        _values[field.id] = stored is List
            ? stored.map((e) => e.toString()).toList()
            : <String>[
                if (CustomFieldValues.displayValue(stored).isNotEmpty)
                  CustomFieldValues.displayValue(stored),
              ];
        continue;
      }

      final String value = CustomFieldValues.displayValue(stored);
      final String seeded = value.isNotEmpty ? value : field.defaultValue;
      _values[field.id] = seeded;
      // Definitions arrive after the first build, so a controller may already
      // exist holding the empty string it was created with.
      _controllers[field.id]?.text = seeded;
    }

    if (mounted) setState(() {});
  }

  // ── Submission ──────────────────────────────────────────────────────────

  /// The `custom_field_values` request param: a JSON object of field id →
  /// value. Empty string when there is nothing to send, so callers can skip
  /// the param entirely rather than post `{}`.
  ///
  /// File fields are excluded — they travel as [fileParams].
  String get valuesJson {
    final Map<String, dynamic> payload = {};

    for (final CustomField field in _definitions) {
      if (field.type.isFile) continue;

      final dynamic value = _valueOf(field);
      if (value is List) {
        if (value.isEmpty) continue;
        payload[field.id] = value;
      } else {
        final String text = (value ?? "").toString().trim();
        if (text.isEmpty) continue;
        payload[field.id] = text;
      }
    }

    return payload.isEmpty ? "" : jsonEncode(payload);
  }

  /// Multipart part name → file path for every file field the user picked.
  /// Untouched file fields are absent, so an edit that does not re-upload
  /// leaves the stored file alone.
  Map<String, String> get fileParams => {
    for (final MapEntry<String, String> entry in _files.entries)
      "custom_field_file_${entry.key}": entry.value,
  };

  /// Check every required field, marking the ones left blank. Returns false
  /// and scrolls nothing — the caller decides how to react; the inline errors
  /// appear either way.
  bool validate() {
    final Map<String, String> errors = {};
    final String message = getTranslatedValue(context, fieldIsRequiredLabel);

    for (final CustomField field in _definitions) {
      if (!field.isRequired) continue;

      if (field.type.isFile) {
        final bool hasNew = _files.containsKey(field.id);
        final bool hasStored = CustomFieldValues.displayValue(
          widget.initialValues[field.id],
        ).isNotEmpty;
        if (!hasNew && !hasStored) errors[field.id] = message;
        continue;
      }

      final dynamic value = _valueOf(field);
      final bool empty = value is List
          ? value.isEmpty
          : (value ?? "").toString().trim().isEmpty;
      if (empty) errors[field.id] = message;
    }

    setState(() {
      _errors
        ..clear()
        ..addAll(errors);
    });

    return errors.isEmpty;
  }

  List<CustomField> get _definitions => _customFieldsCubit.state.fields;

  /// Where a field's current value lives. Typed fields keep theirs in their
  /// [TextEditingController] — mirroring every keystroke into [_values] would
  /// rebuild the whole form for nothing — so the controller is read directly
  /// and [_values] only holds the seeded default until one exists.
  dynamic _valueOf(CustomField field) {
    if (_isTextInput(field)) {
      return _controllers[field.id]?.text ?? (_values[field.id] ?? "");
    }
    return _values[field.id];
  }

  /// True when [_buildInput] renders this field as a text box. Choice fields
  /// with no options land here too, via the fallback in [_buildInput].
  bool _isTextInput(CustomField field) {
    switch (field.type) {
      case CustomFieldType.text:
      case CustomFieldType.number:
      case CustomFieldType.textarea:
        return true;
      case CustomFieldType.dropdown:
      case CustomFieldType.radio:
      case CustomFieldType.checkbox:
        return field.options.isEmpty;
      case CustomFieldType.date:
      case CustomFieldType.file:
        return false;
    }
  }

  // ── Rendering ───────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GetCustomFieldsCubit, GetCustomFieldsState>(
      bloc: _customFieldsCubit,
      builder: (context, state) {
        final List<CustomField> fields = state.fields;
        // No heading, no spacer, no spinner: a module without custom fields
        // must look exactly like it did before this widget existed.
        if (fields.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.headingJsonKey != null) ...[
              CustomTextLabel(
                jsonKey: widget.headingJsonKey,
                style: AppTypography.titleMedium.copyWith(
                  color: context.colors.foregroundPrimary,
                ),
              ),
              SizedBox(height: Constant.size15),
            ],
            for (final CustomField field in fields) ...[
              _buildField(context, field),
              SizedBox(height: Constant.size15),
            ],
          ],
        );
      },
    );
  }

  Widget _buildField(BuildContext context, CustomField field) {
    final String? error = _errors[field.id];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Text inputs carry their name as the placeholder, like every other
        // field on these screens. The rest have no placeholder to put it in.
        if (!_isTextInput(field)) ...[
          _buildLabel(context, field),
          const SizedBox(height: 6),
        ],
        _buildInput(context, field),
        if (error != null) ...[
          const SizedBox(height: 6),
          CustomTextLabel(
            text: error,
            style: AppTypography.labelMedium.copyWith(
              color: context.colors.statusErrorDefault,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildLabel(BuildContext context, CustomField field) {
    return RichText(
      text: TextSpan(
        text: field.name,
        style: AppTypography.labelLarge.copyWith(
          color: context.colors.foregroundSecondary,
        ),
        children: [
          if (field.isRequired)
            TextSpan(
              text: " *",
              style: AppTypography.labelLarge.copyWith(
                color: context.colors.statusErrorDefault,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInput(BuildContext context, CustomField field) {
    // A choice field the admin left without options cannot be picked from, so
    // it degrades to free text rather than rendering an empty menu.
    final bool hasOptions = field.options.isNotEmpty;

    switch (field.type) {
      case CustomFieldType.dropdown:
        return hasOptions ? _buildDropdown(context, field) : _buildText(field);
      case CustomFieldType.radio:
        return hasOptions ? _buildRadio(context, field) : _buildText(field);
      case CustomFieldType.checkbox:
        return hasOptions ? _buildCheckbox(context, field) : _buildText(field);
      case CustomFieldType.date:
        return _buildDate(context, field);
      case CustomFieldType.file:
        return _buildFile(context, field);
      case CustomFieldType.number:
        return _buildText(
          field,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        );
      case CustomFieldType.textarea:
        return _buildText(field, maxLines: 4);
      case CustomFieldType.text:
        return _buildText(field);
    }
  }

  Widget _buildText(
    CustomField field, {
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    final TextEditingController controller = _controllers.putIfAbsent(
      field.id,
      () => TextEditingController(text: (_values[field.id] ?? "").toString()),
    );

    return premiumTextFieldWidget(
      context,
      controller: controller,
      // Marked the same way as the labels above the other input types, since
      // this placeholder is all the user gets to identify the field.
      hint: field.isRequired ? "${field.name} *" : field.name,
      keyboardType: keyboardType,
      maxLines: maxLines,
      textInputAction: maxLines > 1
          ? TextInputAction.newline
          : TextInputAction.next,
    );
  }

  Widget _buildDropdown(BuildContext context, CustomField field) {
    final String? selected = field.options.contains(_values[field.id])
        ? _values[field.id] as String
        : null;

    return Container(
      height: FieldTokens.height,
      padding: const EdgeInsets.symmetric(horizontal: FieldTokens.hPad),
      decoration: BoxDecoration(
        color: FieldTokens.idleFill(context),
        border: Border.all(
          color: selected == null
              ? FieldTokens.idleBorder(context)
              : FieldTokens.filledBorder(context),
          width: FieldTokens.idleBorderWidth,
        ),
        borderRadius: BorderRadius.circular(FieldTokens.radius),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selected,
          isExpanded: true,
          borderRadius: BorderRadius.circular(FieldTokens.radius),
          dropdownColor: Theme.of(context).cardColor,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: FieldTokens.iconColor(context),
          ),
          hint: CustomTextLabel(
            jsonKey: selectOptionLabel,
            style: AppTypography.titleSmall.copyWith(
              color: context.colors.foregroundTertiary,
            ),
          ),
          style: AppTypography.titleSmall.copyWith(
            color: context.colors.foregroundPrimary,
          ),
          items: field.options
              .map(
                (option) => DropdownMenuItem<String>(
                  value: option,
                  child: CustomTextLabel(
                    text: option,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleSmall.copyWith(
                      color: context.colors.foregroundPrimary,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: (value) => _setValue(field.id, value ?? ""),
        ),
      ),
    );
  }

  Widget _buildRadio(BuildContext context, CustomField field) {
    final String? selected = _values[field.id] as String?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: field.options
          .map(
            (option) => InkWell(
              onTap: () => _setValue(field.id, option),
              child: Row(
                children: [
                  CustomRadio<String>(
                    value: option,
                    groupValue: selected,
                    activeColor: context.colors.brandBackgroundDefault,
                    onChanged: (value) => _setValue(field.id, value ?? ""),
                  ),
                  Expanded(
                    child: CustomTextLabel(
                      text: option,
                      style: AppTypography.titleSmall.copyWith(
                        color: context.colors.foregroundPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildCheckbox(BuildContext context, CustomField field) {
    final List<String> selected = List<String>.from(
      (_values[field.id] as List?) ?? const <String>[],
    );

    void toggle(String option) {
      final List<String> next = List<String>.from(selected);
      next.contains(option) ? next.remove(option) : next.add(option);
      _setValue(field.id, next);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: field.options
          .map(
            (option) => InkWell(
              onTap: () => toggle(option),
              child: Row(
                children: [
                  CustomCheckbox(
                    value: selected.contains(option),
                    activeColor: context.colors.brandBackgroundDefault,
                    onChanged: (_) => toggle(option),
                  ),
                  Expanded(
                    child: CustomTextLabel(
                      text: option,
                      style: AppTypography.titleSmall.copyWith(
                        color: context.colors.foregroundPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildDate(BuildContext context, CustomField field) {
    final String value = (_values[field.id] ?? "").toString();

    return _buildTapBox(
      context,
      filled: value.isNotEmpty,
      text: value.isNotEmpty
          ? value
          : getTranslatedValue(context, selectDateLabel),
      icon: Icons.calendar_today_outlined,
      onTap: () async {
        final DateTime now = DateTime.now();
        final DateTime? picked = await showDatePicker(
          context: context,
          initialDate: DateTime.tryParse(value) ?? now,
          firstDate: DateTime(now.year - 100),
          lastDate: DateTime(now.year + 100),
        );
        if (picked == null) return;
        // ISO first: it is what the backend stores and sorts on, and it is
        // locale-independent for a field whose format the admin never sees.
        _setValue(field.id, DateFormat("yyyy-MM-dd").format(picked));
      },
    );
  }

  Widget _buildFile(BuildContext context, CustomField field) {
    final String? picked = _files[field.id];
    final String stored = CustomFieldValues.displayValue(
      widget.initialValues[field.id],
    );

    // A picked file shows its name; an already-uploaded one shows the stored
    // file's name so the user can see the field is satisfied.
    final String? current = picked ?? (stored.isNotEmpty ? stored : null);

    return _buildTapBox(
      context,
      filled: current != null,
      text: current != null
          ? current.split("/").last
          : getTranslatedValue(context, chooseFileLabel),
      icon: Icons.attach_file_rounded,
      onTap: () async {
        final FilePickerResult? result = await FilePicker.platform.pickFiles();
        final String? path = result?.files.single.path;
        if (path == null) return;
        setState(() {
          _files[field.id] = path;
          _errors.remove(field.id);
        });
      },
    );
  }

  /// Field-shaped box that opens a picker rather than a keyboard. Shares
  /// [FieldTokens] with [premiumTextFieldWidget] so date and file inputs line
  /// up with the text ones around them.
  Widget _buildTapBox(
    BuildContext context, {
    required bool filled,
    required String text,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: FieldTokens.height,
        padding: const EdgeInsets.symmetric(horizontal: FieldTokens.hPad),
        decoration: BoxDecoration(
          color: FieldTokens.idleFill(context),
          border: Border.all(
            color: filled
                ? FieldTokens.filledBorder(context)
                : FieldTokens.idleBorder(context),
            width: FieldTokens.idleBorderWidth,
          ),
          borderRadius: BorderRadius.circular(FieldTokens.radius),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: FieldTokens.iconColor(context)),
            const SizedBox(width: 12),
            Expanded(
              child: CustomTextLabel(
                text: text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleSmall.copyWith(
                  color: filled
                      ? context.colors.foregroundPrimary
                      : context.colors.foregroundTertiary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _setValue(String fieldId, Object value) {
    setState(() {
      _values[fieldId] = value;
      _errors.remove(fieldId);
    });
  }
}
