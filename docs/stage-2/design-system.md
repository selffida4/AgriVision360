# Stage 2 visual system · owner review

**Status:** The owner conditionally approved the M09 and M12 visual direction on 8 December. Apply its scoped Material theme to all seven Stage 2 screens. Final Stage 2 acceptance remains with the owner. See the [verification report](verification/report.md).

## Surfaces, type and actions

- Use the shared Material 3 theme and the existing platform font. Scope the review palette to these screens. The canvas is `#F4F7F3`, the crop summary is `#1B5034`, primary actions are `#286A40`, and primary text is `#193D27`. White panels use fine `#DCE5DA` outlines. Use the softer green surface for explanatory notices.
- Use 4, 8, 12, 16 and 24 dp for internal spacing. Reference layouts use a 20 dp page gutter where space permits. The week strip uses a smaller gutter on narrow phones. Keep panels at 16 dp radius with flat surfaces. Right-align content and mirror navigation in Urdu. Permit vertical and horizontal scrolling where large text requires it.
- Use a compact title bar and a 52 dp primary button above the system navigation area. Use text and an icon for the primary action. A cycle's overflow menu contains only actions authorized by the existing lifecycle logic. Keep confirmation and post-save feedback for state changes.
- Put status words next to the corresponding content. Calendar rows pair a category icon with a status word. Give scheduled, completed, cancelled, and postponed/overdue states distinct, legible tones. An overdue row also shows its saved status. Destructive actions continue to use the existing confirmation step.

## Crop details · M09

The crop card includes the associated farm and field, supplied by Laravel on an authorized detail response. The overflow menu uses the server's allowed action keys. Laravel rechecks each mutation.

Show identity, season, lifecycle status and expected harvest together. Read normalized kg from Laravel's existing `expected_kg` decimal string. Show the original quantity and unit where they add information. The budget uses grouped decimal digits with the original precision. Preserve free-text season and variety input. Localize all system labels. Use the recorded-data notice when harvest and expense figures are unavailable. Financial closure and harvest entry retain their existing stage assignments.

## Activity calendar · M12

The month heading and picker lead into a Monday-first week and date/status filters. A dot means the loaded results contain an activity on that date. All dates remains independently selectable. The outline highlights today while All dates is active or the selected day when filtering. Group the agenda by its confirmed planned date. The primary Schedule activity button is available from an editable crop calendar. The cross-crop dashboard calendar retains its existing read-only scheduling context.

## Motion and accessibility

Use built-in Flutter transitions. The page fade is 240 ms, the content transition is 220 ms, and button and day-selection feedback use 125 ms. Custom transitions use zero duration when the device requests reduced motion. Keep day targets at least 48 dp; allow the strip to scroll at enlarged text sizes. Each day exposes its full localized date, selection state and activation action to accessibility services.

## Review and verification

FR-014, FR-015, FR-020, FR-031 and FR-054 remain the functional basis. The review covers both languages, original and normalized units, grouped PKR values, actual filter requests, retry, and 320 dp width at 160% text scaling. The [handset captures](visual-review/) accompany owner review. The overnight alarm acceptance remains tracked in the [Stage 2 verification record](implementation.md).
