# Stage 3 design and verification plan

**Owner authorization, 8 December 2026.** Stage 3 implementation may begin from verified Stage 2 commit `ec16a33` in the approved order A → B → C → D. The owner granted an exception for the outstanding Vivo alarm observation and final bilingual visual review. Stage 2 acceptance remains open. Record implementation results separately from the proposed contracts and test cases below.

## Stage 2 approval and handoff

| Check | Current evidence | What closes it |
|---|---|---|
| Farmer ownership, dynamic data and persistence, automated regression and Android build | Results acknowledged. See the [verification report](../stage-2/verification/report.md). | Carry these checks forward as regressions. |
| All seven bilingual screens | [Vivo captures and review sheet](../stage-2/verification/seven-screens.png). The report links the English and Urdu originals for M06, M07, M08, M09, M10, M12 and M13. | Owner's final visual review. |
| Overnight local reminder | **OPEN.** The scheduled alarm, earlier immediate notification and cancellation each establish different facts. | Observe the original app's delivery on the Vivo at **08:00 on 9 December 2026, device local time**. Record the activity, observed delivery time and handset or timestamped notification evidence. A scheduled alarm entry alone leaves this check open. |
| Stage 3 start | Authorized on the local `feature/stage-3-harvest-expenses` branch. FR-031/AT-16 may be verified earlier if evidence becomes available or after implementation. | Complete the seven-screen bilingual review before final Stage 3 acceptance. Stage 4 requires separate approval. |

Live SMTP recovery verification and release performance measurements retain their own statuses in the Stage 2 report.

## Flutter and Laravel boundaries

Reuse the existing router, signed-in Farmer session, localized strings, scoped farm theme and HTTP error mapping. Add feature folders for harvests and expenses following the existing feature-first structure. Keep M16 with harvests and M32 with expenses. M09 remains the entry from crop detail and retains its metadata, lifecycle actions and M12 link.

| Layer | Responsibilities |
|---|---|
| Screens and widgets | Render server resources, collect original decimal text and units, show errors at fields or allocation rows. Use the same figure card, read-only summary row, record tile, field group, status notice and safe-area primary action across the six screens. |
| ChangeNotifier view models | Separate overview/filter state from editor drafts. Load once per scope, ignore superseded responses and preserve same-query content on refresh. Keep drafts after timeout, validation or stock conflict. Disable repeat submit while a write is in flight. |
| Repositories and APIs | Decode typed harvest, loss, balance, expense, budget and crop-share resources. Use the shared authenticated client. On confirmed mutation refresh detail, overview and M09 for every affected cycle, including a cycle that lost its former share. Load each overview's summary independently of list pagination. |
| Laravel | Sanctum and Farmer role at the route group. Resolve farm → field → cycle, then authorize the specific source and every linked target. Use form requests for input, resources for allowed data and actions, and transactional services for quantity, expense and allocation rules. |
| MySQL | Preserve exact source records, relationships and correction history. Derive balances and budgets from committed rows. Flutter formats returned amounts and units without recalculating stock or finances. |

## Four increments and dependencies

| Increment | Deliverable | Exit checks |
|---|---|---|
| A · M14, M15 | Record one harvest as one batch, read its detail and connect M09 to recorded harvests. | FR-016, FR-017, FR-049, FR-051, UC-07. Precision, ownership, persistence, retry and AT-07/15 foundations. |
| B · M16 | Batch loss history, guarded corrections, recalculated availability and audit evidence. | FR-016, FR-017, FR-051, NFR-003/006. Competing MySQL writes, rollback, corrected balance and archive checks. |
| C · M26, M27 | Single stored expense, eligible links, category defaults and overrides, and one crop-cycle budget summary. Connect M09 to M26 and to recorded expenses. | FR-018, FR-020, FR-049, FR-051, FR-052, UC-06, AT-12 and AT-28. |
| D · M32 | Manual crop shares, unallocated remainder and refreshed budgets across affected cycles. | FR-019, BR-019, UC-06, Stage 3 portions of AT-11/23. Verify caps, ownership, concurrency and single counting. |

Each increment ends with regression checks, recorded results and a focused local commit. Offer reservations, sales, sale-level allocations, closure/reopening UI, recommendations and full reporting retain their approved later stages.

## MySQL relationships and invariants

Add tables incrementally. Preserve the existing hierarchy, cycle IDs, `crop_cycles.budget_pkr DECIMAL(20,2)` and Stage 2 data. Apply and verify migrations on a disposable copy with pre-existing cycles. Preserve historic records through restrictive foreign keys and the existing hierarchy guards.

| Proposed record | Relationships, storage and indices |
|---|---|
| harvests | Many per crop cycle. ID identifies the batch. Store harvest date, original decimal text and unit, exact normalized `quantity_kg DECIMAL(20,3)`, optional grade/notes and record version. Index cycle, date and ID for stable paging. |
| harvest_losses | Many per harvest. Store source amount/unit and canonical kg as above, recorded date, applicable details and version. Index harvest, date and ID. |
| expenses | One original per expense, with source cycle, PKR amount using the cycle budget's decimal scale, expense date, category, selected phase, description, explicit MySQL expense status (`estimated` or `actual`), eligible activity/harvest links, allocation mode and version. Index source cycle/date/ID and linked IDs. Source cycle preserves provenance when an expense is shared. |
| expense_crop_shares | Expense → many receiving cycles. Unique expense/cycle pair, amount in exact PKR, restrictive foreign keys and receiving-cycle index. Each share inherits its original expense's status. A change to an amount or share updates the original expense version. |
| Retry protection and audit | Each new harvest, loss or expense stores its submission key and payload digest on its own row. The unique key is scoped to its owning cycle for harvests and expenses, and to its batch for losses. Laravel checks the authenticated owner's hierarchy. Corrections and reversals write the audit and changed figures in the same transaction. |

**Quantity.** Convert entered maunds using exactly 40 kg per maund. Accept positive quantities whose exact conversion fits the three-decimal kg column. For example, `2.000025` maunds represents `80.001` kg exactly. Reject an unrepresentable quantity at the input field. Derive remaining per batch as harvested kg less recorded loss kg, completed sold kg and active allocated kg. In A and B the last two sources have no implemented ledger. Return their availability explicitly and calculate the Stage 3 balance from actual harvests and losses. Aggregate complete authorized batches for the cycle, independent of the current page. Correct source records under audit and rederive totals.

**Actual budget (FR-018, FR-020).** Select only eligible Farmer-confirmed actual expenses before computing direct amounts, crop-share amounts or phase totals. Direct expenses contribute once to their source crop. In shared mode only the receiving crop's explicit share contributes, including when the source crop is also a recipient. The still-unallocated remainder stays on the shared expense. Convert an eligible direct expense to shared mode and apply the submitted shares atomically. Keep shared mode explicit even with zero shares. Group by the saved phase. Apply list filters to the expense rows and label the hero as the whole-cycle budget. Remaining = planned − eligible recorded spend. Show overrun when negative. Calculate utilization against planned budget when positive. A missing budget gives unavailable budget-derived figures. A recorded zero budget with positive spend has a known overrun and an undefined utilization. If the complete query returns no actual entries, label the result “No actual expenses recorded.” Keep any estimates visible with their amounts. Unknown or absent costs stay unknown. A failed read gives an unavailable summary. Phase-bar proportions use eligible crop spend as denominator, independently of budget utilization.

**Atomic writes.** Follow the existing hierarchy lock order, acquiring farms, fields and cycles in stable ID order within each level, then the affected harvest or expense parent. For shares, include the source, previously assigned and newly requested target cycles. Re-read membership/version under lock and retry or reject stale work if the lock set changed. Recheck ownership, archive/closed state, eligible links and precision after locking. Recompute affected balances and caps. Persist all rows, receipt and required audit together. Concurrent losses cannot both spend the same remaining stock. A change to a shared expense cannot silently alter a closed crop's costs. Amount reductions below the existing shares fail atomically. A closed cycle requires audited reopening before a correction. Archived history remains readable. Harvest completion with zero harvest records remains valid.

## API contract

Paths below follow `/api/v1`. Here `C` expands to `/farms/{farm}/fields/{field}/cycles/{cycle}`. IDs in paths and submitted links are checked independently on the server. A receiving crop may read its share through its authorized overview. Shared expense writes resolve the original source and validate all affected records.

| Method and resource | Request | Successful response |
|---|---|---|
| GET C/harvests · GET C/harvests/{h} | Page for list. | Paged dated batches plus whole-cycle balance. Detail includes original quantity/unit, normalized kg, grade/notes, recorded balance components, revision, authorized actions and access to history. |
| POST C/harvests · PUT C/harvests/{h} | Harvest date, decimal quantity string, unit, optional grade/notes. Correction supplies revision. | Confirmed batch identity, original and normalized quantities and refreshed balance. |
| GET or POST C/harvests/{h}/losses · PUT C/harvests/{h}/losses/{loss} | Paged history or dated loss quantity/unit and details. Correction supplies revision. | Ordered history on GET. A write returns the confirmed row and post-write batch balance. |
| POST C/harvests/{h}/losses/{loss}/reverse | Current version. | Audited reversal, preserved original entry and restored batch availability. |
| GET C/expenses/options | Authenticated Farmer with access to the requested cycle. | Category defaults, eligible links and owned cycle choices with their lifecycle data. |
| GET C/expenses · GET C/expenses/{e} | Page and optional phase filter for list. | Rows including amount applicable to this crop, expense status and links, plus whole-cycle actual budget summary on list. Detail includes original expense, authorized actions, version and allocation summary. |
| POST C/expenses · PUT C/expenses/{e} | Amount string, date, category, phase, description, explicit expense status on create, optional activity/harvest IDs. Resolve crop from the route. Update supplies version. | One confirmed expense and affected cycle IDs. Re-read confirmed budget and phase totals. |
| POST C/expenses/{e}/confirm-actual | Current version and optional corrected decimal `amount_pkr`. The owning Farmer explicitly confirms. Route every status transition through this operation's validation, including any generic update path. | Same expense ID, actual status, committed amount and version, and freshly recalculated Laravel budget summaries for all affected cycles. |
| GET or PUT C/expenses/{e}/crop-shares | PUT submits complete manual row set with expense version. Each row has cycle ID and decimal PKR amount. | Original amount, committed rows, allocated total, unallocated remainder, new version and affected cycle IDs. Load eligible owned targets through authorized hierarchy reads. |
| GET C | Existing cycle detail used by M09. | Extend summaries as each increment lands. Keep the original expected harvest and planned budget distinguishable from recorded values. |

Use JSON resource envelopes and existing pagination conventions. Date-only form values use ISO calendar dates. Decimal values remain strings through HTTP, models and form fields. Keep nulls and unavailable-source metadata distinct from confirmed zeroes. Example fragments below are isolated **test fixtures**.

```json
{"harvest_date":"2026-12-08","quantity":"2.000025","unit":"maund","submission_key":"example-harvest-key-01"}
```

```json
{"data":{"id":41,"quantity":"2.000025","unit":"maund","quantity_kg":"80.001","balance":{"harvested_kg":"80.001","loss_kg":"0.000","remaining_kg":"80.001","remaining_maund":"2.000025","sold_kg":null,"reserved_kg":null}}}
```

```json
{"version":3,"shares":[{"cycle_id":11,"amount_pkr":"9000.00"},{"cycle_id":12,"amount_pkr":"4000.00"}]}
```

Return 201 for creation and 200 for confirmed reads/updates. For create retries, the proposed submission key survives timeout for the same draft. Identical replay resolves to the original write, while key reuse with changed data returns a conflict. Versioned updates re-read on ambiguous outcomes before resubmission. Follow the existing client conventions for 401 session invalidation, 403 permission denial, 404 missing or mismatched nested resources, 409 stale version/stock/lifecycle and 422 field errors. Map e.g. `shares.1.amount_pkr` to the submitted row while preserving its input. On 409 refresh authoritative values alongside the draft and explain the changed limit. On transport failure show retry. Show confirmation only after the server confirms the write.

## Bilingual screen layouts

Use the [Stage 2 design system](../stage-2/design-system.md) throughout. The two owner images below define visual hierarchy only. Bind every figure, date, record and state to a typed Laravel response or current user input. Omit artwork annotations. Reuse the off-white canvas, forest-green hero, outlined white cards, system type, 20 dp page gutter where space allows, 16 dp corners and 52 dp safe-area primary action. Use the established short transitions and device reduced-motion setting.

| Screen and purpose | Top-to-bottom layout and actions | Data, validation and states |
|---|---|---|
| **M14 · Harvest records and batch detail** | M09 → cycle context → green remaining-quantity hero with equivalent kg, recorded harvested/lost → dated batch cards → Record harvest (M15). Tap a batch for original unit, grade/notes, balance, available history and permitted M15/M16 actions. [Owner reference](M14-reference.png) | Show confirmed remaining, available units and which balance components are supported. Initial skeleton, empty batch list with authorized action, section retry on balance failure and refreshed confirmed row on return. |
| **M15 · Harvest editor** | Confirm cycle/batch context, date, original quantity alongside kg/maund selector, optional grade and notes, then Save. Enter from M14 for create or permitted correction. | Anchor date, unit, positivity, precision and correction errors beside the relevant control. Show blank create form or prefilled server detail, preserve draft on conflict/timeout and return to M14 after confirmation. |
| **M16 · Loss and correction** | From batch detail show harvested and current remaining with units, loss amount and unit, applicable date/details, loss history and correction confirmation. | Keep batch selection explicit. Label previous recorded loss separately from the draft. Show empty history, loading/retry, insufficient stock beside quantity and updated available stock after confirmation. |
| **M26 · Expenses and budget** | M09 → crop selector → remaining budget hero with utilization bar, planned and spent → three phase rows and amounts → filterable individual expenses → Record expense (M27). Expose shared allocation (M32) on eligible records. [Owner reference](M26-reference.png) | Budget source is the cycle. Separate actual and estimated sections. Explain that only Farmer-confirmed actual direct amounts and crop shares contribute to actual spending and phase bars. Retain full percentage and overrun text even when the painted bar reaches its end. Show missing budget, empty ledger, empty filter and failed summary distinctly. Refresh after return. |
| **M27 · Expense editor and detail** | Cycle context, amount in PKR and date, category and editable phase, description, explicit estimated or Farmer-confirmed actual status, eligible source links, Save. Estimated detail explains exclusion and offers Confirm as actual with an editable amount. Actual detail shows the Farmer as the source of confirmation. Detail retains authorized correction and shared allocation. | Localize categories/phases. Default cultivation for seeds, fertilizer, crop protection, labour, machinery, irrigation, fuel/electricity and cultivation activities. Default harvest/post-harvest for harvesting/storage and selling for packaging, transport, loading/unloading and commission. Other requires an explicit phase. Laravel validates the final selected phase. Map each error to its field or selector. Preserve input on validation and show allocation conflicts at Save. |
| **M32 · Shared expense allocation** | From M26/M27 show original expense, its estimated or actual status and phase, manual crop/PKR rows, add/remove row controls, allocated amount, remainder and Save. Return to the source expense. | Display submitted edits distinctly from last confirmed totals. Empty shares and empty eligible target list have distinct messages. Row errors stay with their crop and amount. Show cap or stale-version conflict with refreshed limits. After confirmation reload all affected crop summaries. |

All six screens are private to the owning Farmer. Read-only history retains navigation and hides ineligible write actions. Every form has initial, edit, submitting, recoverable error and confirmed states. All list/detail views distinguish initial loading, empty, error and confirmed content. In Urdu mirror navigation and alignment, keep numbers beside units, preserve farmer-entered text and verify mixed-direction dates, large PKR values, wrapping labels and inline errors. Keep scroll padding above fixed actions, 48 dp touch targets, semantic labels and textual equivalents for bars. Check 320 dp width and 160% text scale in both languages.

## Verification and acceptance evidence

| Increment | Server and isolated MySQL | Flutter and physical review |
|---|---|---|
| A | Round-trip original qty/unit and exact kg. Reject zero, negative, unsupported and unrepresentable values. Exercise independent batches, mismatched parents, foreign Farmer and Service Provider, duplicate requests, and history guards. | Navigate M09 → M14 → M15. Save a uniquely identifiable batch, reopen after restart and compare displayed figures with the authenticated response and an independent SQL read. |
| B | Fixture of 100 maunds harvested less 5 lost yields 95 maunds available. Race two independent database connections against one batch with insufficient combined stock. Confirm only an eligible write commits. Force rollback and verify loss, balance and audit consistency. Test correction of original harvest and loss, including closed/archived history. | Verify M16 insufficient-stock field error, stale balance refresh, correction confirmation and retained draft. Compare post-save M14 detail and cycle totals to the database. |
| C | Test every category default, Other, allowed phase override and cross-cycle links. Mandatory AT-28 fixture with Farmer-confirmed actual expenses only. PKR 200,000 planned with 100,000 cultivation, 12,000 harvest/post-harvest and 8,000 selling yields 120,000 spent, 80,000 remaining and 60% utilization. Test overrun, absent/zero budget, cents, correction audit and whole-cycle totals across pages and filters. | Render the exact AT-28 response, then change an input and verify M26 and M09 change after reload. Verify detail links, filters, mixed-direction money and error placement on M27. |
| D | One PKR 15,000 original, shares of 9,000 and 4,000 and 2,000 still unallocated. Check each crop once, including the source crop. Race competing share edits and expense reductions. Reject excess/invalid targets atomically. Verify removed shares, zero shares, old and new crop totals and untouched historical records. | Verify M32 row-specific validation, refreshed limits after conflict, preserved input and the confirmed remainder. Reopen both recipients in M26 and compare with MySQL. |

After each increment run relevant isolated Laravel/MySQL tests, Flutter analysis and feature/regression tests. Record commands, environment, actual results and commit. Build the standard Android APK and capture the six screens in English and Urdu on the Vivo with real QA records. Include representative empty, loading, validation and network-error states. Keep seeded examples confined to isolated verification. Measure API latency, list query cost and device frame timing separately. The approved Pixel 8 performance profile and older/low-end smoke pass remain release checks.

Use PASS, FAIL, BLOCKED, NOT RUN and DEFERRED per tested scenario. Stage 3 proves only its portion of AT-07, AT-11, AT-12, AT-15 and AT-23 where later modules are dependencies. AT-28 can be verified end to end here. Record the implemented routes, migrations, source files, results, screenshots and remaining blockers in the Stage 3 report after execution.

## Approved estimate confirmation and automated test cases

The owner closed the FR-018/FR-020 budget question on 8 December 2026. Persist estimates and their allocations. Confirmation locks the original expense and affected hierarchy, rechecks its version, ownership, eligible links, lifecycle, exact corrected amount and all existing shares. Preserve the same expense ID, link IDs and share rows. If shares exceed the corrected amount, reject the whole update and explain how much is allocated. On success update status and amount together, record the actor and applicable audit changes, and immediately return authoritative budgets from Laravel. Refresh M26, M27, M32 and any loaded affected M09 detail. A retry after a lost response must resolve against the existing expense and cannot recognize the cost twice.

Proposed bilingual UI copy for M26/M27 and the applicable M32 status:

| Use | English | Urdu |
|---|---|---|
| Estimate status | Estimated expense | تخمینی خرچ |
| Actual status and provenance | Actual expense · Confirmed by the farmer | اصل خرچ · کسان نے تصدیق کی ہے |
| Estimate explanation | Estimated expenses are excluded from actual spending until you confirm them. | جب تک آپ تصدیق نہ کریں، تخمینی اخراجات اصل خرچ میں شامل نہیں ہوتے۔ |
| Confirmation action | Confirm as actual | اصل خرچ کے طور پر تصدیق کریں |
| Confirmation prompt | Confirm this amount as an actual expense? | کیا آپ اس رقم کی اصل خرچ کے طور پر تصدیق کرتے ہیں؟ |
| Success | Expense confirmed. The affected budgets have been updated. | خرچ کی تصدیق ہو گئی ہے۔ متعلقہ بجٹ اپ ڈیٹ ہو گئے ہیں۔ |

**Automated cases for C and D.** All amounts below are isolated test fixtures. Record execution results with each increment.

| Case | Assertions |
|---|---|
| C · Estimate persistence and AT-28 | Run the original three-actual-expense AT-28 unchanged. Add an estimated expense, reload from MySQL, and assert the estimate is returned separately while the three actual phase totals, Rs 120,000 spent, Rs 80,000 remaining and 60% utilization are unchanged. An estimates-only ledger preserves the pending amounts and distinguishes missing costs from zero. |
| C · Confirm with amount correction and overrun | Start with Rs 1,000 planned, Rs 800 actual and Rs 250 estimated. Before confirmation assert Rs 200 remaining, 80% utilization and zero overrun. Confirm the estimate at Rs 225.50. Assert Rs 1,025.50 spent, −Rs 25.50 remaining, 102.55% utilization and Rs 25.50 overrun. Reload and retry. Verify the same expense ID and links, one financial effect, audit outcome and exact decimals. Also confirm at the original amount. |
| D · Confirm shared estimate | Estimate Rs 15,000 with shares of Rs 9,000 and Rs 4,000. Both shares remain estimated until confirmation. Confirm at Rs 14,000. Assert the same two shares enter their respective actual budgets once, Rs 1,000 stays unallocated, and the source crop receives only its own eligible share. Verify both Laravel summaries immediately and after a fresh read. |
| D · Reject or race shared confirmation | Confirm at Rs 12,999.99 with Rs 13,000 allocated. Assert the saved estimate, amount, links, shares and both budgets are intact. Race confirmation against a share edit and a repeat confirmation on independent MySQL connections. Assert valid serialized outcomes, cap enforcement, no partial write or duplicate charge. Cover foreign owners, closed/archived targets and rejected stale versions. |
| C/D · Flutter | Exercise M26 sections, M27 status, excluded-from-spend explanation, optional amount edit, M32 estimated shares, inline conflict and confirmed feedback in English and Urdu. Confirm after a timeout and reload. Assert the record appears once in the actual section and each affected overview uses Laravel's returned figures. |

**Later-stage questions.** Before Stage 5 uses a recorded selling expense on a sale, clarify whether an estimate may supply a provisional selling cost and how it affects the completeness and label of recorded net proceeds. Before Stage 6 closure, clarify whether outstanding estimates must first be resolved and how they affect final crop profit and its completeness. Apply the existing missing-cost, sale allocation and closure rules in the meantime. This budget decision establishes neither later calculation.

## Project references

- [Project instructions](../../AGENTS.md) and [setup](../../README.md)
- [Requirements, owner decisions and acceptance mapping](../../AgriVision360_Requirements_Validation.md)
- [UI/UX screen, field-error and RTL specifications](../../AgriVision360_UI_UX_Implementation_Plan.md)
- [Stage 2 implementation and device history](../stage-2/implementation.md)
