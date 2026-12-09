# Stage 4 marketplace implementation

The owner authorized development on the Stage 3 baseline `1ea5e2b`. The recorded baseline has 25 MySQL tests (432 assertions), 42 Flutter tests, 20 bilingual host-render checks and a release APK. Both Stage 3 APKs were present at branch creation. Physical Stage 2/3 checks and final visual acceptance are **DEFERRED — Owner's Vivo device temporarily unavailable**. Check FR-031/AT-16 with actual device evidence during the combined session. Live SMTP, Pixel 8 load testing and older-device release testing remain open.

## Implementation and acceptance sequence

| Increment | Screens and layout | Data and API design | Acceptance |
|---|---|---|---|
| A | M17 searchable photo cards and saved filter; M18 gallery, price, separate stock figures and authorized actions; M19 owner list with lifecycle actions; M20 category-specific editor, private photo preview/upload and row errors. | Listings belong to users. A crop listing references one harvest. Separate private image rows and unique user/listing favourites. Scope discovery, detail, favourites and image retrieval to the same visibility rules. Owner reads include drafts and history. Lock harvest and hierarchy when publishing or resuming; keep first activation immutable. | AT-01/02/13/14/15; role visibility, image content and access, duplicate publication, boundary times and restoration after a loss reversal. |
| B | M21 incoming/outgoing enquiries, composition, reply and closure. | Listing, sender and owner authorize enquiry reads and transitions. Contact fields are projected by Laravel using the owner's settings. Enquiries have no stock or financial effect. | AT-04 including both directions and direct API access. |
| C | M22 filterable proposals, M23 terms and transition history, M24 separate in-app/verbal modes, M36 provider's own submissions. | An accepted offer is the reservation. Derive remaining stock from the same batch balance used by M14/M16. Accept/cancel and loss/correction writes must acquire the same hierarchy and harvest locks. Enforce expiry at write time. Store missing costs as null. | AT-03/05/15/21; two independent MySQL writers, rollback, repeated actions, expiry and cancelled reservations. |
| D | M37 target summary, reason, optional explanation and neutral receipt. | Validate target visibility. Persist report, retry identity and audit together. Feed the later Admin queue. | Stage 4 portion of AT-22; repeated submit creates one report and no penalty. |
| E | M35 localized chronological notifications, unread status and authorized navigation. | Link each in-app event to its transition and recipient. Unique event/recipient identity prevents repeats. Process expiry on reads/actions and during scheduled maintenance. | FR-030/063; recipient matrix, duplicate suppression, safe navigation to inaccessible records. |

Use the four images in [references](references/) for hierarchy, spacing and interaction emphasis. Listing photos come from authorized uploads. Render a neutral image placeholder when none exists. Use the existing forest-green summary, white panels and safe-area primary actions for the seven companion screens. Preserve business actions outside the reference viewport. All screens need English/Urdu RTL, directional controls, nullable figure labels, loading, recoverable errors and empty states. Flutter repositories decode typed responses, view models retain filters/drafts, and widgets use Laravel's projected permissions.

The first farmer editor endpoint is `GET /api/v1/marketplace/harvest-batches`. It pages the signed-in farmer's batches in editable hierarchies with their current balances. Revalidate the chosen batch on publication; a page of candidates is never a stock guarantee. Remaining planned resources cover listings, listing photos, favourites, enquiries, offers, reports and notifications under the authenticated v1 API.

## First Increment A checkpoint

The editor batch endpoint passed on the dedicated MySQL test instance (26 feature tests, 445 assertions). The new case records a 2.000025-maund harvest, records a 1.001 kg loss and reads back 79.000 kg. It also checks a second Farmer, a Service Provider and a completed cycle. The existing Flutter suite passed all 42 tests. Stage 4 mobile screens, image uploads, reservations, reports and notifications are still pending. The Android emulator inventory returned no configured virtual device.

The briefing §5.6 allows both mobile roles to browse machinery and services. Only providers can discover other farmers' crop listings. The owner subsequently supplied the billing units and report reason list below.

## Owner clarification · Stage 4 M20 and M37

FR-006–008 (M20). Provider listings use these stable identifiers and allowed billing units. Machinery sales (`machinery_sales`) accept `per_item`. Machinery rental (`machinery_rental`) accepts `per_hour`, `per_day`, or `per_acre`. Labour (`labour`) and agricultural services (`agricultural_services`) also accept `per_job`, in addition to the three rental units. Flutter filters the choices and clears an incompatible unit on a category change. Laravel validates the category/unit pair on both creation and edit. Amounts are decimal PKR strings.

FR-036/063 (M37). Use `suspected_fraud`, `misleading_information`, `abusive_or_inappropriate_content`, `spam`, and `other`. Every reason supports an optional explanation. Display localized English and Urdu labels. Keep reporter, authorized target, submitted reason, explanation and time. Save the receipt and audit in one transaction. A retry of the same submission returns its receipt. A new report may refer to the same subject. A report is an allegation for Admin review and has no automatic moderation effect.

## Listings and report intake checkpoint

M17–M20 now support authenticated discovery, filters, favourites, listing detail, owner actions, crop/provider forms and private listing photos. M37 uses authorized target lookups and an atomic report/audit write. A crop publication and a resume for the same harvest were exercised on two independent MySQL connections. One writer waited, the retry returned a conflict, and exactly one active listing remained. The MySQL regression passed 33 tests with 601 assertions. The Flutter suite passed 47 tests. The interim release APK is 55,600,088 bytes with SHA-256 `d5f61a4f23e30cfdfa86d03e04d54cb7f01a6a6c8701ddd814316a33dcc44ff8`.

The next owner clarification below resolves zero-stock visibility and authority to close an enquiry.

## Owner-approved clarification · enquiry closure and zero-stock visibility

FR-043, M21. Either the sender or the listing owner can close a responded enquiry after explicit confirmation. Keep the original message, response, response time, first closer and closure time. A repeated closure returns the stored result; a closed enquiry accepts no further response. Closure changes only the enquiry.

FR-007/010/017/042/046, M17/M18/M23/M24. Eligible viewers can open and favourite a zero-stock crop listing. Default discovery and saved results display Unavailable and the actual remaining quantity beside the original advertised quantity. Available-only filters exclude zero stock before pagination. Reject new enquiries, proposals and acceptance at zero. Accepted reservations and participant history remain accessible. Either party can cancel an accepted offer. Stock recovery restores eligible availability without changing first activation or expiry, and cannot bypass pause, closure, removal, expiry, suspension or archived hierarchy. The Vivo testing deferral has been lifted. Device execution needs an authorized ADB connection.
