import 'package:pinput/pinput.dart';
import 'package:smart_auth/smart_auth.dart';

/// Android SMS User Consent autofill for [Pinput] (smart_auth ≥2 fixes
/// RECEIVER_EXPORTED / RECEIVER_NOT_EXPORTED on API 33+).
class OtpSmsRetriever implements SmsRetriever {
  OtpSmsRetriever([SmartAuth? smartAuth])
      : _smartAuth = smartAuth ?? SmartAuth.instance;

  final SmartAuth _smartAuth;

  @override
  Future<void> dispose() => _smartAuth.removeUserConsentApiListener();

  @override
  Future<String?> getSmsCode() async {
    final res = await _smartAuth.getSmsWithUserConsentApi();
    return res.data?.code;
  }

  @override
  bool get listenForMultipleSms => true;
}
