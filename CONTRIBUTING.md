# Contributing

Use Flutter 3.44+, Dart 3.12+, Android 24+, and iOS 13+. Add failing tests before behavior changes and keep native SDK surfaces behind their injected adapters.

```sh
flutter pub get
./tool/generate_pigeon.sh
dart run melos run analyze
dart run melos run test
```

Commit the schema and all four generated Pigeon outputs together. Generated Dart/native pairs must remain inside their platform package. Never add client secrets, token exchange, credential logging, wildcard callbacks, or persistent authorization state.
