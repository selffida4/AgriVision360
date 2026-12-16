// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get librarySearch => 'Search article titles';

  @override
  String get libraryCrop => 'All crops';

  @override
  String get libraryTopic => 'All topics';

  @override
  String get libraryClear => 'Reset filters';

  @override
  String get libraryEmpty => 'No reviewed articles have been published yet.';

  @override
  String get libraryNone => 'No articles match these filters.';

  @override
  String get libraryFailed =>
      'Could not load the library. Check your connection and retry.';

  @override
  String get libraryGone => 'This article is no longer available.';

  @override
  String get libraryLanguage =>
      'This article is unavailable in your selected language. Choose an available version below.';

  @override
  String get libraryReview => 'Reviewed';

  @override
  String get librarySource => 'Source';

  @override
  String get librarySourceError => 'Could not open this source.';

  @override
  String get libraryMore => 'Load more articles';

  @override
  String get libraryNote =>
      'General educational information. For advice about your own crop, consult a qualified local specialist.';

  @override
  String get libraryFind => 'Search';

  @override
  String get modDismissed => 'Report dismissed';

  @override
  String get modHidden => 'Listing hidden';

  @override
  String get modRestored => 'Listing moderation restriction cleared';

  @override
  String get modSuspended => 'Account suspended';

  @override
  String get modReinstated => 'Account reinstated';

  @override
  String get decisionReason => 'Reason (required)';

  @override
  String get closureConflict =>
      'The record or checklist has changed. Reload and check the blockers.';

  @override
  String get resolveEstimate => 'Did not occur';

  @override
  String get resolveExplain =>
      'Mark the whole estimate as not incurred? The original amount and all crop shares remain in history.';

  @override
  String get allSalesRecorded =>
      'All applicable completed sales have been recorded.';

  @override
  String get allExpensesRecorded =>
      'All applicable expenses have been recorded.';

  @override
  String get excludeUnsold =>
      'I confirm unsold produce contributes no revenue or final profit.';

  @override
  String get closeCrop => 'Close crop cycle';

  @override
  String get reopenCrop => 'Reopen crop cycle';

  @override
  String get reopenExplain =>
      'The crop will return to harvested. Reports will show result to date until the checklist is completed again.';

  @override
  String get approachingAdvice =>
      'Review unfinished work scheduled by the expected harvest date in the next seven days, including today.';

  @override
  String get compareAdvice =>
      'Compare live proposals on this listing. Cost completeness determines which offers can be ranked.';

  @override
  String get performanceAdvice =>
      'Review the difference between the plan and the recorded outcome.';

  @override
  String get expectedFigure => 'Expected';

  @override
  String get recordedFigure => 'Recorded';

  @override
  String get belowPlan => 'Below plan';

  @override
  String get abovePlan => 'Above plan';

  @override
  String get harvestDifference => 'Recorded harvest minus expected harvest';

  @override
  String get cropAdvice => 'Recommendations';

  @override
  String get noAdvice => 'No current recommendations.';

  @override
  String get adviceRule => 'Rule';

  @override
  String get overdueAdvice =>
      'Review this unfinished activity. Its planned date has passed.';

  @override
  String get overrunAdvice =>
      'Review spending. Recorded actual costs exceed the planned budget.';

  @override
  String get missingAdvice =>
      'Review the missing information before relying on the financial result.';

  @override
  String get adviceLimit =>
      'Based on your records. Check uncertain field conditions with a qualified local adviser.';

  @override
  String get reviewRecord => 'Review source record';

  @override
  String get dismissAdvice => 'Dismiss suggestion';

  @override
  String get adviceDismissed => 'Suggestion dismissed.';

  @override
  String get closureChecklist => 'Crop closure checklist';

  @override
  String get cropFinancialReport => 'Crop financial report';

  @override
  String get soldQuantityReport => 'Quantity report';

  @override
  String get reportSeason => 'Season';

  @override
  String get harvestCompleteCheck => 'Harvesting complete';

  @override
  String get blockingListing => 'Open listing';

  @override
  String get blockingOffer => 'Pending accepted offer';

  @override
  String get unsoldRecorded => 'Recorded unsold quantity';

  @override
  String get reportPrintPreview => 'Print preview';

  @override
  String get finalCropProfit => 'Final recorded crop profit';

  @override
  String get cropResultToDate => 'Recorded result to date';

  @override
  String get reportBasis => 'Basis of report';

  @override
  String get reportLimitations =>
      'Based on Farmer records. Unsold produce earns no recorded revenue. Unrecorded family labour, rent or financing costs may affect the outcome.';

  @override
  String get printDialogOpened =>
      'Print options opened. Check the device for job status.';

  @override
  String get printUnavailable => 'Unable to open device print options.';

  @override
  String get printSave => 'Print or save';

  @override
  String get correctSale => 'Correct completed sale';

  @override
  String get saleCorrectionReason => 'Reason for correction (required)';

  @override
  String get missingSaleCosts => 'Known outstanding selling costs';

  @override
  String get saleCostApplies => 'Applies to this sale';

  @override
  String get confirmSaleCosts => 'Confirm selling costs complete';

  @override
  String get saleCostsConfirmed => 'Selling costs confirmed by the Farmer';

  @override
  String get saleCorrected => 'Sale correction recorded.';

  @override
  String get saleStale =>
      'This sale changed. Reopen it to review the latest figures before correcting it.';

  @override
  String get addCropCycle => 'Add crop cycle';

  @override
  String get costBreakdown => 'Estimated cost breakdown';

  @override
  String get missingPlans => 'Cycles without a recorded budget';

  @override
  String get dashboardEmpty => 'No records yet';

  @override
  String get removeRow => 'Remove allocation row';

  @override
  String get saleBatchMismatch =>
      'Batch allocations must add up to the sold quantity.';

  @override
  String get saleCompleted => 'Sale completed';

  @override
  String get salesTitle => 'Recorded sales';

  @override
  String get recordSale => 'Record sale';

  @override
  String get saleDetails => 'Sale details';

  @override
  String get saleBuyer => 'Buyer description';

  @override
  String get saleDate => 'Sale date';

  @override
  String get soldQuantity => 'Sold quantity';

  @override
  String get achievedPrice => 'Achieved price (PKR)';

  @override
  String get saleBatches => 'Harvest allocations';

  @override
  String get addBatch => 'Add batch';

  @override
  String get sellingAlloc => 'Allocate selling cost';

  @override
  String get actualCosts => 'Allocated recorded selling costs';

  @override
  String get grossPreview => 'Unconfirmed gross preview';

  @override
  String get saleRevenue => 'Recorded sale revenue';

  @override
  String get saleNet => 'Recorded net proceeds';

  @override
  String get saleCostNote =>
      'Based on allocated actual selling costs. Farmer-entered; not independently verified or final crop profit.';

  @override
  String get costIncomplete =>
      'Selling costs are incomplete; unknown amounts are excluded.';

  @override
  String get costComplete =>
      'I have recorded and allocated all selling costs for this sale.';

  @override
  String get externalSale => 'External sale';

  @override
  String get linkedOffer => 'Linked accepted offer';

  @override
  String get linkCost => 'Link actual selling expense';

  @override
  String get confirmSale => 'Confirm sale record';

  @override
  String get saleUnconfirmed =>
      'Sale outcome unconfirmed. Retry the same submission to check its receipt.';

  @override
  String get noSales => 'No recorded sales for this crop.';

  @override
  String get cropShareCap => 'Eligible crop-share cap';

  @override
  String get saleCostLeft => 'Available for sale allocation';

  @override
  String get saleChooseCycle => 'Select crop cycle';

  @override
  String get saleHistory => 'View recorded sales';

  @override
  String get saleCostsHeader => 'Selling expenses for this crop';

  @override
  String get saleCostTotal => 'Allocated to sales';

  @override
  String get confirmSaleMessage =>
      'Record this completed sale and deduct the allocated harvest quantities?';

  @override
  String get soldStockNotice =>
      'Remaining stock accounts for recorded losses, completed sales and accepted reservations.';

  @override
  String get compareOffers => 'Compare offers';

  @override
  String get highestEstimate =>
      'Highest estimated net proceeds among complete offers';

  @override
  String get completeEstimates =>
      'Complete estimates · ranked by total net proceeds';

  @override
  String get incompleteEstimates => 'Incomplete estimates · unranked';

  @override
  String get compareNotice =>
      'These are estimates. Comparison does not guarantee a return or reserve stock.';

  @override
  String get maximumEstimate => 'Maximum if missing costs were zero';

  @override
  String get offerRank => 'Rank';

  @override
  String get offerTie => 'Tie';

  @override
  String get netPerMaund => 'Estimated net per maund';

  @override
  String get proposedGross => 'Proposed gross value';

  @override
  String get knownCosts => 'Known estimated selling costs';

  @override
  String get missingCouldLead =>
      'Missing costs could affect which offer leads.';

  @override
  String get viewTerms => 'View offer terms';

  @override
  String get commissionPct => 'Commission rate (% of gross value)';

  @override
  String get mkIncomingOffers => 'Incoming offers';

  @override
  String get mkSubmittedOffers => 'Submitted offers';

  @override
  String get availableOnly => 'Available only';

  @override
  String get closedByOwner => 'Closed by listing owner';

  @override
  String get closedBySender => 'Closed by sender';

  @override
  String get closeEnquiry => 'Close enquiry';

  @override
  String get confirmEnquiryClose =>
      'Close this enquiry? The message and response will remain in its history.';

  @override
  String get enquiryClosed => 'Enquiry closed.';

  @override
  String get mkOffers => 'Crop offers';

  @override
  String get mkSubmit => 'Submit offer';

  @override
  String get mkVerbal => 'Record verbal offer';

  @override
  String get mkAccepted => 'Accepted';

  @override
  String get mkProposed => 'Proposed';

  @override
  String get mkDeclined => 'Declined';

  @override
  String get mkWithdrawn => 'Withdrawn';

  @override
  String get mkCancelled => 'Cancelled';

  @override
  String get mkEnded => 'Ended';

  @override
  String get mkAccept => 'Accept offer';

  @override
  String get mkDecline => 'Decline offer';

  @override
  String get mkWithdraw => 'Withdraw offer';

  @override
  String get mkCancel => 'Cancel accepted offer';

  @override
  String get mkPrice => 'Offered price (PKR)';

  @override
  String get mkQty => 'Offered quantity';

  @override
  String get mkValidity => 'Validity in minutes (maximum 1,440)';

  @override
  String get mkWarning =>
      'A proposal reserves no stock. Maximum validity is 24 hours.';

  @override
  String get mkManual => 'Manual verbal offer · fixed 24 hours';

  @override
  String get mkInApp => 'In-app offer';

  @override
  String get mkCosts =>
      'Estimated selling costs (PKR). Leave unknown costs blank.';

  @override
  String get mkBuyer => 'Buyer name (optional)';

  @override
  String get mkContact => 'Buyer contact (optional)';

  @override
  String get mkNoOffers => 'No matching offers.';

  @override
  String get mkReserve => 'Reserved quantity';

  @override
  String get mkHistory => 'Status history';

  @override
  String get mkUnavailable =>
      'Stock unavailable. New enquiries and offers are blocked.';

  @override
  String get mkNotice => 'Notifications';

  @override
  String get mkNoNotice => 'No notifications yet.';

  @override
  String get mkExpiredOffer => 'Offer expired';

  @override
  String get mkExpiredListing => 'Listing expired';

  @override
  String get mkOtherCost => 'Other selling costs';

  @override
  String get mkStatus => 'Offer status';

  @override
  String get mkListingId => 'Listing number';

  @override
  String get mkConfirm => 'Confirm';

  @override
  String get mkRead => 'Read';

  @override
  String get mkUnread => 'Unread';

  @override
  String get mkReceived => 'Offer received';

  @override
  String get mkEnquiryReceived => 'Enquiry received';

  @override
  String get mkEnquiryResponse => 'Enquiry answered';

  @override
  String get mkListingClosed => 'Listing closed';

  @override
  String get mkListingRemoved => 'Listing removed';

  @override
  String get mkOfferExpiry => 'Offer expires';

  @override
  String get marketProposedPrice => 'Proposed price (PKR, optional)';

  @override
  String get marketContactUnavailable =>
      'This device could not open the contact action.';

  @override
  String get marketWhatsApp => 'Open WhatsApp';

  @override
  String get marketCall => 'Open dialler';

  @override
  String get marketNew => 'New';

  @override
  String get marketResponded => 'Responded';

  @override
  String get marketEnquiries => 'Enquiries';

  @override
  String get marketMessage => 'Message (optional)';

  @override
  String get marketOptionalQty => 'Proposed quantity (optional)';

  @override
  String get marketEnquirySent => 'Message saved.';

  @override
  String get marketSendEnquiry => 'Send enquiry';

  @override
  String get marketIncoming => 'Received';

  @override
  String get marketOutgoing => 'Sent';

  @override
  String get marketReply => 'Respond';

  @override
  String get marketNoEnquiries => 'No enquiries here yet.';

  @override
  String get marketPriceUpdated => 'Price updated';

  @override
  String get marketExpires => 'Listing expires';

  @override
  String get marketFilters => 'Listing filters';

  @override
  String get marketAll => 'All types';

  @override
  String get marketApply => 'Apply filters';

  @override
  String get marketDetails => 'Listing details';

  @override
  String get marketActive => 'Active';

  @override
  String get marketPaused => 'Paused';

  @override
  String get marketClosed => 'Closed';

  @override
  String get marketExpired => 'Expired';

  @override
  String get marketUnavailable => 'Unavailable';

  @override
  String get marketPartial => 'Partially available';

  @override
  String get marketDraftStatus => 'Draft';

  @override
  String get marketPause => 'Pause listing';

  @override
  String get marketResume => 'Resume listing';

  @override
  String get marketClose => 'Close listing';

  @override
  String get marketAdvertised => 'Advertised quantity';

  @override
  String get marketOptionalPrice => 'Asking price (PKR, optional)';

  @override
  String get marketStale => 'Price may be outdated';

  @override
  String get marketContactForPrice => 'Contact farmer for price';

  @override
  String get marketPerKg => 'Per kg';

  @override
  String get marketPerMaund => 'Per maund';

  @override
  String get marketRemovePhoto => 'Remove photo';

  @override
  String get marketSelectPhoto => 'Select a photo';

  @override
  String get marketUploadPhoto => 'Upload selected photo';

  @override
  String get marketImageRules =>
      'Choose a JPG, PNG or WebP image up to 2 MB. Maximum five photos.';

  @override
  String get marketSearch => 'Search listings';

  @override
  String get marketFavourites => 'Favourites';

  @override
  String get marketEdit => 'Edit listing';

  @override
  String get marketBilling => 'Billing unit';

  @override
  String get marketCategory => 'Listing type';

  @override
  String get marketTitle => 'Title';

  @override
  String get marketAvailability => 'Availability';

  @override
  String get marketCreate => 'Create listing';

  @override
  String get marketPublish => 'Publish';

  @override
  String get marketDraft => 'Save draft';

  @override
  String get marketReport => 'Report';

  @override
  String get marketReportOwner => 'Report listing owner';

  @override
  String get marketReason => 'Reason for reporting';

  @override
  String get marketExplain => 'Explanation (optional)';

  @override
  String get marketReceipt => 'Your report was received for admin review.';

  @override
  String get marketSubmit => 'Submit report';

  @override
  String get marketEmpty => 'No listings found.';

  @override
  String get marketNext => 'Next page';

  @override
  String get marketPrevious => 'Previous page';

  @override
  String get marketItem => 'Per item';

  @override
  String get marketHour => 'Per hour';

  @override
  String get marketDay => 'Per day';

  @override
  String get marketAcre => 'Per acre';

  @override
  String get marketJob => 'Per job';

  @override
  String get marketFraud => 'Suspected fraud';

  @override
  String get marketMisleading => 'Misleading information';

  @override
  String get marketAbuse => 'Abusive or inappropriate content';

  @override
  String get marketSpam => 'Spam';

  @override
  String get marketOther => 'Other';

  @override
  String get marketInvalid => 'Review this value.';

  @override
  String get sharedExpense => 'Shared expense';

  @override
  String get sharedHint =>
      'Allocate crop shares after saving. Unallocated amounts stay outside crop budgets.';

  @override
  String get originalExpense => 'Original expense';

  @override
  String get savedAllocation => 'Saved allocation';

  @override
  String get unallocated => 'Unallocated';

  @override
  String get shareGuidance =>
      'Enter each crop’s share. The total may be less than or equal to the original expense.';

  @override
  String get emptyShares => 'No crop shares entered.';

  @override
  String get shareReview => 'Review the highlighted allocation rows.';

  @override
  String get cropShareAmount => 'Crop share (PKR)';

  @override
  String get shareLimit =>
      'Enter a positive share within the original expense limit.';

  @override
  String get addShare => 'Add crop share';

  @override
  String get removeShare => 'Remove row';

  @override
  String get noEligibleCrops => 'No eligible crop cycles.';

  @override
  String get sharesSaved =>
      'Crop shares saved. Affected budgets have been updated.';

  @override
  String get expAllocationLimit =>
      'The amount is below the existing crop shares. Review the allocations.';

  @override
  String get expHeading => 'Expenses & budget';

  @override
  String get expRemaining => 'Remaining budget';

  @override
  String get expUtilization => 'Budget utilization';

  @override
  String get expActual => 'Farmer-confirmed actual expenses';

  @override
  String get expEstimate => 'Estimated expenses';

  @override
  String get expStatus => 'Expense status';

  @override
  String get expEstimatedOne => 'Estimated · awaiting confirmation';

  @override
  String get expActualOne => 'Actual · confirmed by the farmer';

  @override
  String get expExplain =>
      'Estimated expenses are excluded from actual spending until you confirm them.';

  @override
  String get expConfirm => 'Confirm as actual';

  @override
  String get expPrompt => 'Confirm this amount as an actual expense?';

  @override
  String get expUpdated =>
      'Expense confirmed. The affected budgets have been updated.';

  @override
  String get expCreate => 'Record expense';

  @override
  String get expEdit => 'Edit expense';

  @override
  String get expDetail => 'Expense details';

  @override
  String get expAmount => 'Amount (PKR)';

  @override
  String get expCategory => 'Expense category';

  @override
  String get expPhase => 'Cost phase';

  @override
  String get expGuidance =>
      'The category suggests a phase. Choose the phase that applies to this expense.';

  @override
  String get expDate => 'Expense date';

  @override
  String get expDescription => 'Description';

  @override
  String get expPlanned => 'Planned';

  @override
  String get expSpent => 'Actual spent';

  @override
  String get expOverrun => 'Over budget';

  @override
  String get expByPhase => 'Actual expenses by phase';

  @override
  String get expEmpty => 'No matching expense records on this page.';

  @override
  String get expNoActual => 'No actual expenses recorded.';

  @override
  String get expFilter => 'All phases';

  @override
  String get expCrop => 'Crop cycle';

  @override
  String get expActivity => 'Linked activity (optional)';

  @override
  String get expHarvest => 'Linked harvest (optional)';

  @override
  String get expNone => 'None';

  @override
  String get expUnavailable => 'Unavailable';

  @override
  String get expAdjust => 'Confirm or correct the amount';

  @override
  String get expAllocate => 'Allocate across crops';

  @override
  String get costCultivation => 'Cultivation';

  @override
  String get costHarvestPostHarvest => 'Harvest & post-harvest';

  @override
  String get costSelling => 'Selling';

  @override
  String get costSeeds => 'Seeds';

  @override
  String get costFertilizer => 'Fertilizer';

  @override
  String get costCropProtection => 'Crop protection inputs';

  @override
  String get costLabour => 'Labour';

  @override
  String get costMachinery => 'Machinery';

  @override
  String get costIrrigation => 'Irrigation';

  @override
  String get costFuelElectricity => 'Fuel and electricity';

  @override
  String get costCultivationActivities => 'Cultivation activities';

  @override
  String get costHarvesting => 'Harvesting';

  @override
  String get costStorage => 'Storage';

  @override
  String get costPackaging => 'Packaging';

  @override
  String get costTransport => 'Transport';

  @override
  String get costLoadingUnloading => 'Loading and unloading';

  @override
  String get costCommission => 'Commission';

  @override
  String get costOther => 'Other';

  @override
  String get lossRecords => 'Batch losses';

  @override
  String get lossQuantity => 'Loss quantity';

  @override
  String get lossDate => 'Loss date';

  @override
  String get lossHistory => 'Loss history';

  @override
  String get noLosses => 'No losses recorded for this batch.';

  @override
  String get recordLoss => 'Record loss';

  @override
  String get correctLoss => 'Correct loss';

  @override
  String get reverseLoss => 'Reverse loss';

  @override
  String get reverseLossPrompt =>
      'Return this loss quantity to the batch? The original entry will remain in history.';

  @override
  String get lossRestored => 'Loss reversed. The quantity is available again.';

  @override
  String get lossReversed => 'Reversed';

  @override
  String get lossTooLarge =>
      'This change would leave less than zero available. Check the updated balance.';

  @override
  String get harvestRecords => 'Harvest records';

  @override
  String get harvestBatches => 'Harvest batches';

  @override
  String get harvestBatch => 'Harvest batch';

  @override
  String get noHarvestBatches => 'No harvests recorded for this crop cycle.';

  @override
  String get recordHarvest => 'Record harvest';

  @override
  String get correctHarvest => 'Correct harvest';

  @override
  String get harvestGrade => 'Quality grade (optional)';

  @override
  String get harvestNotes => 'Notes (optional)';

  @override
  String get harvestDate => 'Harvest date';

  @override
  String get harvestQuantity => 'Harvest quantity';

  @override
  String get remainingQuantity => 'Remaining quantity';

  @override
  String get recordedHarvest => 'Recorded harvest';

  @override
  String get recordedLosses => 'Recorded losses';

  @override
  String get stockSourcesNotice =>
      'Remaining stock accounts for recorded losses and accepted offers. Sale records are not yet available.';

  @override
  String get confirmCorrection => 'Save the corrected values to this record?';

  @override
  String get correctionsTitle => 'Correction history';

  @override
  String get resetFilters => 'Reset filters';

  @override
  String get hasActivities => 'Activities on this date';

  @override
  String get expectedHarvestLabel => 'Expected harvest';

  @override
  String get budgetHeading => 'Planned operating budget';

  @override
  String get expensesUnavailable => 'Expense records not yet available';

  @override
  String seasonCaption(String season) {
    return '$season season';
  }

  @override
  String originalEntry(String value) {
    return 'Entered: $value';
  }

  @override
  String get cropOverview => 'Crop details';

  @override
  String get cropDetails => 'Crop information';

  @override
  String get rupeePrefix => 'Rs';

  @override
  String get activityStatusLabel => 'Activity status';

  @override
  String get calendarTitle => 'Activity calendar';

  @override
  String get scheduleActivity => 'Schedule activity';

  @override
  String get activityType => 'Activity type';

  @override
  String get plannedDate => 'Planned date';

  @override
  String get completedDate => 'Completion date';

  @override
  String get activityDescription => 'Description';

  @override
  String get anyDate => 'All dates';

  @override
  String get anyStatus => 'All statuses';

  @override
  String get scheduledLabel => 'Scheduled';

  @override
  String get overdueLabel => 'Overdue';

  @override
  String get postponedLabel => 'Postponed';

  @override
  String get cancelledLabel => 'Cancelled';

  @override
  String get completeAction => 'Mark completed';

  @override
  String get postponeAction => 'Postpone';

  @override
  String get cancelActivity => 'Cancel activity';

  @override
  String get activityEmpty => 'No activities match these filters.';

  @override
  String get typePrep => 'Field preparation';

  @override
  String get typePlant => 'Planting';

  @override
  String get typeWater => 'Irrigation';

  @override
  String get typeFeed => 'Fertilizer application';

  @override
  String get typePest => 'Pest management';

  @override
  String get typeHarvest => 'Harvesting';

  @override
  String get typeOther => 'Other';

  @override
  String get reminderBlocked =>
      'Device notifications are turned off. Your activities remain in the calendar.';

  @override
  String get alarmBlocked =>
      'Allow exact alarms to receive reminders at 08:00.';

  @override
  String get reminderUnavailable =>
      'Device reminders could not be updated. Your activity records are still available.';

  @override
  String get managePermissions => 'Reminder permissions';

  @override
  String get activitySaved => 'Activity saved.';

  @override
  String get staleActivity => 'This activity changed. Review its latest state.';

  @override
  String get editActivity => 'Edit activity';

  @override
  String get todayLocal => '08:00 · device local time';

  @override
  String get laterDate => 'Choose a later planned date.';

  @override
  String get newCycle => 'Create crop cycle';

  @override
  String get editCycle => 'Edit crop cycle';

  @override
  String get cropName => 'Crop name';

  @override
  String get varietyName => 'Variety';

  @override
  String get seasonName => 'Season';

  @override
  String get sowingDateLabel => 'Sowing date';

  @override
  String get expectedDate => 'Expected harvest date';

  @override
  String get expectedQuantity => 'Expected harvest quantity';

  @override
  String get cropUnit => 'Crop quantity unit';

  @override
  String get unitKg => 'kg';

  @override
  String get unitMaund => 'maund';

  @override
  String get planBudget => 'Planned operating budget (PKR)';

  @override
  String get startGrowing => 'Mark as growing';

  @override
  String get finishHarvest => 'Mark harvesting complete';

  @override
  String get planStatus => 'Cycle status';

  @override
  String get noRecorded =>
      'Recorded harvest and expenses will appear when those records are available.';

  @override
  String get notRecorded => 'Not recorded';

  @override
  String get cycleUpdated => 'Crop cycle updated.';

  @override
  String get staleCycle =>
      'The cycle state changed. Review the current record.';

  @override
  String get wheatCrop => 'Wheat';

  @override
  String get riceCrop => 'Rice';

  @override
  String get cottonCrop => 'Cotton';

  @override
  String get maizeCrop => 'Maize';

  @override
  String get sugarcaneCrop => 'Sugarcane';

  @override
  String get potatoCrop => 'Potato';

  @override
  String get onionCrop => 'Onion';

  @override
  String get tomatoCrop => 'Tomato';

  @override
  String get mangoCrop => 'Mango';

  @override
  String get citrusCrop => 'Citrus';

  @override
  String get fodderCrop => 'Fodder';

  @override
  String get pulsesCrop => 'Pulses';

  @override
  String get farmCreate => 'Create farm';

  @override
  String get farmEdit => 'Edit farm';

  @override
  String get fieldCreate => 'Add field';

  @override
  String get fieldEdit => 'Edit field';

  @override
  String get farmName => 'Farm name';

  @override
  String get fieldName => 'Field name';

  @override
  String get farmLocation => 'Location description';

  @override
  String get landArea => 'Recorded area';

  @override
  String get landUnit => 'Area unit';

  @override
  String get acreUnit => 'Acre';

  @override
  String get kanalUnit => 'Kanal';

  @override
  String get soilNotes => 'Soil notes (optional)';

  @override
  String get waterNotes => 'Water notes (optional)';

  @override
  String get farmSave => 'Save';

  @override
  String get farmSaved => 'Record saved.';

  @override
  String get farmArchived => 'Archived';

  @override
  String get farmArchive => 'Archive';

  @override
  String get farmDelete => 'Delete permanently';

  @override
  String get farmCancel => 'Cancel';

  @override
  String get farmCount => 'Fields';

  @override
  String get fieldList => 'Fields';

  @override
  String get cycleHistory => 'Crop cycles';

  @override
  String get emptyFarms =>
      'Your farms will appear here. Create your first farm to add a field.';

  @override
  String get emptyFields => 'This farm has no fields yet.';

  @override
  String get emptyHistory => 'No crop cycles recorded for this field.';

  @override
  String get farmDeleteWarning =>
      'Deletion is permanent. All affected fields will also be deleted.';

  @override
  String get fieldDeleteWarning => 'This field will be permanently deleted.';

  @override
  String get archiveWarning =>
      'Archiving preserves the history and makes the record read-only.';

  @override
  String get hasFarmHistory =>
      'Linked history prevents deletion. You can archive the record once active cycles finish.';

  @override
  String get hasActiveCycles =>
      'Finish the active crop cycles before archiving.';

  @override
  String get farmReadOnly => 'Archived records are read-only.';

  @override
  String get fieldCountChanged =>
      'The field count changed. Review the updated count and confirm again.';

  @override
  String get farmDeleted => 'Record deleted.';

  @override
  String get farmArchivedSuccess => 'Record archived.';

  @override
  String get badArea => 'Enter a positive area with up to six decimal places.';

  @override
  String get checkFarmValue => 'Check this value.';

  @override
  String get nextPageLabel => 'Next page';

  @override
  String get prevPageLabel => 'Previous page';

  @override
  String get cropPlanned => 'Planned';

  @override
  String get cropGrowing => 'Growing';

  @override
  String get cropHarvested => 'Harvested';

  @override
  String get cropCompleted => 'Completed';

  @override
  String get signIn => 'Sign in';

  @override
  String get createAccount => 'Create account';

  @override
  String get accountCreated => 'Account created. Sign in to continue.';

  @override
  String get phoneEmail => 'Phone number or email';

  @override
  String get password => 'Password';

  @override
  String get passwordConfirm => 'Confirm password';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get passwordRecovery => 'Password recovery';

  @override
  String get recoveryHelp =>
      'Enter the email on your account. If your account has no email, contact an administrator and verify your registered phone number.';

  @override
  String get sendReset => 'Send reset link';

  @override
  String get resetSent => 'If an account matches, a reset link will be sent.';

  @override
  String get changePassword => 'Change password';

  @override
  String get temporaryPassword =>
      'Replace your temporary password before continuing.';

  @override
  String get passwordChanged => 'Password updated. Sign in again.';

  @override
  String get farmer => 'Farmer';

  @override
  String get serviceProvider => 'Service Provider';

  @override
  String get role => 'Account type';

  @override
  String get fullName => 'Full name';

  @override
  String get phone => 'Phone number';

  @override
  String get email => 'Email';

  @override
  String get optionalEmail => 'Email (optional)';

  @override
  String get district => 'District';

  @override
  String get serviceArea => 'Service area';

  @override
  String get categories => 'Service categories';

  @override
  String get machinerySales => 'Machinery sales';

  @override
  String get machineryRental => 'Machinery rental';

  @override
  String get labour => 'Labour';

  @override
  String get agriculturalServices => 'Agricultural services';

  @override
  String get noCategories => 'No service categories are available.';

  @override
  String get language => 'Language';

  @override
  String get home => 'Home';

  @override
  String get farmerHome => 'Farmer dashboard';

  @override
  String get providerHome => 'Service Provider dashboard';

  @override
  String get myFarm => 'My Farm';

  @override
  String get marketplace => 'Marketplace';

  @override
  String get myListings => 'My Listings';

  @override
  String get knowledge => 'Knowledge';

  @override
  String get profile => 'Profile';

  @override
  String get dueActivities => 'Due activities';

  @override
  String get budget => 'Crop budget';

  @override
  String get harvest => 'Available harvest';

  @override
  String get offers => 'Offers';

  @override
  String get cropDiscovery => 'Crop discovery';

  @override
  String get invalidReportTarget =>
      'This report link is invalid. Open the listing, offer or profile and try again.';

  @override
  String get visibility => 'Contact visibility';

  @override
  String get hidden => 'Hidden';

  @override
  String get dealContacts => 'Deal contacts';

  @override
  String get allSignedIn => 'All signed-in users';

  @override
  String get visibilityHelp =>
      'Your contact details are never shown on the public website.';

  @override
  String get signOut => 'Sign out';

  @override
  String get save => 'Save changes';

  @override
  String get saved => 'Profile saved.';

  @override
  String get retry => 'Try again';

  @override
  String get connecting => 'Checking your session…';

  @override
  String get connectionFailed => 'Unable to connect. Try again.';

  @override
  String get invalidCredentials => 'The sign-in details are incorrect.';

  @override
  String get genericError => 'The request could not be completed. Try again.';

  @override
  String get tooMany => 'Too many attempts. Please try again later.';

  @override
  String get requiredField => 'This field is required.';

  @override
  String get invalidField => 'Check this value and try again.';

  @override
  String get invalidPhone => 'Enter a valid phone number.';

  @override
  String get alreadyUsed => 'This value is already in use.';

  @override
  String get invalidEmail => 'Enter a valid email address.';

  @override
  String get passwordLength =>
      'Use 8 to 72 characters without exceeding 72 bytes.';

  @override
  String get passwordMismatch => 'The passwords do not match.';

  @override
  String get wrongPassword => 'Check your current password.';

  @override
  String get differentPassword => 'Choose a different password.';

  @override
  String get selectCategory => 'Select at least one service category.';

  @override
  String get forbidden => 'This action is unavailable for your account.';

  @override
  String get sessionExpired => 'Your session has ended. Please sign in again.';

  @override
  String get configurationError => 'A valid API address is required.';

  @override
  String get accountSection => 'Account';
}
