import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/validation/rules/nickname_rules.dart';

/// The person of the first record, when there is nobody to choose yet
/// (`PrimeiraAnotacao`): a field for the new person's name in place of the
/// chips, and a line saying they will join the list.
///
/// The line gives way to the step's error when there is one; the field's
/// border turns red with it.
class RecordNewPersonField extends StatefulWidget {
  /// What the line under the field says. The person is saved when the user
  /// taps "Continuar", not at the end of the flow, so it says that.
  static const hint = 'Pessoa nova: entra na sua lista ao continuar.';

  final String initialName;
  final bool hasError;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  /// The keyboard's ✓.
  final VoidCallback onSubmitted;

  const RecordNewPersonField({
    super.key,
    required this.initialName,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmitted,
    this.hasError = false,
  });

  @override
  State<RecordNewPersonField> createState() => _RecordNewPersonFieldState();
}

class _RecordNewPersonFieldState extends State<RecordNewPersonField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final neutral = context.neutralColors;
    final hasError = widget.hasError;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        TextField(
          controller: _controller,
          focusNode: widget.focusNode,
          maxLength: NicknameRules.maxLength,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onChanged: widget.onChanged,
          onSubmitted: (_) => widget.onSubmitted(),
          // Keeps the keyboard open: the step decides what happens next.
          onEditingComplete: () {},
          cursorColor: hasError ? theme.colorScheme.error : null,
          // No "5/50" counter, as drawn; the limit still holds.
          buildCounter: (
            _, {
            required currentLength,
            required isFocused,
            maxLength,
          }) => null,
          decoration: InputDecoration(
            hintText: 'Nome da pessoa',
            enabledBorder: hasError
                ? theme.inputDecorationTheme.errorBorder
                : null,
            focusedBorder: hasError
                ? theme.inputDecorationTheme.focusedErrorBorder
                : null,
          ),
        ),
        if (!hasError)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.person_add_alt,
                  size: 16,
                  color: context.accentColors.acentoTexto,
                ),
              ),
              Expanded(
                child: Text(
                  RecordNewPersonField.hint,
                  style: OweMeTextStyles.secundario.copyWith(
                    color: neutral.tinta2,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
