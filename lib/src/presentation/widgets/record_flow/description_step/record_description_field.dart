import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_radii.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';

/// The description being typed in the record flow's second step, with a
/// magnifier inside (the text also filters the favorites) and the star
/// beside it (`AnotarDescricao`, `AnotarDescricaoBusca`,
/// `AnotarDescricaoEstrela`).
///
/// It doesn't take the focus on its own, so the keyboard stays closed and
/// the favorites fill the screen. It shows [description] and reports each
/// edit through [onChanged]; when [description] changes from elsewhere (a
/// favorite was tapped), the text follows it.
///
/// The star has three looks: light gray and off with nothing to save, gray
/// and hollow when the text is not a favorite yet, blue and filled when it
/// is.
class RecordDescriptionField extends StatefulWidget {
  final String description;
  final ValueChanged<String> onChanged;

  /// The keyboard's ✓.
  final VoidCallback onSubmitted;

  final FocusNode focusNode;
  final bool hasError;

  /// Whether the text is already a favorite: the star is filled.
  final bool isFavorite;

  /// Null turns the star off.
  final VoidCallback? onStarPressed;

  const RecordDescriptionField({
    super.key,
    required this.description,
    required this.onChanged,
    required this.onSubmitted,
    required this.focusNode,
    required this.isFavorite,
    required this.onStarPressed,
    this.hasError = false,
  });

  @override
  State<RecordDescriptionField> createState() => _RecordDescriptionFieldState();
}

class _RecordDescriptionFieldState extends State<RecordDescriptionField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.description);
  }

  @override
  void didUpdateWidget(RecordDescriptionField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller.text != widget.description) {
      _controller.value = TextEditingValue(
        text: widget.description,
        selection: TextSelection.collapsed(offset: widget.description.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final accent = context.accentColors;
    final error = Theme.of(context).colorScheme.error;

    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            focusNode: widget.focusNode,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.sentences,
            onChanged: widget.onChanged,
            // Replaces the default, which would close the keyboard: the step
            // decides what happens next.
            onEditingComplete: widget.onSubmitted,
            decoration: InputDecoration(
              hintText: 'Escreva ou escolha uma favorita',
              // The artboards put the text 15 + 20 + 10 px from the border
              // and end it 15 px before the other one. The decorator adds
              // 4 px on each side of the text, so these give 4 px less, and
              // the placeholder fits.
              prefixIcon: Padding(
                padding: const EdgeInsetsDirectional.only(start: 15, end: 6),
                child: Icon(Icons.search, size: 20, color: neutral.tinta2),
              ),
              prefixIconConstraints: const BoxConstraints(),
              // 15 + 22 + 15: the 52 px field of the artboards.
              contentPadding: const EdgeInsetsDirectional.only(
                end: 11,
                top: 15,
                bottom: 15,
              ),
              enabledBorder: widget.hasError ? _border(error, 1) : null,
              focusedBorder: widget.hasError ? _border(error, 2) : null,
            ),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          isSelected: widget.isFavorite,
          onPressed: widget.onStarPressed,
          tooltip: widget.isFavorite
              ? 'Tirar das favoritas'
              : 'Salvar como favorita',
          icon: const Icon(Icons.star_border),
          selectedIcon: const Icon(Icons.star),
          style: ButtonStyle(
            minimumSize: const WidgetStatePropertyAll(
              Size.square(OweMeSizes.minTouchTarget),
            ),
            foregroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.disabled)) {
                return neutral.contornoSuave;
              }
              if (states.contains(WidgetState.selected)) {
                return accent.acentoTexto;
              }
              return neutral.tinta2;
            }),
          ),
        ),
      ],
    );
  }

  static OutlineInputBorder _border(Color color, double width) {
    return OutlineInputBorder(
      borderRadius: OweMeRadii.fieldBorder,
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
