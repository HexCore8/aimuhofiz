# APK Fraud Detection & Prevention — Implementation Plan

**Status:** Awaiting user confirmation before Phase 1.
**Drafted:** 2026-05-23
**Feature owner:** Khusan

---

## 1. Restated requirements

Add a **second fraud-detection vertical** to AI Muhofiz that focuses on malicious APK delivery (architecturally analogous to the existing VoIP/SIP pipeline — `*MonitoringService` orchestrator + supporting components + server augmentation + DI registration in `injection_container.dart`).

**Capability A — Pre-install warnings**
- A1. Watch incoming notifications from messaging apps (Telegram, WhatsApp, IMO, Viber, Signal…) for "APK file sent" patterns.
- A2. Cross-reference sender against contacts. Senders not in contacts get stricter warnings.
- A3. Surface an in-app banner: "Someone sent you an APK. APKs from messaging apps are a common scam delivery vector. Do not install."
- A4. If the user proceeds to install, intercept the install intent and display a prominent, full-screen second-layer warning before the system installer runs.

**Capability B — Installed-app audit**
- B1. On launch (cold) + on schedule, enumerate installed apps.
- B2. For each, determine legitimacy (Play Store presence + publisher).
- B3. If unverified apps are found, show a centered modal listing them with names + icons.

---

## 2. Out of scope (v1 non-goals)

- [ ] No malware scanning of the APK file itself (no hashing, no VirusTotal scans on file contents).
- [ ] No automatic deletion or uninstall (deep-link to system Settings instead).
- [ ] No OS-level install blocking (warn around it, can't prevent).
- [ ] No scraping of messenger app DBs — notifications only.
- [ ] No iOS feature parity for Capability A.
- [ ] No paid app-reputation database (Kaspersky, BitDefender SDK) in v1.
- [ ] No silent telemetry of every installed app without consent.
- [ ] No "trust this app" allowlist UI in v1 — Phase 7+.

---

## 3. Platform matrix

| Sub-capability | Android | iOS | Notes |
|---|---|---|---|
| A1 Notification listening | Yes | No | `NotificationListenerService`; no iOS equivalent. |
| A2 Sender vs. contacts | Yes | No | Reuses existing `flutter_contacts`. |
| A3 In-app banner | Yes | No | `flutter_local_notifications` already in pubspec. |
| A4 Install interception | Partial | No | Intent interception, NOT true overlay (see R3). |
| B1 Enumerate installed apps | Yes | Effectively no | `canOpenURL` is too narrow. |
| B2 Legitimacy verification | Yes | No | Server endpoint + cached Play Store lookups. |
| B3 Centered modal | Yes | No | Plain Flutter dialog. |

**iOS shipping decision:** v1 = Android-only. Settings shows a single "APK protection is Android-only" banner.

---

## 4. Architecture overview

### Dart layout (under `lib/`)
- `core/services/apk_protection_service.dart` — orchestrator singleton (mirrors `CallMonitoringService`).
- `core/services/notification_listener_bridge.dart` — MethodChannel wrapper.
- `core/services/installed_apps_service.dart` — MethodChannel wrapper.
- `core/services/apk_install_interceptor_service.dart` — handles ACTION_VIEW intents.
- `core/services/package_legitimacy_service.dart` — server lookup + Drift cache.
- `features/apk_protection/` — full feature module (data/domain/presentation tiers + BLoC).

### Native Android (under `android/app/src/main/kotlin/uz/aisurface/firiblock/`)
- `NotificationListener.kt` — extends `NotificationListenerService`.
- `ApkInstallInterceptorActivity.kt` — handles APK MIME type intents.
- `InstalledAppsHelper.kt` — `PackageManager` queries.
- `NotificationListenerBridge.kt` — bridge singleton.
- `MainActivity.kt` — register 3 new MethodChannels.

### New MethodChannels
- `uz.aisurface.firiblock/apk_notifications` — bidirectional (native↔Dart).
- `uz.aisurface.firiblock/installed_apps` — Dart→native.
- `uz.aisurface.firiblock/apk_intercept` — bidirectional.

### New AndroidManifest entries
- Permissions: `BIND_NOTIFICATION_LISTENER_SERVICE`, `REQUEST_INSTALL_PACKAGES`, optionally `QUERY_ALL_PACKAGES` (decision pending).
- New `<service>` for NotificationListener.
- New `<activity>` for ApkInstallInterceptorActivity with `application/vnd.android.package-archive` intent filter.
- `<queries>` block for common messengers.

### Drift schema isolation
Create a **separate** `apk_protection_db.sqlite` rather than extending `AppDatabase` (cleaner domain boundary).

---

## 5. Risk register

| ID | Risk | Severity | Mitigation |
|---|---|---|---|
| R1 | iOS impossibility for A; B effectively useless on iOS | High | Ship Android-only, iOS shows banner. |
| R2 | `NotificationListenerService` is a sensitive Play permission | High | Pre-fill Play Console justification, dedicated onboarding screen. |
| R3 | Overlay over system installer is blocked on Android 12+ | High | **No true overlay.** Register as APK MIME handler, intercept the intent *before* installer launches. Show full-screen Flutter page. Relaunch installer ourselves if user proceeds. |
| R4 | No public Play Store API for arbitrary package lookups | High | Build server endpoint `/api/v1/packages/legitimacy` that caches Play Store HTML scrapes. Client falls back to heuristics. |
| R5 | False positives on legit sideloads (F-Droid, Samsung Galaxy, etc.) | High | Three-tier verdict: `trusted` (green) / `unverified` (yellow — "could not confirm") / `flagged` (red). Whitelist known alternative installers. Never use word "illegal" for `unverified`. |
| R6 | Privacy: enumerating apps + reading notifications is intrusive | High | Explicit opt-in onboarding, transparent disclosure, body text NOT stored, only sender display name. |
| R7 | Battery drain from always-on listener + scans | Medium | NL is event-driven (free); audits via `WorkManager` daily + `PACKAGE_ADDED` broadcast. No polling. |
| R8 | OEM (Xiaomi/Huawei/Oppo) kill NotificationListenerService | Medium | Detect unbind, prompt for autostart settings via `permission_handler`. |
| R9 | Spoofed notifications from malicious apps | Low | Whitelist trusted source packages by signing cert. |
| R10 | User flow loop on "Install anyway" | Medium | Cache `(sha256, choice)` for 60s. |
| R11 | Drift migration | Low | Separate DB avoids migrating existing `AppDatabase`. |
| R12 | Race: scan before MethodChannels register | Low | Await `initialize()` in `main.dart` before first scan. |
| R13 | Play policy: combining sensitive permissions triggers review | High | Beta track first, full permission justification. **May decide to skip `QUERY_ALL_PACKAGES`.** |
| R14 | Network failure during legitimacy lookup | Medium | Cache negative results with 24h TTL, manual refresh, don't downgrade trust silently. |
| R15 | Bypass via `adb install` or unusual file managers | Low | Out of threat model; daily audit catches it eventually. |
| R16 | "Trusted by Play Store" is a weak signal | Acknowledged | Server can layer signals without client changes. |

---

## 6. Phased implementation

### Phase 1 — Foundations & Capability B v0 *(S, 3–4 days)*
Skeleton of feature module + installed-app audit end-to-end against a stub Play Store list. No notification listening, no install interception yet.

- [ ] Create `lib/features/apk_protection/` module (data/domain/presentation)
- [ ] Add `lib/core/services/installed_apps_service.dart`
- [ ] Add `lib/core/services/package_legitimacy_service.dart` (with stub map of ~50 known-good packages)
- [ ] Add `lib/core/services/apk_protection_service.dart` (singleton orchestrator)
- [ ] Add separate Drift `apk_protection_db.sqlite` with `legitimacy_cache` table
- [ ] Add `lib/features/apk_protection/presentation/bloc/apk_protection_bloc.dart`
- [ ] Add `lib/features/apk_protection/presentation/pages/unverified_apps_modal.dart`
- [ ] Add `android/.../InstalledAppsHelper.kt`
- [ ] Modify `MainActivity.kt` — register `uz.aisurface.firiblock/installed_apps` MethodChannel
- [ ] Modify `AndroidManifest.xml` — add `<queries>` block + commented `QUERY_ALL_PACKAGES` (TODO)
- [ ] Modify `injection_container.dart` — register new services + bloc
- [ ] Modify `main.dart` — call `ApkProtectionService().initialize()`; trigger scan on first frame
- [ ] Modify `settings_page.dart` — add "APK himoyasi" section
- [ ] Tests: model parsing, legitimacy service cache, bloc state transitions, modal widget
- [ ] **Acceptance:** Cold-start on Android device with sideloaded debug APK shows modal listing unknown package. Known messengers classified `trusted`. Drift cache persists. 80%+ coverage on new files.

### Phase 2 — Server endpoint + real Play Store lookups *(M, 4–5 days)*
- [ ] **Backend:** build `POST /api/v1/packages/legitimacy` (Play Store scraper + Postgres cache + Bearer auth)
- [ ] Replace stub map with real HTTP client (mirror `CallHistoryService` retry pattern)
- [ ] Extend Drift schema with `publisher`, `play_url`, `install_count_band`, `signals_json`
- [ ] Modify `unverified_app_card.dart` to display publisher + Play Store deep link
- [ ] Tests: 200/500/timeout/malformed JSON; retry queue persistence
- [ ] **Acceptance:** Modal copy reflects real verdicts. Cached packages → 0 network calls. Offline works from cache.

### Phase 3 — Capability A1–A3: Notification listening + warning banner *(M, 5–7 days)*
- [ ] Add `NotificationListener.kt` (`NotificationListenerService`)
- [ ] Add `NotificationListenerBridge.kt` (singleton with pending-event queue)
- [ ] Add `res/xml/notification_listener_filter.xml`
- [ ] Add `notification_listener_bridge.dart` (Dart wrapper)
- [ ] Add `apk_notification_classifier.dart` (multi-locale: uz/en/ru; keywords + filename + sender-vs-contacts)
- [ ] Add `apk_warning_banner.dart` widget (top-of-screen overlay via `navigatorKey`)
- [ ] Add `apk_warnings_history_page.dart`
- [ ] Add `apk_protection_onboarding_page.dart` (one-time opt-in screen)
- [ ] Modify `AndroidManifest.xml` — register `NotificationListener` service
- [ ] Modify `MainActivity.kt` — register `uz.aisurface.firiblock/apk_notifications` MethodChannel
- [ ] Modify `permission_service.dart` — add `requestNotificationListenerPermission()` (gated, NOT in bulk)
- [ ] Modify `settings_page.dart` — NL toggle + "Open settings" button
- [ ] Tests: classifier precision ≥90% on 30-fixture set; bloc transitions
- [ ] **Acceptance:** Real device test — sending APK via Telegram triggers banner within 2s. Banner copy adapts by sender source. Denying NL doesn't break Capability B. Onboarding shown exactly once.

### Phase 4 — Capability A4: Install interception *(M–L, 6–8 days)*
- [ ] Add `ApkInstallInterceptorActivity.kt` (handler for `application/vnd.android.package-archive` intent)
- [ ] Add `ApkInstallHelper.kt` (uses `PackageInstaller.Session`)
- [ ] Add `apk_install_interceptor_service.dart` (MethodChannel wrapper)
- [ ] Add `apk_warning_page.dart` (full-screen warning with 5-second countdown on "Install anyway")
- [ ] Add separate cached Flutter engine via `FlutterEngineCache` for interceptor activity
- [ ] Add `@pragma("vm:entry-point")` Dart entry point for the interceptor engine
- [ ] Modify `AndroidManifest.xml` — register activity with APK MIME intent filter + FileProvider
- [ ] Manual E2E test: install on device, receive APK in Telegram, tap APK → AI Muhofiz appears in chooser → warning page → cancel returns to Telegram; "Install anyway" with countdown launches installer
- [ ] **Acceptance:** Pixel/Android 14 chooser shows our app. Cancel returns cleanly. Install anyway succeeds. Handles Telegram content URIs, Files SAF URIs. No crash on corrupted APK.

### Phase 5 — Scheduling, telemetry, polish *(S–M, 3–4 days)*
- [ ] Add `PackageAddedReceiver.kt` (broadcast for `PACKAGE_ADDED`/`PACKAGE_REMOVED`)
- [ ] Add `AuditWorker.kt` (`androidx.work.Worker`, daily)
- [ ] Add `apk_audit_page.dart` (full audit results page accessible from Settings)
- [ ] Add `workmanager: ^0.5.2` to `pubspec.yaml`
- [ ] Modify `settings_page.dart` — add manual audit button + last-scan timestamp
- [ ] Modify `main.dart` — schedule WorkManager on first launch
- [ ] **Acceptance:** Audit runs every 24h. New install triggers scan-of-one within 30s. Wake budget <1% over 24h on Battery Historian.

### Phase 6 — iOS minimum viable + Play Console paperwork *(S, 2 days)*
- [ ] Add `ios_unavailable_banner.dart` widget
- [ ] Gate APK protection UI with `if (Platform.isAndroid)` and show banner on iOS
- [ ] **Off-code:** Play Console permissions declaration + privacy policy update + Closed Beta submission
- [ ] **Acceptance:** iOS build clean. Play paperwork ready.

### Phase 7 — Refinements *(post-MVP, ongoing)*
- [ ] Allowlist UI ("I trust this app")
- [ ] Additional regional messengers (TamTam, Yandex, LINE, KakaoTalk)
- [ ] Server-side ML to upgrade `unverified` → `flagged` over time
- [ ] Educational deep-links from warnings
- [ ] Unify with VoIP fraud dashboard

---

## 7. Open questions for the user (must answer before Phase 1)

1. **Server endpoint:** Build `/api/v1/packages/legitimacy` on existing backend, or stay stub-only in Phase 1? (Recommendation: stub Phase 1, build endpoint in Phase 2.)
2. **`QUERY_ALL_PACKAGES`:** Declare on Play Console with justification, or use the more limited `<queries>` approach? (Recommendation: start with `<queries>`, escalate only if coverage suffers.)
3. **iOS scope:** Confirm Android-only with banner on iOS? (Recommendation: yes.)
4. **Capability A4 default-handler nudge:** Aggressively push user to set us as default APK handler, or only opportunistic? (Recommendation: opportunistic in v1, revisit after metrics.)
5. **Onboarding placement:** New 4th tab vs. Settings section vs. AI Muhofiz hub page? (Recommendation: Settings section in v1.)
6. **Notification content storage:** Store sender display name? Body text? (Recommendation: sender name yes, body text no.)
7. **Telemetry to server:** Send hashed sender id / package id for aggregate threat-intel? (Recommendation: gate behind separate consent toggle.)
8. **Trusted-stores allowlist:** Confirm initial list — `com.android.vending`, `com.google.android.feedback`, `com.sec.android.app.samsungapps`, `com.huawei.appmarket`, `com.xiaomi.market`, `com.amazon.venezia`, `org.fdroid.fdroid`, `com.aurora.store`.
9. **Localization:** Uzbek only v1, or Uz+En+Ru? (Recommendation: Uz only v1, others in Phase 7.)
10. **Schema isolation:** Confirm separate `apk_protection_db.sqlite`? (Recommendation: yes.)
11. **Test coverage:** 80% per global rules applies to new module; add `mocktail` to dev_dependencies. Confirm.

---

## Review notes
*(Populated after implementation begins per global workflow.)*
