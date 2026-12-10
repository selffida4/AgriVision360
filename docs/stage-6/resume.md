# Stage 6 implementation checkpoint

Branch `feature/stage-6-closure-recommendations-reports` starts at Stage 5 commit `fb60dfc`. Earlier-stage acceptance remains separate.

## Implemented and verified

- M11 reads closure context, harvest completion, active listings, accepted offers, quantities and current financial completeness from Laravel. Links open the corresponding listing and offer. This checkpoint does not expose a closure or reopen write.
- M31 supports the owning Farmer's crop/season selection, financial, expense, budget and quantity views, three horizontal charts, disclosed estimates, unallocated shared amounts and textual print preview. The native Android print adapter uses the device print system and retains the renderer until the print framework finishes. The UI reports dialog handoff only.
- M30 rules A, B and D use the current recorded activity dates, actual crop-attributed expenditure and identifiable financial gaps. M04 opens M30 and reads its visible count. Dismissals store an identity and facts hash scoped to the owner. C/E/F recommendation triggers await policy decisions.
- The crop report computes signed harvest variance only when harvesting is marked complete, actual batches exist and an expected kg value and compatible source unit are available. AT-27 verified 8,000 kg expected, 4,800 kg recorded and a difference of −3,200 kg (−80 maunds). This covers the facts underlying F; a Rule F recommendation is still pending.
- Example E and AT-28: 800 kg unsold, Rs 180,000 recorded revenue, Rs 172,000 sale net, Rs 120,000 actual crop expenses, Rs 60,000 result to date, Rs 80,000 budget remaining and 60% utilization. Season tests cover shared spending across seasons, a missing budget and mixed open/closed states.

Verification on disposable MySQL 8.4: two Stage 6 report tests passed with 59 assertions, and the additional Rule A test passed separately with 16 assertions. The two English/Urdu Flutter widget tests passed. Targeted analysis was clean. The standard release APK built successfully (54.2 MB; SHA-256 `c6150fb3bc50b0854fb627f5b1d7fc2f979e282055ac2222151fbd31b57661a3`). The workstation copy is `mobile/build/stage6-review/agrivision360-stage6-checkpoint.apk`. ADB listed no handset at this checkpoint. Physical print/save, screenshots and performance measurements remain open.

## Resume after the owner decisions

1. Confirm which crop-attributable estimates and unresolved sale costs block closure, and how to audit an estimate that did not occur. Preserve its history and existing monetary/quantity caps. Keep unrelated estimates and unapplied shared remainders outside the crop's blockers.
2. Confirm archived-hierarchy reopening restrictions. Complete M11 confirmations, close/reopen/reclose transactions, race tests, audit history and reminder integration.
3. Confirm C's approaching-harvest window and relevant activities, E's comparison eligibility threshold, F's meaningful-difference trigger and material-change semantics. Complete rule explanations, dismissal and AT-27 UI/engine tests.
4. Finish consistency checks, Stage 6-only bilingual/device/print verification, final APK and report. Stage 7 requires separate authorization.
