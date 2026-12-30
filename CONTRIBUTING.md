# Contributing

Use Flutter 3.44+, Dart 3.12+, Android 24+, and iOS 13+. Add failing tests before behavior changes and keep native SDK surfaces behind their injected adapters.

```sh
flutter pub get
./tool/generate_pigeon.sh
dart run melos run analyze
dart run melos run test
```

Commit the schema and all four generated Pigeon outputs together. Generated Dart/native pairs must remain inside their platform package. Never add client secrets, token exchange, credential logging, wildcard callbacks, or persistent authorization state.

The maintained Android example enables strict Gradle dependency verification with the generated `packages/tiktok_login/example/android/gradle/verification-metadata.xml`. Generate or refresh its SHA-256 entries with Gradle; do not hand-author checksums. Downstream applications own their host dependency-verification metadata and must review/pin their resolved graph; a published plugin cannot impose this file on a consuming app.

## Preparing a release

Use a clean commit. Run `python3 tool/stage_release.py --check` to export
the tracked files, simulate each publication and exercise the extracted
example with local candidates. Run `python3 tool/stage_release.py` to produce
a fresh directory for manual publication. The only manifest transformation
removes the development workspace setting. Development and release code are
identical. Publish from that directory in interface, Android/iOS, facade
order. Repeat `dart pub publish --dry-run` with hosted dependencies before
each upload. Never publish from the workspace directories.

On both physical platforms, verify app and browser sign-in, denial,
cancellation, stale callbacks, an unrelated deep link and backend exchange.
Inspect diagnostics for sensitive data. Record the tested commit and archive
hashes with the release. After publishing, verify the hosted archives and
run `flutter pub get` and `flutter test` inside the extracted example.
