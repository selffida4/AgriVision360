# Stage 7 — complete UI mockup index

**101 PNG references.** 9 core layouts; 71 English desktop screen/dialog/state references, 15 narrow-browser references and 15 Urdu RTL references. These are alternative illustrative fixture states, not one continuous database snapshot. Desktop/RTL images are 2160 pixels wide; narrow-browser images are 780 pixels wide. Page heights vary to show complete content. Dialogs use the viewport crop with all dialog content visible.

Read `Stage7_Codex_Prompt.md` first. All A01–A11 functions remain required as consolidated into S01–S09. **Mockups are visual references only:** no hardcoded values, no prototype controls treated as actual backend behavior, no screenshot claimed as implemented portal evidence. Use the real logo. S08f is a conditional form pattern for already-approved editable settings; it is not a new setting or placeholder page. All base layouts have RTL and narrow references; secondary variants share those responsive and localization patterns. Codex must implement and verify every retained operation in both languages.

## Original requirement coverage

| Original | Requirement/acceptance references | Retained operation | Reference IDs |
|---|---|---|---|
| A01 | FR-001–003, FR-038, FR-053; AT-26 | Secure login, controlled provisioning, initial/own password change, auth errors and session protection | S01, S01b, S01c, S01d, S01e, S01f, S01g, G06, G07, G13 |
| A02 | FR-036–038, FR-056 | Four current counts, latest reports, shortcuts, sign-out | S02, G01, G02, G03, G13 |
| A03 | FR-037–038, FR-056 | User directory search, filters, pagination | S03, G01, G02, G03 |
| A04 | FR-003, FR-036–038, FR-053, FR-056 | Active/suspended account detail, suspension/reinstatement, verified assisted reset, one-time result and safe recovery failures | S03a, S03b, S03c, S03d, S03e, S03f, G10, G11 |
| A05 | FR-036–037, FR-063; AT-22 | Pending/resolved/all queue, target filtering, previously moderated listing lookup | S04, S04a, S04b, S04c |
| A06 | FR-006, FR-030, FR-036–037, FR-046, FR-063; AT-19/22 | Listing/offer/user review, evidence, permitted action selector, six decision variants, resolved follow-up, missing target, moderated target without report | S05, S05a, S05b, S05c, S05d, S05e, S05f, S05g, S05h, S05i, S05j, S05k, S05l, S05m, S05n, G05, G08, G12 |
| A07 | FR-006, FR-037, FR-056 | Category search/list, EN/UR create/edit, status controls, in-use guard, inactive variant | S08, S08a, S08b, S08c, S08d, S08e, S08g |
| A08 | FR-037, FR-049, FR-056 | Read-only locked constants, conditional explicitly approved settings only | S08, S08f |
| A09 | FR-028–029, FR-037 | Article directory, crop/topic/language/status filters, publication states and retired detail | S06, S07d, S07e, S07k |
| A10 | FR-028–029, FR-037 | Create/edit, protected preview, review-only, review and publish, publish reviewed version, unpublish, retire, published edit warning, draft validation | S07, S07a, S07b, S07c, S07d, S07e, S07f, S07g, S07h, S07i, S07j, S07k, G04, G09 |
| A11 | FR-037–038, FR-051, FR-056, FR-063; NFR-006 | Audit log, authorized detail, redacted financial correction projection | S09, S09a, S09b |

## Image inventory

Paths below are relative to the extracted package. Open `Gallery.html` to browse the same inventory visually.

### Core screens and secondary views (28)

| ID | Screen / state | PNG | Size |
|---|---|---|---|
| S01 | Admin login — Phone/email, password, language, secure sign-in | [PNG](mockups/desktop/S01_admin-login.png) | 2160×1500 |
| S01b | Initial / own password change — Current, new and confirmation; initial rotation | [PNG](mockups/desktop/S01b_initial-own-password-change.png) | 2160×1500 |
| S01f | Own password change — Reused authenticated credential-change form | [PNG](mockups/desktop/S01f_own-password-change.png) | 2160×1500 |
| S02 | Overview dashboard — Four real counts, pending queue, shortcuts | [PNG](mockups/desktop/S02_overview-dashboard.png) | 2160×1749 |
| S03 | Users directory — Search, role/status filters, pagination | [PNG](mockups/desktop/S03_users-directory.png) | 2160×1500 |
| S03a | Active account detail — Account panel; reports, audit, reset, suspension | [PNG](mockups/desktop/S03a_active-account-detail.png) | 2160×1500 |
| S03b | Suspended account detail — Reinstatement and blocked recovery | [PNG](mockups/desktop/S03b_suspended-account-detail.png) | 2160×1500 |
| S04 | Pending moderation queue — Pending/resolved/all, target filter, dates | [PNG](mockups/desktop/S04_pending-moderation-queue.png) | 2160×1500 |
| S04a | Resolved reports — Original decisions and follow-up access | [PNG](mockups/desktop/S04a_resolved-reports.png) | 2160×1500 |
| S04b | Previously moderated listings — Compact reinstatement target lookup | [PNG](mockups/desktop/S04b_previously-moderated-listings.png) | 2160×1500 |
| S04c | All reports — Combined report status filter | [PNG](mockups/desktop/S04c_all-reports.png) | 2160×1500 |
| S05 | Listing report review — Report evidence, authorized listing, decision form | [PNG](mockups/desktop/S05_listing-report-review.png) | 2160×1524 |
| S05a | Offer report review — Offer projection with price, quantity, provenance | [PNG](mockups/desktop/S05a_offer-report-review.png) | 2160×1500 |
| S05b | User report review — Safe user projection and account action | [PNG](mockups/desktop/S05b_user-report-review.png) | 2160×1500 |
| S05g | Resolved report / follow-up — Original decision immutable; eligible follow-up | [PNG](mockups/desktop/S05g_resolved-report-follow-up.png) | 2160×1580 |
| S05k | Moderated listing without report — Follow-up using authorized existing moderation record | [PNG](mockups/desktop/S05k_moderated-listing-without-report.png) | 2160×1580 |
| S06 | Knowledge directory — Search/filter, review and publication metadata | [PNG](mockups/desktop/S06_knowledge-directory.png) | 2160×1500 |
| S07 | Create article — Title, topic, crop, language, body, source, date | [PNG](mockups/desktop/S07_create-article.png) | 2160×1583 |
| S07a | Edit article draft — Reusable editor; review and lifecycle controls | [PNG](mockups/desktop/S07a_edit-article-draft.png) | 2160×1583 |
| S07b | Protected preview — Sanitized private preview, provenance | [PNG](mockups/desktop/S07b_protected-preview.png) | 2160×1500 |
| S07i | Published article editor — Published state, review metadata, unpublish/remove | [PNG](mockups/desktop/S07i_published-article-editor.png) | 2160×1583 |
| S07j | Reviewed unpublished editor — Reviewed unchanged content, publish | [PNG](mockups/desktop/S07j_reviewed-unpublished-editor.png) | 2160×1583 |
| S08 | Settings categories and fixed rules — Category list, protected rules, settings tabs | [PNG](mockups/desktop/S08_settings-categories-and-fixed-rules.png) | 2160×2097 |
| S09 | Activity log — Actor/action/target/date/outcome filters; read-only | [PNG](mockups/desktop/S09_activity-log.png) | 2160×1500 |
| S09a | Audit event detail — Actor/action/target/time/outcome/reason; safe before/after | [PNG](mockups/desktop/S09a_audit-event-detail.png) | 2160×1595 |
| S05m | Decision action selector — Contextual allowed actions; no punitive default | [PNG](mockups/desktop/S05m_decision-action-selector.png) | 2160×1524 |
| S07k | Retired article detail — Nonpublic retained history; no destructive deletion | [PNG](mockups/desktop/S07k_retired-article-detail.png) | 2160×1500 |
| S09b | Authorized financial correction audit — Redacted correction event, recorded quantities and units | [PNG](mockups/desktop/S09b_authorized-financial-correction-audit.png) | 2160×1595 |

### Forms, confirmation dialogs and protected previews (25)

| ID | Screen / state | PNG | Size |
|---|---|---|---|
| S03c | Suspend account — Reason, consequence, confirmation | [PNG](mockups/dialogs/S03c_suspend-account.png) | 2160×1500 |
| S03d | Reinstate account — Reason, fresh authentication, restrictions | [PNG](mockups/dialogs/S03d_reinstate-account.png) | 2160×1500 |
| S03e | Assisted recovery verification — Direct registered-phone verification, reason | [PNG](mockups/dialogs/S03e_assisted-recovery-verification.png) | 2160×1500 |
| S03f | Recovery one-time result — One-time credential, copy, done, audit | [PNG](mockups/dialogs/S03f_recovery-one-time-result.png) | 2160×1500 |
| S05c | Dismiss report decision — Reason, actual consequences, explicit confirmation | [PNG](mockups/dialogs/S05c_dismiss-report-decision.png) | 2160×1500 |
| S05d | Hide listing decision — Reason, actual consequences, explicit confirmation | [PNG](mockups/dialogs/S05d_hide-listing-decision.png) | 2160×1500 |
| S05e | Remove listing decision — Reason, actual consequences, explicit confirmation | [PNG](mockups/dialogs/S05e_remove-listing-decision.png) | 2160×1500 |
| S05f | Reinstate listing decision — Reason, actual consequences, explicit confirmation | [PNG](mockups/dialogs/S05f_reinstate-listing-decision.png) | 2160×1500 |
| S05h | Suspend account decision — Reason, actual consequences, explicit confirmation | [PNG](mockups/dialogs/S05h_suspend-account-decision.png) | 2160×1500 |
| S05i | Reinstate account decision — Reason, actual consequences, explicit confirmation | [PNG](mockups/dialogs/S05i_reinstate-account-decision.png) | 2160×1500 |
| S07c | Review and publish — Explicit review or publication lifecycle confirmation | [PNG](mockups/dialogs/S07c_review-and-publish.png) | 2160×1500 |
| S07d | Unpublish article — Explicit review or publication lifecycle confirmation | [PNG](mockups/dialogs/S07d_unpublish-article.png) | 2160×1500 |
| S07e | Remove article — Explicit review or publication lifecycle confirmation | [PNG](mockups/dialogs/S07e_remove-article.png) | 2160×1500 |
| S07f | Published edit warning — Explicit review or publication lifecycle confirmation | [PNG](mockups/dialogs/S07f_published-edit-warning.png) | 2160×1500 |
| S07g | Review only — Explicit review or publication lifecycle confirmation | [PNG](mockups/dialogs/S07g_review-only.png) | 2160×1500 |
| S07h | Publish reviewed version — Explicit review or publication lifecycle confirmation | [PNG](mockups/dialogs/S07h_publish-reviewed-version.png) | 2160×1500 |
| S08a | Create category — EN/UR names, existing family, active state | [PNG](mockups/dialogs/S08a_create-category.png) | 2160×1500 |
| S08b | Edit category — Names, immutable family, usage and status action | [PNG](mockups/dialogs/S08b_edit-category.png) | 2160×1500 |
| S08c | Deactivate category — Guard, reason and confirmation | [PNG](mockups/dialogs/S08c_deactivate-category.png) | 2160×1500 |
| S08d | Activate category — Eligibility, reason, no auto-publish | [PNG](mockups/dialogs/S08d_activate-category.png) | 2160×1500 |
| S08f | Approved setting form (conditional) — Reusable field only if a setting is already approved | [PNG](mockups/dialogs/S08f_approved-setting-form-conditional.png) | 2160×1500 |
| G09 | Unsaved changes dialog — Discard or continue editing | [PNG](mockups/dialogs/G09_unsaved-changes-dialog.png) | 2160×1500 |
| S05l | Protected evidence preview — Authorized attachment preview only, safe no-public access | [PNG](mockups/dialogs/S05l_protected-evidence-preview.png) | 2160×1500 |
| S05n | Removal ready to confirm — Required reason and confirmation satisfied; active destructive action | [PNG](mockups/dialogs/S05n_removal-ready-to-confirm.png) | 2160×1500 |
| S08g | Inactive category edit — Shared form; activation available, immutable family | [PNG](mockups/dialogs/S08g_inactive-category-edit.png) | 2160×1500 |

### Validation, safety and shared UI states (18)

| ID | Screen / state | PNG | Size |
|---|---|---|---|
| S01c | Login rejection — Generic invalid credentials | [PNG](mockups/states/S01c_login-rejection.png) | 2160×1500 |
| S01d | Login throttled — Rate limit and disabled submission | [PNG](mockups/states/S01d_login-throttled.png) | 2160×1500 |
| S01e | Login connection error — Server unavailable, retry | [PNG](mockups/states/S01e_login-connection-error.png) | 2160×1500 |
| S05j | Unavailable report target — Truthful missing target, restricted actions | [PNG](mockups/states/S05j_unavailable-report-target.png) | 2160×1500 |
| S08e | Category deactivation blocked — Live listing/offer conflict, retain status | [PNG](mockups/states/S08e_category-deactivation-blocked.png) | 2160×1500 |
| G01 | Shared loading state — Skeleton and retained query context | [PNG](mockups/states/G01_shared-loading-state.png) | 2160×1500 |
| G02 | Shared empty state — No matching records, clear filters | [PNG](mockups/states/G02_shared-empty-state.png) | 2160×1500 |
| G03 | Shared error state — Retry with preserved context | [PNG](mockups/states/G03_shared-error-state.png) | 2160×1500 |
| G04 | Field validation state — Field-level errors and preserved draft | [PNG](mockups/states/G04_field-validation-state.png) | 2160×1655 |
| G05 | Stale decision conflict — Refresh authoritative state; do not blindly retry | [PNG](mockups/states/G05_stale-decision-conflict.png) | 2160×1500 |
| G06 | Denied access — No private content rendered | [PNG](mockups/states/G06_denied-access.png) | 2160×1500 |
| G07 | Expired session — Return to login; no private content | [PNG](mockups/states/G07_expired-session.png) | 2160×1500 |
| G08 | Confirmed success — Server-confirmed result and audit reference | [PNG](mockups/states/G08_confirmed-success.png) | 2160×1500 |
| G10 | Assisted recovery not eligible — Email recovery or suspended account; no unsafe reset | [PNG](mockups/states/G10_assisted-recovery-not-eligible.png) | 2160×1500 |
| G11 | Recovery outcome unconfirmed — Refresh safe state; no duplicate credential operation | [PNG](mockups/states/G11_recovery-outcome-unconfirmed.png) | 2160×1500 |
| G12 | Mutation in progress — Disable duplicate submission until response confirmed | [PNG](mockups/states/G12_mutation-in-progress.png) | 2160×1500 |
| G13 | Sign-out failure — Do not falsely claim session ended; retry | [PNG](mockups/states/G13_sign-out-failure.png) | 2160×1841 |
| S01g | Required login fields — Field-level required messages; no identity disclosure | [PNG](mockups/states/S01g_required-login-fields.png) | 2160×1500 |

### Narrow-browser reference views (15)

| ID | Screen / state | PNG | Size |
|---|---|---|---|
| S01-mobile | Admin login — narrow browser — Phone/email, password, language, secure sign-in | [PNG](mockups/responsive/S01-mobile_admin-login.png) | 780×1688 |
| S02-mobile | Overview dashboard — narrow browser — Four real counts, pending queue, shortcuts | [PNG](mockups/responsive/S02-mobile_overview-dashboard.png) | 780×3756 |
| S03-mobile | Users directory — narrow browser — Search, role/status filters, pagination | [PNG](mockups/responsive/S03-mobile_users-directory.png) | 780×2750 |
| S04-mobile | Pending moderation queue — narrow browser — Pending/resolved/all, target filter, dates | [PNG](mockups/responsive/S04-mobile_pending-moderation-queue.png) | 780×2958 |
| S05-mobile | Listing report review — narrow browser — Report evidence, authorized listing, decision form | [PNG](mockups/responsive/S05-mobile_listing-report-review.png) | 780×2840 |
| S06-mobile | Knowledge directory — narrow browser — Search/filter, review and publication metadata | [PNG](mockups/responsive/S06-mobile_knowledge-directory.png) | 780×2776 |
| S07-mobile | Create article — narrow browser — Title, topic, crop, language, body, source, date | [PNG](mockups/responsive/S07-mobile_create-article.png) | 780×3406 |
| S08-mobile | Settings categories and fixed rules — narrow browser — Category list, protected rules, settings tabs | [PNG](mockups/responsive/S08-mobile_settings-categories-and-fixed-rules.png) | 780×4588 |
| S09-mobile | Activity log — narrow browser — Actor/action/target/date/outcome filters; read-only | [PNG](mockups/responsive/S09-mobile_activity-log.png) | 780×3372 |
| S03a-mobile | Active account detail — narrow browser — Account panel; reports, audit, reset, suspension | [PNG](mockups/responsive/S03a-mobile_active-account-detail.png) | 780×3988 |
| S03e-mobile | Assisted recovery verification — narrow browser — Direct registered-phone verification, reason | [PNG](mockups/responsive/S03e-mobile_assisted-recovery-verification.png) | 780×1688 |
| S05e-mobile | Remove listing decision — narrow browser — Reason, actual consequences, explicit confirmation | [PNG](mockups/responsive/S05e-mobile_remove-listing-decision.png) | 780×1688 |
| S07c-mobile | Review and publish — narrow browser — Explicit review or publication lifecycle confirmation | [PNG](mockups/responsive/S07c-mobile_review-and-publish.png) | 780×1688 |
| S09a-mobile | Audit event detail — narrow browser — Actor/action/target/time/outcome/reason; safe before/after | [PNG](mockups/responsive/S09a-mobile_audit-event-detail.png) | 780×4382 |
| S02-mobile-menu | Overview dashboard — narrow browser / expanded menu — Four real counts, pending queue, shortcuts | [PNG](mockups/responsive/S02-mobile-menu_overview-dashboard-menu.png) | 780×4478 |

### Urdu RTL reference views (15)

| ID | Screen / state | PNG | Size |
|---|---|---|---|
| S01-ur | Admin login — Urdu RTL — Phone/email, password, language, secure sign-in | [PNG](mockups/rtl/S01-ur_admin-login.png) | 2160×1500 |
| S02-ur | Overview dashboard — Urdu RTL — Four real counts, pending queue, shortcuts | [PNG](mockups/rtl/S02-ur_overview-dashboard.png) | 2160×1820 |
| S03-ur | Users directory — Urdu RTL — Search, role/status filters, pagination | [PNG](mockups/rtl/S03-ur_users-directory.png) | 2160×1500 |
| S04-ur | Pending moderation queue — Urdu RTL — Pending/resolved/all, target filter, dates | [PNG](mockups/rtl/S04-ur_pending-moderation-queue.png) | 2160×1500 |
| S05-ur | Listing report review — Urdu RTL — Report evidence, authorized listing, decision form | [PNG](mockups/rtl/S05-ur_listing-report-review.png) | 2160×1658 |
| S06-ur | Knowledge directory — Urdu RTL — Search/filter, review and publication metadata | [PNG](mockups/rtl/S06-ur_knowledge-directory.png) | 2160×1500 |
| S07-ur | Create article — Urdu RTL — Title, topic, crop, language, body, source, date | [PNG](mockups/rtl/S07-ur_create-article.png) | 2160×1664 |
| S08-ur | Settings categories and fixed rules — Urdu RTL — Category list, protected rules, settings tabs | [PNG](mockups/rtl/S08-ur_settings-categories-and-fixed-rules.png) | 2160×2181 |
| S09-ur | Activity log — Urdu RTL — Actor/action/target/date/outcome filters; read-only | [PNG](mockups/rtl/S09-ur_activity-log.png) | 2160×1500 |
| S03a-ur | Active account detail — Urdu RTL — Account panel; reports, audit, reset, suspension | [PNG](mockups/rtl/S03a-ur_active-account-detail.png) | 2160×1500 |
| S09a-ur | Audit event detail — Urdu RTL — Actor/action/target/time/outcome/reason; safe before/after | [PNG](mockups/rtl/S09a-ur_audit-event-detail.png) | 2160×1610 |
| S03e-ur | Assisted recovery verification — Urdu RTL — Direct registered-phone verification, reason | [PNG](mockups/rtl/S03e-ur_assisted-recovery-verification.png) | 2160×1500 |
| S05e-ur | Remove listing decision — Urdu RTL — Reason, actual consequences, explicit confirmation | [PNG](mockups/rtl/S05e-ur_remove-listing-decision.png) | 2160×1500 |
| S07c-ur | Review and publish — Urdu RTL — Explicit review or publication lifecycle confirmation | [PNG](mockups/rtl/S07c-ur_review-and-publish.png) | 2160×1500 |
| S08a-ur | Create category — Urdu RTL — EN/UR names, existing family, active state | [PNG](mockups/rtl/S08a-ur_create-category.png) | 2160×1500 |
