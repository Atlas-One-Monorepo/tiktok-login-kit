import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiktok_login/src/secure_state.dart';

void main() {
  test('secure state is 32 bytes encoded as unpadded base64url', () {
    final state = generateSecureState();
    final padding = '=' * ((4 - state.length % 4) % 4);

    expect(state, isNot(contains('=')));
    expect(RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(state), isTrue);
    expect(base64Url.decode('$state$padding'), hasLength(32));
  });

  test('secure state samples are unique', () {
    final samples = <String>{
      for (var index = 0; index < 1000; index += 1) generateSecureState(),
    };

    expect(samples, hasLength(1000));
  });
}
