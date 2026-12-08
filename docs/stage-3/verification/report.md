# Stage 3 verification · 9 December 2026

All four increments are implemented on `feature/stage-3-harvest-expenses`, based on Stage 2 commit `ec16a33`. The plan and owner references are at `8ae4bb3`, harvest recording at `0c84ed0`, losses at `a1b56bd`, expenses and budgets at `9a586d3`, and shared crop expenses at `a9ddd28`. The [implementation record](../implementation.md) describes each increment. Final acceptance awaits handset testing and owner review.

## Requirement and evidence matrix

| Screen | Requirements and checks | Verified outcome | Technical status |
|---|---|---|---|
| M14, M15 | FR-016/017/049/051, UC-07, AT-07/15 | Preserve the entered unit, convert at 40 kg per maund, persist dated batches, enforce ownership and refresh balances. | PASS for Stage 3 quantity recording. Later stock movements remain deferred. |
| M16 | FR-016/017/051, AT-12/15 | Positive losses reduce stock. Oversized losses fail. Audited correction and full reversal preserve history. A competing write cannot consume unavailable stock. | PASS for batch stock and correction. |
| M26, M27 | FR-018/020/049/051/052, UC-06, AT-12/28 | Group actuals by the saved phase, preserve estimates separately, confirm the same row, recalculate utilization and overrun. AT-28 with actual expenses gives Rs 120,000 spent, Rs 80,000 remaining and 60% utilization. | PASS for AT-28 and Stage 3 expense corrections. |
| M32 | FR-018/019/020, BR-019, AT-11/23 | A Rs 15,000 cost with Rs 9,000 and Rs 4,000 shares leaves Rs 2,000 unapplied. In shared mode each crop recognizes only its own actual share. Estimated shares enter actual spending only on confirmation. | PASS for crop shares and unallocated balances. Sale allocation and final reports are DEFERRED. |

## Database and API

The four migrations dated 2026-12-08, numbered 000003 through 000006, add harvests belonging to cycles, losses belonging to harvest batches, expenses with a source cycle and optional activity/harvest links, and expense shares with a receiving cycle. Existing expenses retain their direct status. Exact kg use three decimal places and PKR uses two. Original input units and amounts are retained. [Migrations](../../../backend/database/migrations) · [API routes](../../../backend/routes/api.php) · [contract and sanitized request examples](../technical-plan.md#api-contract).

For a Farmer's owned farm, field and cycle, the API exposes list/detail, create and correct operations for harvests and expenses. Batch loss routes also support an audited reversal. The expense options route supplies valid links and defaults. Confirming an estimate uses `POST …/expenses/{id}/confirm-actual`. Reading or replacing crop shares uses `GET/PUT …/expenses/{id}/crop-shares`. Row errors return indexed field keys with 422. A stale version returns 409. Refreshing allows the Farmer to reconcile the edited draft against the last committed figures. The [captured JSON](review-responses.json) contains the exact read responses used for the populated previews.

## Tests and dynamic data

| Verification | Result |
|---|---|
| PHP 8.4, MySQL 8.4.13, `php artisan test --testsuite=Feature` in backend | PASS · 25 tests, 432 assertions using the disposable schema `agrivision360_stage3_test` on loopback port 33319. Set DB_CONNECTION, DB_HOST, DB_PORT, DB_DATABASE, DB_USERNAME and DB_PASSWORD to the dedicated test instance before running. RefreshDatabase can replace its contents. |
| InnoDB contention and rollback | PASS · A second connection contending with a share change hit lock timeout 1205. A stale retry failed, an amount below committed shares failed, and a valid confirmation recognized the expense once. Injecting failure between share replacement and expense update rolled back both shares and audit. |
| Flutter checks from mobile | PASS · `flutter analyze --no-pub` reported no issues. All 42 tests passed with `flutter test --no-pub`. The opt-in review suite below passed 20 additional cases. |
| Android release assembly | PASS · `flutter build apk --release --no-pub` produced the 52.4 MB APK. Release signing and a deployment HTTPS endpoint are separate from this development build. Flutter emitted its CupertinoIcons font warning. The Stage 3 screens use Material icons. |
| Separate Vivo review build | PASS for packaging · Android build tools verified package `com.agrivision.agrivision360.stage3review`, API 24 minimum, ARM64, and APK Signature Scheme v2. Installation and execution on the handset are pending. |
| Independent read after a MySQL restart | PASS · Authenticated HTTP writes to a separate review schema created two batches totaling 2,451.125 kg and one 90.000 kg loss. After restarting that MySQL instance, SQL returned **2,361.125 kg** remaining. The original actual expense of Rs 5,600.10 had shares of Rs 4,500.10 and Rs 1,000.00. Wheat spent **Rs 54,800.30** including direct expenses. The Rs 10,750.25 estimated expense was excluded. The review token was revoked. |
| Development performance | Ten authenticated local M26 requests on the small review dataset had a median of 222 ms and maximum of 297 ms. MySQL EXPLAIN ANALYZE returned four expense rows in 0.296 ms for the list join and used the unique expense/recipient index for share lookups. These observations cover one client on loopback. Device frame times and the NFR-01 load profile are NOT RUN. |

## Bilingual review

These are Flutter host renders at 390 × 844 logical pixels. The screens consume recorded responses from authenticated Laravel requests to a disposable MySQL database. User-entered names stay in their original script. The review harness uses Tahoma for English and Urdu. The separate loading, empty, validation and offline scenes are controlled test states. Each scene was also exercised at 320 × 640 with 160% text. Vivo screenshots and a handset restart test remain outstanding.

| Screen or state | English | Urdu |
|---|---|---|
| Six-screen overview | [English](overview-en.png) | [Urdu](overview-ur.png) |
| M14 harvest records | [English](M14-en.png) | [Urdu](M14-ur.png) |
| M15 correct harvest | [English](M15-en.png) | [Urdu](M15-ur.png) |
| M16 batch losses | [English](M16-en.png) | [Urdu](M16-ur.png) |
| M26 expenses and budget | [English](M26-en.png) | [Urdu](M26-ur.png) |
| M27 expense editor | [English](M27-en.png) | [Urdu](M27-ur.png) |
| M32 allocate across crops | [English](M32-en.png) | [Urdu](M32-ur.png) |
| Empty | [English](empty-en.png) | [Urdu](empty-ur.png) |
| Loading | [English](loading-en.png) | [Urdu](loading-ur.png) |
| Validation | [English](validation-en.png) | [Urdu](validation-ur.png) |
| Offline | [English](network-error-en.png) | [Urdu](network-error-ur.png) |

To regenerate these individual captures from `mobile` on the review workstation, run:

```powershell
flutter test --no-pub --dart-define=STAGE3_REVIEW_DATA=../docs/stage-3/verification/review-responses.json --dart-define=STAGE3_REVIEW_FONT=C:/Windows/Fonts/tahoma.ttf --dart-define=STAGE3_ICON_FONT=C:/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf test/stage_three_review_test.dart
```

## Vivo walkthrough for the next device session

1. Keep the original app and its reminder in place. If the 9 December planting notification is visible, record the original package, time and date before interacting with it. A pending alarm alone does not prove delivery.
2. Start Laravel on loopback port 8319 using a dedicated migrated review database. Connect and unlock the Vivo with USB debugging enabled. Check `adb devices`, then run `adb reverse tcp:8319 tcp:8319`. Install the separate signed debug review app described in the [resume notes](../resume.md). Register a disposable Farmer or sign into a review account.
3. In My Farm create a farm, a field and two cycles. Set a planned budget on the first cycle. Record a harvest in maunds, then another in kg. Check both batches in M14. In M16 record a loss, correct it, then reverse it. Check the remaining quantity and preserved history after each write.
4. In M27 record an actual expense, select its phase and return to M26. Add a shared estimate, split it between the two crops in M32 and leave some amount unallocated. Confirm that actual spending stays the same. Attempt an amount below the saved shares, then confirm at a valid corrected amount. Inspect both budgets and both expense lists. Reopen the review app and confirm the saved figures persist.
5. Repeat navigation in Urdu, scroll through each form and check field errors, sums, units, back navigation and large text. Capture all six screens in both languages. Disconnect the review API temporarily to test retry, restore it, and verify that the draft or selected record persists. Record device frame timings separately.

## Acceptance still open

- **BLOCKED on handset availability** · Six-screen Vivo verification, including device performance and capture. The owner confirmed the Vivo was unavailable for this run.
- **Pending owner review** · Seven bilingual Stage 2 screens and final Stage 3 visual acceptance. [Stage 2 evidence](../../stage-2/verification/report.md).
- **FR-031 / AT-16 outstanding** · Actual scheduled Vivo delivery at 08:00 local time on 9 December 2026 still needs timestamped device evidence. The owner authorized work on Stage 3 while this remains open.
- **NOT RUN** · Pixel 8 performance at the approved workload and the older/low-end Android release smoke pass.
- **DEFERRED** · Stage 5 handling of estimated selling costs in sale proceeds, and Stage 6 treatment of outstanding estimates at closure and in final profit. Stage 4 requires separate owner authorization.
