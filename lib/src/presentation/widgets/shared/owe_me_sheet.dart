import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';

/// The frame of a bottom sheet (`NovaPessoa`, `EditarPessoa`): the handle, the
/// title with a close button, and [children] below it, 16 px apart.
///
/// Open it with `showModalBottomSheet(isScrollControlled: true)`. The theme
/// gives the sheet its color, its 28 px top corners and the dimmed backdrop;
/// this widget keeps its content above the keyboard and the system's bottom
/// inset.
class OweMeSheet extends StatelessWidget {
  final String title;

  /// A short explanation right under [title], as in "Repetir todo dia 12"
  /// (`AnotarRepeticao`).
  final String? subtitle;

  final List<Widget> children;

  const OweMeSheet({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
  });

  /// The full-width main button of a sheet: 52 px, pill-shaped.
  static final ButtonStyle primaryButtonStyle = FilledButton.styleFrom(
    minimumSize: const Size.fromHeight(OweMeSizes.bottomActionButton),
    padding: const EdgeInsets.symmetric(horizontal: OweMeSpacing.s24),
  );

  @override
  Widget build(BuildContext context) {
    final neutralColors = context.neutralColors;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            OweMeSpacing.screenMargin,
            0,
            OweMeSpacing.screenMargin,
            OweMeSpacing.s20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: OweMeSpacing.s16,
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  top: OweMeSpacing.s8,
                  bottom: OweMeSpacing.s4,
                ),
                child: Center(
                  child: Container(
                    width: 32,
                    height: 4,
                    decoration: BoxDecoration(
                      color: neutralColors.alca,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 2,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: OweMeSizes.minTouchTarget,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: OweMeTextStyles.tituloTela.copyWith(
                                color: neutralColors.tinta,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          color: neutralColors.tinta,
                          tooltip: 'Fechar',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                  if (subtitle case final subtitle?)
                    Text(
                      subtitle,
                      style: OweMeTextStyles.rotulo.copyWith(
                        fontWeight: FontWeight.w400,
                        color: neutralColors.tinta2,
                      ),
                    ),
                ],
              ),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}
