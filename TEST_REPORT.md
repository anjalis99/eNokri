# Test report

## Environment and baseline

- Windows host with project Flutter 3.38.1 from `android/local.properties`. The `flutter` found on PATH belonged to another checkout. Tests and builds used the project's SDK.
- `flutter doctor -v` and `flutter devices` ran. The doctor flagged SDK path and host toolchain issues. A physical Android device was detected. Runtime checks were scoped to the test emulator.
- `flutter pub get` resolved dependencies. `flutter pub outdated` was run for inventory. No dependency upgrade was selected.
- Baseline `dart format --output=none --set-exit-if-changed lib test` reported 236 files out of 369. The audit used localized edits to preserve the work in the existing Git tree.
- Baseline analyzer reported 250 findings. Baseline Flutter suite passed 96 cases. The final suite contains 16 test files.

## Verification matrix

| Target | Exercised through Flutter automation | Live or manual status |
| --- | --- | --- |
| Startup, OTP, logout, role switching | Route guard checks, stale seeker 401, public auth failure and inbox session isolation fixtures | Staged OTP delivery, registration, permission denial, logout and restart across both roles pending. |
| Seeker discovery and applying | Categories refresh, parser pagination, job availability, application detail, application refresh and rejection-alert regression fixtures | Live search, filter/sort, job details, duplicate application, applicant history, profile and resume pending. |
| Employer job and candidate flows | Job category, post, update, shortlist, dashboard activity, saved candidate detail, failed Hire fixtures | Live company verification, posting, editing, deleting, expiry, candidate resume, permissions, subscription and external Razorpay pending. |
| Notifications | Global count, missing counts on partial pages, deduplication, concurrent refresh, mark-one, mark-all, failed writes, account switch, stale response and fresh inbox fixtures | FCM foreground, background, terminated and denied-permission states, OS badge, push taps and token refresh require isolated FCM registration. |
| API errors | Mocked 400, 401, 403, 404, 422, 429, 500, malformed 200, empty 204 and stale 401 | Network loss, unstable network, file upload interruption and real error envelopes pending. |
| Responsive UI and accessibility | Existing widget tests at constrained sizes cover selected cards and banners. Hire sheet exercised by widget test. | Full screen, keyboard, font scaling, screen reader, small/large display and back-stack coverage pending. |
| Device integration and iOS | The project had no app-owned `integration_test` target. iOS builds were skipped on Windows. | Staging journeys and iOS signing, capabilities, APNs and device verification remain blocked. |

## Android 14 smoke test

The debug APK installed on a clean emulator image. The first launch wait timed out while starting the activity. The subsequent UI inspection confirmed the permission prompt and the app responded to navigation.

| Case | Observed result |
| --- | --- |
| Notification permission denied | The OS prompt rendered. After selecting Don’t allow, the language screen was usable. |
| English language selection | The language screen switched from Hindi to English. |
| Continue after language selection | The signed-out welcome screen rendered. |
| Get Started | The app opened role selection and displayed both roles. |
| Seeker intro and Android Back | The seeker intro rendered. Android Back returned to account selection. |
| Employer intro | The employer intro rendered from account selection. |

**Manual smoke cases** 6 passed, 0 failed. OTP submission, login, authenticated flows and FCM delivery were outside this signed-out smoke run. The emulator used a temporary user-data image to preserve the existing AVD installation. See the [Android Emulator command-line options](https://developer.android.com/studio/run/emulator-commandline).

## Final run

| Command | Result |
| --- | --- |
| `flutter test --no-pub --reporter expanded` | **110 passed, 0 failed, 0 skipped**. 14 cases added since the 96-case baseline. |
| `flutter test --no-pub --coverage --reporter expanded` | **110 passed**. LCOV recorded **3,165/33,920 lines covered (9.33%)** across 313 source records. This is line coverage for the measured sources. |
| `flutter analyze --no-pub` | 189 findings, down from 250. No analyzer errors were reported. Existing warnings and lints keep the analyzer command from passing. |
| `dart format --output=none --set-exit-if-changed lib test` | 237 of 370 files would reformat. The check remains open. |
| Release artifact signatures | APK passed `apksigner verify`. AAB returned `jar verified` and exit 0. The JAR verifier reported an untrusted self-signed chain, no timestamp and differences between its archive readers. The expected production certificate fingerprint was not provided. |
| `git diff --check` | Passed. |
| Public `GET /business-settings` | HTTP 200, valid JSON from the workstation. |
| Public `GET /job-categories?tree=1` | HTTP 200, valid JSON from the workstation. |
| `flutter build apk --debug --no-pub` | Passed on a serial retry. Artifact `build/app/outputs/flutter-apk/app-debug.apk`. |
| `flutter build apk --release --no-pub` | Passed. Artifact `build/app/outputs/flutter-apk/app-release.apk` (69.5 MB). Release signing properties were present. |
| `flutter build appbundle --release --no-pub` | Passed using a process-local space-free alias for the same installed Android SDK. Artifact `build/app/outputs/bundle/release/app-release.aab` (54.3 MB). Flutter found native symbols for all three targets. |

The original bundle build reached a successful Gradle build, then failed Flutter's post-build verification. The verbose log showed the SDK path split at a space by `apkanalyzer`. Retrying with the existing Windows short-path alias fixed validation. The project's local SDK configuration was restored. The relevant Flutter check is in the [Flutter Gradle tool source](https://github.com/flutter/flutter/blob/3.38.1/packages/flutter_tools/lib/src/android/gradle.dart).

The automated runs report test counts. Blocked staging journeys and skipped iOS packaging are listed separately because they were never executed as test cases. No production record was created, changed or deleted by the test suite.
