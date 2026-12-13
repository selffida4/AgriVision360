# Stage 7 Admin portal handoff

**Owner language decision.** The Admin interface uses English exclusively. The decision at `519ec83` supersedes bilingual Admin instructions and the 15 Urdu interface references in the preserved package. Category names, article content and user-entered text retain their original languages. Staff select the publication language in an English form. Flutter retains English and Urdu.

The local Stage 7 branch is `feature/stage-7-lean-admin`. The owner-approved input is preserved in `bd77648`, the integrated portal in `1ccbb3f`, and the completed workflows, mobile changes and focused tests in `3d45b98`. The branch descends from the Stage 6 checkpoint `0f8e42c`. The evidence commit follows the implementation. Use `git rev-parse --short HEAD` to identify the exact reviewed checkout.

## Functional coverage

| Layout | Delivered operations | Verification |
|---|---|---|
| S01 · A01 | Prompted first and additional Admin provisioning, phone/email sign-in, forced initial rotation, own password change, controlled lost-credential recovery, sign-out | AT-26, access and integration tests, browser sign-in/rotation, invalid credentials, throttling and expired-session handling |
| S02 · A02 | Four current counts, recent pending reports, shortcuts, empty and unavailable handling | Current MySQL counts and protected role navigation |
| S03 · A03/A04 | Account directory, filters, pagination, masked contacts, suspend/reinstate, direct-phone-assisted recovery for eligible email-less ordinary accounts | Stale revision rejected, tokens revoked, mobile forced change, one-time response, offline uncertainty and withheld credentials |
| S04/S05 · A05/A06 | Pending, resolved, all and moderated targets, three report-target projections, protected images, dismiss/hide/remove/suspend, eligible follow-up reinstatement | AT-19 and AT-22, intake retries, actual MySQL contention and rollback, real harvest reservation and participant cancellation |
| S06/S07 · A09/A10 | Article directory, language-specific draft and preview, review only, review and publish, publish reviewed version, withdraw and retire | Exact-content review, future-date rejection, protected escaped preview, published-edit confirmation, audit and retained review snapshot |
| S08 · A07/A08 | Bilingual category creation/editing within four fixed families, guarded deactivation, reactivation, fixed rules | Live-dependency blocker, inactive history, category options and Flutter selection, immutable unit rules |
| S09 · A11 | Read-only, filterable and paginated audit directory, event detail, safe correction figures, recorded and rejected operation outcomes | Successful decisions, original intake, stale conflict, financial detail allowlist, no duplicate committed outcome |

The requirements matrix links the consolidated layouts to the original FR identifiers. The package records the adopted policies on hiding, removal, suspension, conditional reinstatement, category dependency checks, fixed configuration, reviewed content and credential recovery. [Requirement mapping](../lean-admin/Mockup_Index.md) · [Owner package, section 12](../lean-admin/Stage7_Codex_Prompt.md)

## Routes, storage and permissions

The 26 Admin web routes live under `/admin`. Sign-in is available before authentication. Other routes require an active Admin session. Initial rotation restricts ordinary navigation. Forms include CSRF tokens, and staff POST requests check the session token even for same-origin browser requests. Sensitive responses use private no-store headers. The command-line deployment operator provisions Admins. Ordinary account recovery requires a verified registered phone, eligibility recheck, reason, current revision and confirmation. The temporary credential appears in the response once. The audit stores actor, target and outcome.

| Operation | Inputs and result |
|---|---|
| Account transition | POST to `users/{id}/{action}` with revision, reason and confirmation. Assisted recovery also requires direct verification. Successful account actions return the updated account or the one-time recovery view. |
| Moderation | POST to `reports/{id}/decision` with action, reason, confirmation and state stamp. A separate protected restoration route handles a previously moderated listing. Locks cover report and target. Mutation, immutable decision, audit and recipient notifications commit together. A stale decision returns HTTP 409. |
| Categories | POST to `settings/categories` or its record path with English/Urdu labels. Creation requires family and initial active state. Edits and transitions validate revision. Activation and deactivation require confirmation and reason. |
| Knowledge | POST drafts to `knowledge/{id?}`. Transition routes validate revision, confirmation, review date or reason as applicable. Publication requires a reviewed saved language version. Protected preview renders escaped content. |
| Audit and evidence | GET-only detail for an authorized event or an image belonging to the requested listing report. The audit directory projects approved fields from existing records and separate portal outcomes. |

The four additive migrations introduce moderation state/revisions, report resolution, portal audit events, categories with a legacy-key backfill, knowledge language versions, exact reviewed-content snapshots and rejected-operation metadata. Rejected attempts live separately from original report decisions. Stock, reservations and sales continue to use their existing tables. Restoring a listing preserves owner lifecycle, expiry and ended proposals. Account reinstatement requires fresh sign-in.

The mobile options endpoint exposes active category IDs, family, legacy key and both labels. Listing writes validate category eligibility against their existing type. An omitted ID on a compatible legacy request uses the existing category or the type default. Marketplace notifications are scoped to their recipient. They carry a moderation action, the public-facing report-reason category when available, and an eligible owner-listing or accepted-offer destination. Internal moderation notes and reporter identity stay in the portal. Missing targets retain a readable outcome.

[Admin routes](../../../backend/routes/admin.php) · [Management routes](../../../backend/routes/admin-management.php) · [Migrations](../../../backend/database/migrations) · [Backend and mobile file inventory](../resume.md)

## Verification on 13 December 2026

| Check | Result |
|---|---|
| Laravel 13.45.0, PHP 8.4.28, MySQL 8.4.13 | **PASS** · `php artisan test --filter StageSeven` ran 14 tests with 191 assertions. The final run used the dedicated test schema and the array session driver. |
| MySQL transaction isolation | **PASS** · Two independently started PHP workers contested one locked report with the same state stamp. One committed, the other received a conflict. The test checked the single audit event and recipient notification. An injected audit failure rolled back the account change and report decision. |
| Browser | **PASS** · 120 actual Chromium captures. All nine primary layouts ran in English at 1280 and 390 CSS pixels. Every capture checked the English document language, absence of a locale selector, left-to-right layout and horizontal overflow. Workflows covered offline and stale submissions, one-time recovery, moderation, publication and logout. An English form saved and published an Urdu article and another created a category with labels in both languages. |
| Reference coverage | **85 applicable English references mapped** out of 101 indexed screen/state PNGs. The owner superseded 15 Urdu interface references. S08f applies only if an editable system setting is approved. The separate contact sheet is an overview. The portal uses the project wordmark and native browser controls. The one-time credential is concealed in its saved screenshot. Browser screenshots use isolated test records. |
| Flutter | **PASS** · `flutter analyze --no-pub lib/features/marketplace test/stage_seven_categories_test.dart` and all 3 tests in `flutter test --no-pub test/stage_seven_categories_test.dart`. |
| Android build | **PASS, unsigned** · `flutter build apk --release --no-pub` produced 57,010,088 bytes. Android signature verification reported an unsigned APK. The existing CupertinoIcons font warning appeared during the build. |
| Physical handset and print/save | **NOT RUN** in Stage 7. Browser narrow-layout evidence is available above. Earlier physical verification remains tracked separately. |

[Comparison gallery](gallery.md) · [Machine-readable browser results](browser-results.json) · [Browser runner](browser_review.dart) · [MySQL contention test](../../../backend/tests/Feature/StageSevenAtomicityTest.php)

The APK is at `mobile/build/app/outputs/flutter-apk/app-release.apk`. SHA-256 is `64bed4db44624700c9e7669c5fd7014a06fdfd326fa5efcd8186180f6bdc982a`. It is a local build artifact, outside Git. The release build had no deployment API URL configured. A handset installation needs a signed build configured for a reachable backend. The Admin portal itself opens in a browser.

## Run and verify

1. In `backend`, point Laravel at the intended MySQL schema. Apply the four forward migrations with `php artisan migrate`. The verification used dedicated local schemas `agrivision360_stage7_test` and `agrivision360_stage7_review` on port 33319. The owner's application database was outside both runs.
2. For first or additional staff accounts run `php artisan agrivision:create-admin`. Enter the operator-provided name, registered phone, optional email and initial password at the prompts. Start the server with `php artisan serve --host=127.0.0.1 --port=8377`. Open [Admin sign-in](http://127.0.0.1:8377/admin/login), rotate the initial credential when prompted, and sign in with the new one.
3. For a lost Admin credential, an authorized deployment operator runs `php artisan agrivision:recover-admin` from the backend and enters the registered phone, prompted temporary credential, confirmation and reason. The Admin must rotate it on next sign-in. For deployment use HTTPS, secure session cookies, and disabled debug output.
4. For backend tests use the dedicated test schema and run only the `StageSeven` suite. For the standalone browser run, start Laravel on the review schema at the loopback URL above. From the repository root set the review MySQL environment, `STAGE7_PHP` to the PHP CLI path and `STAGE7_BROWSER` to Chromium or Chrome. Run `dart docs/stage-7/verification/browser_review.dart`. The fixture generator requires the explicitly named loopback review schema and creates synthetic accounts, reports, content and private evidence there.
5. To inspect the delivered source file inventory use `git diff --name-status 0f8e42c..HEAD -- backend mobile`. The owner package and actual runtime captures have separate directories. The public website and mobile Knowledge reader belong to Stage 8.
