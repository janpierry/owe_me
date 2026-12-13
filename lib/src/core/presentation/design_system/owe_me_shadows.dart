import 'package:flutter/material.dart';

/// Legacy shadow of the dialogs that predate the redesign (#70).
///
/// In the redesign only the "Anotar" button and the snackbar cast a shadow
/// (`docs/design/proposta.md` §4.3). The button's changes with the mode, so it
/// lives in the theme as `context.accentColors.sombraAnotar`; the snackbar's
/// comes from its theme's elevation.
abstract final class OweMeShadows {
  static const defaultShadow = [
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.1),
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];
}
