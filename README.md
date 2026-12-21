# Indie Frequency

Indie Frequency is a Flutter app for independent music discovery, community, concerts, and personal music journaling. Much of the current experience is a local prototype; bookings are not paid orders or valid admission tickets.

## Local setup

1. Install Flutter and the Android toolchain.
2. Copy `supabase_config.example.json` to `supabase_config.json` and fill in the project URL and a client-safe Supabase publishable/legacy anon key. The local file is ignored by Git.
3. Run `flutter pub get`, then `flutter run`.

Only a publishable key or legacy anon key belongs in a Flutter client. Never put a Supabase secret or service-role key in the config, app, GitHub Actions variables, or a public release. Client keys are public by design; RLS and server-side authorization must protect data.

## Checks

```sh
flutter analyze
flutter test
```

## Android APK releases

Push a version tag such as `v1.0.1` to run `.github/workflows/android-release.yml`. The workflow runs analysis and tests, builds a signed release APK, and attaches `app-mobile-universal-release.apk` and its SHA-256 checksum to the GitHub Release for that tag.

Configure these GitHub repository Actions values before tagging:

- **Variables:** `SUPABASE_URL`, `SUPABASE_ANON_KEY` (use a publishable or legacy anon key only).
- **Secrets:** `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.

Create a dedicated Android upload keystore and store its base64 encoding in `ANDROID_KEYSTORE_BASE64`. Keep the keystore and `android/key.properties` out of Git. The workflow creates these files on its runner and removes the need to commit signing material. For local release builds, `android/key.properties` can point to a local keystore; without it, Gradle keeps the existing debug-signing fallback for local development. Do not distribute an APK built with that fallback.

The GitHub release workflow only runs for tags. Review the tag and commit before pushing because release builds use repository Actions values and signing secrets.
