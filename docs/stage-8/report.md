# Stage 8 mobile completion and evaluation report

17 December 2026 · Branch `feature/stage-8-app-finalization` · [Owner scope](owner-request.md) · [Decisions](resume.md) · [Verification matrix](traceability.md) · [Setup and walkthroughs](evaluation.md)

**All five mobile implementation increments are in place.** The signed local evaluation build installed and communicated with the isolated Laravel system on the Vivo. Production release readiness and final device acceptance remain open. The public website and P2 are deferred.

## Handoff

- [AgriVision360-FYP-1.0.0-10.apk](../../mobile/build/stage8-review/AgriVision360-FYP-1.0.0-10.apk) is a local build artifact outside Git. It contains 57,325,395 bytes. Keep a secure copy before cleaning Flutter build outputs.
- SHA-256 `3460C6FC3E0E8582F2BC3FEDE84D704FA8513DA7B00D0708B01AE9666B69EB91`. Evaluation signer SHA-256 `4f44f22ef47344c69ef5322107766f33d9fc7d5eb82363610b55c95b5067104c`. Android signature schemes v2 and v3 verified.
- Android release mode, label **AgriVision360 Evaluation**, package `com.agrivision.agrivision360`, version 1.0.0 (10), minimum API 24, target 36. The manifest includes network and local reminder capabilities. Release checks used a dedicated local signing key. No production key or store publication was involved. Android requires the matching signing identity for updates.
- The build targets `https://192.168.0.102:8448/api/v1`. The evaluation client trusts the private evaluation CA for this configuration and verifies the server IP. No global certificate installation or TLS bypass. Keep the PC awake on the trusted private LAN. Restrict inbound access to test phones. See [setup](evaluation.md) before changing IP or PC.
- The evaluation web process and MySQL listen on loopback ports 18388 and 33328. Apache listens at the LAN address on 8448 for API and reset requests. The Laravel scheduler is running. These services were left available for evaluation. The separate original development MySQL process was started on loopback 33319 and left intact. No owner records were used for destructive testing.

## Source and architecture

The local history continues from Stage 7 `5042a25` through the planning checkpoint `b2a5d09`. The code for build 10 is in `269fcf9`.

| Increment | Commit | Implemented |
|---|---|---|
| A | `aa1619d` | M38 library and M39 reader, published-language selection, protected API and controlled article pairing |
| B | `7a41fcd` | Controlled mobile account anonymization, retained history and current assisted recovery checks |
| C | `9a2cd1f` | Tractor branding, legacy and adaptive icons, native launch screens, isolated evaluation HTTPS, bilingual UI and test updates |
| D | `b4edee1` | Role tests, MySQL race checks, marketplace indexes, load exercise, mail recovery and backup/restore tools |
| E | `269fcf9` | Android print renderer lifecycle fix, localized confirmations, signed Wi-Fi build and Vivo evidence |

The Flutter app retains provider, ChangeNotifier, go_router, typed repositories, secure token storage and the shared HTTP client. Laravel controls authorization and all financial and stock values. The protected Blade Admin portal remains English-only. No new Admin UI or public routes for private farm records were introduced. The [market index migration](../../backend/database/migrations/2026_12_17_000001_index_market_filters.php) adds location/status and category/id indexes without rewriting business values. It does not guarantee indexed substring searches. Apply with an authorized deployment connection after backup and migration review. See [operator instructions](evaluation.md).

### Knowledge contract and publication

FR-028/029 and UC-19/22 use the existing article versions and reviews. Both mobile roles may read via Sanctum. Responses use private, no-store caching. Invalid sessions return 401, forbidden roles 403, unpublished or withdrawn article IDs 404 and invalid fields 422.

- `GET /api/v1/knowledge/articles` takes optional literal title substring `q` up to 255 characters, exact `crop` and `topic` up to 100 each, preferred `language` en or ur and `page` 1–100000. Pagination selects 15 groups and fetches reviewed alternatives in bulk. The data object contains items, last_page, crops and topics. Cards include id, title, crop, topic, language, review_date and available languages.
- `GET /api/v1/knowledge/articles/{id}` accepts the optional language and returns data.article with body and source plus data.languages. An unavailable language returns a null article with remaining choices. The reader displays original content, educational guidance and safe HTTP(S) sources. It never synthesizes translations. Search, return navigation, retry, empty results and unavailable-language states are localized.
- From a controlled backend shell use `php artisan agrivision:pair-articles ENGLISH_ID URDU_ID ADMIN_ID` only after checking that the two records represent the same article and the actor is an authorized active Admin. Confirm explicitly. Locking and group membership checks preserve IDs and history. Each language retains independent review and publication. Edits invalidate applicable reviews. Test records exercised the Admin publication, pairing, edit and withdrawal lifecycle. The evaluation library displayed its genuine empty state. Owner-approved release articles are still needed.

### Privacy and operations

Authentication, recovery, moderation, marketplace and financial tests check role and ownership boundaries, private records, contacts, validation, stale requests, revocation and atomic changes. The project retains bcrypt, rate limits, parameterized database access and secure token storage. A local single-use SMTP receiver exercised link generation and password reset over the evaluation environment. Reset succeeded, replay returned 422, the old session returned 401 and the new login succeeded. No external mailbox was verified. These are functional security checks within the project scope.

For NFR-012, use the following controlled procedure only with explicit authority for the specific account.

1. Verify the operator and Admin independently. A numeric Admin ID alone cannot authenticate a shell operator. Secure a recoverable backup, identify the linked private images and restrict access to the inventory. Run `php artisan agrivision:anonymize USER_ID ADMIN_ID` outside maintenance for a count preview. The expected refusal prevents applying the change during normal operation.
2. Resolve outstanding obligations through the normal authorized workflows. The command excludes Admin targets and blocks unfinished cycles, unresolved listings, active offers, reservations, open enquiries or unresolved related reports. Drain workers and requests and enter maintenance mode before running again. Check the counts and confirm only the intended mobile account.
3. The transaction rechecks under locks, revokes access, anonymizes identifying fields and related free text, redacts relevant stored payloads and preserves linked quantities, financial values and audit history. Repeat application is blocked. The audit records the operation without copying personal values.
4. File removal follows the database commit. If the command reports image IDs, use the protected inventory to remove those residual private files and verify cleanup. A nonzero exit at that point does not roll back the database. Check independent logs, exports and unrelated third-party text manually. Resume workers and end maintenance after verification. No direct reversal exists. Prevent reintroduction after a restore. Protected backups age out separately. Only disposable test accounts underwent this procedure.

## Verification results

The [matrix](traceability.md) covers 64 functional requirements, 23 non-functional requirements and 28 acceptance IDs. PASS applies within the stated scope. Earlier applicable evidence is linked there.

| Check | Result | Observation |
|---|---|---|
| Laravel and MySQL | PASS | 80 tests, 1,565 assertions in 59.388 seconds after migration, including Admin decision workers and Knowledge publication lifecycle |
| Flutter | PASS | Analysis clean, changed Dart files formatted, 88 tests passed. Nine focused checks passed after the localized confirmation fix |
| SDK integration on Vivo | PASS | Four journeys across Farmer and Service Provider in English and Urdu using isolated HTTP responses. Login, role dashboards and budget visibility, marketplace, Knowledge, return navigation and sign-out |
| Signed Android Wi-Fi | PASS | Separate real Laravel/MySQL trials across builds 8–10. Release upgrades retained the session. No ADB port reverse. Debugging-off launch remains to be witnessed |
| Recovery and restore | PASS | Local test SMTP, daily task invocation and isolated SQL plus file restoration |
| API load | PASS | 450 successful measured requests, p95 1,049.9 ms under the local conditions below |
| Print/save | PASS | Native two-page English and Urdu PDF files saved on build 9. Android cancellation and retry succeeded |
| Scheduled delivery | PASS for earlier observation | [10 December at 08:00:02 PKT](../stage-4/verification/vivo/reminder-2026-12-10.txt) on earlier review package. Current build checks below have separate limits |

The [MySQL concurrency harness](../../backend/tests/Support/stage8-races.php) used independent PHP processes. Competing acceptances returned 200/409 with one 80 kg reservation. Duplicate sale submissions returned 200/201 with one receipt. The sale took 30 and 10 kg from batches of 100 and 50 kg, leaving 110 kg with no reservation. It allocated PKR 90.05 of an actual PKR 100.25 expense. Competing 50 kg losses against 70 kg available produced 201/409 and left 60 kg across the cycle. Test tokens were revoked. The main suite also covers expense caps, corrections, closure, estimates, ranking and missing costs.

### Performance and recovery evidence

[Recorded measurements](performance.json) used PHP 8.4.28, Laravel 13, MySQL 8.4.13, Windows, Ryzen 5 PRO 6650U and approximately 31 GiB usable RAM. Four PHP development servers with OPcache on loopback handled 50 concurrent clients split evenly between roles. The disposable dataset had 200 accounts, 1,000 listings and 10,000 expenses. After 50 warm-up requests there were nine rounds of 50 over 10.29 seconds. The mix covered profile, discovery, detail, expenses, availability, search, notifications, own listings, harvest, offers, favourites and offer submission. HTTP 200 occurred 425 times and 201 occurred 25 times. No errors. End-to-end local request times including queueing had median 598.1 ms, p95 1,049.9 ms and maximum 1,264.7 ms. Search p95 was 602.8 ms and submission p95 1,096.7 ms. This meets the local two-second target. It excludes Wi-Fi, device rendering and hosted availability.

The limited Windows task `AgriVision360-Evaluation-Backup` is configured for 03:00 daily on the PC clock and 30-day retention. Manual task execution returned 0. The next scheduled time at handoff was 18 December at 03:00. The user session, tools and evaluation MySQL must be available. Two isolated restores included the latest run in `agrivision360_restore_20261217045713`. All 41 table checksums and the linked private test PNG SHA-256 matched. This demonstrates restoration on this workstation. Thirty days of task history, production monitoring and independent off-machine storage are outstanding.

### Android 7.0 minimum-version check

**PASS** — The official Android 7.0 API 24 x86_64 image revision 8 ran under WHPX with two cores and 1,536 MB configured RAM. The signed build 10 installed, launched, signed in to the evaluation system via HTTPS using a new disposable Farmer account and restored the session after process restart. The [English dashboard](android-7/farmer-en.png), profile language save, [Urdu dashboard](android-7/farmer-ur.png), [Urdu Knowledge library](android-7/library-ur.png), empty Marketplace and sign-out worked. The app returned to the Urdu login screen. The isolated emulator was then stopped. This smoke pass covers minimum-version compatibility. Native reminder and PDF evidence comes from the Vivo.

### Vivo evidence

Vivo 1907_19, Android 12 API 31, 1080 × 2340. Wi-Fi was enabled for the test and left on. The device at 192.168.0.103 communicated with the PC over HTTPS. The SDK test runner used a separate debug package. The evaluation APK retained its own identity across builds. The [21 captures](vivo) show isolated test data.

- [English login](vivo/login-en.png) and [Urdu login](vivo/login-ur.png), [Farmer EN](vivo/farmer-en.png) and [UR](vivo/farmer-ur.png), [Provider EN](vivo/provider-en.png) and [UR](vivo/provider-ur.png). The Farmer saw a PKR 1,200.40 plan, 755.05 spent, 445.35 remaining, 62.90% used, 80.001 kg remaining and result to date of −755.05. The Provider saw one private draft. Build 10 localized the saved-profile and registration confirmations. Profile language switching was rechecked.
- [Discovery EN](vivo/discovery-en.png) and [UR](vivo/discovery-ur.png), [Knowledge EN](vivo/knowledge-en.png) and [UR](vivo/knowledge-ur.png). Authenticated empty results stayed distinct from fabricated examples.
- [Report EN](vivo/report-en.png) and [UR](vivo/report-ur.png), [preview EN](vivo/preview-en.png) and [UR](vivo/preview-ur.png), [Android EN](vivo/native-en.png) and [UR](vivo/native-ur.png), [second page EN](vivo/native-en-page2.png) and [UR](vivo/native-ur-page2.png). The [build 8 failure](vivo/print-state-en.png) exposed a released WebView and stuck controls. Retaining the renderer until handoff with timed error recovery fixed this. After upgrading to build 9, Android Downloads contained `aAgriVision360EvaluationEN9.pdf` (102,367 bytes) and `AgriVision360EvaluationUR9.pdf` (88,466 bytes) with PDF signatures. Both languages and page breaks were checked. The first Urdu attempt was cancelled and successfully retried. PDF saving was not repeated after the unrelated build 10 message change.
- FR-031 and AT-16. With notifications and exact scheduling available, the same-day after-08:00 planting [reminder](vivo/reminder-ur.png) posted at 09:47:19 PKT on 17 December. Tapping it opened the correct activity. Completion and app restart produced no duplicate. A separate alarm moved from 18 December 08:00 to 19 December 08:00 after postponement and restart. Cancellation cleared it. The Android 12 notification app operation was temporarily denied on build 10 and then restored to default. [The calendar](vivo/permission-ur.png) remained usable. No fresh overnight alarm was left pending from that cancellation test. The historical 9 December delivery remains unverified.

## Open checks and release boundary

- **NOT RUN** — Unplug USB, disable USB debugging on the phone, reopen the signed app on the same Wi-Fi, refresh My Listings and confirm a live response. Repeat with a second authorized phone. The observed network path worked with ADB connected.
- **BLOCKED** — Pixel 8 verification requires that handset. Measure both dashboards from launch to usable confirmed data under normal conditions against the three-second target. Also check the Android 13+ runtime prompt, deny and allow paths, reboot persistence and fresh 08:00 delivery using the [walkthrough](evaluation.md).
- **NOT RUN** — Physical paper output, an unavailable print provider and intended-user usability observations. Try a real printer, verify page breaks, cancel and retry. With no available service confirm the app recovers. Record observations with representative users.
- **BLOCKED for production** — Supply reviewed release articles, an approved production signing identity, hosted HTTPS endpoint and a working SMTP sender. Build against that endpoint without the evaluation CA. Verify real mail receipt, reset and replay rejection, repeat the signed install and upgrade checks, monitor daily backup and restore evidence and measure the 99% availability target over an agreed hosted interval.
- **DEFERRED** — W01–W10, owner-approved public copy and P2 enhancements. AT-17 is not applicable without the optional weather integration. No website or optional features were started.
