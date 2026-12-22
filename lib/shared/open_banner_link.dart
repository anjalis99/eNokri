import 'package:url_launcher/url_launcher.dart';

/// Opens a banner redirect URL inside the app so Back returns to the same
/// screen. Falls back to the system browser if the in-app view cannot open.
Future<bool> openBannerLink(String? rawUrl) async {
  final uri = normalizeBannerUri(rawUrl);
  if (uri == null) return false;

  try {
    final opened = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
    if (opened) return true;
  } catch (_) {}

  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

/// Accepts full https links and bare domains such as `www.example.com`.
Uri? normalizeBannerUri(String? rawUrl) {
  var value = (rawUrl ?? '').trim();
  if (value.isEmpty) return null;

  if (value.startsWith('//')) {
    value = 'https:$value';
  } else if (!value.contains('://')) {
    value = 'https://$value';
  }

  final uri = Uri.tryParse(value);
  if (uri == null || uri.host.isEmpty) return null;
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  return uri;
}
