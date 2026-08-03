import 'dart:convert';
import 'dart:math';

typedef SecureStateGenerator = String Function();

String generateSecureState() {
  final random = Random.secure();
  final bytes = List<int>.generate(32, (_) => random.nextInt(256));
  return base64Url.encode(bytes).replaceAll('=', '');
}
