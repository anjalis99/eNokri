import 'package:flutter/material.dart';

/// Keeps the status at the top right while the card content uses its own space.
class CardStatusRow extends StatelessWidget {
  const CardStatusRow({
    super.key,
    required this.content,
    this.status,
    this.equalWidths = false,
    this.sizeStatusToContent = false,
  });

  final Widget content;
  final Widget? status;
  final bool equalWidths;
  final bool sizeStatusToContent;

  @override
  Widget build(BuildContext context) {
    final badge = status;
    if (badge == null) return content;

    if (sizeStatusToContent) {
      return LayoutBuilder(
        builder: (context, constraints) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: content),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
              child: badge,
            ),
          ],
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: equalWidths ? 2 : 3,
          child: Align(alignment: Alignment.topLeft, child: content),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: Align(
            alignment: Alignment.topRight,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 124),
              child: badge,
            ),
          ),
        ),
      ],
    );
  }
}
