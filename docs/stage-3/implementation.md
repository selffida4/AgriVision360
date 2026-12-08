# Stage 3 implementation and verification

## Increment A · M14 and M15

**PASS** for the automated checks below on 8 December 2026. The baseline is `ec16a33`; commit `8ae4bb3` records the owner's exception and visual references. The seven-screen bilingual Stage 2 review and FR-031/AT-16 overnight Vivo observation remain outstanding.

M09 opens the harvest overview. Laravel adds a cycle-wide recorded harvest total to the detail response. Each harvest is a batch with an original decimal quantity, unit, canonical kg, date and optional grade and notes. M14 can open a batch, its saved figures and correction history. M15 saves through the scoped repository and reloads confirmed values. Creates carry a per-draft submission key; edits carry a version. The server locks the parent hierarchy and preserves correction history. Closed and archived history is read-only.

The versioned routes use the existing farm/field/cycle prefix followed by `/harvests`. GET lists or reads detail, POST creates and PUT corrects an existing ID. See the [technical plan](technical-plan.md) for the contract. Creation adds a restrictive batch foreign key and a unique cycle/submission key. Correction audit rows store actor, target, old/new values and time in the same transaction.

| Check | Result |
|---|---|
| Laravel `php artisan test --testsuite=Feature`, PHP 8.4 and disposable MySQL 8.4.13 on loopback port 33319 | 15 tests, 254 assertions passed. Includes exact conversion, original units, duplicate write, correction/version, refreshed totals, role, hierarchy and read-only checks. |
| Flutter `flutter analyze --no-pub` and `flutter test --no-pub` | No analyzer issues. All 34 tests passed, including English and Urdu M14 and retry key/decimal preservation. |
| Acceptance scope | FR-016/017/049/051, UC-07 and AT-07/15 harvest foundations. Physical Stage 3 device evidence and later sale/reservation scenarios remain outstanding. |

## Increment B · M16

The original harvest batch owns each dated loss. Record a positive kg/maund amount, correct its amount, or confirm a full reversal. Laravel retains the reversed entry, marks it reversed, records the actor and before/after state, and excludes it from the loss sum. No stock balance is stored. The farm, field, cycle and batch locks protect both competing losses and corrections that reduce the original harvest.

Under the batch path, `GET/POST /losses` reads or creates losses, `PUT /losses/{id}` corrects an entry and `POST /losses/{id}/reverse` requires the current version. Stale, closed or insufficient-stock writes return a conflict. M14 and M16 refresh the confirmed remaining balance. The Farmer can still inspect history on read-only cycles.

**Verification.** The isolated MySQL suite passed 18 tests with 289 assertions. A two-connection InnoDB check observed lock timeout 1205 during a competing write, then a stock conflict on retry after the first loss committed. An injected storage failure rolled back both reversal and audit. The 100-maund harvest and 5-maund loss returned 95 maunds. The Flutter regression suite passed all 36 tests, including the English and Urdu read-only reversal histories.
## Increment C · M26 and M27

M09 links to the cycle's expense overview. M26 receives a whole-cycle actual budget and phase breakdown independently of the expense-list filter. M27 persists a dated expense, its saved phase and any eligible activity/harvest links. The authenticated options response supplies owned cycles, links and category defaults. The Farmer can override a suggestion with any approved phase. Other requires an explicit choice.

Use the cycle's `/expenses` and `/expenses/{id}` endpoints for create, list, detail and correction. `POST /expenses/{id}/confirm-actual` accepts the current version and optional corrected PKR string. Laravel updates the same row, audits the change and returns recalculated budgets. Estimates stay visible separately. The source of actual figures is the Farmer.

**Verification.** MySQL regression suite passed 21 tests with 374 assertions. AT-28 returned Rs 120,000 spent, Rs 80,000 remaining and 60% utilization across all three phases. A separate estimate confirmation produced 102.55% utilization and a Rs 25.50 overrun. Flutter analysis was clean and all 40 tests passed, including AT-28 rendering and phase overrides in both languages.

## Increment D · M32 and shared amounts in M26/M27

The Farmer can mark an expense as shared at entry or allocate an existing direct expense. M32 accepts one exact PKR amount per receiving crop. Saving replaces the submitted expense's complete share set. An empty set leaves the full amount unallocated. M26 identifies the original expense and the amount attributed to the selected crop. Each share inherits the original expense's estimated or actual status.

The additive [share migration](../../backend/database/migrations/2026_12_08_000006_add_crop_expense_shares.php) keeps existing expenses direct and enforces one share per expense and crop. The [allocation service](../../backend/app/Services/ExpenseAllocation.php) locks the owner, then the affected farms, fields, cycles and expense. It checks ownership, read-only status, version and caps, and commits the whole replacement with its audit. The [budget query](../../backend/app/Services/CropBudget.php) counts direct actuals and each recipient's actual share once. Confirmation below the total of saved shares is rejected. A successful confirmation preserves the expense and share relationships.

The [M32 form](../../mobile/lib/features/expenses/presentation/crop_share_screen.dart) maps row errors, retains edited values on conflict and reloads the current version and committed amounts. [Laravel tests](../../backend/tests/Feature/ExpenseTest.php) cover two-connection contention, rollback, corrections and single counting. [Flutter tests](../../mobile/test/expense_test.dart) exercise a rejected allocation, a concurrent change, and a successful retry in both languages.

See the [final technical verification and bilingual previews](verification/report.md) for the requirement matrix, device test instructions, commands, independent data checks and open acceptance items.
