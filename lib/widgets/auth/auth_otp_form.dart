import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common/form_error.dart';
import 'auth_button.dart';
import 'auth_layout.dart';

class AuthOtpForm extends StatefulWidget {
  const AuthOtpForm({
    super.key,
    required this.busy,
    required this.submitLabel,
    required this.onSubmit,
    required this.onResend,
    this.error,
  });

  final bool busy;
  final String submitLabel;
  final Future<void> Function(String) onSubmit;
  final Future<bool> Function() onResend;
  final String? error;

  @override
  State<AuthOtpForm> createState() => _AuthOtpFormState();
}

class _AuthOtpFormState extends State<AuthOtpForm> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _timer;
  int _seconds = 0;
  String? _inputError;

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _resend() async {
    if (!await widget.onResend() || !mounted) return;
    _controller.clear();
    setState(() {
      _inputError = null;
      _seconds = 45;
    });
    final resendAt = DateTime.now().add(const Duration(seconds: 45));
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = resendAt.difference(DateTime.now()).inMilliseconds;
      setState(() => _seconds = remaining <= 0 ? 0 : (remaining / 1000).ceil());
      if (_seconds == 0) timer.cancel();
    });
  }

  Future<void> _submit() async {
    if (widget.busy) return;
    final code = _controller.text;
    if (code.length != 6) {
      setState(() => _inputError = 'Masukkan 6 digit kode OTP');
      _focus.requestFocus();
      return;
    }
    _focus.unfocus();
    await widget.onSubmit(code);
  }

  @override
  Widget build(BuildContext context) {
    final seconds = _seconds.toString().padLeft(2, '0');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            ExcludeSemantics(
              child: ListenableBuilder(
                listenable: Listenable.merge([_controller, _focus]),
                builder: (context, _) {
                  final code = _controller.text;
                  return Row(
                    spacing: 8,
                    children: List.generate(6, (index) {
                      final active = _focus.hasFocus && index == code.length;
                      return Expanded(
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 56),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: active ? Colors.white : AuthLayout.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: active
                                ? Border.all(color: AuthLayout.orange, width: 2)
                                : null,
                          ),
                          child: Text(
                            index < code.length ? code[index] : '',
                            style: AuthLayout.input.copyWith(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      );
                    }),
                  );
                },
              ),
            ),
            Positioned.fill(
              child: Semantics(
                label: 'Kode verifikasi 6 digit',
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  enabled: !widget.busy,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  style: const TextStyle(color: Colors.transparent),
                  showCursor: false,
                  decoration: const InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                  ),
                  onChanged: (_) {
                    if (_inputError != null) setState(() => _inputError = null);
                  },
                  onSubmitted: (_) => _submit(),
                ),
              ),
            ),
          ],
        ),
        if ((_inputError ?? widget.error) case final message?)
          FormError(message),
        const SizedBox(height: 24),
        if (_seconds > 0)
          Text(
            'Kirim ulang kode dalam 00:$seconds',
            textAlign: TextAlign.center,
            style: AuthLayout.helper,
          ),
        Center(
          child: TextButton(
            onPressed: widget.busy || _seconds > 0 ? null : _resend,
            child: const Text('Kirim Ulang Kode'),
          ),
        ),
        const SizedBox(height: 24),
        AuthButton(
          text: widget.submitLabel,
          isLoading: widget.busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}
