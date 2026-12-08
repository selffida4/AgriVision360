# Stage 2 implementation and verification

The seven Stage 2 screens cover farms and fields (A), crop cycles and budgets (B), and activities and reminders (C). Automated checks cover all three increments. Handset acceptance includes the full Farmer journey, actual reminder delivery and cancellation, and owner review in English and Urdu. The [layout preview](layout-preview.html) uses illustrative data.

## Increment plan

| Increment | User journey and records | Verification before advancing |
|---|---|---|
| A · M06–M08 | Open My Farm, create or edit a farm, then manage its fields. Store recorded land area as a decimal string over the API and retain the selected land unit. The owner approved **acre and kanal**. | FR-012, FR-013, UC-03. Exercise a Farmer, a second Farmer and a Service Provider. Test parent ownership on writes, blocked deletion, archival with accessible history, form errors and duplicate taps. |
| B · M09–M10 | Open a field and create a crop cycle. Show expected harvest in its original kg or maund unit and a single planned operating budget in PKR. Laravel validates exact decimals and converts maund to kg at 40 kg per maund. | FR-014, FR-020, FR-049, FR-054, UC-04. Reopen the cycle after restarting the app. Verify dates, units, Punjab suggestions, free-text entry, ownership and field-level errors. Full AT-27 yield comparison and AT-28 expense-based budget checks depend on later records. |
| C · M12–M13 | Schedule work on an owned cycle. The calendar supports date and status filters. After a confirmed save, reconcile the stable device reminder with the planned date at 08:00 local time. | FR-015, FR-031, NFR-019, UC-05, AT-16. Verify completion, cancellation, postponement, restart and permission denial. On the Vivo, observe a real notification, tap it to open the authorized activity, and verify an obsolete reminder no longer fires. |

## Implementation approach

- Extend `backend/routes/api.php` using Sanctum. Use Laravel policies for record and parent ownership, form requests for validation, resources for response shapes and business services for multi-record changes. Add non-destructive migrations in increment order. Guard linked history in the database and in management actions.
- Extend `mobile/lib/app/app_router.dart` for the complete Farmer route subtree. Use the existing secure session, shared API client, Provider view models and typed repositories. Retain the originating farm, field or cycle when returning from an editor.
- Extend the Stage 1 Material theme, 48-pixel actions and locale-aware typography. Use the existing navigation, localized input feedback and clear field labels. Verify loading, empty, error, success, reduced motion and small-screen keyboard behavior on all seven screens. Show money and unit labels beside their values in both languages.
- Run Flutter analysis, Flutter tests, the isolated MySQL-backed Laravel suite and the standard APK build after each increment. Record actual endpoint contracts, migrations, screenshots and device results as each increment passes. The release checks still include Pixel 8 and an older or low-end Android device or emulator.

## Pre-implementation verification

| Check | Status | Evidence |
|---|---|---|
| Stage 1 Flutter analysis and regression suite | PASS | From `mobile`, `flutter analyze --no-pub` reported no issues and `flutter test --no-pub --reporter expanded` passed 5 tests, including Farmer and Service Provider routing and Urdu session restoration. |
| Stage 1 Laravel feature and default suites | PASS | From `backend`, `php artisan test --testsuite=Feature` and `php artisan test` passed 6 tests with 72 assertions each on the isolated MySQL 8.4.13 database `agrivision360_stage1_test`. A directory marker restores discovery of the configured Unit suite. |
| Stage 1 Vivo smoke test | PASS | In the preceding Stage 1 run, Farmer phone sign-in and sign-out, Service Provider email sign-in in Urdu, and session restoration for both roles passed on Android 12. That APK was produced with a local ARM64 Gradle workaround. |
| Android NDK installation | PASS | Installed side-by-side NDK `28.2.13676358` under the configured Android SDK. Verified the Windows archive against the [official r28c checksum](https://github.com/android/ndk/releases/tag/r28c) before extraction and checked the installed `source.properties`. |
| Standard Flutter APK build | PASS | `flutter build apk` completed `assembleRelease` in 1,080.4 s. `aapt dump badging` verified API 24 and arm64-v8a, armeabi-v7a and x86_64. The 51,467,464-byte Stage 1 APK has SHA-256 `0698c253fbbf540dccd755a83388132c99191eb82f07bb7e62f067a647168518`. `apksigner verify` confirmed the release artifact is unsigned. Use the separate debug variant for handset tests. |
| Live recovery email | NOT RUN | SMTP has yet to be configured. |
| Increment A application regression | PASS | `flutter analyze --no-pub` reported no issues. `flutter test --no-pub --reporter expanded` passed 14 tests. The tests cover pagination, duplicate taps, draft retention, English and Urdu lists and editors, both detail screens and permanent-deletion confirmation/cancellation. |
| Increment A backend and integration | PASS | `php artisan test` passed 10 tests and 141 assertions on isolated MySQL. These include cross-Farmer and Service Provider denials, path/parent injection, archive rules, stale counts, archived history, rollback after a child delete and an actual two-connection InnoDB race with a concurrent cycle insert. A live loopback Sanctum test created a farm and field, read back `1.125000 kanal`, verified the count and deleted only its temporary fixture. |
| Increment A Android build | PASS | `flutter build apk --no-pub` completed the standard release assembly in 46.4 seconds. Release signing is unconfigured. |
| Increment A handset and owner visual review | IN PROGRESS | The December 8 Vivo checks below cover farm and field persistence, deletion and archiving. The owner requested visual refinement before final acceptance. |
| Increment B automated verification | PASS | Flutter analysis was clean, 18 Flutter tests passed, the standard release APK built, and the isolated MySQL suite passed 12 tests with 173 assertions. |
| Increment C automated verification | PASS | Flutter analysis was clean and all 23 Flutter tests passed. The isolated MySQL suite passed 13 tests with 206 assertions, including activity permissions, state transitions, version conflicts and the closed-cycle reminder projection. The standard Android release assembly succeeded. |
| Stage 2 handset build | PASS | Android's signature verifier confirmed the v2 signature of the ARM64 debug build on 8 December 2026. Manifest inspection confirmed minimum API 24, the activity reminder receiver and the notification and exact-alarm permissions. The local Laravel health endpoint returned HTTP 200. |
| Full Stage 2 physical-device acceptance | IN PROGRESS | See the 8 December Vivo checkpoint below. The overnight observation and owner visual review are pending. Full AT-27 and AT-28 are deferred to later stages. |

## Vivo checkpoint · 8 December 2026

### Latest visual review · revised M09 and M12

The owner rejected the original visual layouts and supplied two reference mockups. The revised Flutter layouts are ready for owner review on the Stage 2 branch. M09 reads the existing Laravel `expected_kg` decimal string and displays the original entry alongside it. Approved crop actions are in the detail menu. M12 groups confirmed activities by date, retains the all-dates and status filters, and shows date dots for records on the loaded page. The [proposed reusable standards](design-system.md) describe the two screens.

| Physical Vivo capture | English | Urdu |
|---|---|---|
| M09 crop details | [Overview](visual-review/crop-en.png) · [lower information](visual-review/crop-information-en.png) | [Overview](visual-review/crop-ur.png) · [lower information](visual-review/crop-information-ur.png) |
| M12 activity calendar | [Agenda](visual-review/agenda-en.png) | [Agenda](visual-review/agenda-ur.png) |
| Empty date selection | [Empty](visual-review/empty-en.png) | [Empty](visual-review/empty-ur.png) |
| Interrupted API connection | [Retry](visual-review/error-en.png) | [Retry](visual-review/error-ur.png) |

The [Vivo screen recording](visual-review/navigation.mp4) follows crop details → calendar → date selection → all dates → crop details. Physical tests used the separate Android package `com.agrivision.agrivision360.stage2review` and the local Farmer's records. Interrupting only the review app's USB forwarding produced the error screens. Restoring the connection and tapping Retry recovered the selected date. The original app retained one exact alarm for 9 December at 08:00. The test ended with the review instance stopped and the Farmer's language restored to Urdu.

Flutter analysis was clean. The suite passed 31 tests, including both languages at 320 dp and 160% text scaling, preserving exact decimals, date filtering, reset, and error recovery. The MySQL-backed Laravel suite passed 13 tests (206 assertions). The standard Android release assembly succeeded. The owner reviews the two revised layouts before the patterns are applied to M06, M07, M08, M10 and M13. Overnight delivery is a separate pending check.

Testing paused at the owner's request. The connected Android 12 Vivo 1907_19 ran the signed Stage 2 debug APK from local implementation commit `0063de6`. The local API was healthy and USB reverse forwarding worked. The app is signed in to the local Farmer test account in Urdu. Preserve that session and its activity data for the overnight observation.

| Verified on the handset | Observation |
|---|---|
| Access and farm records | The restored Service Provider drawer had no My Farm entry. Signed in as the Farmer, created Vivo Farm in Multan and added North Field. The phone displayed 1.125000 kanal. |
| Crop planning and persistence | Created a Wheat cycle for Rabi with sowing date 8 December, expected quantity 2.000025 maund and planned budget PKR 15000.10. After restarting the app and switching to Urdu, the crop detail showed the same quantity and budget. The last observed cycle status was planned. |
| Immediate reminder and navigation | Scheduled irrigation for 8 December after 08:00 local time. Android posted the app notification. Tapping it in the system notification shade opened the correct irrigation activity. |
| Postponement and cancellation | Postponed irrigation to 9 December. Android registered an exact 08:00 alarm. Confirming cancellation changed the record to Cancelled and reduced the app's pending wakeup alarms from one to zero. |
| Urdu activities and completion | Navigated the farm, field, cycle and calendar in RTL. Scheduled planting and pest management for 9 December. Completing pest management in Urdu displayed the local completion date and cleared its reminder. The [Urdu calendar screenshot](vivo-calendar-ur.png) is from the physical handset. |

**Resume here.** With owner approval the Vivo has one test reminder scheduled for **9 December 2026 at 08:00 Vivo local time** for **Planting (بوائی)**, activity 2. Android showed the exact trigger and the app's reminder store contained only that activity. Irrigation (activity 1) is cancelled. Pest management (activity 3) is completed. The phone was last on the completed pest-management detail. Keep the Farmer signed in, leave notifications enabled, and avoid force-stopping or reinstalling the app before the observation. USB can be disconnected.

1. Record whether one planting notification arrived, its time, and whether either cancelled or completed activity produced another notification. Ask for the owner's observation if the handset was disconnected. A pending alarm alone establishes scheduling. If the result is unknown, leave overnight delivery unverified.
2. The resumed 8 December run below covers notification denial, foreground reconciliation, crop lifecycle transitions and farm deletion/archive confirmations. Preserve the overnight fixture.
3. Obtain the owner's English and Urdu visual review and update the acceptance table. Stage 2 remains open.

### Resumed Vivo run · 8 December, afternoon

| On-device check | Observed result |
|---|---|
| Recovery of the planting reminder | On reconnection Android reported the app as stopped. Its local planting record still existed, but no pending app alarm appeared. Opening the app restored the exact alarm for 9 December at 08:00. The cause of the stopped state was not established. |
| Crop lifecycle | In Urdu the Farmer confirmed planned → growing → harvested with no recorded harvest. The detail showed harvested with the original quantity, unit and budget. [Handset screenshot](vivo-cycle-ur.png). |
| Permanent farm deletion | Created a disposable farm with a 2.250000-acre field. The Urdu dialog named the farm, counted one affected field and warned of permanent deletion. Cancelling preserved both. Confirming removed the disposable farm from My Farm. The original Vivo Farm remained. |
| Archiving | Archived a second disposable farm. Its detail reopened with a read-only explanation and no edit or add-field control. |
| Permission denial and recovery | Turned off notifications for the test app in the Vivo settings. The activity editor displayed the Urdu permission explanation and saved a changed description while permission was off. Restored notifications in the same settings and verified the switch was on and Android again listed the exact planting alarm. |
| Duplicate delivery on foreground sync | Opened a same-day Urdu reminder from the notification shade, then backgrounded and reopened the app. Android listed zero active test-app notifications after reconciliation. |

Completed the disposable “Other” activity after checking permission recovery. In English, filtering the calendar by Scheduled and 9 December returned only Planting. Restored the Farmer's Urdu language setting. Android then listed one exact alarm for 9 December at 08:00, and the app's local reminder store contained only the undelivered Urdu planting reminder. Timed delivery and the owner's visual acceptance remain pending.

| Handset screenshots for owner review | English | Urdu |
|---|---|---|
| Crop cycle, quantity and budget | [English crop detail](vivo-cycle-en.png) | [Urdu crop detail](vivo-cycle-ur.png) |
| Activity calendar, planned dates and statuses | [English calendar](vivo-calendar-en.png) | [Urdu calendar](vivo-calendar-ur.png) |

The first local commit captures Stage 1 and Increment A together on feature/stage-2-farm-management. No original Stage 1-only snapshot was found. The owner approved a local repository with no remote.

## Owner review for Increment A

- The [rendered layout preview](layout-preview.png) shows M06, M09 and M12. The three examples reuse Stage 1 colors, typography and card treatments. On the calendar, planned dates and text status labels remain visible in Urdu. Implementation and physical-device visual review are separate checks.
- The owner approved one confirmed permanent deletion of a farm together with its history-free fields. Show the farm name, affected field count and permanence warning. Laravel rechecks ownership and all linked history, including archived records, inside a transaction that serializes conflicting writes. Any protected record blocks the entire deletion and offers archiving. Provide English and Urdu feedback for confirmation, errors and success.
- The owner requires active cycles to finish before archiving a farm or field. Archived records and their historical relationships are read-only.

## Increment A API and database

All endpoints below are relative to `/api/v1`. They require a current Sanctum token and the Farmer role. The server obtains the owner from the authenticated account and the parent from the authorized route. It rejects submitted parent or owner IDs. Current application tables include `farms.user_id → users.id`, `fields.farm_id → farms.id` and `crop_cycles.field_id → fields.id`. The cycle identity and lifecycle column allow the history guard to operate before the crop editor is delivered. Future harvest and financial records must preserve that chain.

| Method | Path | Request and result |
|---|---|---|
| GET | `/farms?page=1` | Own farms sorted by name and ID. Returns `data`, pagination links and `meta`. A farm has ID, name, location, archive state and field count. |
| POST / PUT | `/farms` / `/farms/{farm}` | Submit name and location. Return the saved farm with HTTP 201 or 200. |
| GET | `/farms/{farm}` | Farm detail including fields and cycle counts. |
| POST / PUT | `/farms/{farm}/fields` / `/farms/{farm}/fields/{field}` | Submit name, location, a positive decimal-string area such as `"1.125"`, area_unit (`acre` or `kanal`), and optional soil_notes and water_notes. Return saved field. Storage uses DECIMAL(20,6). |
| GET | `/farms/{farm}/fields/{field}` | Field detail, effective archive state, cycle count and linked cycle identities/statuses. |
| POST | `/farms/{farm}/archive` or `/farms/{farm}/fields/{field}/archive` | Archive after checking there are no unfinished cycles. Return `{"data":null}`. |
| DELETE | `/farms/{farm}` or `/farms/{farm}/fields/{field}` | Farm deletion requires the integer `fields_count` shown in the dialog. Field deletion takes no body. Both recheck the hierarchy and return `{"data":null}` on success. |

Validation returns 422 with field keys. A missing or revoked token returns 401. A forbidden role or farm returns 403. A field outside the named owned farm returns 404. State conflicts return 409 with `linked_history`, `active_cycles`, `archived_read_only` or `field_count_changed`. The service locks the farm first and then the affected fields. Restrictive foreign keys guard concurrent inserts. A changed field count requires fresh confirmation.

## Verify Increment A on the Vivo

1. Follow the local setup in the [root README](../../README.md). In `backend`, run `php artisan migrate` for pending migrations, then `php artisan serve --host=127.0.0.1 --port=8000`. On this machine the portable PHP executable is under `%TEMP%/agrivision360-stage1-tools/php84`. Set `PHPRC` to that directory when using it.
2. Enable USB debugging on the Vivo, unlock it, connect it and accept its debugging prompt. On the computer, run `adb devices -l` and `adb reverse tcp:8000 tcp:8000`. From `mobile`, install the signed development build using `adb install -r -t build/app/outputs/flutter-apk/app-debug.apk`. The local debug package uses the separate ID `com.agrivision.agrivision360.stage1`.
3. Register or sign in as a Farmer. Open the drawer, choose **My Farm**, and create a test farm with its name and location. Add two fields and choose acre for one and kanal for the other. Reopen a field and verify its area and optional notes. A Service Provider account should have no My Farm destination.
4. Open the farm and select **Delete permanently**. Check its name, field count and warning, then cancel. Verify both fields remain. Repeat and confirm only on your disposable test farm. To inspect archiving, use another test record, archive it and reopen it to verify its read-only state.
5. Switch the profile language to Urdu. Repeat the journey, checking the RTL dialog, the units, long names and keyboard visibility. Report the screen, language, steps, expected and observed outcome, and a screenshot with private information covered. Keep tokens and passwords out of reports.

The signed debug APK uses the verified local ARM64 engine cache. Android's signature verifier passed the v2 signature check. The device was disconnected at the last check. Release signing, physical Increment A visual review and the complete Stage 2 device journey remain outstanding.

## Increment B · Crop cycles and budget

M09 and M10 are reached from an owned field’s crop cycles. The additive migration `2026_12_08_000001_add_crop_planning_to_cycles` keeps existing cycle identities. Unknown estimates and budgets stay null. Crop, season and sowing date are required. Variety, expected harvest date, quantity with its unit, and the single operating budget may be filled later. The twelve Punjab suggestions coexist with free-text names.

The API collection is `/api/v1/farms/{farm}/fields/{field}/cycles`. GET returns paginated rows, crop suggestions and the parent archive flag. POST creates a plan. GET or PUT on `/{cycle}` reads or replaces its planning fields. Use `crop`, `season`, `sowing_date`, `variety`, `expected_harvest_date`, `expected_quantity`, `quantity_unit` and `budget_pkr`. Dates use YYYY-MM-DD. Omit optional fields or send null when unknown. On PUT, omitted optional fields are cleared. Responses preserve the original quantity string and its unit, return exact `expected_kg` at three decimals and PKR at two decimals. Laravel rejects unrepresentable kg precision and invalid date order with field-specific 422s.

POST `/{cycle}/start` moves planned to growing. POST `/{cycle}/harvest-complete` moves growing to harvested, even with zero recorded harvests. POST `/{cycle}/archive` accepts only completed cycles. Invalid transitions return 409. Marking harvesting complete alone does not calculate final profit or yield difference. Full AT-27 and AT-28 await the harvest and expense modules.

For handset verification, choose an owned field, open its crop cycles and save a plan with just its three required fields. Reopen the editor, add an expected quantity of 2.000025 maunds and a budget of PKR 15000.10. Restart the app and check those exact values. Repeat in Urdu, try an expected date before sowing, then correct it. Confirm the plan can move from planned to growing and then harvested without a recorded harvest. The Vivo run is pending device availability.

## Increment C · Activity calendar and device reminders

The Farmer dashboard opens a calendar across owned cycles. Opening the calendar from a crop cycle provides a context for scheduling. M12 filters by planned date and status. M13 creates, edits, postpones, completes or cancels a scheduled activity. Overdue is derived from the device-local day and persisted status. A completed or cancelled activity is historical. The approved seven activity types are field preparation, planting, irrigation, fertilizer application, pest management, harvesting and other.

### API contract

All reads and writes use Sanctum and the Farmer role under `/api/v1`. Supply `offset_minutes` from the device so that Laravel determines the local calendar day. The migration `2026_12_08_000002_create_activities` adds an indexed activity table and a restrictive foreign key to its crop cycle.

| Request | Result |
|---|---|
| GET `/activities` | Paginated owned activities. Optional filters are `date`, `status` and `cycle`. Status accepts scheduled, postponed, completed, cancelled or derived overdue. |
| GET `/activities/{id}` | Record with parent IDs, type, planned date, optional description and completion date, state, overdue flag, read-only flag and version. |
| POST `/farms/{farm}/fields/{field}/cycles/{cycle}/activities` | Create after checking all parent relationships. Submit `type`, `planned_date` (YYYY-MM-DD) and optional `description`. |
| PUT `/activities/{id}` | Edit the type, planned date or description. Send the version read by the editor. |
| POST `/activities/{id}/postpone`, `/complete` or `/cancel` | Send the current version, plus a later `planned_date` for postponement. Laravel locks and checks the activity and returns the confirmed state with an incremented version. |
| GET `/activities/reminders` | Current owned, due-today or future scheduled/postponed activities in open cycles. Reconcile the device from this result on session restoration, foreground entry and calendar refresh. |

Invalid input returns 422 with a field key. Ownership is checked for every activity and parent. A stale version, final activity state or closed/archived hierarchy returns 409. The calendar preserves activity history on financial closure. A connected device clears local reminders when it receives the updated projection. Future M11 closure must request that synchronization immediately after success. An offline device must reconnect to learn about a change made elsewhere.

### Vivo acceptance checklist

1. Follow the setup and signed debug APK instructions above. Sign in as a Farmer, open a crop cycle, open its calendar and schedule an activity. Verify the date and filter, then reopen it through the Farmer dashboard calendar.
2. Follow **Reminder permissions** if prompted. Enable app notifications and, on Android versions that require it, **Alarms & reminders** access. If either permission is denied, verify that the confirmed activity still appears after restarting the app and the calendar explains the limitation.
3. Schedule a disposable activity for today after the device's 08:00. Observe one immediate notification. Refresh and relaunch. Check that no duplicate appears. Tap the notification and verify that the correct account and activity open.
4. Before a later day's 08:00, schedule three disposable activities for that date. Leave one scheduled, postpone the second to a later date and cancel the third. At 08:00 local time observe which notifications actually arrive. Complete the postponed activity before its replacement time and verify its reminder is cleared. Record actual times, permission settings, device model and Android version. Pending-alarm inspection alone cannot establish delivery.
5. Repeat the navigation and edit checks in Urdu. Compare dates, status text and direction. Use the existing profile language setting to switch back. Include a redacted screenshot, action sequence, device time and observed outcome in bug reports.

The native integration uses Android AlarmManager through a Flutter method channel. Pending intents use stable activity identities. The receiver reschedules upon boot, time-zone or clock change, and exact-alarm access being granted. The device stores delivery state to suppress a duplicate for the same activity and date. See the [Android AlarmManager reference](https://developer.android.com/reference/android/app/AlarmManager).
