# Enokri audit

## Execution checklist

- [x] Inspect the existing Git working tree before edits.
- [x] Inventory seeker, employer and shared app code, tests and mobile configuration.
- [x] Establish dependencies, device availability, formatting, analyzer and test baselines.
- [x] Review authentication, role guards, session invalidation and sensitive data handling.
- [ ] Complete seeker screen-by-screen and live flow verification. Reviewed key job and profile entry points.
- [ ] Complete employer screen-by-screen and live flow verification. Reviewed key job, candidate and hiring entry points.
- [x] Review both inboxes, push lifecycle, badge synchronization, and account changes.
- [x] Review shared HTTP clients, status handling, refresh, multipart requests and inbox pagination.
- [ ] Complete responsive UI, accessibility and performance measurements. The signed-out Android smoke run exercised navigation, Back and permission denial.
- [x] Fix prioritized client issues and exercise regressions using isolated fixtures.
- [x] Build debug APK, release APK and release bundle. Record device, staging and iOS constraints.
- [x] Record observed results, outstanding issues and release decision.

## Scope and evidence

| Area | Inventory and reviewed entry points | Verification boundary |
| --- | --- | --- |
| Seeker | 179 Dart files inventoried. 33 named route entries reviewed. Includes OTP signup and sign-in, dashboard, category and search browsing, job details, applications, profile and resume, job requests, inbox and premium. | Existing automation covers selected categories, pagination, application availability, rejection and application detail and refresh. Detailed screen-by-screen runtime coverage is incomplete. |
| Employer | 151 Dart files inventoried across 18 feature folders. 27 named route entries reviewed. Includes OTP, company setup, verification, dashboard, job management, candidates, saved candidates, staffing requests and hired staff, inbox, profile, settings and subscriptions. | Existing automation covers job categories, posting, update, shortlist, saved candidate detail and dashboard activity. Live company, job, candidate and subscription operations require isolated accounts. |
| Shared | 20 Dart files across bootstrap, core session and shared utilities. Reviewed authentication handoff, route protection, inbox synchronization, launcher badge, push routing, OTP restore and error handling. | Local session and inbox tests can demonstrate client behavior. OS delivery and backend entitlement require staging. |
| HTTP | 138 endpoint declarations inventoried across the two catalogs, including aliases and parameterized builders. Reviewed the two primary clients, the employer interceptor, both inbox integrations and selected job, OTP, staffing, resume and profile call sites. | Routes, endpoints and declarations are inventory counts. Two public, read-only endpoint responses were checked directly from the workstation. Authenticated integrations were not exercised against the live backend. |
| Platform | Reviewed the app Android manifest, checked-in network rules, Gradle signing configuration, ProGuard rules, iOS plist and app delegate. Flutter doctor detected the Android toolchain and Windows host. | Merged plugin manifest, iOS provisioning and APNs entitlements need release verification. No source evidence of supported app links was found in the reviewed Android manifest. |

The app uses GetX controllers, bindings and routing. Seeker data flows through the HTTP-based client and role-specific services. Employer repositories use Dio. GetStorage holds separate role sessions. FCM, local notifications and launcher badge code share the active role, while each inbox uses its API as the unread source of truth.

OTP is the observed primary authentication flow. A separate password recovery flow was not identified in either route table. Payment availability is server-controlled. The account share UI has a coming-soon fallback. Employer settings show a read-only app version from a hardcoded value that differs from the package version. These are observed source states and need product acceptance before changing behavior.

## Open release findings

| Severity | Affected source | How to verify using staging or static review | Root cause and remaining work |
| --- | --- | --- | --- |
| High | `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/res/xml/network_security_config.xml` | Inspect the release manifest and network rules. | Both manifest and network configuration permit cleartext traffic globally. Scope local development exceptions to debug and verify release HTTPS rules after approval to edit production configuration. |
| High | `lib/app/data/user_storage.dart`, `lib/employer/storage/app_preferences.dart`, `lib/shared/auth/pending_otp_session.dart` | Review serialization and inspect test-only on-device storage. | Access and refresh tokens use GetStorage. The seeker OTP restore helper may persist raw OTP response metadata in multiple files. Move session secrets to OS-backed secure storage using a tested migration and persist only required OTP restore fields. Confirm that production OTP responses omit codes. |
| High | `lib/app/services/push_notification_service.dart`, both authentication flows | On staging, sign into account A, switch to account B with the same role, then deliver an event to account A while the app is backgrounded or terminated. Also rotate the device token. | FCM tap matching checks role. OS-rendered notification payloads appear before Dart can enforce per-account ownership. The app refreshes the token in memory and the seeker sends it during OTP. No complete registration and revocation contract was found in the reviewed paths. Verify account-scoped delivery and binding with the backend. |
| High | `lib/employer/repositories/user_requirement_repository.dart`, `lib/employer/modules/job_requests/job_request_detail_controller.dart` | Stage a known shortlisted requirement and submit Hire against its canonical ID. | The removed client fallback described a 404 for a status transition. The backend still needs to confirm which requirement ID the list and detail endpoints return and why Hire can fail after Shortlist. |
| Medium | `lib/shared/notification_inbox.dart`, both notification screens | Load more than 20 records, open the inbox and attempt to reach older records. Refresh with a partial result that omits the global unread count. | The inbox requests the first 20 rows when opened. It has no load-more contract in the shared controller. Partial pages preserve the previous count when no global count is supplied. Confirm pagination and `unread_count` contract before expanding behavior. |
| Medium | Both notification screens and `lib/app/services/push_notification_service.dart` | Tap a staged notification linked to a job, requirement or candidate. | Push taps route to the active inbox. In-app rows mark read without navigating using action data. Deep navigation needs agreed action types, ID semantics and role guards. |
| Medium | `lib/employer/core/app_config.dart` | Set a staging URL using the code path and read the effective URL. | The setter persists a value while the getter always returns the default. No usable isolated staging configuration was supplied. Production endpoints and project settings were preserved. |
| Medium | Android/iOS platform sources and employer download controllers | Test resume download and viewing on scoped-storage Android and iOS with synthetic PDFs. | Employer downloads can target a shared public Downloads path or an app directory. Access, storage location, cleanup and truthful feedback need device verification. |
| Low | `lib/app/views/account/account_view.dart`, `lib/employer/modules/settings/settings_screen.dart`, `lib/employer/constants/app_constants.dart` | Inspect the account share entry and compare the employer version label to `pubspec.yaml`. | Share can show a coming-soon message. The read-only app version label uses a hardcoded string that differs from `pubspec.yaml`. Read the installed package version when the build metadata contract is selected. |

## Backend verification requests

- Seeker `GET /notifications?per_page=1` and employer `GET /employer/notifications` need an authoritative nonnegative `unread_count` across all pages. Verify both list envelopes and mark-one and mark-all responses. Exercise persistence after refresh and restart and verify account authorization.
- Employer `POST /employer/user-requirements/{id}/status` sends `{"action":"hire"}`. The existing client comment described a 404 lookup failure for a shortlisted requirement. On staging, verify the route uses the same canonical requirement identifier on list, detail and status writes. Confirm successful status writes are reflected in the Hired list. This failure was simulated in the client test. No live response was captured.
- Confirm the supported device registration, refresh and revocation endpoints and payload keys for both roles. Validate the server detaches installations that log out or switch accounts. Use synthetic push payloads to verify explicit recipient and action metadata.
- Verify authorization server-side for detail and mutation endpoints, including job applications, candidate/resume access, hiring and billing. Use two isolated accounts per role to check ownership and duplicate-application enforcement.
