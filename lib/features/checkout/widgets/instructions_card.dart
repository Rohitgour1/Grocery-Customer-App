import 'package:project/helper/utils/generalImports.dart';

/// Order note, written in place rather than in a sheet.
///
/// Figma `1715:6225` (empty), `1715:6224` (typing), `1715:6237` (written).
/// Replaces `orderNoteWidget.dart`, which kept a text field on the screen
/// permanently, and the bottom sheet that briefly stood in for it — the design
/// has the card grow a field where the note will end up, so what is typed is
/// already where it will be read.
///
/// Three states, one action slot on the right of the heading:
///
/// - nothing written — underlined "Add Note";
/// - typing — "Save" in brand orange, with the field below;
/// - written — "Clear", with the note under a rule.
class InstructionsCard extends StatefulWidget {
  const InstructionsCard({
    super.key,
    required this.note,
    required this.onSave,
    required this.onClear,
    this.enabled = true,
  });

  /// The note as committed, or empty when there is none.
  final String note;

  /// Called with the trimmed text when Save is tapped.
  final ValueChanged<String> onSave;

  /// Drops the note. Only reachable once there is one.
  final VoidCallback onClear;

  /// False while a payment is being processed.
  final bool enabled;

  @override
  State<InstructionsCard> createState() => _InstructionsCardState();
}

class _InstructionsCardState extends State<InstructionsCard> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isEditing = false;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _startEditing() {
    _controller.text = widget.note;
    // Cursor after the existing text rather than before it, so reopening a
    // note to add to it does not type backwards.
    _controller.selection = TextSelection.collapsed(
      offset: _controller.text.length,
    );
    setState(() => _isEditing = true);
    _focusNode.requestFocus();
  }

  void _save() {
    _focusNode.unfocus();
    setState(() => _isEditing = false);
    widget.onSave(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final KigenColors colors = context.colors;
    final bool hasNote = widget.note.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceDefault,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: <Widget>[
          Row(
            spacing: 10,
            children: <Widget>[
              Expanded(
                child: CustomTextLabel(
                  jsonKey: orderNoteTitleLabel,
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.foregroundPrimary,
                  ),
                ),
              ),
              _action(colors, hasNote),
            ],
          ),
          if (_isEditing)
            _field(context)
          else if (hasNote) ...<Widget>[
            DashedDivider(
              color: colors.borderSubtle,
              dashWidth: 11,
              dashGap: 11,
            ),
            // Tapping the note reopens it for editing. The action slot belongs
            // to Clear once a note exists, which would otherwise leave no way
            // to correct one short of wiping it and starting again.
            InkWell(
              onTap: widget.enabled ? _startEditing : null,
              child: CustomTextLabel(
                text: widget.note,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelLarge.copyWith(
                  color: colors.foregroundTertiary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Add Note / Save / Clear. Save is the only one drawn as brand rather than
  /// an underlined secondary — it is the one that commits something.
  Widget _action(KigenColors colors, bool hasNote) {
    final bool isSave = _isEditing;
    final String key = isSave
        ? saveLabel
        : (hasNote ? clearLabel : addNoteLabel);

    return InkWell(
      onTap: widget.enabled
          ? (isSave ? _save : (hasNote ? widget.onClear : _startEditing))
          : null,
      child: CustomTextLabel(
        jsonKey: key,
        style: AppTypography.labelLarge.copyWith(
          color: isSave
              ? colors.brandForegroundDefault
              : colors.foregroundSecondary,
          decoration: isSave ? null : TextDecoration.underline,
          decorationColor: isSave ? null : colors.foregroundSecondary,
        ),
      ),
    );
  }

  /// Figma `1713:6037`: pencil, then the text, inside a 47pt outlined field.
  Widget _field(BuildContext context) {
    final KigenComponentColors form = context.colors.component;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: form.formDefaultBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: form.formDefaultBorder),
      ),
      child: Row(
        spacing: 16,
        children: <Widget>[
          defaultImg(
            image: AppAssets.edit2OutlineIcon,
            height: 24,
            width: 24,
            iconColor: form.formDefaultIcon,
            requiredRTL: false,
          ),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              enabled: widget.enabled,
              // Grows with what is typed rather than scrolling a single line —
              // an instruction is usually a sentence, and the card has room.
              maxLines: 3,
              minLines: 1,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
              style: AppTypography.labelLarge.copyWith(
                color: form.formDefaultText,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: getTranslatedValue(
                  context,
                  writeInstructionsHereLabel,
                ),
                hintStyle: AppTypography.labelLarge.copyWith(
                  color: form.formDefaultPlaceholder,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
