# Stage 2 implementation and verification

The Farmer journey starts at My Farm and ends with a saved activity and its device reminder. Increment A implements My Farm, the farm editor, and field detail and editing. The [layout preview](layout-preview.html) uses illustrative data for owner review.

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
| Increment A handset and owner visual review | NOT RUN | Last USB check showed no connected Vivo. The Stage 1 device run covered authentication only. |
| Increment B, Increment C and full Stage 2 acceptance | NOT RUN | Await the preceding increment checkpoint. Full AT-27 and AT-28 are deferred to later stages. |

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
