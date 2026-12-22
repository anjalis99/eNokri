import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../themes/app_colors.dart';

class OtpInputRow extends StatefulWidget {
  final int length;
  final ValueChanged<String> onCompleted;

  const OtpInputRow({
    super.key,
    this.length = 4,
    required this.onCompleted,
  });

  @override
  State<OtpInputRow> createState() => _OtpInputRowState();
}

class _OtpInputRowState extends State<OtpInputRow> {
  late List<TextEditingController> _controllers;
  late List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(widget.length, (_) => TextEditingController());
    _focusNodes = List.generate(widget.length, (_) => FocusNode());
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _onChanged(int index, String value) {
    if (value.length > 1) {
      // Handle paste of full OTP
      final digits = value.replaceAll(RegExp(r'\D'), '');
      for (var i = 0; i < widget.length; i++) {
        _controllers[i].text =
            i < digits.length ? digits[i] : '';
      }
      if (digits.length >= widget.length) {
        _focusNodes[widget.length - 1].unfocus();
        widget.onCompleted(digits.substring(0, widget.length));
      } else if (digits.isNotEmpty) {
        _focusNodes[digits.length.clamp(0, widget.length - 1)].requestFocus();
      }
      setState(() {});
      return;
    }

    if (value.length == 1 && index < widget.length - 1) {
      _focusNodes[index + 1].requestFocus();
    }
    if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
    final otp = _controllers.map((c) => c.text).join();
    if (otp.length == widget.length) {
      widget.onCompleted(otp);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    // Card padding ~14*2 + screen padding 24*2 → available ≈ screenW - 76
    final available = screenW - 76;
    const gap = 12.0;
    final boxSize =
        ((available - gap * (widget.length - 1)) / widget.length)
            .clamp(68.0, 78.0);

    return AutofillGroup(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(widget.length, (i) {
          return _OtpBox(
            size: boxSize,
            controller: _controllers[i],
            focusNode: _focusNodes[i],
            onChanged: (v) => _onChanged(i, v),
            autofill: i == 0,
          );
        }),
      ),
    );
  }
}

class _OtpBox extends StatefulWidget {
  final double size;
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final bool autofill;

  const _OtpBox({
    required this.size,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    this.autofill = false,
  });

  @override
  State<_OtpBox> createState() => _OtpBoxState();
}

class _OtpBoxState extends State<_OtpBox> {
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocus);
  }

  void _onFocus() {
    if (mounted) setState(() => _hasFocus = widget.focusNode.hasFocus);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocus);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filled = widget.controller.text.isNotEmpty;
    final active = filled || _hasFocus;
    final size = widget.size;

    return GestureDetector(
      onTap: () => widget.focusNode.requestFocus(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? const Color(0xFFEBF3FF) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? AppColors.primary : const Color(0xFFE0E0E0),
            width: active ? 1.8 : 1.2,
          ),
        ),
        child: SizedBox(
          width: size,
          height: size,
          child: TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            textAlignVertical: TextAlignVertical.center,
            maxLength: widget.autofill ? null : 1,
            autofillHints: widget.autofill
                ? const [AutofillHints.oneTimeCode]
                : null,
            cursorColor: AppColors.primary,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: widget.onChanged,
            style: TextStyle(
              fontSize: size * 0.38,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
              height: 1.1,
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: filled ? null : '-',
              hintStyle: TextStyle(
                fontSize: size * 0.36,
                color: const Color(0xFFBDBDBD),
                fontWeight: FontWeight.w500,
                height: 1.1,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              filled: false,
              isCollapsed: true,
              contentPadding: EdgeInsets.symmetric(
                vertical: (size - size * 0.38) / 2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
