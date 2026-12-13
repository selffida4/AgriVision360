# Stage 7 — design/package consistency verification

**Scope:** prompt and static design artifacts, not the implemented Laravel/Flutter system.

## Verified

- Reopened the approved AGENTS, Requirements Validation and UI/UX plan; checked the original briefing's Admin role, P1 modules, lifecycle and fixed constants. Mapped every A01–A11 to retained S01–S09 surfaces and the existing FR/AT IDs in `Mockup_Index.md`.
- Prompt is self-contained: includes security, recovery, moderation effects, stock/reservation preservation, notifications, category rules, reviewed content, audit, responsive/RTL, actual MySQL integration tests, focused QA and completion criteria. Stage 6 completion is owner-reported; no local project source was independently inspected.
- Five primary navigation items. All nine core layouts have English desktop, narrow-browser and Urdu RTL reference exports. Dialogs and secondary views reuse the same components; 15 narrow references and 15 RTL references include representative high-risk variants. The package does not contain an image of every locale/viewport permutation.
- 101 rendered PNGs and corresponding static HTML layouts: 28 desktop page/sub-view references, 25 dialog references, 18 state references, 15 narrow-browser and 15 Urdu RTL references. All exact paths exist, PNGs decode, widths match 2160/780px, and each image has an index entry.
- Chromium rendering: 101 successful page renders, zero page script errors, zero document horizontal overflow, zero clipped dialog-body scroll and zero unexpected table horizontal overflow in the specified screenshot viewports. Font loading was awaited. Visual review of contact sheets and representative full-size screens; revised dashboard padding, narrow detail ordering, report/recovery state context and dialog confirmation variants.
- All original A01–A11 IDs have nonempty reference coverage. No reference suggests automatic report penalties, editing private farmer finances, arbitrary fixed-rule editing or public draft access. All images use illustrative data and sample reference branding.

## Explicit design decisions and boundaries

- New default hide/suspension/reinstatement/category/retirement/review policies in prompt section 12 are proposed owner clarifications (submission to Codex authorizes them unless a conflicting already-approved local policy exists). They are not claimed to have been in the original SRS.
- S04 includes a compact moderated-listings filter to recover eligible moderated records even without a report. S08f is a conditional form pattern only for already-approved local settings. Fixed rules remain read-only. No unapproved setting engine or placeholder feature is required.
- Admin provisioning and initial rotation are real implementation requirements; the provisioning command has no web creation form. The shared own-password screen covers rotation and ordinary change. No Admin role management system.
- English desktop references are exhaustive for distinct retained operation/layout/dialog types. RTL and narrow references establish shared layout patterns; Codex must finish all localization strings and test all operations in both locales. Sample names, IDs, some dates and content are deliberately mixed-direction/illustrative. Actual user data, translations, credentials, article sources and review attestations must be supplied by the implemented system/authorized user.
- Stage 8 consumption of published content is out of scope, but the Stage 7 published-only backend boundary and protected previews are mandatory. Prior physical testing stays outside Stage 7. No claim of implemented screens, running backend, security test pass, or actual integration success is made by this design package; Codex must verify those against the prompt.
