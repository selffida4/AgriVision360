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
