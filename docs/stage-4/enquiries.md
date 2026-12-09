# M21 enquiry verification checkpoint

Android release assembly passed. Workstation artifact: `mobile/build/stage4-review/enquiries-checkpoint.apk` (53.1 MB, SHA-256 `fa5bbe264394d66b3f1a4026b5d0753040ef39ed340c8adb89cffa73bf9d938b`). Flutter analysis found no issues. The build emitted the existing CupertinoIcons font warning.

Farmers and Service Providers can send an enquiry from an eligible listing, read their incoming and outgoing enquiries from My Listings, and respond as the listing owner. The form retains its draft on a failed submission. The server checks visibility and current crop stock again at submission. A request retry with the same key and terms returns the original enquiry. Enquiries create no reservations, sales or revenue.

| Authenticated API under `/api/v1/marketplace` | Contract |
|---|---|
| `POST listings/{id}/enquiries` | Eligible non-owner, optional message, stable submission UUID. Only crop enquiries accept optional quantity/unit and proposed PKR price/basis. Amounts are decimal strings. Creates an enquiry and one owner notification in one transaction. |
| `GET enquiries?direction=incoming` or `outgoing` | Paged participant-only records, including listing context, stored terms, status and timestamps. |
| `GET enquiries/{id}` | Sender and listing owner can view this record. Unrelated users receive 404. |
| `POST enquiries/{id}/respond` | Listing owner supplies a response. An identical retry returns the original result. The sender receives the response event when specified in the approved recipient table. |

The listing detail response omits the phone field under Hidden. Under Deal contacts, Laravel checks for a qualifying enquiry or in-app offer on the listing. The Flutter detail screen offers dialler and WhatsApp handoff only when the response contains an authorized number. The two actions require a user tap.

**Automated evidence.** The isolated MySQL suite passed 35 tests and 632 assertions. It covered both enquiry directions, sender and owner access, unrelated users, contact visibility, exact terms, notification recipients, duplicate suppression, zero-stock rejection and unchanged stock after submission. Flutter regression passed 48 tests including typed enquiry data and draft retry identity. The approved Android minimum remains API 24. The Android device handoff still needs execution on a device.

**Pending owner decisions.** The approved sequence is New → Responded → Closed. Who can perform Responded → Closed remains open. At zero stock, new enquiries and offers are blocked. Whether the unavailable listing remains visible in discovery, favourites and detail also remains open. The combined physical review is deferred. The offer and notification screens and end-to-end reservation tests remain outstanding.
