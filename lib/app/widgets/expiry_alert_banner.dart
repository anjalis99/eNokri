import 'package:flutter/material.dart';

import '../data/premium_models.dart';

/// Home banner for `/subscriptions/expiry-alert`: orange for warning,
/// red for critical. Tap opens Plans, the close icon dismisses it.
class ExpiryAlertBanner extends StatelessWidget {
  final ExpiryAlert alert;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  const ExpiryAlertBanner({
    super.key,
    required this.alert,
    required this.onTap,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final critical = alert.isCritical;
    final fg = critical ? const Color(0xFFC62828) : const Color(0xFFE65100);
    final bg = critical ? const Color(0xFFFFEBEE) : const Color(0xFFFFF3E0);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: fg.withAlpha(90)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  critical
                      ? Icons.error_outline_rounded
                      : Icons.warning_amber_rounded,
                  color: fg,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (alert.title.isNotEmpty)
                      Text(
                        alert.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                    if (alert.message.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        alert.message,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF444444),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                onPressed: onDismiss,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(Icons.close_rounded, size: 18, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
