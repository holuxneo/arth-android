# Arth — Personal Finance OS

Android-first, offline-first personal finance tracker built with Flutter.

## v0.1 scope
- Income and expense entry in INR
- Cash-flow dashboard and transaction history
- Local on-device persistence
- Warm dark-brown and champagne theme

## Build
`flutter pub get && flutter analyze && flutter test && flutter build apk --release`

GitHub Actions builds a release APK on pushes to `main` and manual dispatch. Download the `arth-android-apk` artifact from the Actions run.

## Privacy
This prototype stores records locally using SharedPreferences. It is not yet encrypted or suitable as a hardened financial vault. Do not enter account numbers, credentials, or other highly sensitive data. Encryption, backup/export and app lock are planned before storing real financial records.
