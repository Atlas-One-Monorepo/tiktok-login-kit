import 'package:flutter/widgets.dart';
import 'package:tiktok_login_ios/tiktok_login_ios.dart';

// Run from a Flutter host with the native plugin registered.
// Apps normally use tiktok_login and Flutter registers this adapter.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final installed = await TikTokLoginIos().isTikTokInstalled();
  runApp(
    Center(
      child: Text(
        installed ? 'TikTok installed' : 'Browser login available',
        textDirection: TextDirection.ltr,
      ),
    ),
  );
}
