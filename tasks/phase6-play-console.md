# Phase 6 — Play Console submission package

**Status:** Drafts ready for copy/paste into Play Console + privacy policy.
**Drafted:** 2026-05-23
**Owner:** Khusan

Every paragraph below is meant to be edited before submission — the substance
is correct, but Google reviewers are sensitive to tone and the privacy policy
should match your existing voice and legal wording. Treat this as a starting
point.

---

## 1. Permissions declarations

Submit these in Play Console → App content → Permissions declaration.
A separate justification is needed for each "sensitive" or "special" permission.

### 1.1 `BIND_NOTIFICATION_LISTENER_SERVICE` (sensitive)

**Why we use this permission:**

AI Muhofiz protects users from a common social-engineering scam in Uzbekistan
and the wider Central Asia region: a stranger or an impersonator sends a
fraudulent APK file through a messaging app (Telegram, WhatsApp, Viber, IMO,
etc.) and pressures the victim to install it. The malicious APK then steals
banking credentials, intercepts SMS one-time passwords, or drains the victim's
funds.

By binding the `NotificationListenerService`, we are able to detect when one
of these messengers posts a notification announcing that an APK file has
arrived. We then warn the user in real time — before they have a chance to
tap the file.

**What we filter and process:**

- Notifications are filtered server-side (in the `notification_listener_filter.xml`
  resource) to a fixed list of legitimate messenger packages. We do not see
  notifications from any other source.
- We classify only the notification title, text, and subtext fields. We look
  for two signals: an APK-shaped filename token (`*.apk`), and a small set of
  multi-locale phrases ("apk fayl", "apk файл", "sent an apk", etc.).
- Notification content is processed in memory only. The body text is NEVER
  persisted to disk and NEVER transmitted to our servers. We persist only the
  sender display name and the detected filename so the user can review past
  warnings in our local history view.

**Alternative permissions considered and rejected:**

There is no less-sensitive alternative. We cannot detect incoming APK file
attachments without reading messenger notifications, because no public Android
API exposes the existence of such files to third-party apps.

**User flow:**

Permission access is gated by an explicit opt-in onboarding screen
(`ApkProtectionOnboardingPage`) that explains exactly what we read, what is
stored, and what is transmitted. The user must tap "Davom etish" (Continue)
to proceed, which deep-links into the system's standard
`Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS` UI. The system grant is
always reversible from Android Settings.

### 1.2 `REQUEST_INSTALL_PACKAGES` (special)

**Why we use this permission:**

When the user explicitly confirms they want to proceed with installing an APK
file we flagged as risky, we re-launch the system package installer with the
file. The permission is required since API 26 to trigger the install flow.

**What we do NOT do:**

- We never install packages silently.
- We never bypass the system's "Install from unknown sources" prompt.
- We never use `PackageInstaller` sessions to write APK bytes; we hand the
  intent off to the standard installer, exactly as the messenger would have
  done if we were not in the chooser.

The permission's only effect in our app is to allow our
`ApkInstallInterceptorActivity` to relaunch the install flow on user request
after our warning. The user is always shown the standard system installer
prompt before any install proceeds.

### 1.3 `READ_CONTACTS` (sensitive)

**Why we use this permission:**

(Pre-existing from the VoIP/call-fraud feature, but updated text reflects the
new use in APK protection.)

We use the contacts list for two reasons:

1. **VoIP/call-fraud feature (pre-existing):** to identify saved contacts in
   the dialer, contacts page, and call history.
2. **APK protection (new in this version):** when we detect an APK-receipt
   notification, we cross-reference the sender's display name against the
   user's saved contacts. If the sender is in contacts we issue a softer
   "medium" warning; if not, we issue a stricter "high" warning. The contact
   match is performed entirely on-device — no contact data leaves the device.

**Alternative permissions considered:**

We considered using only the messenger's `EXTRA_TITLE` field without
contact correlation. We rejected this because the severity gradient (in-contacts
vs. saved-number) is the single most informative signal for the user; without
it, every notification would warn at the same level.

### 1.4 Permissions we deliberately do NOT request

- `QUERY_ALL_PACKAGES` — explicitly rejected. The plan investigated this
  permission and decided to rely on the `<queries>` element in the manifest
  instead. Our `<queries>` block covers ~95% of consumer apps via intent
  filters (launchable, browsable, APK-handler) plus explicit per-package
  entries for the known messengers. Coverage is adequate for our threat model;
  the broader permission was not worth the elevated Play review friction.

---

## 2. Data Safety section (App content → Data safety)

### 2.1 Data collection summary

| Data type | Collected | Shared | Required | Purpose |
|---|---|---|---|---|
| Approximate location | No | — | — | — |
| Precise location | No | — | — | — |
| Audio recordings (calls) | Yes | Yes (our server) | Yes | App functionality (fraud detection) |
| Other audio files | No | — | — | — |
| Contacts | Yes | No | No | App functionality (caller ID + APK sender match) |
| App activity (installed apps) | Yes | Yes (our server) | No | App functionality (legitimacy verification) |
| App info and performance | No | — | — | — |
| Device or other IDs | Yes (random session ID) | Yes (our server) | No | App functionality |
| Photos | No | — | — | — |
| Files & docs | No | — | — | — |
| Calendar | No | — | — | — |
| Messages | No | — | — | — |
| Email | No | — | — | — |

### 2.2 Specific notes for reviewers

**On "App activity (installed apps)":** The list of package names is sent to
our server in batches for legitimacy verification. The server returns a
verdict (`trusted`, `unverified`, `flagged`) based on Play Store presence.
The server caches results per-package, not per-user. We do not store the
user's installed-app list against an account. We do not correlate it across
users.

**On "Messages":** AI Muhofiz reads messaging-app NOTIFICATIONS via
`NotificationListenerService` to detect APK file attachments. We do NOT read
message bodies in any other form (no `READ_SMS`, no in-app reading, no
content provider access). The notification content is processed in memory
only — never sent to our servers, never persisted, never shared.

---

## 3. Privacy policy update

Add the following sections to the existing privacy policy at the URL
configured in Play Console → Store presence → Main store listing.

> Replace `[Publisher Name]` and `[Contact email]` with the canonical values
> used in the existing policy. Keep section numbering consistent with the
> rest of the document.

### 3.1 New section: APK fraud protection

> **APK Fraud Protection (Android only)**
>
> AI Muhofiz includes a feature that helps protect users against a common
> social-engineering scam: fraudulent APK files sent through messaging apps.
> This feature uses the following data:
>
> 1. **Messaging app notifications.** With the user's explicit opt-in via
>    the in-app onboarding screen, AI Muhofiz binds to Android's notification
>    listener service. We only inspect notifications posted by a fixed list
>    of legitimate messenger packages (Telegram, WhatsApp, Viber, IMO,
>    Signal, Messenger, Skype, LINE, KakaoTalk, and similar). We process
>    notification text in memory to detect references to APK files. We DO NOT
>    persist or transmit the notification body text. We persist only the
>    sender display name and the detected filename (if any) so users can
>    review past warnings.
>
> 2. **Installed app inventory.** AI Muhofiz periodically enumerates the
>    package names of apps installed on the user's device (no other data —
>    no version numbers transmitted, no permission lists). Package names are
>    sent to our server in batches to retrieve a legitimacy verdict
>    (`trusted`, `unverified`, or `flagged`) based on Play Store presence.
>    The server-side cache is keyed by package name, not by user.
>
> 3. **Contacts.** AI Muhofiz reads the device contacts list locally to
>    decide whether an incoming APK-receipt notification was sent by someone
>    the user knows. The match is performed entirely on-device; contact data
>    does not leave the device.
>
> 4. **Install interception.** When the user taps an APK file in a messenger,
>    AI Muhofiz may intercept the install intent and present a warning
>    screen before relaunching the system package installer. No APK file
>    content is transmitted to our servers in this flow.
>
> Users may revoke the notification listener permission at any time via
> Android Settings → Notifications → Notification access. Disabling it
> turns off only the APK-fraud detection feature; other AI Muhofiz features
> remain functional.

### 3.2 Updated section: VoIP audio (pre-existing, no change required)

(No change. Preserve your existing language about call audio analysis.)

### 3.3 Data retention

> **APK protection data retention:**
>
> - Legitimacy verdict cache (server side): retained 14 days per package.
> - Notification listener event log (on device, not transmitted): retained
>   100 most-recent events; user may clear at any time.
> - APK install-attempt warnings (on device, not transmitted): retained
>   until the user clears them.

---

## 4. Closed Beta submission checklist

Follow this sequence to ship the APK-protection vertical safely.

### Pre-submission

- [ ] Bump `versionCode` and `versionName` in `pubspec.yaml`.
- [ ] Generate a signed release AAB:
  ```sh
  flutter build appbundle --release
  ```
- [ ] Smoke-test on a real Android 13 and Android 14 device:
  - [ ] Send self an APK via Telegram → AI Muhofiz appears in the chooser
        → tap → warning page appears → cancel works → install-anyway works
  - [ ] Cold-start app on a device with 2-3 sideloaded apps → audit modal
        appears listing them as "Tasdiqlanmagan"
  - [ ] Install a fresh APK → notification appears within 30 s
  - [ ] Send a known APK via WhatsApp with the listener enabled → top
        banner appears within 2 s
- [ ] Run privacy policy linter (Play Console → App content → Privacy policy)
      to confirm the URL resolves and the page contains the required headings.
- [ ] Confirm the legitimacy server endpoint
      `POST {baseUrl}/api/v1/packages/legitimacy` is live in production.
- [ ] Open `tasks/phase6-play-console.md` (this file) and copy the
      permissions-declaration text into Play Console.

### Closed Beta track

- [ ] Play Console → Production → Testing → Closed testing → Create new track.
- [ ] Name the track "APK protection beta".
- [ ] Add the email tester list (start with internal + a small group of
      Uzbek users who can stress-test the messenger flow).
- [ ] Upload the signed AAB.
- [ ] Release notes (Uzbek):
  > Yangi APK himoyasi qoʻshildi:
  > - Messenjerlardan kelgan APK fayllarni avtomatik aniqlash
  > - Oʻrnatilgan ilovalarni Play Store ishonchli manbalari bilan solishtirish
  > - APK fayl oʻrnatilishidan oldin ogohlantirish ekrani
  > - Bu funksiya faqat Android qurilmalarda mavjud.
- [ ] Submit for review.

### Post-acceptance

- [ ] Monitor crash-free user rate for 7 days before promoting to
      Production track.
- [ ] Watch the `enabled_notification_listeners` revocation rate via
      in-app telemetry (Phase 7 work — currently absent).
- [ ] If the Play reviewer requests additional justification for
      `BIND_NOTIFICATION_LISTENER_SERVICE`, refer to section 1.1 above.

---

## 5. Open items for the user

Decisions that need to be made before submission:

1. **Privacy policy URL.** Confirm the canonical URL we will surface in
   Play Console matches the page where sections 3.1–3.3 above live.
2. **Tester list.** Provide the email addresses for the Closed Beta cohort.
3. **Bundle display name on iOS.** The iOS Info.plist sets `CFBundleDisplayName`
   to "Firib Lock" while Android labels the app "AI Muhofiz". Decide whether
   to align them now (recommended) or leave them divergent.
4. **Versioning.** Confirm `1.0.0+1` (current) is the right release version,
   or bump (e.g., `1.1.0+2`) to reflect the APK-protection vertical.
5. **Translations.** Privacy policy language above is Uzbek-style ASCII. If
   the policy is published in English/Russian too, please translate before
   submission.
