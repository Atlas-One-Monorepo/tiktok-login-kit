final _identifier = RegExp(r'^[A-Za-z0-9._:-]+$');
final _message = RegExp(r"^[A-Za-z0-9 .,:;_'()/-]+$");

const _secretMarkers = <String>[
  '://',
  'code=',
  'state=',
  'code_verifier',
  'code-verifier',
  'codeverifier',
  'access_token',
  'access-token',
  'accesstoken',
  'refresh_token',
  'refresh-token',
  'refreshtoken',
  'authorization_code',
  'authorization-code',
  'authorizationcode',
  'client_secret',
  'client-secret',
  'clientsecret',
  'redirect_uri',
  'redirect-uri',
  'redirecturi',
  'pkce',
];

/// Sanitizes a short identifier that may be shown in diagnostics.
String? sanitizeIdentifier(String? value) =>
    _sanitize(value, maxLength: 128, allowed: _identifier);

/// Sanitizes a short human-readable diagnostic message.
String? sanitizeMessage(String? value) =>
    _sanitize(value, maxLength: 256, allowed: _message);

String? _sanitize(
  String? value, {
  required int maxLength,
  required RegExp allowed,
}) {
  if (value == null || value.isEmpty || value.length > maxLength) {
    return null;
  }
  if (value.runes.any(_isForbiddenControl)) {
    return null;
  }
  final lower = value.toLowerCase();
  if (_secretMarkers.any(lower.contains)) {
    return null;
  }
  return allowed.hasMatch(value) ? value : null;
}

bool _isForbiddenControl(int rune) =>
    rune < 0x20 ||
    (rune >= 0x7f && rune <= 0x9f) ||
    rune == 0x2028 ||
    rune == 0x2029;
