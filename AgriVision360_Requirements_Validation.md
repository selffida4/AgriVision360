# AgriVision360 requirements validation

**Review status** · Traceability baseline approved by the project owner on 7 December 2026. Five project-owner decisions are incorporated. The latest product decisions and clarification answers are recorded in §5. Final public website content remains owner-supplied. The sources are the [complete project briefing](<C:/Users/Fida Hussain/Downloads/AgriVision360_COMPLETE_PROJECT_BRIEFING_FOR_AI.md>) and the owner's five decisions in this chat, recorded in §5. Implementation and test results are outside this review.

## 1. Functional requirements traceability matrix

FR-001–FR-040 map one-to-one to the 40 numbered source requirements. FR-041 onward index additional explicit obligations from other briefing sections so they can be tracked independently. Module numbers are those of §4. Screens and API/data names below describe the required interaction and logical resources. Exact routes, physical tables, and visual layouts remain open under §13. **F** = Farmer, **SP** = Service Provider, **A** = Admin, **V** = public visitor. `UC` and `AT` refer to the briefing. The last column distinguishes direct acceptance links from requirements that need further verification coverage.

| ID | Source / priority | Module and screen or entry point | Role and permission | Expected outcome | API, logical data, or integration | UC / direct AT |
|---|---|---|---|---|---|---|
| FR-001 | FR-1.1 · P1 | M1 Registration | V selects F or SP | Password registration captures name, phone, district/service area, language and SP category; admin role unavailable | Register; accounts, roles, provider categories; rate limiting | UC-01/02 · AT-26 |
| FR-002 | FR-1.2 · P1 | M1 Login; protected mobile and admin functions | F/SP/A, role plus ownership | Sign in by phone or email. Restore the secure token at launch and go to Login only without a token or after server-confirmed invalidation. Enforce role, ownership and private record boundaries | Authenticate; accounts, tokens, authorization policies | UC-01/02 · AT-13/14/26 |
| FR-003 | FR-1.3 · P1 | M1 Forgot password; admin-assisted recovery | Account holder; authorized A | Use a single-use expiring email link when available. For email-less accounts, Admin verifies the registered phone number by direct contact, generates a temporary password, audits the reset and actor, and requires a password change at first sign-in. Rate-limit recovery. No OTP | Recovery endpoints, reset tokens, email delivery; controlled admin workflow | UC-01/02 · Additional coverage |
| FR-004 | FR-2.1 · P1 | M2 Farmer and provider Home | F/SP own summaries | F sees due activities, stock, offers, enquiries, budget and quick actions; SP sees own listings, crop discovery and submitted offers | Role dashboard reads activities, harvest availability, offers, enquiries, expenses and listings | UC-01/02 · Additional coverage |
| FR-005 | FR-2.2 · P1 | M2 Login, Home, Marketplace, My Listings, Knowledge, Profile, My Farm | F/SP; My Farm for F | Consistent role navigation; registration returns to Login and login opens the role dashboard | Session role/profile; Flutter routing | UC-01/02 · Additional coverage |
| FR-006 | FR-3.1 · P1 | M3 My Listings; listing editor and detail | F owns crop listings; SP owns machinery and labour/service listings; A moderates | Shared listing system with category fields and server-controlled draft, publish, pause, close and remove transitions | Listing read/write and transitions; listings, categories, subtype fields, status and owner | UC-08/09/10/11 · AT-14/19 |
| FR-007 | FR-3.2 · P1 | M3 Crop listing editor | F owns harvest and listing | Exactly one harvest per crop listing and at most one active listing per harvest. Keep the advertised amount and separately show current remaining stock as the sale/reservation limit. At first publication and on advertised-quantity edits, reject an amount above current remaining stock. Closing preserves history | Listing validation and availability query; harvests, listings, losses, sales, accepted offers | UC-08 · AT-05/15 related; active-listing uniqueness needs coverage |
| FR-008 | FR-3.3 · P1 | M3 Crop listing editor and detail | F edits own; authorized SP and owner view | Optional price; update same listing and timestamp; stale label when due; original offers retain their price | Listing price update/read; amount, unit, timestamp, offer terms | UC-08 · AT-01/02 |
| FR-009 | FR-4.1 · P1 | M4 Crop detail, submit offer, submitted offers | SP on eligible crop listing | Store price, quantity, unit/basis, validity and costs in a proposed offer. It may exceed current remaining stock and reserves nothing. Unavailable listings accept no new offers | Offer create/read/withdraw; offer terms, listing, sender, expiry, cost inputs | UC-23 · AT-03 |
| FR-010 | FR-4.2 · P1; Owner decision 1 | M4 Incoming offer detail and response | Accepting F or submitting SP, according to action | The Farmer may accept an eligible in-app proposal directly or after optional comparison. Only acceptance reserves stock. Accept only on active or partially available listings with sufficient remaining stock. The accepting Farmer or submitting Service Provider may cancel an accepted offer before a linked sale, releasing stock and notifying the other party immediately | Offer transitions; transaction across listing, offer and harvest availability | UC-13/23 · AT-05/15 |
| FR-011 | FR-4.3 · P1 | M4 Record verbal offer; comparison | F owns listing | Farmer-entered verbal offer, optional provider; comparable; never accepted in app, reserved, or recognized as revenue | Manual offer create/read/decline; offer provenance, optional buyer/provider | UC-13/14 · AT-21 |
| FR-012 | FR-5.1 · P1 | M5 My Farm, farms and fields | F owns farm hierarchy | Multiple farms and fields with recorded land area in acre or kanal and optional notes; archive preserves linked history | Farm/field CRUD and archive; farms, fields, crop history | UC-03 · Additional coverage |
| FR-013 | FR-5.2 · P1 | M5 Farm/field delete or archive | F owns record | Refuse deletion of linked farm or field; explain restriction and offer archive | Delete guard; farm, field and linked-record relationships | UC-03 · Additional coverage |
| FR-014 | FR-6.1 · P1 | M6 Crop cycle editor and detail | F owns field/cycle | Record crop, variety, season, dates, expected quantity/unit and lifecycle status; preserve basis for yield comparison | Crop-cycle reads/writes and status; field, expected yield, harvesting-complete flag | UC-04 · AT-27 |
| FR-015 | FR-6.2 · P1 | M6 Calendar and activity detail | F owns cycle/activity | Schedule, complete, postpone or cancel; overdue derived from date and status; reminder follows edits | Activity API; activity and schedule data; device reminder interface | UC-05 · AT-16 |
| FR-016 | FR-7.1 · P1 | M7 Harvest and loss forms | F owns cycle/harvest | Each harvest is a traceable batch; record dated quantity/unit and optional grade; losses reference their batch | Harvest/loss API; harvests and loss records; unit conversion | UC-07/16 · AT-07/15/24 |
| FR-017 | FR-7.2 · P1 | M7 Harvest balances; M4 offer actions; M9 sale form | F owns harvest | Derive balance; prevent negative or duplicate deductions; atomically move reserved stock to sold | Balance query; transactions over harvest, losses, accepted offers and sale allocations; duplicate-sale recognition | UC-07/16 · AT-05/06/15/18/24 |
| FR-018 | FR-8.1 · P1 | M8 Expenses and links | F owns expense and linked records | Store one expense with category, amount, date, description, phase, status and optional links. A Farmer may correct the amount and confirm an estimate on the same record | Expense API; expenses, category/phase, crop/activity/harvest/sale references | UC-06 · AT-12/23/28 |
| FR-019 | FR-8.2 · P1; Owner decision 3 | M8 Shared-expense allocation; M9 sale costs | F owns expense and targets | Farmer splits the expense across crops within the original amount. Sales of each crop draw only from that crop's share, and combined sale links stay within that share. Crop shares and sale allocations have separate caps and are never added together. Count the share once in crop totals and show any unallocated crop remainder separately | Expense allocation API; crop shares and sale–expense links; transactional validation | UC-06 · AT-11/23 |
| FR-020 | FR-8.3 · P1 | M8 Crop budget; M2/M15 budget summary | F owns crop cycle | One operating budget over all three phases. Use eligible Farmer-confirmed actual amounts and crop shares for spend, remaining, utilization and overrun | Crop-cycle budget write and budget-summary reads; expenses and eligible allocations | UC-04/06 · AT-28 |
| FR-021 | FR-9.1 · P1 | M9 Record sale and sale detail | F owns crop cycle and any linked offer | Record completed outcome, buyer description, quantity, achieved price/date and allocated selling costs; show recorded net proceeds and farmer-entered provenance | Sale API; sales, crop cycle, optional listing/offer and sale–expense links | UC-16 · AT-06/10/18/20/23 |
| FR-022 | FR-9.2 · P1; Owner decision 2 | M9 Sale harvest allocation form/detail | F owns all source harvests | Record actual sold quantities per batch. A linked sale may fulfil part of the accepted offer and use other eligible batches. Complete the offer and release unused reservation in the same transaction; any later purchase of the balance requires a new offer. Refuse over-allocation, and return the original result on replay | Atomic sale create and offer completion; sale–harvest allocations, reservation release and duplicate-sale recognition | UC-16 · AT-06/18/24 |
| FR-023 | FR-10.1 · P1 | M10 Offer comparison and cost inputs | F owns listing/offers | Authoritative decimal estimate subtracts selling costs; missing cost marks estimate incomplete | Comparison API; offers, price units and cost assumptions; shared calculation | UC-14 · AT-07/08/09/25 |
| FR-024 | FR-10.2 · P1; Owner decision 4 | M10 Ranked comparison and breakdown | F owns listing/offers | Comparison is optional and reserves no stock. Rank complete offers by unrounded estimated total net proceeds at actual quantities. Show estimated net per maund, ties, gross and itemized estimates. Display incomplete offers in a separate unranked group with missing costs and maximum possible proceeds | Comparison API and calculator; underlying offer quantities, price basis and assumptions | UC-14 · AT-08/09/25 |
| FR-025 | FR-11.1 · P2 | M11 Scenario simulator | F owns source harvests | Recalculate sell now, transport and store-then-sell scenarios side by side using supplied assumptions and shared calculation | Simulation API; harvest reads and scenario inputs; external forecasting/dispatch unnecessary | UC-15 · Additional coverage if delivered |
| FR-026 | FR-12.1 and §8.7 · P1 | M12 Recommendations; Farmer Home and related record | F owns source records | Run fixed Rules A–F on eligible records; yield review requires expected/actual comparable quantity and harvesting complete | Recommendation API; activities, budgets, expenses, harvests, offers and financial records | UC-18 · AT-27 |
| FR-027 | FR-12.2 · P1 | M12 Recommendation explanation | F owns source records | Show rule, evidence, assumptions, missing data, limitations and professional referral where applicable | Explanation in recommendation response; source references | UC-18 · AT-27 partial |
| FR-028 | FR-13.1 · P1 | M13 Knowledge browse, search and article; A editor | F/SP/V read published; A manages | Search reviewed articles by crop/topic; title, category, body, source and review date; educational framing | Article query and admin publishing actions; articles, metadata, status | UC-19/22 · Additional coverage |
| FR-029 | FR-13.2 · P1 rule; Urdu content P2 | M13 Article language and publishing | F/SP/V read available language; A publishes | Only reviewed language versions are publishable; interface language does not imply translated content | Language-aware article reads and publication guard; language/review state | UC-19/22 · Additional coverage |
| FR-030 | FR-14.1 · P1 | M14 Notification list and read state | F/SP own notifications | Create stable deduplicated in-app notifications with read state according to the owner event map in §5. Keep reminders on the Farmer device | Notification list/read APIs; event keys, recipient and read state | UC-12 · Additional coverage |
| FR-031 | FR-14.2 · P1 | M14 Device reminders; M6 activity list | F, device notification permission | Local reminders follow planned dates and cancel/reschedule on edit or completion; denied permission leaves in-app activities usable | Activity sync/read; local Android scheduling and notification permission | UC-05 · AT-16 |
| FR-032 | FR-15.1 · P1; Owner decision 5 | M6 Crop cycle closure; M15 Crop financial summary | F owns cycle | Use the approved closing checklist. A Farmer must reopen a closed cycle with an audit entry before editing expenses, sales or quantity records. Show result to date while reopened and final profit only after reclosure | Closure action and summary endpoint; harvest completion, listing/offer state, farmer checklist, sales and expenses | UC-17 · AT-06/10/11/12/23 |
| FR-033 | FR-15.2 · P1/P2 | M15 Reports, filters, print view and P2 export | F owns selected records | Generate expense, budget, quantity and crop financial reports for the selected cycle or season. P1 uses a Flutter print-friendly view and device print/save. Server PDF/CSV is P2 | Report read API; Flutter report view and device print/save; server PDF/CSV in P2 | UC-20 · AT-10/11/12/23/28 related |
| FR-034 | FR-16.1 · P2 | M16 Weather forecast | F planning context under approved P2 scope | Location-based informational forecast displays source and timestamp | Weather read API and external forecast provider; location input | No linked UC · AT-17 related |
| FR-035 | FR-16.2 · P2 | M16 Weather unavailable state | Forecast viewer | Weather outage isolated; unavailable shown; any stale data retains original timestamp | Provider error handling and optional cached forecast metadata | No linked UC · AT-17 |
| FR-036 | FR-17.1 · P1 | M17 Report form and admin queue/decision | F/SP report eligible targets; A decides | On reports, Admin may dismiss with no action, hide/remove a listing, suspend an account, or reinstate a suspended account or hidden/removed listing. Audit decisions and actions with reason. Apply removal/suspension effects in §5 and keep report intake traceable | Report API and admin queue/decision routes; reports, decisions and audit | UC-21 · AT-19/22 |
| FR-037 | FR-17.2 · P1 | M17 Admin knowledge, categories, units/configuration, audit | A controlled access | Manage specified configuration and log privileged actions with actor/action/target/time/outcome; exclude secrets | Admin routes; articles, categories, configuration and audit entries | UC-21/22 · AT-19/22/26 |
| FR-038 | FR-17.3 · P1 | M17 Deployment provisioning and authorized admin management | Authorized deployer or existing A as allowed | Controlled first admin; no hardcoded credentials; initial credentials rotated; later creation and privileged actions audited | Protected deployment procedure or admin route; accounts/roles/audit | UC-21 · AT-26 |
| FR-039 | FR-18.1 · P1 | M18 Home, About, Services, Knowledge/article detail, How It Works, Download, Contact, Privacy, Terms, Admin Login entry | V reads; A login entry protected beyond sign-in | Responsive Blade/Bootstrap site shares backend and published knowledge data | Public web routes and published articles; app distribution link/details | No linked UC · Additional coverage |
| FR-040 | FR-18.2 · P1 | M18 Public route, article and response boundaries | V public data only | Public routes expose published information; authenticated listings, offers, financial and private user records stay restricted | Public data projections and server authorization tests | No linked UC · Additional coverage |

### Explicit functional obligations elsewhere in the briefing

The following rows retain the briefing's scope and priority. They also track obligations that add testable detail to a numbered FR. Scope exclusions and stretch items are recorded separately below.

| ID | Source / priority | Module and screen or entry point | Role and permission | Expected outcome | API, logical data, or integration | UC / direct AT |
|---|---|---|---|---|---|---|
| FR-041 | §2.1, §3, §9.1, §11 · P1 | M1 Profile/Settings and Login language selector | F/SP manage own preferences | Store profile, preferred language and contact visibility; private contact hidden by default | Profile/preferences API; account and preferences | UC-01/02 · Additional coverage |
| FR-042 | §2.1, §3, §5.6, UC-11 · P1 | M3 Marketplace search, filters and favourites | F/SP within listing visibility | Search and filter by category, crop, location and availability; save favourites without exposing restricted listings | Paginated listing and favourite APIs; listings/categories/favourites | UC-11 · Additional coverage |
| FR-043 | §2.1, §5.5, §9.1, UC-12 · P1 | M4 Listing enquiry and response | Eligible F/SP and listing owner | New → responded → closed; optional message and crop-specific price/quantity; no reservation | Enquiry create/read/respond/close; enquiries and notifications | UC-12 · AT-04 |
| FR-044 | §2.1, §3.4, BR-020 · P1 | M4 Listing/contact detail | Authorized listing viewer within owner's preference | Contact levels are Hidden by default, Deal contacts with an enquiry or offer on the account owner's listing, or All signed-in users. Never expose account contacts publicly. Phone and WhatsApp links follow the approved setting | Contact projection; account preference; OS phone/WhatsApp handoff | UC-12 related · Additional coverage |
| FR-045 | §5.5, §9.1, §10.1 · P1 | M4 Offer submit/detail and expiry | SP submits/withdraws; F owns receiving listing | SP may choose a shorter validity than the in-app maximum of 24 hours from submission. Manual offers have fixed validity of 24 hours from recording. Expired offers cannot be accepted. Show the maximum before SP submits | Offer expiry check/processing; timestamps, status and transition enforcement | UC-13/23 · Additional coverage |
| FR-046 | §5.5, §10.2 · P1; Owner decision 1 | M3 Listings, Marketplace and expiry; M4 offer detail | Owner manages; authorized viewers see eligible listings | Expire 30 days from first activation, without resetting on pause/resume. At zero remaining, listing is unavailable and blocks new enquiries/offers and acceptance. Stock restored by cancellation or correction may restore activity unless closed or expired. Closing, expiry or removal ends outstanding proposals and shows both sides the reason. A closed-cycle draft or paused listing requires reopening before publishing or resuming | Listing visibility/expiry and availability checks; activation/expiry, offers and harvest records | UC-08/09/10 · Additional coverage |
| FR-047 | §10.3, §11.7, BR-016 · P1 | M3 Crop listing detail | F owner and authorized SP | Price unchanged for 14 days shows stale label and timestamp; stale label is display-only | Listing read/price status; price timestamp | UC-08 · AT-01/02 related |
| FR-048 | §10.5 · P1 | M3 Listing image editor and detail | Listing owner uploads; eligible viewers read | Up to five JPG/PNG/WebP images, each at most 2 MB; image file stored with path in database | Upload/read routes; file storage and listing image metadata | UC-08/09/10 related · Additional coverage |
| FR-049 | §8.1–8.6, §10.6, §11.4 · P1 | M3/4/7–11/15 quantity and money entry/display | F/SP within role | Crop quantities and price units use kg or 40-kg maund; preserve input value/unit; canonical kg, three-place kg precision, PKR and exact intermediate decimals; round monetary display only at final stage | Shared Laravel unit/finance validation and calculations; original units and fixed-precision fields | UC-06/07/08/13/14/16/17/23 · AT-07/09/15/25/28 |
| FR-050 | §8.5, §11.5–6, BR-009 · P1 | M10 Comparison; M11 if delivered | F owns inputs | Missing selling costs make the comparison incomplete. Show affected offers separately and unranked, with missing cost lines and maximum possible net proceeds | Calculator and estimate response with missing-cost and upper-bound fields | UC-14/15 · AT-08/09 |
| FR-051 | §8.5, §9.1, NFR-06 · P1 | M7/M8 Recorded quantity and cost correction | Authorized F; privileged actions audited as specified | The Farmer reopens a closed cycle before correcting any expense, sale or quantity record, and reopening is audited. Keep result to date visible while reopened. Preserve stock integrity and recalculate affected figures | Correction APIs, derived calculations and financial audit trail | UC-06/07 · AT-12/15 |
| FR-052 | §10.4 · P1 | M8 Expense editor | F owns crop cycle | Apply 15 documented category defaults; permitted overrides retained; other requires explicit phase | Expense validation and category/phase mapping | UC-06 · AT-28 related |
| FR-053 | §1.4, §10.7 · P1 | M1 Login, logout, password change and recovery; M17 suspension | F/SP own session; A controls suspension | Bcrypt password hashes; time-limited revocable bearer tokens invalidated on logout, password change or suspension; rate-limit auth entry points | Auth routes, account status, token records, revocation and rate limiting | UC-01/02 · Additional coverage |
| FR-054 | §10.9 · P1 | M6 Crop cycle editor | F owns field | Show the specified Punjab crop suggestions and accept free-text crop names | Crop-cycle write validation and suggestion set | UC-04 · Additional coverage |
| FR-055 | §8.7, §9.1, §13.7 · P1 | M12 Recommendation view/dismiss | F owns recommendation context | Dismissal persists until triggering facts materially change; recommendations derive from source records | Recommendation/dismiss API; dismissal record keyed to trigger facts | UC-18 · Additional coverage |
| FR-056 | §2.1, §4, §5.3 · P1 | M17 Admin users, category management and statistics | A controlled access | Manage user status and category activation; view admin statistics and audit activity | Admin account/category/statistics routes; accounts, categories, audit and authorized source measures | UC-21 · AT-19/26 related |
| FR-057 | §2.1, §4, §9.1 · P1 | M15 Essential charts; crop/season summary | F owns data | P1 charts are expenses by cost phase, planned budget versus actual spend, and harvested/sold/remaining quantity. All other charts are P2 | Aggregation reads; cycle, activity, expense, harvest and sale data as applicable | UC-17/20 · Additional coverage |
| FR-058 | §2.2 · P2 | M13 Community posts/questions and moderation | Participation and A moderation under approved P2 scope | Moderated agricultural questions and educational posts | Community and moderation actions; posts/questions and moderation state | No linked UC · Additional coverage if delivered |
| FR-059 | §2.2, §10.8 · P2 optional | M14 Push delivery | Eligible notification recipients | Optional push supplements in-app events and local reminders | Notification events, push delivery integration and recipient/device association if delivered | No linked UC · Additional coverage if delivered |
| FR-060 | §2.2 · P2 | M15 Enhanced charts and historical comparison | F owns data | Extend report visuals and comparisons across historical records | Reporting aggregates over historical data | UC-17/20 related · Additional coverage if delivered |
| FR-061 | §2.2 · P2 | M12 Recommendation feedback; M11 sensitivity analysis | F owns context | Support recommendation feedback and more detailed scenario sensitivity analysis | Feedback and simulation interactions; data model follows approved P2 scope | UC-15/18 related · Additional coverage if delivered |
| FR-062 | §2.2 · P2, provider-dependent | M16 Selected weather alerts | Eligible audience under approved P2 scope | Surface selected alerts if supported by the chosen provider | External forecast/alert source and alert presentation | No linked UC · Additional coverage if delivered |
| FR-063 | §5.2, §10.8, §14 AT-22 · P1 | M4/M14 Enquiry/offer outcomes; M17 report intake | F/SP see own events; A reviews reports | Notify eligible recipients per §5, including both parties on offer expiry and removal affecting an accepted offer. Report intake reaches the Admin queue with a reason and audit trace | Enquiry/offer transition events, notifications and report audit | UC-12/21/23 · AT-22 for audit trace |
| FR-064 | §8.5–8.6, §11.5, BR-003/004 · P1 | M9/M10/M15 Sale detail, comparison, summaries | F owns records | Label estimated net proceeds, recorded net proceeds, result to date and eligible final profit distinctly; disclose applicable omissions such as unrecorded family labour, rent or financing | Shared financial calculation and report projections; crop closure, sales, expenses | UC-14/16/17 · AT-09/10/20/23 |

**Scope constraints.** §2.4 excludes payments, wallets and escrow; Buyer accounts; OTP; live chat; guaranteed sale or booking workflows; livestock, land lease and inputs marketplaces; image diagnosis, generative chatbots and automated pesticide prescriptions; automated price prediction and unauthorized mandi price feeds; satellite, drone, IoT, irrigation automation, GPS dispatch and field mapping; government land/subsidy links, lending and insurance; and a full web marketplace. §2.3 makes farmer-to-farmer access subject to deliberate role-rule revision, and lists offline drafts/sync, extra languages and accessibility improvements, advanced analytics, and feedback-driven usability improvements as stretch. Those items carry no P1 acceptance commitment.

## 2. Non-functional requirements traceability matrix

NFR-001–NFR-012 map one-to-one to the numbered §12 register. NFR-013–NFR-023 index further measurable or cross-cutting obligations from §11–12. Performance and availability values are verification targets. Where the briefing provides no AT, the last column identifies a verification method for review.

| ID | Source | Module and screen or entry point | Role or owner | Expected outcome | Implementation surface / verification |
|---|---|---|---|---|---|
| NFR-001 | NFR-01 | API; common reads/writes, especially M2/3/4 | F/SP requesters; operations | For ordinary API operations under 50 concurrent users, require p95 server response time below 2 s with 200 users, 1,000 listings and 10,000 expenses seeded. Record conditions with results | Load tests with documented endpoints, fixtures, concurrency and timing |
| NFR-002 | NFR-02 | M1 and all protected routes/forms | F/SP/A | Server enforces authentication, authorization, ownership and validation on protected actions | Route policies; AT-13/14/15/26 and role matrix tests |
| NFR-003 | NFR-03 | M4/M7–9 Offer, allocation and sale writes | F, authorized target owners | Failure leaves consistent balances; related writes commit atomically | DB transactions; AT-05/06/18/23/24 and concurrent/retry tests |
| NFR-004 | NFR-04 | All data and write screens, especially M9/16 | F/SP/A/V as applicable | Network/server failures show accurate error state and preserve the user's place | Client error handling; AT-17/18; retry and navigation checks |
| NFR-005 | NFR-05 | M1/M3–5/M8/M15/M17/M18 Private records, listings, profile and public output | F/SP/A/V | Records restricted to authorized access; contact preferences enforced | Policy and response tests on APIs and web routes; AT-13 |
| NFR-006 | NFR-06 | M8/M17 Correction and audit actions | Authorized F/A; A audit access | Important financial corrections and admin actions traceable without passwords or tokens | Audit records with actor/action/target/time/outcome; AT-12/19/22/26 |
| NFR-007 | NFR-07 and §12 reliability | Backend, database backup and restore procedure | Operations | Back up MySQL daily, retain backups 30 days, and test restore before final submission | Backup/restore evidence against deployed storage arrangement |
| NFR-008 | NFR-08 | Mobile primary workflows | Intended F/SP users; project team | Test primary workflows with intended users where feasible and document observations | Representative task-based usability sessions |
| NFR-009 | NFR-09 and §11.3 | M1 language setting and all mobile screens | F/SP | Verify English/Urdu labels, formatting and Urdu RTL behavior | Locale resources and bilingual device checks |
| NFR-010 | NFR-10 | Flutter, Laravel API and Blade routes | Maintenance team | Auth, authorization, validation, finance and presentation in appropriate layers | Architecture inspection and module/logic tests |
| NFR-011 | NFR-11 | Android app installation and use | F/SP; test team | Minimum Android 7.0 (API 24). Use Google Pixel 8 as the primary test device and run one older or low-end Android device/emulator smoke pass before release | Device/OS support matrix and compatibility evidence |
| NFR-012 | NFR-12 | Account and linked-data lifecycle procedures | F/SP/A and operations | Anonymise account personal data on deletion. Retain financial records and audit entries in anonymised form so figures and the audit trail remain consistent | Policy review and checks that linked history remains consistent |
| NFR-013 | §12 performance | M2 main dashboard | F/SP | Role dashboard loads within 3 s on the Google Pixel 8 under normal conditions | End-to-end Pixel 8 dashboard timing under normal conditions |
| NFR-014 | §12 performance/scalability | M3 search; M4 offer submit; common retrieval | F/SP | Standard listing search, record retrieval and offer submission use the approved ordinary-API p95 target and seeded load. Listing search is paginated | Server timings, pagination and search indexes under NFR-001 |
| NFR-015 | §12 performance/reliability | M4/M7–12/M15 Financial and quantity results | F; SP where authorized | Calculations performed in request; identical source records produce consistent figures across surfaces | Shared server calculation and cross-screen reconciliation; AT-07/09/23/25/28 |
| NFR-016 | §12 security, §10.7 | M1/M17 authentication and all client–server traffic | F/SP/A/V and deployer | HTTPS; bcrypt hashes; password/token secrets omitted from logs; session revocation as specified | Deployment config, hash/log inspection, token lifecycle tests |
| NFR-017 | §12 security | All APIs and DB access paths | All actors; maintenance team | Validate input server-side and use parameterized queries or framework ORM | Validation and data-access inspection; AT-13/14/15 related |
| NFR-018 | §12 reliability | Hosted backend during evaluation | Operations | Target at least 99% availability excluding announced maintenance | Availability observations over agreed evaluation window |
| NFR-019 | §11 and §12 usability | Mobile screens and forms | F/SP | Loading, empty, error and success states; retry and position preservation; field-level errors and generic login error; readable text, suitable touch targets, labeled icons and consistent terminology/units | Device/UI review and validation-response checks; AT-15/17/18 related |
| NFR-020 | §12 scalability | API deployment and M3 listing search | Operations; F/SP benefit | Stateless API tier; indexes on category/location/owner/status; modular categories/service types | Deployment, schema/index and module inspection |
| NFR-021 | §12 maintainability | All modules and project source | Maintenance team | Independently testable modules, centralized business rules, documented source and Git version control | Architecture, repository and testability inspection |
| NFR-022 | §11.4–8 | M3/M4/M9/M10/M11/M15 Data presentation | F/SP/A where authorized | Currency and units visible; estimate, recorded and manual provenance shown; missing cost clearly flagged | UI and report assertions; AT-01/07/08/09/20/21 related |
| NFR-023 | §1.4 and FR-18.1 | M18 public site on phones and computers | V | Responsive public information pages | Blade/Bootstrap layout checks across phone and desktop viewports |

## 3. Dependencies between modules

All authenticated paths depend on M1 and server-side ownership checks. The table lists additional dependencies and the handoff each one provides.

| Module | Upstream modules and handoff |
|---|---|
| M1 Authentication and profiles | M17 controls suspension, revocation and assisted recovery; M1 supplies identity, role, language and visibility preferences to other modules. |
| M2 Dashboards/navigation | M3–4 for listings and pending interactions; M6–8 for due activities, stock and budget; M12/14/15 supply recommendations, event state and summaries where displayed. |
| M3 Shared marketplace | M7 supplies crop batch and availability; M4 consumes listing visibility and status; M17 controls categories and moderation. |
| M4 Enquiries/offers/contact | M1 supplies permissions and preferences; M3 supplies eligible listing; M7 supplies availability; M9 records outcome and completes reservations; M14 delivers events. |
| M5 Farms/fields | M1 supplies owner; M6–9 depend on the crop records under the field hierarchy and constrain destructive changes to that hierarchy. |
| M6 Crop cycle/calendar | M5 supplies fields; M8 supplies budget and related costs; M14 schedules local reminders; cycle metadata supports M7/9/12/15. |
| M7 Harvest/quantity | M6 supplies cycle; M4 active accepted quantities and M9 completed sale allocations update the derived balance; M3/10/11/12/15 consume eligible harvest data. |
| M8 Expenses/budgets | M6 supplies cycle; M9 owns completed-sale links; M6/M7 supply optional activity/harvest targets; M12/15 consume recorded expenses and budgets. |
| M9 Sale recording | M6–8 supply crop, harvest allocations and linked selling expenses; M3/M4 supply optional listing and accepted offer; M15 consumes recognized revenue. |
| M10 Offer comparison | M4 supplies structured and manual offers; M7 supplies units/quantity context; M10 uses shared finance calculations also used by M11. |
| M11 Simulator (P2) | M7 supplies recorded quantities; M10 supplies comparison calculation; farmer supplies price/cost assumptions. |
| M12 Rule-based support | M6–10 supply due dates, budgets/expenses, harvest completion and offer/sale facts; M2 can present results. |
| M13 Knowledge/community | M17 supplies reviewed publication and moderation; M18 reads published articles; P2 community depends on approved participation/moderation scope. |
| M14 Notifications/reminders | M4/17 emit offer, enquiry and moderation events; M6 supplies reminders; local delivery uses Android scheduling. |
| M15 Analytics/reports | M6–9 supply crops, activities, quantity movements, phase costs and sales; shared financial logic supplies consistent measures. |
| M16 Weather (P2) | External forecast provider; location source to confirm. Forecast supplies planning context without changing M6 activity schedules. |
| M17 Admin/trust controls | Protected M1 role; M3/4/M1 supply report targets; M13 supplies knowledge content; M14 receives moderation outcomes. |
| M18 Public website | Shared Laravel backend; M13 supplies published knowledge; M1/M17 protect admin sign-in and dashboard routes. |

The M4/M7/M9 dependency runs in both directions because the accepted offer is the reservation. Availability validation and sale completion must use one consistent transaction boundary. M8/M9 similarly share the expense amount and allocation limits. The exact locking, record keys and endpoint shapes remain §13 design decisions.

## 4. Acceptance-check index

All 28 source checks map below. Coverage in this index means a trace exists. It does not mean the checks have been executed or that every requirement has a source acceptance check.

| AT | Requirement IDs | Verification focus |
|---|---|---|
| AT-01 | FR-008, FR-042, FR-047 | Active listing without asking price visible to eligible SP |
| AT-02 | FR-008, FR-047 | Price updates in place and refreshes timestamp |
| AT-03 | FR-009 | Structured provider offer data persists |
| AT-04 | FR-017, FR-043 | Enquiry changes no stock |
| AT-05 | FR-007, FR-010, FR-017, NFR-003 | Competing reservations cannot exceed availability |
| AT-06 | FR-017, FR-021, FR-022, FR-032 | Partial sale reconciles stock and recorded quantity |
| AT-07 | FR-016, FR-023, FR-049 | Compatible kg/maund comparison or explicit refusal |
| AT-08 | FR-023, FR-024, FR-050 | Unknown transport cost disclosed and estimate incomplete |
| AT-09 | FR-023, FR-024, FR-049, FR-064 | Rs 285,000 versus Rs 280,000 with assumptions |
| AT-10 | FR-021, FR-032, FR-033, FR-064 | Unsold stock and proposals do not produce revenue |
| AT-11 | FR-019, FR-032, FR-033 | Unallocated shared expense remains visible and excluded |
| AT-12 | FR-018, FR-032, FR-051, NFR-006 | Cost correction audited; summaries recalculate |
| AT-13 | FR-002, NFR-002, NFR-005 | Provider denied access to private expense |
| AT-14 | FR-002, FR-006, NFR-002 | Default Farmer role cannot publish machinery |
| AT-15 | FR-007, FR-016, FR-017, FR-049, NFR-002 | Invalid quantity rejected with usable feedback |
| AT-16 | FR-015, FR-031 | Reminder updated/cancelled on activity edit |
| AT-17 | FR-034, FR-035, NFR-004 | Weather failure isolated if P2 integration is delivered |
| AT-18 | FR-017, FR-021, FR-022, NFR-003, NFR-004 | Failed sale request produces no false completion |
| AT-19 | FR-006, FR-036, FR-037, NFR-006 | Permitted moderation transition and audit entry |
| AT-20 | FR-021, FR-064, NFR-022 | External sale identified as farmer-entered |
| AT-21 | FR-011, NFR-022 | Verbal offer labelled; no stock reservation or revenue |
| AT-22 | FR-036, FR-037, FR-063, NFR-006 | Offer report queued and audited without automatic ban |
| AT-23 | FR-018, FR-019, FR-021, FR-032, NFR-003 | Rs 9,000/Rs 6,000 links; original Rs 15,000 counted once |
| AT-24 | FR-016, FR-017, FR-022, NFR-003 | Sale spans harvests and enforces per-batch balance |
| AT-25 | FR-023, FR-024, FR-049, NFR-015 | Rs 9,039.99 commission, unrounded rankings and ties |
| AT-26 | FR-001, FR-002, FR-038, NFR-002, NFR-006 | Controlled audited admin provisioning with no default password |
| AT-27 | FR-014, FR-026, FR-027 | Yield comparison waits for harvest completion |
| AT-28 | FR-018, FR-020, FR-033, FR-052 | Rs 200,000 planned less Farmer-confirmed actual expenses of Rs 100,000, Rs 12,000 and Rs 8,000 across the three phases leaves Rs 80,000 remaining, Rs 120,000 spent and 60% utilization |

### Business rule cross-reference

| Source | Requirement coverage |
|---|---|
| BR-001–002 | Gross and estimated/recorded net proceeds → FR-021, FR-023–024, FR-049, FR-064 |
| BR-003–005 | Single-counted crop profit, recognized revenue and manual sale provenance → FR-018–021, FR-032, FR-064 |
| BR-006–008 | Remaining quantity, partial sales and quantity integrity → FR-007, FR-010, FR-016–017, FR-021–022, FR-051, NFR-003 |
| BR-009–012 | Missing costs, unit conversion, precision and scenario uncertainty → FR-023–025, FR-049–050 |
| BR-013–015 | History preservation, authorization and platform transaction boundary → FR-002, FR-012–014, FR-021, FR-040–044 and §2.4 scope constraints |
| BR-016–018 | Optional asking price, reservation and crop listing visibility → FR-006–011, FR-040, FR-042–043, FR-045–047 |
| BR-019–023 | Shared costs, contact visibility, verbal offers, moderation and one active listing per batch → FR-007, FR-011, FR-019, FR-036, FR-041, FR-044, FR-063 |

### Integration and data boundaries

| Boundary | Requirement coverage and implementation need |
|---|---|
| Laravel REST API and Blade | Mobile sessions, records, reports and actions need authenticated APIs as mapped above. Public information and protected admin functions use Blade routes on the same Laravel backend. They share server policies and domain logic where applicable. |
| MySQL and file storage | Persistent concepts include accounts/categories, farm hierarchy, activity, harvest/loss, listing/favourite/enquiry/offer, expense and shares, sale and batch/cost links, article, report, notification, dismissal and audit. The briefing derives availability, recommendations and financial totals from facts. An Accepted offer supplies the reservation quantity. Listing images are files; paths are stored. |
| P1 email and device interfaces | Time-limited recovery links need email delivery when an account has email (FR-003). Local reminders need Android scheduling and permission handling (FR-031). Visible phone and WhatsApp contact uses external app handoff (FR-044); the briefing does not require a WhatsApp server integration. |
| P2 external integrations | Forecasts and selected alerts need a suitable provider (FR-034–035, FR-062). Optional push needs a delivery integration if selected (FR-059). The simulator uses farmer-entered assumptions and existing calculation logic (FR-025). |

## 5. Owner decisions and remaining questions

| Decision | Trace | Verification scenario |
|---|---|---|
| 1. Accept only while the listing is active or partially available. Pause blocks acceptance until resumption. Close and expiry end proposed offers as specified in §10.2. | Q01 · FR-010/045/046 | Pause an eligible listing and verify acceptance is blocked. Resume it before the offer expires and verify acceptance is possible if stock is available. Close or expire a listing and verify its outstanding proposals have ended. |
| 2. A recorded linked sale may fulfil part of the offer and use multiple eligible batches. It completes the offer and releases unused reservation automatically. | Q03 · FR-017/021/022; NFR-003 | Accept 100 maunds on batch A and record a linked sale of 60 maunds, drawing 40 from A and 20 from B. A records 40 sold and releases its remaining 60 reserved; B records 20 sold; the offer completes. Replay leaves all balances unchanged. |
| 3. Each sale draws selling costs from its own crop's share of a shared expense. | Q04 · FR-018/019/021/032 | Split Rs 15,000 into Rs 9,000 for Crop A and Rs 6,000 for Crop B. A's sale links may collectively use only Rs 9,000. Each crop summary counts its share once. |
| 4. Rank by total estimated net proceeds at the offered quantity. Display estimated net proceeds per maund alongside it. | Q05 · FR-023/024/049/050 | A 100-maund offer with Rs 280,000 net ranks above a 50-maund offer with Rs 150,000 net. Display Rs 2,800 and Rs 3,000 per maund, respectively. |
| 5. The farmer confirms closure after harvesting is complete, all sales and expenses are recorded, all active listings are cleared, and every pending accepted offer is completed or cancelled. The farmer confirms that unsold quantity is excluded from final profit. | Q07 · FR-014/032/064 | Check each closure blocker independently. Once the checklist passes, permit closure and show final profit based on recorded sales and eligible expenses, without revenue attributed to unsold quantity. |

### Approved corrections and binding product decisions

**FR-018/052 · Briefing §10.4, owner-approved override policy.** Suggest the documented category default. A Farmer may explicitly choose any of cultivation, harvest/post-harvest or selling for any category. Other has no default and requires a choice. Validate the phase on Laravel, persist it independently of the category and calculate all phase totals from that saved value. Existing confirmation, ownership, audit and allocation rules apply.

**FR-016/017/051 · M16 loss reversal.** When the Farmer confirms that the true loss was zero, retain the original loss in history, audit its reversal and restore its quantity to the batch exactly once. Ownership, closed-cycle and archive restrictions apply.

**FR-018 and FR-020 · Owner-approved Stage 3 clarification, 8 December 2026.** Persist estimates in MySQL with explicit status. In M26 and M27, distinguish estimated expenses from Farmer-confirmed actual expenses and explain in English and Urdu that estimates are excluded from actual spending. Show who confirms the expense. Farmer confirmation establishes the source of the figure and carries no independent financial verification.

Only eligible actual expenses from all three phases enter actual spend, remaining budget, utilization and overrun. A shared estimate retains its crop allocations as estimates. The owner may confirm the existing expense and correct its PKR amount in the same operation. Laravel enforces ownership, preserves links, checks all existing allocation limits atomically, applies the required audit trail and immediately recalculates every affected budget. Each eligible direct expense or actual crop share counts once. Preserve the distinction between an estimate, an unknown or unrecorded cost, and a confirmed zero. AT-28 uses actual expenses.

The inclusion policy for outstanding estimates in later sale proceeds and final crop profit requires a separate owner decision before those calculations are implemented. The existing sale allocation caps and crop closure checklist continue to apply.

**FR-015, FR-031 and FR-032 · Activity history on closure.** Financial closure keeps scheduled and postponed activity history read-only and clears the cycle's local reminders. The closure implementation must reconcile reminders on the device after server confirmation. A device returning later reconciles from Laravel on session restore or refresh.

**FR-014 and FR-020 · Crop planning.** Crop, season and sowing date are required to save a planned cycle. Variety, expected harvest information and the single PKR operating budget may be entered later. Show missing figures explicitly. Only a completed crop cycle may be archived.

**FR-031 · Stage 2 owner clarification.** Use native Android alarms and notifications through a Flutter platform channel, requesting exact-alarm access where required. Give localized feedback when permission is denied. If an activity is saved or rescheduled after 08:00 and its planned date is today on the device, notify immediately once.

**FR-014 and FR-015 · Stage 2 owner clarification.** A Farmer may mark a growing cycle harvested with zero recorded harvests. The separate AT-27 yield comparison still requires actual harvest records. Use seven activity types in the calendar and editor: field preparation, planting, irrigation, fertilizer application, pest management, harvesting and other.

**FR-012 and FR-013 · Stage 2 owner clarification.** Field area uses acre or kanal. Archiving requires all active cycles to finish and makes the archived hierarchy read-only. A Farmer may permanently delete an owned farm together with its fields in one confirmed action only if neither the farm nor its fields have linked crop cycles, harvests or financial history, including archived records. The confirmation shows the farm name, affected field count and permanence warning. Laravel rechecks ownership and eligibility within a transaction that excludes conflicting writes. Any protected history rejects the entire operation and offers archiving. Confirmation, error and success feedback are localized in English and Urdu.

The three explicit briefing corrections are applied in §5.5, FR-12.1, and §10.2. Rules A–F are in §8.7. Offer acceptance requires an active or partially available listing. Closing or expiry ends outstanding proposals, and each side sees the reason. The decisions below record the owner-approved behavior. The owner’s answers under Confirmed source clarifications resolve the conflicting earlier wording.

| Decision | Approved rule and trace |
|---|---|
| Q08 · Sign-in and restoration closed | Sign in with phone number or email. Phone is required and email optional. Restore the token from secure storage on launch. Login appears only without a token or after Laravel confirms invalidity. FR-001–003, FR-053. |
| Q10 · Essential charts and printing closed | P1 includes exactly expenses by cost phase, planned budget versus actual spend, and harvested/sold/remaining quantities. Other charts are P2. Flutter presents print-friendly reports and uses the device print system for print/save. Server-generated PDF/CSV is P2. The print package is an implementation choice. FR-033, FR-057. |
| Q11 · Android support and testing closed | Android 7.0/API 24 minimum, Google Pixel 8 primary test device, and one smoke pass on an older or low-end Android device or emulator before release. NFR-011. |
| Dashboard milestone closed | Role dashboard data is complete after Stage 5 for budget, offers, activities and quantity. Connect the Farmer dashboard recommendations entry in Stage 6. FR-004, FR-026. |
| 1 · Advertised and available quantity | Preserve and display the farmer's advertised quantity separately from the harvest's current remaining quantity. Only remaining quantity can be sold or reserved. A proposal may exceed remaining quantity and reserves nothing. Acceptance requires the full offered quantity to be available. FR-007, FR-009–010, FR-017. At first publication and on quantity edits the advertised amount cannot exceed current remaining stock. Later reservations, sales and losses do not change the saved advertised amount. |
| 2 · Zero availability | At zero remaining stock, mark the listing unavailable and block new enquiries, new offers and any offer acceptance. Cancellation or recorded correction may restore active or partially available status when stock returns, unless the listing is closed or expired. FR-007, FR-010, FR-017, FR-043, FR-046. |
| 3 · Listing expiry | Count 30 days from first activation. Pause and resume do not reset expiry. FR-046. |
| 4 · Cancel accepted offers | Either the accepting Farmer or submitting Service Provider may cancel at any point before a linked sale is recorded. Notify the other party and release the reservation immediately. A linked sale completes the offer. FR-010, FR-017, FR-021–022, FR-030. |
| 5 · Incomplete comparison | Show offers with missing selling costs in a separate unranked group with the missing costs and maximum possible net proceeds. Label the comparison incomplete. Rank only complete offers. FR-023–024, FR-050. |
| 6 · Closed-cycle correction | The Farmer must first reopen and audit the reopening, then correct the expense, sale or quantity record, then close the cycle again. Show result to date while reopened. FR-014, FR-032, FR-051, FR-064, NFR-006. |
| 7 · Closed-cycle listings | Publishing or resuming a draft or paused listing for a closed crop cycle requires reopening that cycle first. FR-006–007, FR-032, FR-046. |
| 8 · Assisted recovery | Admin verifies the account's registered phone number through direct contact with the user and generates a temporary password in the dashboard. The user must change it at first sign-in. Audit the reset and the Admin who performed it. No OTP. FR-003, FR-037, FR-053. |
| 9 · Contact visibility | Hidden is the default and reveals contact details to no one. Deal contacts reveals them to signed-in users who have an enquiry or offer on the owner's listing. All signed-in users reveals them to signed-in users. Account contact details never appear publicly. FR-041, FR-044, NFR-005. |
| 10 · Report moderation | Admin may dismiss with no action, hide or remove a listing, suspend an account, or reinstate a suspended account or hidden/removed listing. Audit all decisions and actions with a reason. A report never causes an automatic ban. Removal ends all outstanding proposals with a removal reason shown to both parties. It leaves accepted offers intact, notifies both parties, and either party may then cancel. Suspension revokes tokens and hides the account's listings. Preserve recorded history. FR-036–037, FR-046, FR-053, FR-056, FR-063. The old approve/reject listing review workflow is removed. |
| 11 · In-app notifications | See the recipient table below. Activity reminders are generated locally on the Farmer's device. FR-030–031, FR-063. |
| 12 · Performance verification | Seed 200 accounts, 1,000 listings and 10,000 expense records. Run 50 concurrent users performing ordinary operations. Ordinary API requests require p95 server response time below 2 seconds. The role dashboard loads within 3 seconds on Pixel 8 under normal conditions. Record test conditions alongside results. NFR-001, NFR-013–014. |
| 13 · Backup and retention | Back up the database daily, retain backups 30 days, and test a restore before final submission. At account deletion anonymise personal data. Retain financial records and audit entries in anonymised form so figures and audit history remain consistent. NFR-007, NFR-012. |

| Recipient | Approved in-app events |
|---|---|
| Farmer | Offer received on own listing. Proposal on own listing withdrawn by its Service Provider. Enquiry received on own listing. Accepted offer cancelled by the Service Provider. Confirmation when the Farmer's recorded sale completes an offer. Own listing expires or is moderated. Decision on a report filed by the Farmer or on reported content belonging to the Farmer. |
| Service Provider | Own offer accepted, declined, expired, or cancelled by the Farmer. Enquiry received on own listing. Response to an enquiry the Service Provider sent. A recorded sale completes the Service Provider's accepted offer. Own listing expires or is moderated. Decision on a report filed by the Service Provider or on reported content belonging to the Service Provider. |
| Both parties | Offer expiry. Listing removal affecting an accepted offer. Use the event's stable identity to avoid duplicate notices. |

### Owner-supplied release content

The only item the owner left open is final public Privacy Policy, Terms and Conditions, Contact and Download App text. Build with clearly marked placeholders until the owner supplies and approves it. Do not invent policy wording, contacts or download details.

### Confirmed source clarifications

| Reference | Owner-confirmed outcome |
|---|---|
| C01 | Keep the remaining-stock cap at initial publish and when editing the advertised quantity. Preserve the saved advertised quantity when stock later drops after a reservation, sale or loss. FR-007. |
| C02 | Notify the owner of any listing that receives an enquiry, including a Service Provider receiving a Farmer enquiry. FR-030, FR-043, FR-063. |
| C03 | Remove the old approve/reject listing workflow and its pending moderation/rejected states. Apply only the approved report actions. FR-006, FR-036. |

Prior question wording is retired. If a future implementation depends on an unspecified behavior outside the approved decisions, ask the project owner before implementing that behavior.

### Editorial corrections and verification gaps

- §5.1 and UC-14 clarify that comparison is optional and reserves nothing. Verify both paths independently: compare proposed offers without changing stock, and accept an eligible proposal directly with the correct reservation.
- AT-22 expects an audit entry at report intake. FR-17.1 explicitly requires audit for the Admin decision/action. Both are traced as separate events because the acceptance scenario requires intake to be traceable before any penalty.
- §2.2 places reviewed Urdu articles in P2, while M13's module summary mentions Urdu where reviewed and FR-13.2 is P1. The matrix treats reviewed-only publication as the P1 rule and Urdu content availability as P2.
- Additional verification coverage is needed where the source has no direct AT. Key examples include password recovery and token revocation, public-route privacy, one-active-listing enforcement, expiry boundaries, archive preservation, contact visibility, bilingual/RTL states, notification deduplication, publication review, print output, backup restore and performance. The matrix marks these as verification work against existing requirements.

### Open implementation decisions under §13

The architecture and UI development order are approved. Physical tables and keys, exact routes and payloads within the approved API conventions, visual design, the print package, exact lifetimes within §10.7 and other delegated implementation details follow the fixed requirements. The logical resources and screen labels in this matrix communicate requirement coverage. They do not approve a schema, endpoint contract, UI layout, external vendor, or build plan.

**Approval record** · The project owner approved the traceability baseline in this chat on 7 December 2026. Latest decisions and clarification answers are incorporated above. Final public website copy is the sole outstanding item identified by the owner.



## Owner clarification · Stage 4 M20 and M37

FR-006–008 (M20). Provider listings use these stable identifiers and allowed billing units. Machinery sales (`machinery_sales`) accept `per_item`. Machinery rental (`machinery_rental`) accepts `per_hour`, `per_day`, or `per_acre`. Labour (`labour`) and agricultural services (`agricultural_services`) also accept `per_job`, in addition to the three rental units. Flutter filters the choices and clears an incompatible unit on a category change. Laravel validates the category/unit pair on both creation and edit. Amounts are decimal PKR strings.

FR-036/063 (M37). Use `suspected_fraud`, `misleading_information`, `abusive_or_inappropriate_content`, `spam`, and `other`. Every reason supports an optional explanation. Display localized English and Urdu labels. Keep reporter, authorized target, submitted reason, explanation and time. Save the receipt and audit in one transaction. A retry of the same submission returns its receipt. A new report may refer to the same subject. A report is an allegation for Admin review and has no automatic moderation effect.

## Owner-approved clarification · enquiry closure and zero-stock visibility

FR-043, M21. Either the sender or the listing owner can close a responded enquiry after explicit confirmation. Keep the original message, response, response time, first closer and closure time. A repeated closure returns the stored result; a closed enquiry accepts no further response. Closure changes only the enquiry.

FR-007/010/017/042/046, M17/M18/M23/M24. Eligible viewers can open and favourite a zero-stock crop listing. Default discovery and saved results display Unavailable and the actual remaining quantity beside the original advertised quantity. Available-only filters exclude zero stock before pagination. Reject new enquiries, proposals and acceptance at zero. Accepted reservations and participant history remain accessible. Either party can cancel an accepted offer. Stock recovery restores eligible availability without changing first activation or expiry, and cannot bypass pause, closure, removal, expiry, suspension or archived hierarchy. The Vivo testing deferral has been lifted. Device execution needs an authorized ADB connection.

## Owner-approved Stage 6 decisions · 10 December 2026

- FR-014/032/051/064: Close only a harvested cycle after explicit sales, expenses and unsold-stock acknowledgements. Active listings, accepted offers, attributable open estimates, incomplete sale-cost declarations and identified missing sale costs block closure. Unrelated records and unapplied shared remainders do not block it. Only the owner may explicitly resolve an unresolved estimate as “Did not occur”, with reason and audit; preserve the amount, historical shares, actor and time. Recheck all affected hierarchies. Exclude the resolved estimate from effective costs.
- Reopen a completed cycle only under an active farm and field, with explicit confirmation and reason. Return to Harvested with harvesting complete, preserve records and reservations, audit the transition, show result to date, and require a fresh checklist on reclosure. Archived records remain read-only.
- FR-026/027/055: C uses today through local day +7 inclusive and open activities due by expected harvest; exclude completed harvesting. E uses at least two live eligible proposals per listing, retaining manual provenance and keeping missing-cost proposals unranked. F shows every nonzero comparable variance with expected/actual values, absolute difference and percent only for a nonzero baseline. Yield requires completed harvesting, recorded batches and compatible expected kg. Do not invent expected revenue. Dismissals are Farmer-scoped and keyed by rule/context and material source facts.

## Stage 7 protected Admin portal

**Owner language decision.** All Admin screens, navigation, forms, dialogs, validation, alerts and notifications use English. Old language preferences do not change the staff interface. Staff can manage English and Urdu category data and publish reviewed content in its original language. Farmer and Service Provider content is preserved as entered. NFR-009 continues to govern Flutter. This decision supersedes the bilingual Admin presentation and RTL testing instructions in the archived package.

The owner adopted the lean Stage 7 package and its section 12 policies. A01–A11 map to nine Blade layouts under five navigation entries. The mapping retains the existing FR and AT identifiers. [Screen and acceptance mapping](docs/stage-7/lean-admin/Mockup_Index.md) · [Implementation and verification](docs/stage-7/verification/report.md)

- FR-003, FR-037, FR-038 and FR-053 cover controlled Admin provisioning, first-use rotation, role protection and assisted recovery after direct verification of an eligible registered phone. AT-26 exercises first and subsequent provisioning.
- FR-006, FR-030, FR-036, FR-046 and FR-063 cover moderation. Hiding preserves outstanding proposals. Removal ends proposals and preserves accepted reservations. Reinstatement clears only the selected restriction. Prior decisions and expiry remain on record. AT-19 and AT-22 cover the decision, notifications, intake and audit.
- Category labels remain within the four approved families. Live listing and offer dependencies block unsafe deactivation. Fixed marketplace rules remain read-only. Article review applies to one saved language version. Editing published content requires withdrawal confirmation and fresh review before republication. Retirement preserves history.
- S09 projects the authorized audit sources into one read-only list. The projection distinguishes recorded outcomes from rejected privileged operations and limits correction details to permitted figures.
