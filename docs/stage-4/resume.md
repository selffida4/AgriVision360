# Stage 4 device testing handoff

Branch `feature/stage-4-marketplace`. Implementation through `bf19b91`. [Verification report](verification/report.md) · [Bilingual host previews and physical evidence](verification/) · [Stage 3 walkthrough](../stage-3/verification/report.md).

On the Vivo 1907 running Android 12, the separate Stage 4 review installation passed these physical checks:

- The Urdu Service Provider opened a response notification, confirmed enquiry closure and read both original messages afterward. Isolated SQL confirmed the sender as closer and preserved the first closure timestamp. [Closed enquiry](verification/vivo/M21-closed-ur.png).
- The English Farmer opened incoming offer 4 for the Millet listing, confirmed acceptance and checked listing detail. The 70.000 kg reservation reduced availability to 0.000 kg. The listing kept its advertised 1.5 maund. [Acceptance](verification/vivo/M23-accept-confirm-en.png) · [Unavailable listing](verification/vivo/M18-unavailable-en.png).
- The Farmer confirmed cancellation on the same offer. Listing detail returned to **70.000 kg** and continued to display **1.5 maund advertised**. Independent SQL confirmed cancelled status and the original expiry of 8 January 2027. [Cancellation](verification/vivo/M23-cancel-confirm-en.png) · [Restored stock](verification/vivo/M18-restored-en.png).

The isolated review API uses 127.0.0.1:8319 and USB reverse forwarding. MySQL uses port 33319, schema `agrivision360_stage3_review`. The owner database on port 33307 is separate. Review farm 4, field 4, Millet cycle 5, batch 5, listing 3, enquiry 4 and offer 4 belong to the physical verification journey. Records created afterwards for the Stage 3 walkthrough may change the current remaining balance; the screenshots document each observation at the time it was made.

Continue testing in the existing review app. The original-package 08:00 planting notification (FR-031/AT-16) remains unverified. Keep owner visual acceptance, device performance, Pixel 8 verification and the older-device release pass open. Stage 5 still requires separate approval.
