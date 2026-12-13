# AGENTS.md

These instructions apply across the AgriVision360 project.

## 1. Project overview

AgriVision360 helps Pakistani farmers manage the journey from cultivation to sale. Farmers record farms, fields, crop cycles, activities, expenses, harvests, and completed sales. They publish crop listings, receive offers, and compare estimated proceeds after selling costs. Service Providers advertise machinery and agricultural services and can submit offers on eligible crop listings.

The Android app serves Farmers and Service Providers. A protected web dashboard serves Admins. A public website provides project information and published knowledge articles. Laravel controls which records each user can access.

Use the project briefing, the approved requirements traceability matrix, and the recorded architecture decisions together. The matrix preserves the requirement IDs and records the approved product decisions and conflict resolutions. Ask the owner before implementing any future behavior that depends on an unspecified product decision.

## 2. Approved technology stack

- **Mobile** — Flutter and Dart for Android. Minimum supported version is Android 7.0, API 24. Use Google Pixel 8 as the primary test device and run one older or low-end Android device or emulator smoke pass before release.
- **Flutter architecture** — Feature-first MVVM with `ChangeNotifier` and `provider`, `go_router` for navigation, `http` for REST requests, and secure storage for the session token.
- **Backend** — Laravel REST API under `/api/v1`, with Laravel Sanctum for mobile bearer tokens.
- **Database** — MySQL. Laravel is the only application that accesses it directly.
- **Web** — Laravel Blade and Bootstrap for the protected Admin dashboard and public website. The Stage 7 Admin interface and its tests use English only. Preserve both category labels, language-specific reviewed articles and original user-entered content. The Flutter application supports English and Urdu.
- **Reports** — P1 print-friendly reports are presented in Flutter, with in-app print/save through the device print system. Server-generated PDF and CSV exports are P2. The print package is an implementation choice.

## 3. Flutter coding standards

- Write readable Dart. Use descriptive names, explicit types at layer boundaries, and typed models for API data. Keep raw JSON maps inside the data layer.
- Use `dart format` and run Flutter analysis on Flutter changes. Follow established project conventions when they are consistent with this file.
- Keep widgets focused on layout, display, input, and interaction. Extract a widget when it has a clear responsibility or is reused.
- Localize user-facing copy in English and Urdu. Support right-to-left layout in Urdu, and make role labels, units, and status messages readable in both languages.
- Keep amounts, quantities, and labels together. Distinguish estimates, recorded figures, and final profit. Show missing values explicitly.

## 4. Folder structure and naming

Use this organization as the app is built. Add folders when they have a purpose.

    mobile/
      lib/
        main.dart
        app/                     # Startup, dependencies, routing, session
        core/
          network/              # HTTP client and API failures
          device/               # Secure storage and device reminders
          ui/                   # Shared UI components
        l10n/                   # English and Urdu resources
        features/
          sales/
            presentation/
              sale_form_screen.dart
              sale_form_view_model.dart
              widgets/
            data/
              sales_api.dart
              sales_repository.dart
              sale_dto.dart
            models/
              sale.dart
      test/
      integration_test/

    backend/
      app/
        Http/Controllers/Api/
        Http/Controllers/Admin/
        Http/Controllers/PublicSite/
        Http/Requests/
        Http/Resources/
        Policies/
        Models/
        Services/
        Console/Commands/
      routes/
      resources/views/
      database/migrations/
      tests/Feature/
      tests/Unit/

Use `snake_case` for Dart files and folders, `UpperCamelCase` for Dart types, and `lowerCamelCase` for variables and methods. Use role-based suffixes such as `Screen`, `ViewModel`, `Repository`, and `Api` so a file's purpose is easy to recognize. Keep feature-specific widgets inside their feature and shared widgets in `core/ui/`.

## 5. Architecture rules

Follow the same separation throughout the Flutter app, as required by NFR-10.

1. **Screens and widgets** render state, collect input, and forward actions to a view model.
2. **View models** handle screen state and coordinate operations through repositories.
3. **Repositories** expose typed data and operations, map API results into app models, and refresh affected records after confirmed writes.
4. **API and device services** handle HTTP, response decoding, secure storage, and platform interactions.
5. **Laravel** owns permissions, validation, listing visibility and expiry, stock, sale and expense allocations, recommendations, financial calculations, and closure rules.

In Laravel, use controllers for HTTP handling, form requests for input validation, policies for authorization, resources for response fields, and services for business rules and transactions. Share business logic across mobile endpoints and applicable web views.

Flutter route guards use the confirmed session and role. The shared signed-in destinations are Home, Marketplace, My Listings, Knowledge, and Profile. Farmers also have My Farm. Admin functions stay in the protected Blade dashboard. Laravel checks access to each requested record.

## 6. State management rules

- Use `ChangeNotifier` view models and `provider` consistently. Keep session, role, and locale at app scope. Keep filters, pagination, form drafts, and submission state with the relevant screen or feature.
- Render loading, empty, error, and success states for data screens. During a refresh, preserve the user's context. Ignore results from superseded searches.
- Keep form input on recoverable errors and prevent repeated taps from submitting the same in-flight action.
- Apply authoritative changes after Laravel confirms them. Refresh related records after a confirmed write, particularly after accepting an offer, recording a sale, or closing a crop cycle.
- Use a stable identifier for each local activity reminder. Schedule it at 08:00 on the planned date in the device's local time zone. Update or cancel it when an activity changes. Activities remain available in the app when notification permission is denied.

## 7. API integration rules

- Use HTTPS and the shared HTTP client for `/api/v1`. Attach the Sanctum bearer token to protected requests. Use JSON for normal data and authenticated multipart requests for listing images.
- Send and receive **all money and measured quantities as decimal strings**, with currency or units where applicable. Avoid floating-point conversion for values used in business calculations. Laravel performs exact calculations and returns the confirmed figures.
- Preserve original crop units. Use the fixed conversion of 1 maund = 40 kg. Use PKR for monetary values.
- Use typed request and response models. Keep pagination metadata for list screens and map server field errors to the corresponding inputs, including individual allocation rows.
- Require an idempotency key for sale recording. Reuse the same key when retrying the same unconfirmed submission. Laravel returns the original sale for a duplicate submission and rejects reuse of the key with a different payload.

## 8. Error handling standards

- Show field-level validation errors next to the affected fields. Laravel validation is authoritative. Flutter may provide immediate input feedback.
- Handle validation, expired sessions, denied access, stale-record conflicts, and network failures as distinct cases. Use plain, localized messages and preserve the user's place where possible.
- For a stock or status conflict, refresh the affected record and explain what changed.
- A sale timeout has an unknown outcome. Keep the draft and idempotency key, and allow a safe retry. Show success only when Laravel confirms the sale.
- Use one generic login error for invalid credentials. If session restoration cannot reach the server, show a retry state. Show Login when no token exists or Laravel confirms that the session is invalid.
- Keep technical diagnostics out of user-facing messages. Keep credentials, tokens, and private data out of logs.

## 9. Security requirements

- Support sign-in by phone number or email. Phone is mandatory on every account and email is optional. Public registration creates only Farmer or Service Provider accounts.
- Store passwords as bcrypt hashes. Rate-limit registration, login, and recovery. Use single-use, time-limited email reset links when email is available. For email-less accounts, the Admin contacts the user directly to verify the registered phone and generates a temporary password. Require a password change at first sign-in. Audit the reset and the Admin actor. No OTP.
- Keep mobile bearer tokens in secure device storage. Restore the session on app launch and verify it with Laravel. Revoke tokens on logout, password change, and account suspension.
- Enforce role, ownership, record visibility, and permitted actions on the server. Hiding a button or guarding a Flutter route is a presentation control.
- Keep private farmer records and crop listings off the public website. Contact settings are Hidden by default, Deal contacts for signed-in users with an enquiry or offer on the owner's listing, and All signed-in users. Never expose account contacts publicly. Restrict access to images attached to restricted listings.
- Protect Admin routes and provision Admins through the controlled procedure. Keep privileged actions, moderation decisions, and important financial corrections traceable in the audit log.
- On a report, Admin may dismiss without action, hide/remove a listing, suspend an account, or reinstate a suspended account or hidden/removed listing. Audit every decision and action with its reason. Removal ends proposed offers and shows the reason to both parties. Accepted offers remain in place and both parties are notified. Suspension revokes tokens and hides listings while preserving recorded history. There is no separate listing approve/reject workflow.
- Validate listing image count, type, and size on the server. Allow up to five JPG, PNG, or WebP images, each at most 2 MB.

## 10. Testing requirements

Use the approved traceability matrix and acceptance checks to decide what to verify.

- **Flutter unit tests** cover view model states, response mapping, validation handling, and session behavior.
- **Flutter widget and integration tests** cover role navigation, English and Urdu layouts, field errors, reminder updates, and representative Farmer and Service Provider workflows.
- **Laravel tests** cover role and ownership checks, public-route privacy, listing and offer transitions, decimal calculations, expense allocation, and crop closure.
- **MySQL integration tests** cover concurrent offer acceptance, competing stock changes, sale retries, and atomic multi-batch sales and expense allocations.
- Verify the approved worked financial examples exactly. Include missing costs, unrounded offer ranking, and ties.
- Seed 200 accounts, 1,000 listings and 10,000 expenses for the performance test. Run 50 concurrent users performing ordinary operations and verify ordinary server API p95 below 2 seconds. Verify role dashboard load within 3 seconds on Pixel 8 under normal conditions. Record conditions and results.
- Back up the database daily, retain backups for 30 days, and test a restore before final submission. On account deletion, anonymise personal data and retain anonymised financial records and audit entries.

## 11. Documentation guidelines

- Reference the approved requirement IDs and acceptance checks when documenting a change.
- Document API changes with request fields, response fields, permissions, validation, and failure behavior. Show units and decimal strings in examples.
- Document migrations that change data relationships or affect existing records. Explain transaction boundaries and how retryable writes avoid duplicate effects.
- Record approved decisions in the project documentation. Keep unresolved questions open until the project owner answers them.
- Update the relevant setup or testing instructions when a change affects how the project is run or verified. Keep explanations clear enough for a teammate to follow.

## 12. Scope and approval boundaries

- Keep P1 ahead of P2 and stretch work. The three P1 charts are expenses by cost phase, planned budget versus actual spend, and harvested, sold, and remaining quantity. Use Laravel's confirmed figures. Server-generated PDF and CSV exports and enhanced charts are P2.
- Display the advertised quantity and current remaining quantity separately. The advertised amount cannot exceed remaining stock at first publication or on quantity edits. Later stock changes do not rewrite it. An eligible proposal may exceed current remaining stock and reserves none. Accept only on active or partially available listings when remaining stock covers the full offer. A manual verbal offer is never accepted in-app.
- At zero remaining stock, mark the listing unavailable and block enquiries, new proposals and acceptance. Cancellation or correction may restore it unless closed or expired. Expiry runs 30 days from first activation and does not reset on pause/resume. Closing, expiry or removal ends outstanding proposals. Before a linked sale, either party may cancel an accepted offer, releasing stock and notifying the other party.
- A linked sale can fulfil part of an accepted offer and draw from multiple eligible harvests. Record actual sold quantities, complete the offer, and release the unused reservation in one transaction. Any later purchase of the balance needs a new offer.
- Split shared expenses across crops first. Sales draw selling costs only from their own crop's share. Apply the original expense cap to crop shares and each crop-share cap to its sale allocations. Never add crop shares and sale allocations together under one cap. Count the crop share once and keep unknown costs visible and incomplete.
- In-app offer validity is at most 24 hours from submission, with a shorter option for the Service Provider. Manual verbal offers have a fixed 24-hour validity from recording.
- Comparison is optional and reserves no stock. The Farmer can accept an eligible offer directly or after comparison. Acceptance reserves stock.
- Rank complete offers by unrounded total estimated net proceeds at actual offered quantities. Show estimated net proceeds per maund alongside the total. Show offers with missing costs separately and unranked, with missing costs and maximum possible net proceeds. Label the comparison incomplete.
- Show final profit after crop closure. Require harvesting to be complete, confirmation that sales and expenses are recorded, no active listings or pending accepted offers for the cycle, and confirmation that unsold stock is excluded from final profit.
- To change an expense, sale or quantity record on a closed cycle, the Farmer must reopen it, then correct and reclose it. Audit the reopening and show result to date until reclosure. A closed cycle's draft or paused listings cannot be published or resumed without reopening.
- Follow the approved in-app notification event map in the traceability matrix. Notify the owner of any listing that receives an enquiry. Keep activity reminders local to the device.
- Use clearly marked placeholders for the public Privacy Policy, Terms and Conditions, Contact and Download App pages until the owner supplies and approves the final content.
- Version 1 excludes a separate Buyer account, OTP, live chat, payment processing, and guaranteed sales or bookings. Follow the full exclusion list in the approved briefing.
- Get project-owner approval before changing the stack, package choices, module scope or priority, role permissions, stock and financial rules, approved workflows, or acceptance criteria. Ask before selecting an unresolved policy, integration, or technology.
