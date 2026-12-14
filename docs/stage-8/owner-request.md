# AgriVision360 — Stage 8: Mobile Application Completion, Final Integration and Release Verification

## 1. Objective and authorization

Complete and finalize the AgriVision360 Android application.

Stage 8 is now exclusively the app-completion and final mobile-system verification milestone.

Implement the remaining approved Flutter functionality, integrate the existing backend and Admin Portal, resolve genuine outstanding defects, verify all applicable P1 mobile requirements and prepare the final Android release candidate.

The public information website is explicitly deferred to a separate future milestone.

Do not implement W01–W10.

Do not implement optional P2 functionality.

## 2. Existing baseline and architecture

Continue from the latest local project implementation and preserve existing Git history, database records and approved workflows.

Check the actual Stage 7 handoff and completion status before relying on its functionality. Resolve any missing essential app-facing integrations required for Stage 8, without expanding the Admin Portal.

Read the relevant latest local:

- AGENTS.md.
- README.md.
- Requirements Validation.
- UI/UX Implementation Plan.
- Original complete project briefing.
- Owner-approved product clarifications.
- Stage 1–7 completion and verification reports.
- Existing design-system documentation.

Preserve:

- Flutter and Dart for Android.
- Feature-first MVVM.
- ChangeNotifier and Provider.
- go_router.
- Shared HTTP client and secure token storage.
- Laravel REST API under /api/v1.
- Laravel Sanctum.
- MySQL.
- Existing English-only Blade/Bootstrap Admin Portal.
- English and Urdu mobile interfaces.
- Android API 24 minimum.

Laravel remains authoritative for authorization, financial calculations, quantity management, record lifecycles and recommendations.

Use a focused branch, suggested:

feature/stage-8-app-finalization

Do not initialize another repository or introduce a new frontend/backend framework.

## 3. Revised scope and efficient implementation sequence

Increment A — Implement M38 and M39 and connect published knowledge content.

Increment B — Complete all app-facing backend and Admin integrations.

Increment C — Final application UI/UX consistency, localization and defect resolution.

Increment D — Consolidated functional, security, transaction, compatibility and performance verification.

Increment E — Final Android build, installation, operational setup and completion documentation.

This stage explicitly authorizes the previously deferred mobile verification and necessary regression testing.

Reuse prior valid test evidence where the implementation and test conditions remain applicable.

Run one coordinated final regression campaign and targeted reruns after fixes. Avoid repeated unchanged test campaigns, unnecessary redesign and broad refactoring.

## 4. M38 — Agricultural Knowledge library

Implement Knowledge browsing for authenticated Farmers and Service Providers.

Provide:

- Knowledge entry through existing role navigation.
- Search by article title and supported content criteria.
- Crop filters.
- Topic/category filters.
- Published article cards.
- Article title and category.
- Available language indicators.
- Review metadata where appropriate.
- Paginated or appropriately bounded results.
- Navigation to M39.
- Loading, empty, error, retry and success states.

Use the existing Stage 7 published-content query and Laravel services where available.

Do not create a separate knowledge database or duplicate Admin functionality.

Return only currently published and reviewed content.

Preserve search criteria and scroll position when returning from an article where practical.

Distinguish:

- No published articles.
- No matching search results.
- Requested language unavailable.
- Network or server failure.

Provide clear filter-reset and retry actions.

Validate filters and pagination on Laravel.

Use actual database records. Never hardcode mockup articles or counts.

## 5. M39 — Knowledge article reader

Provide:

- Article title.
- Reviewed article body.
- Crop/topic/category.
- Article language.
- Genuine source/reference.
- Review date.
- Reviewed language choices where available.
- General educational-information explanation.
- Back navigation to M38.

Support readable paragraphs, headings, lists and safe source links using the existing content format.

Reuse safe rendering mechanisms. Do not introduce a complex document reader or unnecessary WebView.

Prevent unsafe HTML, executable scripts and unsafe link schemes.

Only reviewed, currently published language versions may be returned and displayed.

If a requested Urdu version is unavailable, explain its absence and allow an explicitly identified available language version to be read.

Never display untranslated English content as though it were Urdu.

If an article becomes unpublished, retired or inaccessible, return a safe unavailable state and refresh affected list data.

Do not continue presenting withdrawn content as currently published guidance.

Articles must remain general educational information, not individualized diagnosis, guaranteed agricultural advice or automated pesticide prescriptions.

Verify FR-028–029 and UC-19/22.

## 6. Knowledge content and Admin integration

Verify the complete shared content lifecycle:

Admin creates draft -> saves source and review metadata -> reviews eligible language version -> publishes -> article becomes available in the Flutter Knowledge module.

Also verify:

- Unreviewed drafts remain inaccessible.
- Content edits follow the approved review-invalidation policy.
- Unpublished and removed articles are no longer returned as published.
- Reviewed language versions remain correctly isolated.
- Unauthorized article and preview requests are rejected.
- Publication and review actions are audited.

The Admin Portal remains English-only.

The mobile application remains bilingual.

English article content is the P1 priority. Urdu article content is optional and requires genuine review.

Do not generate fake source references, review dates or reviewer identities.

Use isolated fixtures for automated tests. Actual release articles require genuine sources and owner-approved review.

Report missing reviewed release content honestly rather than fabricating publication evidence.

## 7. Complete application integration

Review every applicable mobile screen M01–M39 against the approved requirements and latest owner clarifications.

Do not create a duplicate screen simply because an existing screen requires a correction.

Verify the following functional areas end to end.

### Authentication, profiles and recovery

- Farmer and Service Provider registration.
- Phone/email login.
- Secure session restoration.
- Logout and token revocation.
- Password change.
- Email password recovery with real configured mail delivery.
- Admin-assisted recovery for eligible email-less accounts.
- Mandatory temporary-password replacement.
- Suspended-account restrictions.
- Profile editing and language preferences.
- Contact-visibility preferences.

Retain the actual password reset endpoint and any minimal recovery page needed by the app. Deferring the public website does not defer authentication infrastructure required for the mobile application.

No OTP.

### Farmer agricultural workflow

- Farmer Home.
- Farms and fields.
- Crop cycles.
- Archive and protected deletion rules.
- Activity calendar and reminders.
- Harvest batches and losses.
- Audited corrections.
- Operating budgets.
- Actual and estimated expenses.
- Cost phases.
- Shared-expense allocation.

### Marketplace and Service Provider workflow

- Role-specific listing creation and management.
- Category selection and activation restrictions.
- Listing image upload.
- Crop discovery.
- Search, filters and favourites.
- Contact-visibility enforcement.
- Enquiries.
- Structured crop offers.
- Verbal offer provenance.
- Offer acceptance, cancellation and expiry.
- Listing expiry and availability.
- Notifications and reports.

### Financial and quantity workflow

- Offer comparison.
- Missing-cost handling.
- Complete and incomplete offer groups.
- External and accepted-offer-linked sales.
- Exact multi-batch allocations.
- Linked-sale quantity cap.
- Partial fulfilment and unused reservation release.
- Safe duplicate-sale prevention.
- Sale corrections.
- Selling-cost allocation caps.
- Estimate confirmation.
- Cost-completeness confirmation and invalidation.
- Expense marked Did not occur.
- Crop closure, reopening and reclosure.
- Financial reports and the three approved charts.

### Decision support

Verify the six approved Rules A–F.

Preserve the approved trigger conditions, factual explanations, missing-information disclosures and dismissal behavior.

Do not add machine learning or new recommendation rules.

### Stage 7 app-facing integration

Verify that:

- Account suspension blocks authenticated access and hides listings as approved.
- Reinstatement respects existing account and listing restrictions.
- Revoked tokens remain invalid.
- Listing removal ends outstanding proposals while preserving accepted offers and reservations.
- Moderation notifications reach the correct recipients without duplication.
- Category changes are reflected in applicable mobile forms and filters.
- Assisted recovery works from Admin action through mandatory mobile password replacement.
- Published knowledge content reaches M38/M39.

Keep the Admin Portal lean and English-only.

Do not redesign or expand its functionality.

## 8. Final UI/UX consistency and localization

Retain the established AgriVision360 design system and genuine branding assets.

Review every applicable mobile screen for:

- Consistent typography, colors, spacing and components.
- Readable text and financial values.
- Appropriate touch targets.
- Responsive layouts and scrolling.
- Keyboard behavior.
- Safe navigation and back behavior.
- Clear field-level validation.
- Loading, empty, error and success states.
- Network retry and preservation of entered data where safe.
- Correct handling of expired sessions.
- Server-confirmed writes.
- Duplicate submission prevention.
- Accessibility and reduced-motion behavior.

Verify both English and Urdu across the entire Flutter application.

Use correct Urdu RTL layout and readable mixed-script values, numbers, dates, phone identifiers, currency and units.

Preserve original user-entered text.

Do not translate article content automatically.

Do not remove bilingual category data required by the mobile application.

Do not redesign already satisfactory screens unnecessarily. Fix demonstrated usability, consistency or functional defects.

Remove genuine placeholder controls, unfinished routes and misleading demo behavior.

Do not remove required functionality merely to simplify a screen.

## 9. Financial and inventory integrity

Verify consistent Laravel calculations throughout the application.

Preserve all approved financial and lifecycle policies.

Canonical quantity calculations use kilograms to three decimal places.

1 maund = 40 kg.

PKR amounts use approved exact decimal arithmetic and final display rounding.

Never use binary floating-point arithmetic for authoritative financial calculations.

Remaining quantity derives from harvested quantity minus effective losses, completed sales and active accepted-offer reservations.

Do not count enquiries, proposals, reservations or unsold produce as revenue.

Keep estimated net proceeds, recorded net proceeds, crop-cycle result to date and final crop profit distinct.

Count each eligible expense or crop share only once.

Keep estimates separate from actual expenditure.

Preserve allocation caps and cost-completeness safeguards.

Reopened cycles show result to date until eligible reclosure.

Ensure every dashboard, sale detail, report, recommendation and chart uses consistent authoritative records.

## 10. Final acceptance verification

Create an app-scope requirement and acceptance traceability matrix using the approved source requirements.

Verify every applicable P1 acceptance scenario:

AT-01–AT-16 and AT-18–AT-28.

AT-17 is the optional weather integration test. Mark it NOT APPLICABLE to the current P1 app scope unless that P2 integration was separately approved and delivered.

Include the later owner-approved clarifications not fully represented by the original acceptance IDs.

Use realistic isolated Farmer and Service Provider accounts and authorized Admin test accounts.

Do not use or destructively modify the owner's genuine records.

Test:

- Successful operations.
- Invalid input.
- Unauthorized access.
- Boundary quantities and values.
- Stale-state conflicts.
- Concurrent operations.
- Failed and interrupted requests.
- Retry behavior.
- Persistence after refresh and restart.
- Cross-user data isolation.
- Financial and stock reconciliation.

Run relevant Laravel feature and unit tests.

Run Flutter unit, widget and integration tests.

Use actual MySQL integration tests with separate connections for concurrency-sensitive operations.

Do not substitute SQLite-only tests for MySQL concurrency evidence.

Run Flutter formatting checks and static analysis.

Correct demonstrated in-scope defects and rerun affected tests.

Do not weaken assertions, bypass validation or change approved business rules merely to obtain passing results.

## 11. Outstanding physical-device verification

Complete all previously deferred app-related device checks.

Use the Google Pixel 8 as the approved primary test device where available.

Also verify the owner's Vivo device where available and complete an older or low-end Android device/emulator smoke test.

Preserve API 24 as the minimum supported Android version.

### Activity reminders

Verify genuine scheduled notification delivery, not only successful scheduling.

Test:

- Approved local reminder time.
- Planned activity reminder.
- Rescheduling.
- Completion and cancellation.
- Duplicate prevention.
- Notification-permission denial.
- Navigation from reminder to authorized activity.
- Relevant app/device restart behavior.

Record device, OS, permission state, scheduled time and actual observed outcome.

### Printing and saving

Verify M31 print preview and actual device print/save behavior where supported.

Check readable English and Urdu output, page breaks, financial consistency and handling of cancellation or unavailable print services.

A successful preview alone is not proof of physical print/save.

### Missing devices or services

If a required device, mail service, print service or other external dependency is unavailable, complete all independent checks and report the exact outstanding item and beginner-friendly verification procedure.

Do not claim unavailable physical-device checks passed.

## 12. Performance and reliability

Complete the approved measurable performance verification.

Use an isolated representative dataset containing:

- 200 accounts.
- 1,000 listings.
- 10,000 expenses.

Test ordinary API operations under 50 concurrent users.

Target p95 server response time below 2 seconds for ordinary API operations under the approved conditions.

Document endpoint selection, dataset, hardware, test duration, concurrency, errors and timing results.

Verify dashboard loading within 3 seconds on Pixel 8 under normal conditions.

Do not substitute emulator timing for required physical Pixel 8 evidence without identifying the limitation.

Check pagination, relevant database indexes, unnecessary repeated queries, N+1 queries and application responsiveness.

Financial calculations remain authoritative within the triggering request.

Verify the documented availability target during an applicable hosted evaluation period. Do not claim 99% availability without sufficient observations.

## 13. Security, privacy, backup and data retention

Verify:

- Server-side role and ownership authorization.
- Private Farmer record isolation.
- Contact-visibility enforcement.
- Secure password hashing.
- Rate limiting.
- Revocable token handling.
- Secure device storage.
- HTTPS release configuration.
- Server-side input validation.
- Parameterized queries or ORM.
- Protected Admin actions.
- Safe error responses.
- Auditability without password/token leakage.
- Atomic stock and financial writes.

Review existing account-deletion and anonymization handling against NFR-012.

Retain anonymized financial and audit records where required.

Do not introduce destructive account deletion or invent an unresolved deletion workflow.

If the required operational procedure is absent, document and implement the approved safe procedure after any necessary focused owner clarification.

Set up or verify daily MySQL backups with 30-day retention.

Perform an actual restore into an isolated database or safe recovery environment.

Verify record integrity and necessary referenced file availability.

Document the backup and restore procedure.

Never perform a destructive restore over the owner's active database.

## 14. Android release preparation

Prepare the final app release candidate using the existing Android project configuration.

Verify:

- Correct AgriVision360 application identity.
- Existing application/package identifier.
- Version name and build number.
- Existing app icon and splash branding.
- Android minimum compatibility.
- Required Android permissions.
- Production or approved evaluation API configuration.
- Working HTTPS backend connection.
- Release build configuration.
- Installation and launch.
- Login and representative role workflows.
- Upgrade behavior without unintended local-data loss where applicable.

Do not embed passwords, database credentials, private keys or authentication secrets.

Do not silently change the package identifier or existing signing identity.

Use the approved release-signing procedure and securely maintained credentials.

If release signing or hosting configuration is missing, report the exact required owner action. Do not fabricate production credentials or claim a debug build is a signed production release.

Build the appropriate Android APK.

Use a genuine installed release candidate for final verification wherever feasible.

Do not publish to an app store or deploy to an unapproved hosting environment.

## 15. Website and P2 exclusions

Do not implement:

- W01–W10 public website pages.
- Public homepage or promotional website design.
- Public knowledge web pages.
- Public download website.
- Public privacy or terms pages.
- Scenario simulator.
- Weather integration.
- Community features.
- Additional P2 charts.
- Server-generated PDF/CSV export.
- Push notifications.
- AI chatbot.
- Disease detection.
- Online payments.
- OTP.
- Live chat.
- Separate Buyer accounts.
- Satellite or IoT integrations.

Keep the shared backend ready for the future public website.

Retain app-required recovery endpoints and published-content services.

Do not expose private records while the website is deferred.

Record website requirements and owner-supplied public release content as DEFERRED, not PASS or deleted requirements.

## 16. Final deliverables

Provide:

1. Complete integrated Android application source.
2. Existing Laravel/MySQL backend with all required app integrations.
3. Final release-candidate APK.
4. Tested installation and configuration instructions.
5. Relevant database migrations and safe setup procedure.
6. Updated architecture and project documentation.
7. Complete app-scope requirement traceability matrix.
8. Acceptance, automated and integration test results.
9. English and Urdu device screenshots.
10. Reminder and print/save verification evidence.
11. Performance test report.
12. Backup and restore verification.
13. Security and privacy verification.
14. Beginner-friendly Farmer, Service Provider and relevant Admin testing instructions.
15. Git branch, commit and release-candidate identification.
16. Explicit list of outstanding external blockers, unperformed checks and deferred website/P2 requirements.

Document actual APK filename, version, size, build configuration and checksum.

Do not fabricate evidence.

Use PASS, FAIL, BLOCKED, NOT RUN, NOT APPLICABLE and DEFERRED accurately.

## 17. Definition of done

The Stage 8 app-completion milestone is achieved when every approved app-related P1 feature is implemented and integrated, every applicable screen and action functions, the release candidate builds and installs, and all required available verification has been completed successfully.

No in-scope feature may be intentionally left as a placeholder or incomplete workflow.

Any genuine unresolved external verification or deployment dependency must be explicitly disclosed.

Do not describe the entire original P1 system as complete while its mandatory public website remains deferred.

Report mobile development completion and release readiness separately from whole-project completion.

Start Stage 8 with the existing baseline and M38–M39.

Complete all five increments and stop after the final app completion report.

Do not begin website development or optional P2 enhancements without explicit owner approval.