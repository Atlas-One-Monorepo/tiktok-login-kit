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

Workspace resolution is enabled only during development, through each
package's `pubspec_overrides.yaml`. Keep overrides out of the distributed
archives. From an extracted app-facing archive, `cd example` and run
`flutter pub get` and `flutter test`. The example uses its parent package.
