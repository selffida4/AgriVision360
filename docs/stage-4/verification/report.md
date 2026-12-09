# Stage 4 verification and handset handoff

The listing/report checkpoint is `4237f28`, and the enquiry checkpoint is `73746c3`. Stage 3 remains at `1ea5e2b`. The owner's later decisions on enquiry closure and zero-stock visibility are in the [technical plan](../plan.md). Stage 5 requires separate approval.

## Scope and evidence

| Requirement | Screens | Implementation and evidence | Result |
|---|---|---|---|
| FR-006–008, FR-042, FR-046–049; AT-01/02/13/14/15 | M17–M20 | [Listing endpoints](../../../backend/app/Http/Controllers/Api/MarketplaceListingController.php), [crop writer](../../../backend/app/Services/CropListingWriter.php), [photos](../../../backend/app/Http/Controllers/Api/ListingImageController.php). Role scope, owner actions, asking price, price age, exact quantity, favourites and protected images. | PASS for tested API cases; handset visual and image-picker review open. |
| FR-043/044/063; AT-04 | M21 | [Enquiry endpoint](../../../backend/app/Http/Controllers/Api/MarketEnquiryController.php). Both participants can close after a response and confirmation. The first closer and time survive retry. Participant reads preserve the original response and time. New messages at zero stock are rejected. | PASS for tested API and bilingual closure cases. |
| FR-007/009–011/017/042/045/046/049/050; AT-03/05/15/21 | M14, M17, M18, M22–24, M36 | [Offer transitions](../../../backend/app/Services/MarketOffers.php), [stock](../../../backend/app/Services/HarvestStock.php), [MySQL tests](../../../backend/tests/Feature/HarvestTest.php). An accepted in-app offer reserves the exact offered kg. A verbal offer expires after 24 hours and cannot reserve stock. Unknown estimated costs and explicit zero are distinct. | PASS for Stage 4 reservation and expiry cases. Subsequent sale fulfilment belongs to Stage 5. |
| FR-036/063; AT-22 | M37 | [Intake service](../../../backend/app/Services/MarketReportIntake.php), [target, retry and audit tests](../../../backend/tests/Feature/MarketplaceTest.php). | PASS for intake. Admin decisions are Stage 7. |
| FR-030/063 | M35 | [Notification endpoint](../../../backend/app/Http/Controllers/Api/MarketNotificationController.php). In-app events belong to recipients and transitions. Repeated reads preserve the first read time. | PASS for tested recipient, duplicate and privacy cases. Sale and moderation event producers remain with their stages. |

### API and database

All routes require an active mobile Sanctum session. Under `/api/v1/marketplace`, listing and enquiry routes are documented in the [plan](../plan.md) and [enquiry record](../enquiries.md). The additive [migration](../../../backend/database/migrations/2026_12_09_000004_add_enquiry_closure_and_offer_history.php) records the first closer, response/closure timestamps, offer provenance, retry identity and transition history. It preserves the response timestamp for previously responded enquiries. Accepted quantities remain on the original offer row.

- `POST enquiries/{id}/close` requires `{"confirmed":true}`. Returns the saved enquiry. Missing confirmation yields 422, a nonparticipant gets 404 and closing before response yields 409.
- `GET listings?available_only=1` applies the balance predicate before pagination. The same filter works with `saved=1`. Default results include eligible zero-stock listings.
- `POST listings/{id}/offers` takes the entered quantity/unit, decimal PKR price and basis, a submission UUID and optional estimated cost fields. In-app submissions also supply validity in minutes up to 1,440. Manual submissions use fixed validity and may include buyer details. Matching retries return the original ID.
- `GET offers` supports status and listing filters. `GET offers/{id}` projects only participant-visible details, status history and permitted actions. `POST offers/{id}/{accept|decline|withdraw|cancel}` requires confirmation.
- `GET notifications` and `PUT notifications/{id}/read` are recipient-scoped. The scheduled expiry job and offer/notification read paths use server time and stable recipient/event identifiers.

### Automated and live checks

PHPUnit ran the full feature suite on disposable MySQL 8.4.13 at loopback port 33319. **41 tests and 796 assertions passed.** Two independent InnoDB connections attempted competing acceptances and a loss on the same harvest. Contenders waited on the harvest lock, then failed stock validation after the first transaction committed. Injecting a notification-write failure rolled back acceptance, reservation and history together. Cancellation restored quantity without reopening a paused, closed, expired, hidden or removed listing or bypassing a suspended owner.

Two disposable accounts also completed the workflow over actual authenticated HTTP on the separate review database. A 36.125 kg harvest advertised 30 kg. A 36.125 kg proposal was accepted, leaving 0.000 kg and excluding the listing from available-only favourites. Cancellation restored 36.125 kg and preserved expiry. Independent SQL confirmed 30 advertised, 0.000 reserved, the closed enquiry's actor and timestamp, and proposed → accepted → cancelled history. Review tokens were revoked.

Flutter tests exercise confirmation, draft recovery, localized input, remaining versus advertised stock and disabled zero-stock actions. Run `flutter analyze --no-pub` and `flutter test --no-pub` from mobile. The separate host-render suite uses [sanitized local QA responses](review-data.json) to render the actual widgets at 390 × 844 and check them again at 320 × 640. [English overview](overview-en.png) · [Urdu overview](overview-ur.png). Full-size images use the screen ID and locale in this directory. These captures use Tahoma on Windows. There was no configured Android virtual device for an emulator run.

## Combined Vivo verification

The owner has made the Vivo available. ADB must report it as an authorized `device` before installation. USB debugging, an unlocked handset and a data-capable cable are required. Inspect the original planting notification and its timestamp before interacting with that app. FR-031/AT-16 for 08:00 local on 9 December 2026 remains open without evidence. If that observation was missed, document it and run a separately dated reminder test.

1. Start the isolated review API and MySQL, keeping the owner database separate. With USB connected run `adb devices -l`, then `adb reverse tcp:8319 tcp:8319`. Install the signed ARM64 debug APK at `mobile/build/stage4-review/agrivision360-stage4-vivo.apk` with `adb install -r`. The review application ID is `com.agrivision.agrivision360.stage4review`. The original app's reminders remain in its own package.
2. Complete the [Stage 2 bilingual review](../../stage-2/verification/report.md) and [Stage 3 walkthrough](../../stage-3/verification/report.md). Include the original reminder evidence, local reminder permission, cancellation, rescheduling and tap navigation. Keep device screenshots free of credentials and private contact details.
3. Use two review accounts. Create a crop harvest and listing as Farmer. Add a genuine photo and view the saved record. As Service Provider, publish a machinery/service listing, browse and favourite the crop, send an enquiry and submit a proposal with missing cost fields. Check both accounts' notification feeds.
4. Have the Farmer respond. Check the closure confirmation and cancel it once before confirming. Confirm that both sides still see the question and response. Repeat with the other participant closing a second enquiry.
5. Accept an in-app offer for the full remaining stock. Compare M14, marketplace, favourites, listing detail and offer detail. Verify available-only excludes the listing and new interactions are blocked. Cancel and check restoration. Repeat after pausing the listing to verify it stays out of discovery. Check that a verbal offer never reserves stock.
6. Submit a report, reload notifications, restart the review app and sign in again. Verify persistence and English/Urdu layouts on all eleven screens. Record physical results, date/time and device model.

## Physical evidence · Vivo 1907, Android 12

ADB detected an authorized device. Android accepted the separately signed ARM64 review package, and the app launched with USB forwarding to the isolated Laravel review API. The original reminder app was preserved. No timestamped original-package planting notification was found during inspection. FR-031/AT-16 remains open.

The [physical screenshots](vivo/) are distinct from the host-render overviews above. An Urdu Service Provider signed in, opened marketplace discovery, inspected an unavailable listing showing both its zero remaining stock and original advertised quantity, and navigated to reporting, offer submission, submitted offers, offer details and notifications. Opening an enquiry-response notification led to the original conversation. The sender confirmed closure on the device. MySQL independently confirmed the sender as closer, the closure timestamp and the closed state for review enquiry 4. [Before closure](vivo/M21-responded-ur.png) · [Confirmation](vivo/M21-confirm-ur.png) · [Closed conversation](vivo/M21-closed-ur.png).

Flutter analysis was clean. The full Flutter suite passed 52 tests and the separate bilingual host-render suite passed 22 cases. The signed Vivo package is `com.agrivision.agrivision360.stage4review` (minSdk 24, ARM64); SHA-256 `4cb117935421995fde244a448aaea3bc5ea38a63e92d6e01d3d64a7787165909`. The reviewed feature commit is `bf19b91`.

Android photo/contact handoffs, measured device frame timings, the full NFR-01 load profile, Pixel 8 run and lower-end release smoke run remain outstanding. Final owner acceptance remains open.

The subsequent [physical testing handoff](../resume.md) records offer acceptance and cancellation on the same batch, loss reversal, shared estimate confirmation, review-app restart and the next 08:00 alarm.
