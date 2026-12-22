import 'package:share_plus/share_plus.dart';

Future<void> shareApp() async {
  const playStoreLink =
      'https://play.google.com/store/apps/details?id=com.ohoenokri.user&hl=en_IN';
  await Share.share(playStoreLink, subject: 'OhoEnokri');
}
