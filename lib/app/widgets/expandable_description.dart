import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../themes/app_colors.dart';

/// Description text that shows "Read More" only when content exceeds [maxLines].
class ExpandableDescription extends StatefulWidget {
  final String text;
  final int maxLines;
  final TextStyle? style;
  final bool showChevron;
  final double minimumToggleHeight;

  const ExpandableDescription({
    super.key,
    required this.text,
    this.maxLines = 3,
    this.style,
    this.showChevron = true,
    this.minimumToggleHeight = 0,
  });

  @override
  State<ExpandableDescription> createState() => _ExpandableDescriptionState();
}

class _ExpandableDescriptionState extends State<ExpandableDescription> {
  bool _expanded = false;

  bool _exceedsMaxLines(double maxWidth, TextStyle style) {
    if (widget.text.trim().isEmpty || maxWidth <= 0) return false;
    final width = maxWidth.isFinite
        ? maxWidth
        : MediaQuery.sizeOf(context).width;
    if (width <= 0 || !width.isFinite) return false;
    final painter = TextPainter(
      text: TextSpan(text: widget.text, style: style),
      maxLines: widget.maxLines,
      textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
      ellipsis: '…',
    )..layout(maxWidth: width);
    return painter.didExceedMaxLines;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.text.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    final style = widget.style ??
        const TextStyle(
          fontSize: 14,
          color: AppColors.textGray,
          height: 1.55,
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        final needsToggle = _exceedsMaxLines(constraints.maxWidth, style);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.text,
              maxLines: _expanded ? null : widget.maxLines,
              overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
              style: style,
            ),
            if (needsToggle) ...[
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => setState(() => _expanded = !_expanded),
                behavior: HitTestBehavior.opaque,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: widget.minimumToggleHeight,
                    minHeight: widget.minimumToggleHeight,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          (_expanded ? 'read_less' : 'read_more').tr,
                          style: TextStyle(
                            fontSize: style.fontSize ?? 14,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            decoration: widget.showChevron
                                ? TextDecoration.none
                                : TextDecoration.underline,
                          ),
                        ),
                      ),
                      if (widget.showChevron)
                        Icon(
                          _expanded
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          size: 18,
                          color: AppColors.primary,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
