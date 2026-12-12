# Android release

How a signed Khushu' build is made and sent to the Google Play closed-testing track.

## Identity

- Application ID: `com.hypocretin.khushu`. Play fixes this at the first upload; it can never change after that.
- Version: `version:` in `pubspec.yaml`, as `name+code`, e.g. `1.0.0+1`. Play refuses a version code it has already seen, so raise the `+code` for every upload.

## Signing

Khushu' uses **Play App Signing**. Google holds the key that signs what testers install. We sign each upload with our own **upload key**, and if that key is lost, Google support can reset it.

- **Keystore:** `~/.khushu/upload-keystore.jks` (PKCS12, alias `upload`). It's outside the repo.
- **Passwords:** `android/key.properties`, which git ignores:

  ```properties
  storeFile=/Users/<you>/.khushu/upload-keystore.jks
  storePassword=...
  keyAlias=upload
  keyPassword=...
  ```

- **Backup:** keep both the keystore and `key.properties` in a password manager. Without them, the upload key has to be reset through Play support, which takes days.
- **Without `key.properties`:** release and profile builds fall back to the debug key, so local runs still work. Play rejects a debug-signed bundle, so one can't be uploaded by mistake.
- **Profile builds:** they use the same key as release, so `tool/dev_reset` (a profile build) installs over a release build without losing data.

To make a new upload key on another machine (only if the old one is lost and Play has agreed to reset it):

```sh
keytool -genkeypair -v -keystore ~/.khushu/upload-keystore.jks -storetype PKCS12 \
  -keyalg RSA -keysize 4096 -validity 10000 -alias upload
```

## Build

```sh
flutter analyze && flutter test
flutter build appbundle --release
keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab   # Owner: CN=Khushu Upload
```

The bundle is at `build/app/outputs/bundle/release/app-release.aab`.

## First upload (one time)

1. Create a Google Play developer account (one-time fee, plus identity checks).
2. In Play Console, choose **Create app**. Name it Khushu', choose app, free, and accept the declarations.
3. **App content:**
   - Privacy policy URL.
   - Data safety form. Khushu' keeps its data on the device in an encrypted database and sends nothing to a server.
   - Ads: none.
   - Content rating questionnaire.
   - Target audience.
4. **Permission declarations** that Play reviews:
   - **Exact alarms** (`SCHEDULE_EXACT_ALARM`): reminders, Strict locks, and silence start and end at the times the person chose.
   - **Do Not Disturb access** (notification policy): silence at salah, always put back afterwards.
   - **Full-screen intent** (`USE_FULL_SCREEN_INTENT`): Play allows it by default only for alarm and calling apps. Declare the use: a prayer-time alert the person set up. If Play refuses, the alert still arrives as a normal notification.
   - **Device admin** (Strict mode): it holds only the force-lock policy, which locks the screen at the time the person chose. Expect questions here. Explain that it's optional, that the person turns it on from Android's own screen, and that they can turn it off in Settings at any time.
5. **Testing → Closed testing:**
   - Create a track and add testers by email or Google Group.
   - Create a release and upload the `.aab`. Play App Signing is offered on the first upload; accept it.
6. Send it for review, then share the opt-in link with testers.

## Every later upload

1. Raise the `+code` in `pubspec.yaml`.
2. Build as above.
3. In Play Console, go to **Closed testing → Create new release**, upload the bundle, add release notes, and send it for review.

## Checks on pull requests

`.github/workflows/ci.yml` checks formatting and generated code, then runs analysis, tests with coverage, and a debug build. It is paused; for now it runs only when started by hand (Actions → CI → Run workflow). To make it run on every PR, put `pull_request:` and `push: branches: [main]` back under `on:`. Until then, run `flutter analyze` and `flutter test` locally before each PR.

## Note for an existing phone

Changing the ID from `com.example.khushu` made this a new app. An older build on a phone stays installed alongside it, and keeps its own data and alarms. Before uninstalling the old one, turn off its Strict device admin.
