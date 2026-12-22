import 'package:flutter/material.dart';

/// Extended FAB that grows with its translated label and system text size.
class NeedWorkButton extends StatelessWidget {
  const NeedWorkButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.backgroundColor = const Color(0xFFC2500F),
    this.foregroundColor = Colors.white,
    this.compact = false,
  });

  final String label;
  final VoidCallback onPressed;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool compact;

  static const compactHeight = 52.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final button = Theme(
          data: Theme.of(context).copyWith(
            floatingActionButtonTheme: FloatingActionButtonThemeData(
              extendedSizeConstraints: compact
                  ? const BoxConstraints.tightFor(height: compactHeight)
                  : const BoxConstraints(minHeight: 48),
            ),
          ),
          child: FloatingActionButton.extended(
            heroTag: null,
            onPressed: onPressed,
            icon: const Icon(Icons.add, size: 20),
            label: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: (constraints.maxWidth - (compact ? 68 : 64))
                    .clamp(32.0, 220.0),
              ),
              child: compact
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label, maxLines: 1, softWrap: false),
                    )
                  : Text(label),
            ),
            extendedPadding: compact
                ? const EdgeInsets.symmetric(horizontal: 20)
                : const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            backgroundColor: backgroundColor,
            foregroundColor: foregroundColor,
            elevation: compact ? 0 : 3,
            shape: compact
                ? const StadiumBorder()
                : RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        );
        if (!compact) return button;

        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(compactHeight / 2),
            boxShadow: [
              BoxShadow(
                color: backgroundColor.withValues(alpha: 0.28),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: button,
        );
      },
    );
  }
}
