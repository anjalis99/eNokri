import 'package:flutter/material.dart';

/// Scroll + focus helpers for form validation UX.
class FormFocusHelper {
  FormFocusHelper._();

  /// Scrolls [key]'s widget into view, then focuses [focusNode] if provided.
  static Future<void> goTo({
    GlobalKey? key,
    FocusNode? focusNode,
    double alignment = 0.15,
  }) async {
    final ctx = key?.currentContext;
    if (ctx != null && ctx.mounted) {
      try {
        await Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeInOut,
          alignment: alignment,
        );
      } catch (_) {}
    }
    if (focusNode != null) {
      focusNode.requestFocus();
    }
  }

  /// After a failed validate frame, jump to the first key that has an error.
  /// [errors] map: fieldId → whether that field currently has an error.
  /// [keys] / [focusNodes] map fieldId → GlobalKey / FocusNode.
  static Future<void> goToFirstError({
    required Map<String, bool> errors,
    required Map<String, GlobalKey> keys,
    Map<String, FocusNode>? focusNodes,
    List<String>? order,
  }) async {
    final sequence = order ?? errors.keys.toList();
    for (final id in sequence) {
      if (errors[id] != true) continue;
      await goTo(
        key: keys[id],
        focusNode: focusNodes?[id],
      );
      return;
    }
  }
}
