# Stage 5 financial workflows

Base: Stage 4 commit `5d2569d`. Branch: `feature/stage-5-offer-comparison-sales`. Prior-stage visual, device, performance and regression checks are deferred by the owner.

M25 ranks only unexpired proposed offers on the Farmer's selected listing. An optional ID subset narrows the calculation. In-app and verbal proposals share the calculation. The hero and complete cards use total estimated proceeds, and the incomplete cards show a ceiling and each missing cost. Laravel calculates in decimal, retains exact values for ranking and ties, and rounds displayed PKR half-up at the end. Comparison performs reads only. A change to offer entry permits a percentage commission instead of a fixed PKR commission. The four [reference images](references/) are design material only.

**Approved Stage 5 sale decisions.** Record completed sales even when costs are incomplete. Deduct only explicitly allocated Farmer-confirmed actual selling expenses. Display estimates separately, disclose missing costs, and identify recorded net proceeds as based on recorded allocated actual costs. Confirm estimates on their existing record, revalidate limits and refresh. A linked sale may fulfil less than or exactly the accepted quantity. Any excess needs a separate external sale. Stage 6 closure policy remains deferred.

M28 uses buyer/date and achieved terms, per-batch and selling-cost rows, and an unconfirmed gross preview. M29 identifies recorded revenue, allocated selling costs, remaining uncertainty and source harvests. M32 distinguishes the original expense cap and the selected crop-share cap. M04/M05 retain their role layouts and use authenticated summaries. No final crop-profit calculation is part of Stage 5.
