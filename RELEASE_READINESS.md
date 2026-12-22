# Release readiness

**Status: hold release.**

The audit addresses confirmed client-side issues. Release sign-off still depends on staging verification of session authorization, notification recipient isolation, and hire persistence. The app targets Android API 36 and was reviewed on a Windows development host.

## Release gates

| Gate | Evidence or remaining requirement |
| --- | --- |
| Automated regression and formatting | See `TEST_REPORT.md` for baseline and final run results. The project has existing analyzer and formatting debt. |
| Android packaging | Debug APK, release APK and release app bundle all built successfully. The bundle used a space-free alias for the installed Android SDK. Release signing properties were present. APK signature verification and AAB JAR integrity verification succeeded. The bundle verifier issued certificate and archive warnings. Match the signer to the expected production certificate and validate upload in the intended Play Console track before distribution. See `TEST_REPORT.md`. |
| iOS packaging | Requires Xcode on macOS and iOS signing. Verify APNs capability and the background remote-notification mode in the effective app configuration. |
| Session and transport security | Approve release cleartext configuration changes and secure-storage migration. Verify production OTP sends omit OTP values, and review past logs containing authentication or application data through the team's incident process. |
| Push privacy and counts | Run the cross-account, token rotation, logout/reinstall, OS badge, denied permission, foreground/background/terminated and tap matrix using nonproduction accounts. Confirm the authoritative total across all inbox pages and the supported action payloads. |
| Backend business state | Verify status transitions against canonical requirement IDs and reconcile older cached hire records with the backend. Verify role and resource ownership and duplicate job application handling. |
| UX, permissions and performance | Verify small and large phones, rotation behavior under the existing portrait configuration, keyboard and insets, TalkBack and VoiceOver, scope of media permissions and resume download. Capture startup, scrolling and memory baseline measurements. |

No changes to app identity, Firebase project, signing configuration or production backend were made as part of the audit. 
