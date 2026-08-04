import 'dart:io';

final class _Replacement {
  const _Replacement(this.name, this.source, this.redacted);

  final String name;
  final String source;
  final String redacted;
}

final class _Target {
  const _Target(this.path, this.replacements);

  final String path;
  final List<_Replacement> replacements;
}

const _dartReplacements = <_Replacement>[
  _Replacement(
    'Dart configuration description',
    r'''  @override
  String toString() {
    return 'NativeLoginConfiguration(clientKey: $clientKey, redirectUri: $redirectUri)';
  }''',
    r'''  @override
  String toString() => 'NativeLoginConfiguration(<redacted>)';''',
  ),
  _Replacement(
    'Dart request description',
    r'''  @override
  String toString() {
    return 'NativeAuthorizationRequest(configuration: $configuration, scopes: $scopes, state: $state)';
  }''',
    r'''  @override
  String toString() => 'NativeAuthorizationRequest(<redacted>)';''',
  ),
  _Replacement(
    'Dart result description',
    r'''  @override
  String toString() {
    return 'NativeAuthorizationResult(status: $status, authorizationCode: $authorizationCode, codeVerifier: $codeVerifier, state: $state, grantedScopes: $grantedScopes, error: $error, message: $message, platformCode: $platformCode, diagnosticId: $diagnosticId)';
  }''',
    r'''  @override
  String toString() => 'NativeAuthorizationResult(<redacted>)';''',
  ),
];

const _kotlinReplacements = <_Replacement>[
  _Replacement(
    'Kotlin unexpected error wrapper',
    r'''    } else {
      listOf(
        exception.javaClass.simpleName,
        exception.toString(),
        "Cause: " + exception.cause + ", Stacktrace: " + Log.getStackTraceString(exception)
      )
    }''',
    r'''    } else {
      listOf(
        "platform",
        "Native platform operation failed.",
        null
      )
    }''',
  ),
  _Replacement(
    'Kotlin configuration description',
    r'''  override fun toString(): String {
    return "NativeLoginConfiguration(clientKey=$clientKey, redirectUri=$redirectUri)"
  }''',
    r'''  override fun toString(): String = "NativeLoginConfiguration(<redacted>)"''',
  ),
  _Replacement(
    'Kotlin request description',
    r'''  override fun toString(): String {
    return "NativeAuthorizationRequest(configuration=$configuration, scopes=$scopes, state=$state)"
  }''',
    r'''  override fun toString(): String = "NativeAuthorizationRequest(<redacted>)"''',
  ),
  _Replacement(
    'Kotlin result description',
    r'''  override fun toString(): String {
    return "NativeAuthorizationResult(status=$status, authorizationCode=$authorizationCode, codeVerifier=$codeVerifier, state=$state, grantedScopes=$grantedScopes, error=$error, message=$message, platformCode=$platformCode, diagnosticId=$diagnosticId)"
  }''',
    r'''  override fun toString(): String = "NativeAuthorizationResult(<redacted>)"''',
  ),
];

const _swiftReplacements = <_Replacement>[
  _Replacement(
    'Swift unexpected error wrapper',
    r'''  return [
    "\(error)",
    "\(Swift.type(of: error))",
    "Stacktrace: \(Thread.callStackSymbols)",
  ]''',
    r'''  return [
    "platform",
    "Native platform operation failed.",
    nil,
  ]''',
  ),
  _Replacement(
    'Swift configuration description',
    r'''  public var description: String {
    return "NativeLoginConfiguration(clientKey: \(String(describing: clientKey)), redirectUri: \(String(describing: redirectUri)))"
  }''',
    r'''  public var description: String { "NativeLoginConfiguration(<redacted>)" }''',
  ),
  _Replacement(
    'Swift request description',
    r'''  public var description: String {
    return "NativeAuthorizationRequest(configuration: \(String(describing: configuration)), scopes: \(String(describing: scopes)), state: \(String(describing: state)))"
  }''',
    r'''  public var description: String { "NativeAuthorizationRequest(<redacted>)" }''',
  ),
  _Replacement(
    'Swift result description',
    r'''  public var description: String {
    return "NativeAuthorizationResult(status: \(String(describing: status)), authorizationCode: \(String(describing: authorizationCode)), codeVerifier: \(String(describing: codeVerifier)), state: \(String(describing: state)), grantedScopes: \(String(describing: grantedScopes)), error: \(String(describing: error)), message: \(String(describing: message)), platformCode: \(String(describing: platformCode)), diagnosticId: \(String(describing: diagnosticId)))"
  }''',
    r'''  public var description: String { "NativeAuthorizationResult(<redacted>)" }''',
  ),
];

final _targets = <_Target>[
  const _Target(
    'packages/tiktok_login_android/lib/src/messages.g.dart',
    _dartReplacements,
  ),
  const _Target(
    'packages/tiktok_login_ios/lib/src/messages.g.dart',
    _dartReplacements,
  ),
  const _Target(
    'packages/tiktok_login_android/android/src/main/kotlin/dev/lleo132/tiktok_login_android/Messages.g.kt',
    _kotlinReplacements,
  ),
  const _Target(
    'packages/tiktok_login_ios/ios/tiktok_login_ios/Sources/tiktok_login_ios/Messages.g.swift',
    _swiftReplacements,
  ),
];

int _countOccurrences(String value, String needle) {
  var count = 0;
  var offset = 0;
  while (true) {
    final index = value.indexOf(needle, offset);
    if (index < 0) return count;
    count++;
    offset = index + needle.length;
  }
}

String _redactContents(
  String path,
  String contents,
  List<_Replacement> replacements,
) {
  var result = contents;
  for (final replacement in replacements) {
    final sourceCount = _countOccurrences(result, replacement.source);
    final redactedCount = _countOccurrences(result, replacement.redacted);
    if (sourceCount == 1 && redactedCount == 0) {
      result = result.replaceFirst(replacement.source, replacement.redacted);
      continue;
    }
    if (sourceCount == 0 && redactedCount == 1) continue;
    throw StateError(
      '$path: ${replacement.name} expected exactly one original or one '
      'redacted snippet, found original=$sourceCount redacted=$redactedCount.',
    );
  }
  return result;
}

bool _processFile(
  _Target target, {
  required bool check,
  void Function(String path, String contents)? write,
}) {
  final file = File(target.path);
  if (!file.existsSync()) {
    throw StateError('${target.path}: generated file does not exist.');
  }
  final original = file.readAsStringSync();
  final redacted = _redactContents(target.path, original, target.replacements);
  if (redacted == original) return false;
  if (check) {
    throw StateError('${target.path}: generated output is not redacted.');
  }
  (write ??
      (String path, String contents) {
        File(path).writeAsStringSync(contents);
      })(target.path, redacted);
  return true;
}

void _runSelfTest() {
  final temporary = Directory.systemTemp.createTempSync('redact-pigeon-');
  try {
    for (var index = 0; index < _targets.length; index++) {
      final target = _targets[index];
      final fixture = _Target(
        '${temporary.path}/fixture-$index.txt',
        target.replacements,
      );
      final original = target.replacements
          .map((item) => item.source)
          .join('\n');
      File(fixture.path).writeAsStringSync(original);

      var writes = 0;
      _processFile(
        fixture,
        check: false,
        write: (path, contents) {
          writes++;
          File(path).writeAsStringSync(contents);
        },
      );
      if (writes != 1) {
        throw StateError('${target.path}: self-test did not write once.');
      }
      final redacted = File(fixture.path).readAsStringSync();
      for (final replacement in target.replacements) {
        if (_countOccurrences(redacted, replacement.redacted) != 1) {
          throw StateError(
            '${target.path}: self-test did not apply ${replacement.name}.',
          );
        }
      }

      writes = 0;
      _processFile(
        fixture,
        check: false,
        write: (path, contents) {
          writes++;
          File(path).writeAsStringSync(contents);
        },
      );
      if (writes != 0 || File(fixture.path).readAsStringSync() != redacted) {
        throw StateError('${target.path}: self-test is not idempotent.');
      }
    }
  } finally {
    temporary.deleteSync(recursive: true);
  }
}

void main(List<String> arguments) {
  try {
    final argument = arguments.isEmpty ? null : arguments.single;
    if (arguments.length > 1 ||
        (arguments.isNotEmpty &&
            argument != '--check' &&
            argument != '--self-test')) {
      throw ArgumentError(
        'Usage: redact_pigeon_output.dart [--check|--self-test]',
      );
    }
    if (argument == '--self-test') {
      _runSelfTest();
      stdout.writeln('Pigeon redaction self-test passed.');
      return;
    }
    final check = argument == '--check';
    var changed = 0;
    for (final target in _targets) {
      if (_processFile(target, check: check)) changed++;
    }
    if (!check) stdout.writeln('Redacted $changed Pigeon file(s).');
  } on Object catch (error) {
    stderr.writeln('Pigeon redaction failed: $error');
    exitCode = 1;
  }
}
