import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'notification_inbox.dart';

class ClearNotificationsAction extends StatefulWidget {
  const ClearNotificationsAction({
    super.key,
    required this.clearing,
    required this.sessionKey,
    required this.onClear,
    this.confirmationBuilder,
  });

  final RxBool clearing;
  final String? Function() sessionKey;
  final Future<bool> Function() onClear;
  final WidgetBuilder? confirmationBuilder;

  @override
  State<ClearNotificationsAction> createState() =>
      _ClearNotificationsActionState();
}

class _ClearNotificationsActionState extends State<ClearNotificationsAction> {
  bool _confirming = false;

  Future<void> _confirm() async {
    final session = widget.sessionKey();
    if (_confirming || widget.clearing.value || session == null) return;
    setState(() => _confirming = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder:
            widget.confirmationBuilder ??
            (context) => AlertDialog(
              title: Text('notifications_clear_title'.tr),
              content: Text('notifications_clear_description'.tr),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text('cancel'.tr),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text('notifications_clear_action'.tr),
                ),
              ],
            ),
      );
      if (!mounted || confirmed != true || session != widget.sessionKey()) {
        return;
      }
      final cleared = await widget.onClear();
      if (cleared) _message(session, 'notifications_clear_success');
    } on NotificationClearFailure catch (failure) {
      _message(session, switch (failure) {
        NotificationClearFailure.confirmation =>
          'notifications_clear_confirmation_error',
        NotificationClearFailure.forbidden => 'notifications_clear_forbidden',
      });
    } catch (_) {
      _message(session, 'notifications_clear_error');
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  void _message(String session, String key) {
    if (!mounted || session != widget.sessionKey()) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(key.tr)));
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    if (widget.clearing.value) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: 'notifications_clear_loading'.tr,
            ),
          ),
        ),
      );
    }
    return IconButton(
      color: Theme.of(context).colorScheme.onSurface,
      tooltip: 'notifications_clear_action'.tr,
      onPressed: _confirming ? null : _confirm,
      icon: const Icon(Icons.delete_sweep_outlined),
    );
  });
}
