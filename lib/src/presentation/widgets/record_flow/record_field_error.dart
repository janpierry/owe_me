import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';

/// A validation message under a field of the record flow: an ⓘ icon and the
/// text, in the error red (`AnotarErro`). Screen readers announce it when it
/// appears.
class RecordFieldError extends StatelessWidget {
  final String message;

  const RecordFieldError({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    return Semantics(
      liveRegion: true,
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              message,
              style: OweMeTextStyles.secundario.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
