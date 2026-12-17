# Stage 8 mobile verification matrix

This companion to the [approved register](../../AgriVision360_Requirements_Validation.md) and [screen plan](../../AgriVision360_UI_UX_Implementation_Plan.md) preserves all 64 FR, 23 NFR and 28 acceptance IDs. Use the original register for API, table, permission and dependency columns. Numeric screen references in this table use the M01–M39 screen sequence. The original register uses module numbers separately. F denotes Farmer, SP Service Provider, A Admin and V visitor. Visitor access and W01–10 stay deferred even when the register includes V. The Admin interface is English-only.

PASS applies to the named checks and their stated scope. See the [report](report.md) for evidence boundaries, release dependencies and build-specific results. Acceptance rows summarize the tested behavior from the register. They do not certify that every edge case was repeated by a person on every phone.

## Evidence key

The following names refer to test files under [Laravel features](../../backend/tests/Feature), [Flutter](../../mobile/test), or the linked device and operations records.

- Auth covers StageOneAuthTest and stage_one_session_test. Admin covers StageSevenAccess, Atomicity, Operations and Integration and the [Admin review](../stage-7/verification/report.md).
- Farm covers FarmHierarchy and CropPlanning. Activities covers ActivitiesTest and activities_test. Navigation includes farm_navigation, stage_two_visual and the session tests.
- Market covers MarketplaceTest, marketplace_test, marketplace_closure_stock, stage_seven_categories and StageSevenIntegration. Stock covers HarvestTest, harvest_test, MarketplaceTest and StageFiveSaleTest.
- Budget covers ExpenseTest, expense_test and StageSixReport. Finance covers StageFiveSale and stage_five_sale. Compare covers StageFiveComparison and stage_five_comparison.
- Report covers StageSixReport, stage_six_report and stage_six_workflows. Decision covers StageSixDecisions and StageSixReport. Library covers StageEightKnowledge, stage_eight_knowledge and stage_eight_flows.
- SDK covers the [four role journeys](../../mobile/integration_test/role_journeys_test.dart) using isolated HTTP fixtures. Vivo covers [device captures](vivo) and the [prior scheduled observation](../stage-4/verification/vivo/reminder-2026-12-10.txt). APK covers manifest, signature and installed builds.
- Race covers [independent PHP processes](../../backend/tests/Support/stage8-races.php). Load uses [recorded measurements](performance.json). Retention uses StageEightRetentionTest, Restore uses [Backup.ps1](tools/Backup.ps1) and SMTP uses [Smoke.php](tools/Smoke.php). Architecture refers to AGENTS.md and the changes described in the report.

| ID | Role or related requirements | Approved check | Screens | Verification | Local status |
|---|---|---|---|---|---|
| FR-001 | V selects F or SP | Password registration captures name, phone, district/service area, language and SP category, admin role unavailable | 01–02 | Auth | PASS |
| FR-002 | F/SP/A, role plus ownership | Sign in by phone or email. Restore the secure token at launch and go to Login only without a token or after server-confirmed invalidation. Enforce role, ownership and private record boundaries | 01,04–05 | Auth, SDK | PASS |
| FR-003 | Account holder, authorized A | Use a single-use expiring email link when available. For email-less accounts, Admin verifies the registered phone number by direct contact, generates a temporary password, audits the reset and actor, and requires a password change at first sign-in. Rate-limit recovery. No OTP | 03,34 | Auth, Admin, SMTP · live SMTP deferred | PASS |
| FR-004 | F/SP own summaries | F sees due activities, stock, offers, enquiries, budget and quick actions, SP sees own listings, crop discovery and submitted offers | 04–05 | SDK, Finance | PASS |
| FR-005 | F/SP, My Farm for F | Consistent role navigation, registration returns to Login and login opens the role dashboard | 01,04–06,17,19,33,38 | SDK, Navigation | PASS |
| FR-006 | F owns crop listings, SP owns machinery and labour/service listings, A moderates | Shared listing system with category fields and server-controlled draft, publish, pause, close and remove transitions | 19–20 | Market, Admin | PASS |
| FR-007 | F owns harvest and listing | Exactly one harvest per crop listing and at most one active listing per harvest. Keep the advertised amount and separately show current remaining stock as the sale/reservation limit. At first publication and on advertised-quantity edits, reject an amount above current remaining stock. Closing preserves history | 18–20 | Market, Stock | PASS |
| FR-008 | F edits own, authorized SP and owner view | Optional price, update same listing and timestamp, stale label when due, original offers retain their price | 18–20 | Market | PASS |
| FR-009 | SP on eligible crop listing | Store price, quantity, unit/basis, validity and costs in a proposed offer. It may exceed current remaining stock and reserves nothing. Unavailable listings accept no new offers | 22–24,36 | Market | PASS |
| FR-010 | Accepting F or submitting SP, according to action | The Farmer may accept an eligible in-app proposal directly or after optional comparison. Only acceptance reserves stock. Accept only on active or partially available listings with sufficient remaining stock. The accepting Farmer or submitting Service Provider may cancel an accepted offer before a linked sale, releasing stock and notifying the other party immediately | 22–23 | Market, Race | PASS |
| FR-011 | F owns listing | Farmer-entered verbal offer, optional provider, comparable, never accepted in app, reserved, or recognized as revenue | 24–25 | Market, Compare | PASS |
| FR-012 | F owns farm hierarchy | Multiple farms and fields with recorded land area in acre or kanal and optional notes, archive preserves linked history | 06–08 | Farm | PASS |
| FR-013 | F owns record | Refuse deletion of linked farm or field, explain restriction and offer archive | 06–08 | Farm | PASS |
| FR-014 | F owns field/cycle | Record crop, variety, season, dates, expected quantity/unit and lifecycle status, preserve basis for yield comparison | 09–11 | Farm, Decision | PASS |
| FR-015 | F owns cycle/activity | Schedule, complete, postpone or cancel, overdue derived from date and status, reminder follows edits | 12–13 | Activities | PASS |
| FR-016 | F owns cycle/harvest | Each harvest is a traceable batch, record dated quantity/unit and optional grade, losses reference their batch | 14–16 | Stock | PASS |
| FR-017 | F owns harvest | Derive balance, prevent negative or duplicate deductions, atomically move reserved stock to sold | 14,16,18,23,28 | Stock, Race | PASS |
| FR-018 | F owns expense and linked records | Store one expense with category, amount, date, description, phase, status and optional links. A Farmer may correct the amount and confirm an estimate on the same record | 26–27 | Budget | PASS |
| FR-019 | F owns expense and targets | Farmer splits the expense across crops within the original amount. Sales of each crop draw only from that crop's share, and combined sale links stay within that share. Crop shares and sale allocations have separate caps and are never added together. Count the share once in crop totals and show any unallocated crop remainder separately | 27,29,32 | Budget, Finance | PASS |
| FR-020 | F owns crop cycle | One operating budget over all three phases. Use eligible Farmer-confirmed actual amounts and crop shares for spend, remaining, utilization and overrun | 04,26,31 | Budget, Report | PASS |
| FR-021 | F owns crop cycle and any linked offer | Record completed outcome, buyer description, quantity, achieved price/date and allocated selling costs, show recorded net proceeds and farmer-entered provenance | 28–29 | Finance | PASS |
| FR-022 | F owns all source harvests | Record actual sold quantities per batch. A linked sale may fulfil part of the accepted offer and use other eligible batches. Complete the offer and release unused reservation in the same transaction, any later purchase of the balance requires a new offer. Refuse over-allocation, and return the original result on replay | 28–29 | Finance, Race | PASS |
| FR-023 | F owns listing/offers | Authoritative decimal estimate subtracts selling costs, missing cost marks estimate incomplete | 24–25 | Compare | PASS |
| FR-024 | F owns listing/offers | Comparison is optional and reserves no stock. Rank complete offers by unrounded estimated total net proceeds at actual quantities. Show estimated net per maund, ties, gross and itemized estimates. Display incomplete offers in a separate unranked group with missing costs and maximum possible proceeds | 25 | Compare | PASS |
| FR-025 | F owns source harvests | Recalculate sell now, transport and store-then-sell scenarios side by side using supplied assumptions and shared calculation | — | P2 | DEFERRED |
| FR-026 | F owns source records | Run fixed Rules A–F on eligible records, yield review requires expected/actual comparable quantity and harvesting complete | 04,30 | Decision | PASS |
| FR-027 | F owns source records | Show rule, evidence, assumptions, missing data, limitations and professional referral where applicable | 30 | Decision | PASS |
| FR-028 | F/SP/V read published, A manages | Search reviewed articles by crop/topic, title, category, body, source and review date, educational framing | 38–39 | Library · fixture lifecycle only. Owner content pending | PASS |
| FR-029 | F/SP/V read available language, A publishes | Only reviewed language versions are publishable, interface language does not imply translated content | 39, Admin | Library, Admin · fixture lifecycle only. Owner content pending | PASS |
| FR-030 | F/SP own notifications | Create stable deduplicated in-app notifications with read state according to the owner event map in §5. Keep reminders on the Farmer device | 35 | Market, Admin | PASS |
| FR-031 | F, device notification permission | Local reminders follow planned dates and cancel/reschedule on edit or completion, denied permission leaves in-app activities usable | 12–13 | Activities, Vivo · permission and current-session checks in report. No overnight claim for this build | PASS |
| FR-032 | F owns cycle | Use the approved closing checklist. A Farmer must reopen a closed cycle with an audit entry before editing expenses, sales or quantity records. Show result to date while reopened and final profit only after reclosure | 11,31 | Decision, Report | PASS |
| FR-033 | F owns selected records | Generate expense, budget, quantity and crop financial reports for the selected cycle or season. P1 uses a Flutter print-friendly view and device print/save. Server PDF/CSV is P2 | 31 | Report, Vivo · Android save only. Server export deferred | PASS |
| FR-034 | F planning context under approved P2 scope | Location-based informational forecast displays source and timestamp | — | P2 | DEFERRED |
| FR-035 | Forecast viewer | Weather outage isolated, unavailable shown, any stale data retains original timestamp | — | P2 | DEFERRED |
| FR-036 | F/SP report eligible targets, A decides | On reports, Admin may dismiss with no action, hide/remove a listing, suspend an account, or reinstate a suspended account or hidden/removed listing. Audit decisions and actions with reason. Apply removal/suspension effects in §5 and keep report intake traceable | 37, Admin | Market, Admin | PASS |
| FR-037 | A controlled access | Manage specified configuration and log privileged actions with actor/action/target/time/outcome, exclude secrets | Admin | Admin, Library | PASS |
| FR-038 | Authorized deployer or existing A as allowed | Controlled first admin, no hardcoded credentials, initial credentials rotated, later creation and privileged actions audited | Admin | Admin | PASS |
| FR-039 | V reads, A login entry protected beyond sign-in | Responsive Blade/Bootstrap site shares backend and published knowledge data | W01–10 | Website | DEFERRED |
| FR-040 | V public data only | Public routes expose published information, authenticated listings, offers, financial and private user records stay restricted | W01–10 | Website | DEFERRED |
| FR-041 | F/SP manage own preferences | Store profile, preferred language and contact visibility, private contact hidden by default | 01,33 | Auth, Vivo | PASS |
| FR-042 | F/SP within listing visibility | Search and filter by category, crop, location and availability, save favourites without exposing restricted listings | 17–18 | Market | PASS |
| FR-043 | Eligible F/SP and listing owner | New → responded → closed, optional message and crop-specific price/quantity, no reservation | 18,21 | Market | PASS |
| FR-044 | Authorized listing viewer within owner's preference | Contact levels are Hidden by default, Deal contacts with an enquiry or offer on the account owner's listing, or All signed-in users. Never expose account contacts publicly. Phone and WhatsApp links follow the approved setting | 18,21,23,33 | Market | PASS |
| FR-045 | SP submits/withdraws, F owns receiving listing | SP may choose a shorter validity than the in-app maximum of 24 hours from submission. Manual offers have fixed validity of 24 hours from recording. Expired offers cannot be accepted. Show the maximum before SP submits | 22–25,36 | Market, Compare | PASS |
| FR-046 | Owner manages, authorized viewers see eligible listings | Expire 30 days from first activation, without resetting on pause/resume. At zero remaining, listing is unavailable and blocks new enquiries/offers and acceptance. Stock restored by cancellation or correction may restore activity unless closed or expired. Closing, expiry or removal ends outstanding proposals and shows both sides the reason. A closed-cycle draft or paused listing requires reopening before publishing or resuming | 17–19,22–23 | Market, Admin | PASS |
| FR-047 | F owner and authorized SP | Price unchanged for 14 days shows stale label and timestamp, stale label is display-only | 18–20 | Market, Stock | PASS |
| FR-048 | Listing owner uploads, eligible viewers read | Up to five JPG/PNG/WebP images, each at most 2 MB, image file stored with path in database | 18–20 | Market, Restore | PASS |
| FR-049 | F/SP within role | Crop quantities and price units use kg or 40-kg maund, preserve input value/unit, canonical kg, three-place kg precision, PKR and exact intermediate decimals, round monetary display only at final stage | 14–16,23–29,31–32 | Stock, Compare, Finance | PASS |
| FR-050 | F owns inputs | Missing selling costs make the comparison incomplete. Show affected offers separately and unranked, with missing cost lines and maximum possible net proceeds | 25 | Compare | PASS |
| FR-051 | Authorized F, privileged actions audited as specified | The Farmer reopens a closed cycle before correcting any expense, sale or quantity record, and reopening is audited. Keep result to date visible while reopened. Preserve stock integrity and recalculate affected figures | 14–16,26–29 | Stock, Budget, Finance | PASS |
| FR-052 | F owns crop cycle | Apply 15 documented category defaults, permitted overrides retained, other requires explicit phase | 27 | Budget | PASS |
| FR-053 | F/SP own session, A controls suspension | Bcrypt password hashes, time-limited revocable bearer tokens invalidated on logout, password change or suspension, rate-limit auth entry points | 01,03,34 | Auth, Admin, SMTP | PASS |
| FR-054 | F owns field | Show the specified Punjab crop suggestions and accept free-text crop names | 09–10 | Farm | PASS |
| FR-055 | F owns recommendation context | Dismissal persists until triggering facts materially change, recommendations derive from source records | 30 | Decision | PASS |
| FR-056 | A controlled access | Manage user status and category activation, view admin statistics and audit activity | Admin | Admin | PASS |
| FR-057 | F owns data | P1 charts are expenses by cost phase, planned budget versus actual spend, and harvested/sold/remaining quantity. All other charts are P2 | 31 | Report, Vivo | PASS |
| FR-058 | Participation and A moderation under approved P2 scope | Moderated agricultural questions and educational posts | — | P2 | DEFERRED |
| FR-059 | Eligible notification recipients | Optional push supplements in-app events and local reminders | — | P2 | DEFERRED |
| FR-060 | F owns data | Extend report visuals and comparisons across historical records | — | P2 | DEFERRED |
| FR-061 | F owns context | Support recommendation feedback and more detailed scenario sensitivity analysis | — | P2 | DEFERRED |
| FR-062 | Eligible audience under approved P2 scope | Surface selected alerts if supported by the chosen provider | — | P2 | DEFERRED |
| FR-063 | F/SP see own events, A reviews reports | Notify eligible recipients per §5, including both parties on offer expiry and removal affecting an accepted offer. Report intake reaches the Admin queue with a reason and audit trace | 21–24,35,37 | Market, Admin | PASS |
| FR-064 | F owns records | Label estimated net proceeds, recorded net proceeds, result to date and eligible final profit distinctly, disclose applicable omissions such as unrecorded family labour, rent or financing | 25,28–29,31 | Compare, Finance, Report | PASS |
| NFR-001 | F/SP requesters, operations | For ordinary API operations under 50 concurrent users, require p95 server response time below 2 s with 200 users, 1,000 listings and 10,000 expenses seeded. Record conditions with results | See linked IDs | Load | PASS |
| NFR-002 | F/SP/A | Server enforces authentication, authorization, ownership and validation on protected actions | See linked IDs | Auth, Admin, Market | PASS |
| NFR-003 | F, authorized target owners | Failure leaves consistent balances, related writes commit atomically | See linked IDs | Race, Finance | PASS |
| NFR-004 | F/SP/A/V as applicable | Network/server failures show accurate error state and preserve the user's place | See linked IDs | Navigation, SDK, Finance | PASS |
| NFR-005 | F/SP/A/V | Records restricted to authorized access, contact preferences enforced | See linked IDs | Market, Admin, Finance · website deferred | PASS |
| NFR-006 | Authorized F/A, A audit access | Important financial corrections and admin actions traceable without passwords or tokens | See linked IDs | Admin, Budget, Finance | PASS |
| NFR-007 | Operations | Back up MySQL daily, retain backups 30 days, and test restore before final submission | See linked IDs | Restore | PASS |
| NFR-008 | Intended F/SP users, project team | Test primary workflows with intended users where feasible and document observations | See linked IDs | SDK, Vivo observed technical runs only. Intended-user study unperformed | NOT RUN |
| NFR-009 | F/SP | Verify English/Urdu labels, formatting and Urdu RTL behavior | See linked IDs | SDK, Vivo, Library · sampled workflows. Full device walkthrough outstanding | PASS |
| NFR-010 | Maintenance team | Auth, authorization, validation, finance and presentation in appropriate layers | See linked IDs | Architecture, analyzer | PASS |
| NFR-011 | F/SP, test team | Minimum Android 7.0 (API 24). Use Google Pixel 8 as the primary test device and run one older or low-end Android device/emulator smoke pass before release | See linked IDs | [API 24 smoke](android-7) and Vivo API 31 passed. Pixel 8 still required | BLOCKED |
| NFR-012 | F/SP/A and operations | Anonymise account personal data on deletion. Retain financial records and audit entries in anonymised form so figures and the audit trail remain consistent | See linked IDs | Retention | PASS |
| NFR-013 | F/SP | Role dashboard loads within 3 s on the Google Pixel 8 under normal conditions | See linked IDs | Pixel 8 | NOT RUN |
| NFR-014 | F/SP | Standard listing search, record retrieval and offer submission use the approved ordinary-API p95 target and seeded load. Listing search is paginated | See linked IDs | Load, Market | PASS |
| NFR-015 | F, SP where authorized | Calculations performed in request, identical source records produce consistent figures across surfaces | See linked IDs | Race, Compare, Report | PASS |
| NFR-016 | F/SP/A/V and deployer | HTTPS, bcrypt hashes, password/token secrets omitted from logs, session revocation as specified | See linked IDs | Auth, APK, SMTP · evaluation TLS only | PASS |
| NFR-017 | All actors, maintenance team | Validate input server-side and use parameterized queries or framework ORM | See linked IDs | Auth, Admin, Market | PASS |
| NFR-018 | Operations | Target at least 99% availability excluding announced maintenance | See linked IDs | Hosting | BLOCKED |
| NFR-019 | F/SP | Loading, empty, error and success states, retry and position preservation, field-level errors and generic login error, readable text, suitable touch targets, labeled icons and consistent terminology/units | See linked IDs | Navigation, SDK, Vivo · sampled workflows. Full device walkthrough outstanding | PASS |
| NFR-020 | Operations, F/SP benefit | Stateless API tier, indexes on category/location/owner/status, modular categories/service types | See linked IDs | Load, Market | PASS |
| NFR-021 | Maintenance team | Independently testable modules, centralized business rules, documented source and Git version control | See linked IDs | Architecture, analyzer | PASS |
| NFR-022 | F/SP/A where authorized | Currency and units visible, estimate, recorded and manual provenance shown, missing cost clearly flagged | See linked IDs | Compare, Report, Finance | PASS |
| NFR-023 | V | Responsive public information pages | See linked IDs | Website | DEFERRED |
| AT-01 | FR-008, FR-042, FR-047 | Active listing without asking price visible to eligible SP | See linked IDs | Market | PASS |
| AT-02 | FR-008, FR-047 | Price updates in place and refreshes timestamp | See linked IDs | Market | PASS |
| AT-03 | FR-009 | Structured provider offer data persists | See linked IDs | Market | PASS |
| AT-04 | FR-017, FR-043 | Enquiry changes no stock | See linked IDs | Market | PASS |
| AT-05 | FR-007, FR-010, FR-017, NFR-003 | Competing reservations cannot exceed availability | See linked IDs | Market, Race | PASS |
| AT-06 | FR-017, FR-021, FR-022, FR-032 | Partial sale reconciles stock and recorded quantity | See linked IDs | Finance, Race | PASS |
| AT-07 | FR-016, FR-023, FR-049 | Compatible kg/maund comparison or explicit refusal | See linked IDs | Stock, Compare | PASS |
| AT-08 | FR-023, FR-024, FR-050 | Unknown transport cost disclosed and estimate incomplete | See linked IDs | Compare | PASS |
| AT-09 | FR-023, FR-024, FR-049, FR-064 | Rs 285,000 versus Rs 280,000 with assumptions | See linked IDs | Compare | PASS |
| AT-10 | FR-021, FR-032, FR-033, FR-064 | Unsold stock and proposals do not produce revenue | See linked IDs | Report | PASS |
| AT-11 | FR-019, FR-032, FR-033 | Unallocated shared expense remains visible and excluded | See linked IDs | Budget, Finance | PASS |
| AT-12 | FR-018, FR-032, FR-051, NFR-006 | Cost correction audited, summaries recalculate | See linked IDs | Budget, Finance | PASS |
| AT-13 | FR-002, NFR-002, NFR-005 | Provider denied access to private expense | See linked IDs | Budget, Finance | PASS |
| AT-14 | FR-002, FR-006, NFR-002 | Default Farmer role cannot publish machinery | See linked IDs | Market | PASS |
| AT-15 | FR-007, FR-016, FR-017, FR-049, NFR-002 | Invalid quantity rejected with usable feedback | See linked IDs | Stock, Navigation | PASS |
| AT-16 | FR-015, FR-031 | Reminder updated/cancelled on activity edit | See linked IDs | Activities, Vivo · permission and current-session checks in report. No overnight claim for this build | PASS |
| AT-17 | FR-034, FR-035, NFR-004 | Weather failure isolated if P2 integration is delivered | See linked IDs | P2 | NOT APPLICABLE |
| AT-18 | FR-017, FR-021, FR-022, NFR-003, NFR-004 | Failed sale request produces no false completion | See linked IDs | Finance | PASS |
| AT-19 | FR-006, FR-036, FR-037, NFR-006 | Permitted moderation transition and audit entry | See linked IDs | Admin | PASS |
| AT-20 | FR-021, FR-064, NFR-022 | External sale identified as farmer-entered | See linked IDs | Finance | PASS |
| AT-21 | FR-011, NFR-022 | Verbal offer labelled, no stock reservation or revenue | See linked IDs | Market, Compare | PASS |
| AT-22 | FR-036, FR-037, FR-063, NFR-006 | Offer report queued and audited without automatic ban | See linked IDs | Market, Admin | PASS |
| AT-23 | FR-018, FR-019, FR-021, FR-032, NFR-003 | Rs 9,000/Rs 6,000 links, original Rs 15,000 counted once | See linked IDs | Budget, Finance | PASS |
| AT-24 | FR-016, FR-017, FR-022, NFR-003 | Sale spans harvests and enforces per-batch balance | See linked IDs | Finance, Race | PASS |
| AT-25 | FR-023, FR-024, FR-049, NFR-015 | Rs 9,039.99 commission, unrounded rankings and ties | See linked IDs | Compare | PASS |
| AT-26 | FR-001, FR-002, FR-038, NFR-002, NFR-006 | Controlled audited admin provisioning with no default password | See linked IDs | Admin | PASS |
| AT-27 | FR-014, FR-026, FR-027 | Yield comparison waits for harvest completion | See linked IDs | Report | PASS |
| AT-28 | FR-018, FR-020, FR-033, FR-052 | Rs 200,000 planned less Farmer-confirmed actual expenses of Rs 100,000, Rs 12,000 and Rs 8,000 across the three phases leaves Rs 80,000 remaining, Rs 120,000 spent and 60% utilization | See linked IDs | Budget, Report | PASS |
