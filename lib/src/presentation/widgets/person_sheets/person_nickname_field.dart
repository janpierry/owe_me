import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/validation/rules/nickname_rules.dart';
import 'package:owe_me/src/presentation/models/validatable_field_state/validatable_field_states.dart';
import 'package:owe_me/src/presentation/validation_mappers/nickname_validation_mapper.dart';

/// The pt-BR error under the nickname field, or null when there is none.
///
/// A duplicate (#44) wins over a failed save, which wins over the
/// [NicknameRules] failure; the rule failure only shows once the user typed or
/// submitted.
String? personNicknameErrorText({
  required ValidatableNicknameState nickname,
  required Debtor? nicknameTakenBy,
  required bool saveFailed,
}) {
  if (nicknameTakenBy != null) {
    return 'Você já tem uma pessoa chamada ${nicknameTakenBy.nickname}.';
  }
  if (saveFailed) {
    return 'Não foi possível salvar. Tente de novo.';
  }
  final failure = nickname.failure;
  if (nickname.showError && failure != null) {
    return failure.uiMessage;
  }
  return null;
}

/// The "Apelido" field of the person sheets: the label above, the field in
/// focus, and the helper or error to the left of the "5/50" counter below.
///
/// The keyboard's ✓ calls [onSubmitted] and keeps the keyboard open, so the
/// user can fix the nickname if it was refused; a sheet that saves closes
/// anyway (#43).
class PersonNicknameField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? helperText;
  final String? errorText;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  const PersonNicknameField({
    super.key,
    required this.controller,
    this.focusNode,
    this.helperText,
    this.errorText,
    required this.onChanged,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final neutralColors = context.neutralColors;
    final theme = Theme.of(context);
    final errorColor = theme.colorScheme.error;
    final error = errorText;
    final helper = helperText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        // The field reads its own "Apelido" label to screen readers.
        ExcludeSemantics(
          child: Text(
            'Apelido',
            style: OweMeTextStyles.rotulo.copyWith(
              fontWeight: FontWeight.w600,
              color: error == null ? neutralColors.tinta2 : errorColor,
            ),
          ),
        ),
        Semantics(
          label: 'Apelido',
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            autofocus: true,
            maxLength: NicknameRules.maxLength,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onChanged: onChanged,
            onSubmitted: (_) => onSubmitted(),
            onEditingComplete: () {},
            cursorColor: error == null ? null : errorColor,
            // The counter and the messages are drawn below, aligned with the
            // field's edge as in the artboards; Material would indent them.
            buildCounter: (
              _, {
              required currentLength,
              required isFocused,
              maxLength,
            }) => null,
            decoration: InputDecoration(
              hintText: 'Ex.: Ana, Tio Carlos',
              // The error borders, without Material's own error text.
              enabledBorder: error == null
                  ? null
                  : theme.inputDecorationTheme.errorBorder,
              focusedBorder: error == null
                  ? null
                  : theme.inputDecorationTheme.focusedErrorBorder,
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(
              child: error != null
                  ? _ErrorMessage(error)
                  : helper != null
                  ? Text(
                      helper,
                      style: OweMeTextStyles.legenda.copyWith(
                        color: neutralColors.tinta2,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            ValueListenableBuilder(
              valueListenable: controller,
              builder: (context, value, _) => Text(
                '${value.text.characters.length}/${NicknameRules.maxLength}',
                style: OweMeTextStyles.legenda.copyWith(
                  // 18 px, the error's line height, when next to it.
                  height: error == null ? null : 18 / 12,
                  color: neutralColors.tinta2,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// An error under the field: the alert icon and the text, in `perigo`. The
/// icon keeps the meaning when the red is hard to tell apart (§4.1).
class _ErrorMessage extends StatelessWidget {
  final String text;

  const _ErrorMessage(this.text);

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;

    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(Icons.error_outline, size: 16, color: errorColor),
          ),
          Flexible(
            child: Text(
              text,
              style: OweMeTextStyles.secundario.copyWith(color: errorColor),
            ),
          ),
        ],
      ),
    );
  }
}
