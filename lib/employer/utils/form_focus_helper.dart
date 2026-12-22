import 'package:flutter/material.dart';

/// Validates a [Form] and scrolls + focuses the first invalid field.
class FormFocusHelper {
  FormFocusHelper._();

  /// Returns `true` when the form is valid.
  /// On failure: keeps validation messages, scrolls to the first error field,
  /// and requests focus so the user can fix it immediately.
  static bool validateAndFocus(
    GlobalKey<FormState> formKey, {
    bool requestFocus = true,
  }) {
    final formState = formKey.currentState;
    if (formState == null) return false;

    final isValid = formState.validate();
    if (isValid) return true;

    final formContext = formKey.currentContext;
    if (formContext == null) return false;

    // Wait one frame so error text has laid out before scrolling.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollAndFocusFirstError(formContext, requestFocus: requestFocus);
    });
    return false;
  }

  /// Scrolls [context] into view (for non-FormField errors, e.g. pickers).
  static void scrollTo(BuildContext? context) {
    if (context == null || !context.mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        alignment: 0.12,
      );
    });
  }

  static void _scrollAndFocusFirstError(
    BuildContext formContext, {
    required bool requestFocus,
  }) {
    if (!formContext.mounted) return;

    final errorElement = _findFirstErrorElement(formContext);
    if (errorElement == null) return;

    final errorContext = errorElement;
    Scrollable.ensureVisible(
      errorContext,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      alignment: 0.12,
    );

    if (requestFocus) _requestFocusOnField(errorElement);
  }

  static Element? _findFirstErrorElement(BuildContext formContext) {
    Element? found;
    void visitor(Element element) {
      if (found != null) return;
      if (element is StatefulElement) {
        final state = element.state;
        if (state is FormFieldState && state.hasError) {
          found = element;
          return;
        }
      }
      element.visitChildren(visitor);
    }

    formContext.visitChildElements(visitor);
    return found;
  }

  static void _requestFocusOnField(Element errorElement) {
    // Prefer an attached FocusNode on EditableText inside the field.
    FocusNode? node;
    void focusVisitor(Element element) {
      if (node != null) return;
      if (element.widget is EditableText) {
        final editable = element.widget as EditableText;
        node = editable.focusNode;
        return;
      }
      element.visitChildren(focusVisitor);
    }

    errorElement.visitChildren(focusVisitor);
    if (node != null) {
      node!.requestFocus();
      return;
    }

    // Fallback: focus the FormField itself if it participates in focus tree.
    final focus = Focus.maybeOf(errorElement);
    focus?.requestFocus();
  }
}
