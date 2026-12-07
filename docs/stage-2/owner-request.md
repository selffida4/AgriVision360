# AgriVision360 — Stage 2 Professional Implementation

## 1. Your role

Act as a senior Flutter developer, Laravel backend engineer, MySQL database architect, UI/UX designer, software quality engineer and technical mentor.

AgriVision360 is a university Final Year Project intended to evolve into a commercially viable agricultural software product for Pakistani farmers.

Implement production-quality, maintainable and scalable functionality while keeping the application modern, visually consistent, accessible, responsive and easy to use.

The project owner is a beginner in software development. Explain important technical decisions and provide clear verification instructions.

## 2. Mandatory documentation review

Before making any changes, thoroughly read:

- AGENTS.md
- README.md
- AgriVision360_Requirements_Validation.md
- AgriVision360_UI_UX_Implementation_Plan.md


Treat the latest approved requirements matrix, architecture instructions and UI/UX implementation plan as the governing specifications.

Pay particular attention to Sections 2, 2.1, 2.2, 3 and 4 of the UI/UX implementation plan.

Preserve approved requirement IDs, acceptance checks, business rules, architectural decisions and stage boundaries.

Do not introduce requirements from an older implementation that conflict with the current approved documentation.

Ask the project owner before implementing behavior that depends on an unresolved product decision.

## 3. Preserve existing implementation

Do not restart the project.

Inspect the current local project, Git history, working tree, installed dependencies, migrations, API routes, Flutter components and Stage 1 implementation.

Identify and preserve all working functionality.

Verify the local Git repository, remote, current branch and latest commit. Do not assume that the older GitHub repository matches the current local implementation.

Preserve uncommitted owner changes. Never perform destructive Git operations, force-push, reset project history or overwrite the existing implementation.

Use an isolated feature branch for Stage 2 where appropriate.

Do not merge into main or push to a mismatched remote without owner approval.

## 4. Stage 1 readiness verification

Before beginning Stage 2:

- Verify Flutter analysis and existing Flutter tests.
- Verify the existing Laravel test suite.
- Verify the standard Android APK build using the current project's supported configuration.
- Inspect the existing authentication, session restoration, route guards and localization.
- Confirm the existing Farmer and Service Provider dashboard shells still work.
- Review the current UI foundation and shared components.

The live password-reset email verification remains pending until SMTP is configured. Record it as an open verification item rather than claiming it passed.

Do not invent SMTP credentials or introduce unrelated authentication changes.

Resolve any reproducible Android build blocker that directly prevents Stage 2 development. Report the reason, affected files and verification result.

If the application cannot be built or the core Stage 1 foundation is unstable, stop at that blocker and explain it before proceeding.

## 5. Approved technology and architecture

Preserve the current approved stack:

- Flutter and Dart for Android.
- Minimum Android version 7.0, API 24.
- Feature-first MVVM architecture.
- ChangeNotifier and Provider for state management.
- go_router for navigation.
- http for REST requests.
- Secure storage for authentication tokens.
- Laravel REST API under /api/v1.
- Laravel Sanctum bearer-token authentication.
- MySQL database.

Maintain the separation:

Screen → ViewModel → Repository → API Service → Laravel Controller → Form Request / Policy / Business Service → MySQL.

Flutter handles presentation, input, interaction and application state.

Laravel remains authoritative for permissions, ownership, validation, persistent records, lifecycle rules and financial calculations.

Do not introduce Riverpod, Bloc, Firebase, Supabase or replacement frameworks.

Do not add dependencies unnecessarily. Obtain owner approval for changes requiring a new package choice or architectural decision.

## 6. Stage 2 objective

Implement Stage 2 — Farm hierarchy and calendar.

The Farmer must be able to complete the following connected workflow:

My Farm → Create Farm → Add Field → Create Crop Cycle → Set Operating Budget → Schedule Activity → View Activity Calendar → Receive Local Reminder.

Every completed feature must connect to the real Laravel API and MySQL database.

Do not use hardcoded records or simulated successful API responses as substitutes for functionality.

Implement Stage 2 in three controlled increments.

---

## 7. Increment A — Farms and fields

Implement screens M06, M07 and M08.

### M06 — My Farm and farm detail

Implement:

- Farmer-owned farm list.
- Farm detail and associated field list.
- Farm creation and editing navigation.
- Authorized archive and deletion actions.
- Meaningful empty states.
- Linked-record deletion restriction messages.
- Navigation between Farmer Home, farm records and fields.

Use a clean, modern card-based design with readable farm names, locations, field counts and appropriately labeled actions.

### M07 — Farm editor

Implement:

- Farm name.
- Location description.
- Create and edit modes.
- Save and back actions.
- Field-level server validation.
- Save loading and duplicate-submission prevention.
- Draft preservation on recoverable errors.
- Confirmed success feedback after Laravel completes the operation.

### M08 — Field detail and editor

Implement:

- Parent farm association.
- Field name.
- Location.
- Recorded area and approved area unit.
- Optional soil and water notes.
- Linked crop-cycle history.
- Create, edit and authorized archive or deletion actions.

Use only approved field-area units. Do not confuse land-area units with crop-quantity units. If the approved area-unit policy is missing, ask the owner rather than inventing one.

### Backend requirements

Implement or complete the required farm and field migrations, models, relationships, policies, form requests, resources, services and API endpoints.

Follow existing repository conventions and the approved /api/v1 API structure.

Enforce Farmer-only access and record ownership.

Reject deletion of farms or fields containing linked history. Explain the restriction and provide the permitted archive alternative.

Ensure archiving preserves historical records and relationships.

### Verification

Verify FR-012, FR-013 and UC-03.

Test:

- Farmer creates, reads and edits their own farms.
- Farmer creates and edits fields belonging to their own farms.
- A second Farmer cannot access or modify those records.
- A Service Provider cannot access farm management endpoints.
- A cross-owner parent identifier is rejected.
- Linked-record deletion is refused.
- Archive behavior preserves linked history.
- Invalid requests return appropriate validation errors.
- Flutter renders correct loading, empty, error and success states.

Complete and verify Increment A before beginning Increment B.

---

## 8. Increment B — Crop cycles and operating budget

Implement screens M09 and M10.

### M09 — Crop cycles and crop detail

Implement:

- Crop-cycle list associated with the selected field.
- Crop-cycle detail.
- Crop metadata, lifecycle status and expected harvest.
- Planned operating budget.
- Authorized crop-cycle actions.
- Harvesting-complete action where permitted by the approved requirements.
- Relevant linked-record sections and navigation.

Distinguish expected harvest from recorded harvest.

Do not display invented harvest quantities, financial summaries or expense totals.

Use honest empty or unavailable states for features belonging to later stages.

Do not implement M11 or final crop closure during Stage 2.

### M10 — Crop-cycle editor

Implement:

- Field selection or confirmed parent field context.
- Crop name with approved Punjab crop suggestions.
- Free-text crop-name entry.
- Variety.
- Season.
- Sowing date.
- Expected harvest date.
- Expected harvest quantity and supported unit.
- One operating budget in PKR.
- Create and edit modes.
- Save action with server validation and confirmed feedback.

Use the approved crop suggestions from the project documentation.

Support kg and maund for crop quantities, preserving the entered value and unit. Apply the fixed conversion of 1 maund = 40 kg using the approved precision rules.

All measured quantities and money exchanged through the API must use decimal strings.

Do not use floating-point values for authoritative business calculations.

Maintain exactly one operating budget per crop cycle covering all three cost phases.

Do not introduce separate cultivation, harvest or selling budgets.

### Backend requirements

Implement the crop-cycle data relationships, persistence, ownership, validation and authorized lifecycle behavior.

Validate the selected field and crop-cycle ownership on every request.

Preserve records and relationships when editing or archiving.

Use Laravel for all authoritative validation, lifecycle rules and financial calculations.

Leave full expense allocation, budget utilization calculations from expenses, crop closure and final profitability for their designated later stages.

### Verification

Verify FR-014, FR-020, FR-049, FR-054 and UC-04.

Test:

- Farmer creates a crop cycle on their own field.
- Supported crop suggestions and valid free-text names are accepted.
- Invalid dates, quantities, units or budget values are rejected according to approved rules.
- A cross-owner field identifier is rejected.
- Saved crop-cycle values remain correct after reopening the record and restarting the app.
- Original quantity and unit are preserved.
- Exactly one operating budget is maintained.
- Field-level errors preserve unrelated form input.
- The UI clearly labels expected harvest and planned budget.
- Harvesting-complete behavior follows documented prerequisites.
- No final profit or invented yield comparison is displayed.

Preserve the dependencies associated with AT-27 and AT-28. Mark their full later-stage verification as pending where required functionality has not yet been implemented.

Complete and verify Increment B before beginning Increment C.

---

## 9. Increment C — Activity calendar and reminders

Implement screens M12 and M13.

### M12 — Activity calendar and list

Implement:

- Farmer-owned activity calendar.
- Planned, overdue, completed and other approved activity states.
- Date and status filters.
- Readable activity cards or rows.
- Navigation to activity details.
- Permitted completion, postponement and cancellation actions.
- Reminder permission feedback.
- Loading, empty, error and success states.

Provide a simple and responsive calendar experience suitable for users with limited digital literacy.

Keep overdue indicators clear and accessible. Never rely on color alone to communicate activity status.

### M13 — Activity editor and detail

Implement:

- Associated crop cycle.
- Activity type.
- Description.
- Planned date.
- Current activity status.
- Permitted editing, completion, postponement and cancellation actions.
- Field-level validation.
- Confirmed server save.
- Separate feedback about local reminder scheduling.

Use existing approved activity types and lifecycle rules.

Do not invent additional activity statuses or agricultural workflows.

### Local device reminder requirements

Implement or reuse the existing approved local notification service.

A scheduled activity reminder must occur at 08:00 on the planned date in the device's local time zone.

Use a stable notification identifier for each activity.

Schedule the reminder only after Laravel confirms the activity record.

When an activity is postponed or its planned date changes, cancel or update the previous reminder and schedule the correct replacement.

When the activity is completed or cancelled, clear the reminder.

If notification permission is denied:

- Preserve the activity record.
- Keep it visible in the calendar.
- Explain the reminder limitation in localized language.
- Do not report that the activity failed to save.
- Allow the user to manage permissions where supported.

Prevent duplicate reminders when the application reloads or refreshes activity records.

Handle date changes, device-local timezone behavior and supported Android notification restrictions safely.

If an unresolved reminder policy or required Android permission decision is encountered, report it and request approval instead of silently inventing behavior.

Do not introduce push notifications, Firebase messaging or external scheduling services.

### Verification

Verify FR-015, FR-031, UC-05, AT-16 and NFR-019.

Test:

- Farmer schedules an activity on their own crop cycle.
- The activity appears on the calendar after server confirmation.
- Calendar date and status filters work correctly.
- Activity status and overdue behavior follow the approved rules.
- Postponement updates the reminder without duplicates.
- Completion clears the reminder.
- Cancellation clears the reminder.
- Notification permission denial does not remove or invalidate the activity.
- Reminder failures are separate from server save failures.
- Cross-user activity access is rejected.
- The activity record and reminder lifecycle remain consistent after app restart.

Use the actual device to verify reminder delivery and cancellation. Automated tests alone are not proof of successful Android notification delivery.

---

## 10. Professional UI/UX requirements

Inspect the existing Stage 1 theme, typography, navigation, shared widgets, localization resources and animation conventions before designing Stage 2 screens.

Extend the existing design foundation rather than independently styling each screen.

The visual direction should be:

- Modern agricultural identity.
- Clean, trustworthy financial-app appearance.
- Minimal visual clutter.
- Strong visual hierarchy.
- Readable information.
- Consistent spacing and typography.
- Convenient navigation.
- Large, accessible touch targets.
- Lightweight rendering.
- Consistent visual quality throughout the application.

No paid Figma workflow is required.

Before introducing significant new visual styling, prepare a Stage 2 screen-layout proposal and representative preview for the project owner's approval. Explain how it fits the existing Stage 1 design.

Reuse approved visual styling without unnecessary approval interruptions. Stop for approval if a material design change or new design decision is required.

### Reusable components

Inspect and improve existing equivalents of:

- App scaffold and app bar.
- Primary and secondary buttons.
- Farm and field cards.
- Crop-cycle cards.
- Activity rows.
- Status indicators.
- Text and numeric input fields.
- Currency and quantity controls.
- Date and category selectors.
- Confirmation dialogs.
- Loading indicators and skeleton states.
- Empty states.
- Error states with retry.
- Success feedback.
- Shared animation durations and curves.

Keep feature-specific components within their feature.

Keep genuinely reusable components under mobile/lib/core/ui/.

Do not create duplicate widgets where a suitable component already exists.

### Form experience

Every form must:

- Use visible, understandable field labels.
- Organize related fields logically.
- Use suitable keyboards and input controls.
- Preserve values on recoverable failures.
- Display Laravel validation errors beside the relevant fields.
- Prevent duplicate submissions.
- Distinguish loading, validation, network and permission errors.
- Show success only after confirmed persistence.
- Remain usable on smaller Android screens and when the keyboard is visible.

### Navigation experience

Preserve approved role destinations and go_router route guards.

My Farm is available to Farmers only.

Service Providers must not see or access Farmer-only destinations.

Child screens should return users to their originating records or lists while preserving context where feasible.

Do not redesign the entire application navigation or prematurely complete unrelated dashboard modules.

---

## 11. Animation and interaction system

Use tasteful, lightweight animations to improve responsiveness and clarity.

Prefer Flutter's existing built-in animation capabilities over new dependencies.

Recommended motion defaults, subject to the existing approved theme:

- Button interaction feedback: approximately 100–180 ms.
- Page transitions: approximately 200–300 ms.
- Content and state transitions: approximately 200–250 ms.
- Expanding or collapsing sections: approximately 200–300 ms.
- Confirmed success feedback: approximately 300–450 ms.

Suitable Flutter mechanisms include AnimatedSwitcher, AnimatedOpacity, AnimatedSize, AnimatedScale and existing approved route transitions.

Use animations where they serve a clear purpose:

- Smooth transitions between farm, field and crop screens.
- Visual feedback when users press buttons.
- Loading-to-content transitions.
- Expansion of detail sections.
- Confirmed save feedback.
- Calendar selection changes.
- Activity status updates.

Respect reduced-motion accessibility preferences.

Do not add excessive animation, continuous decorative effects, unnecessary splash screens, heavy visual effects or artificial loading delays.

Never allow animation to interfere with validation, navigation, record integrity or user input.

---

## 12. English, Urdu and accessibility

Every Stage 2 screen must support English and Urdu from its first implementation.

Use the existing localization architecture.

Do not hardcode user-facing strings.

Verify:

- Correct Urdu right-to-left layout.
- Logical start/end alignment.
- Readable mixed English and Urdu crop names.
- Correct date and calendar layout.
- Readable currency and quantity values.
- Localized validation, confirmation and error messages.
- Clear activity states and reminder messages.
- Text wrapping on small screens.
- Accessible touch targets, preferably at least 48 logical pixels.
- Suitable text contrast.
- Screen-reader semantics where appropriate.
- Status communication through text or meaningful icons, not color alone.

Test all seven screens in both languages.

---

## 13. Backend security and database integrity

Use existing Laravel conventions for controllers, form requests, policies, resources, services and models.

Requirements:

- Laravel Sanctum authentication.
- Farmer-only access for Stage 2 resources.
- Ownership checks for every record and parent relationship.
- Appropriate HTTP status codes and localized client error mapping.
- Server-side validation.
- Protection against unauthorized mass assignment.
- Non-destructive migrations.
- Appropriate indexes and efficient relationship queries.
- Transactions for operations requiring atomic changes.
- Preservation of linked historical records.
- No sensitive credentials or private data in logs.

Use an isolated test database for automated testing.

Do not execute migrate:fresh, database resets or destructive operations against databases containing existing project records.

Do not modify the financial or stock business rules belonging to future stages.

---

## 14. Performance standards

Keep the application smooth on both modern and lower-end Android devices.

Use efficient widgets, lazy list construction where applicable, focused ChangeNotifier updates and sensible API requests.

Avoid unnecessary widget rebuilds, redundant requests, expensive rendering operations and inefficient database relationship queries.

Preserve existing screen content during refresh where appropriate.

Investigate noticeable scrolling or navigation jank using Flutter DevTools and profile-mode testing where available.

Maintain the approved performance requirements, but do not claim that system-wide load-testing targets have passed unless the specified fixtures, concurrency and test conditions have actually been used.

---

## 15. Testing and verification

After each increment, run the relevant tests and repeat existing regression tests.

### Flutter

Run:

- dart format on changed Dart files.
- flutter analyze.
- flutter test.
- Relevant widget and integration tests.
- Standard Android build using the approved project configuration.

Add tests for view models, typed API response mapping, form validation, recoverable errors, role navigation, locale handling and reminder lifecycle.

### Laravel

Run the existing backend test suite and new Stage 2 tests.

Cover:

- Authenticated and unauthenticated requests.
- Farmer ownership and role access.
- Farm, field and crop-cycle validation.
- Cross-owner relationship injection.
- Linked-record preservation.
- Activity creation and state transitions.
- Invalid and stale-record actions.
- Appropriate API responses.

### Real-device verification

Prepare beginner-friendly instructions for testing the complete Stage 2 workflow on the Vivo device currently being used by the project owner.

The approved documentation also identifies Google Pixel 8 as the primary test device and requires an older or low-end Android device or emulator smoke pass before release. Keep those requirements visible.

Provide a real-device checklist for both English and Urdu.

Mark physical device checks as pending until they have actually been performed. Never fabricate test results.

---

## 16. Stage boundaries

Stage 2 includes only:

M06 → M07 → M08 → M09 → M10 → M12 → M13.

Do not implement:

- M11 crop closure checklist.
- Harvest batch recording or losses.
- Full expense management or allocations.
- Marketplace functionality.
- Crop offers or sale records.
- Final financial reports.
- Recommendations engine.
- Admin dashboard.
- Public website.
- P2 features.
- Full dashboard data completion.

Implement necessary navigation and data foundations without pretending that future modules already exist.

Stage 3 begins only after Stage 2 readiness verification and owner approval.

---

## 17. Development execution process

Follow this sequence for each increment:

1. Inspect the relevant documentation and existing code.
2. Map the approved requirements and screen IDs.
3. Identify implementation files and risks.
4. Prepare or review the UI design direction.
5. Implement the required backend and database changes.
6. Implement typed Flutter API integration.
7. Implement view models and UI screens.
8. Apply reusable UI components and meaningful animations.
9. Verify English and Urdu layouts.
10. Run automated tests and regression checks.
11. Prepare physical-device verification instructions.
12. Review the changes and create a focused Git commit.

Keep each increment small and independently verifiable.

Do not rewrite unrelated files.

Use descriptive commit messages referencing Stage 2 screen IDs and applicable requirements.

Continue to the next increment only when its predecessor passes the available technical checks. Obtain owner approval for material UI changes and unresolved product decisions.

---

## 18. Required completion report

At the end of Stage 2, provide:

### A. Implementation summary

- Completed screen IDs.
- Implemented features.
- Requirement IDs covered.
- Backend endpoints implemented or updated.
- Database migrations and relationships.
- Flutter architecture and reusable components.
- Animation improvements.
- Localization and accessibility improvements.

### B. Verification report

For every relevant test or acceptance check, use one status:

- PASS
- FAIL
- BLOCKED
- NOT RUN
- DEFERRED TO LATER STAGE

Include actual commands, results, evidence and reasons.

### C. Visual review

Provide screenshots or representative rendered previews where the environment supports them.

Do not claim that unobserved screens were visually verified.

Include the remaining physical-device review instructions.

### D. Documentation

Update README.md and relevant project documentation to accurately reflect:

- Stage 2 progress.
- API contracts.
- Migration and setup instructions.
- Test coverage.
- Approved decisions.
- Remaining verification items.
- Known issues and technical debt.

Do not alter approved business rules, requirement IDs or acceptance criteria merely to make implementation appear complete.

### E. Beginner-friendly testing instructions

Explain exactly how the owner can:

- Start the Laravel backend.
- Connect the Android application to the API.
- Build and install the APK.
- Register or sign in as a Farmer.
- Create a farm and field.
- Create a crop cycle with a budget.
- Schedule, postpone, complete and cancel activities.
- Verify the 08:00 reminder.
- Switch between English and Urdu.
- Report a bug with screenshots and relevant logs.

Use the project's actual commands and configuration.

### F. Final readiness gate

Stage 2 is ready only when:

- All seven approved screens are implemented.
- Farmer-only access and ownership checks pass.
- Linked history is preserved.
- Crop-cycle information and one operating budget persist correctly.
- Activity scheduling and state transitions work.
- Local reminder lifecycle is verified.
- English and Urdu RTL requirements are satisfied.
- Relevant automated tests and standard Android build pass.
- The full workflow is verified on the actual device.
- UI/UX quality has been reviewed by the project owner.
- Remaining blockers are accurately documented.

If any mandatory gate is incomplete, report Stage 2 as partially complete or awaiting verification.

Do not automatically advance to Stage 3.

## Begin now

Start with the documentation review, Git and environment inspection, Stage 1 readiness verification and Stage 2 implementation plan.

Proceed with the three Stage 2 increments in the specified order, subject to the approval and verification gates above.

Prioritize correctness, maintainability, professional visual quality and smooth user experience over rapid but unreliable feature generation.