import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ur.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ur'),
  ];

  /// No description provided for @librarySearch.
  ///
  /// In en, this message translates to:
  /// **'Search article titles'**
  String get librarySearch;

  /// No description provided for @libraryCrop.
  ///
  /// In en, this message translates to:
  /// **'All crops'**
  String get libraryCrop;

  /// No description provided for @libraryTopic.
  ///
  /// In en, this message translates to:
  /// **'All topics'**
  String get libraryTopic;

  /// No description provided for @libraryClear.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get libraryClear;

  /// No description provided for @libraryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No reviewed articles have been published yet.'**
  String get libraryEmpty;

  /// No description provided for @libraryNone.
  ///
  /// In en, this message translates to:
  /// **'No articles match these filters.'**
  String get libraryNone;

  /// No description provided for @libraryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the library. Check your connection and retry.'**
  String get libraryFailed;

  /// No description provided for @libraryGone.
  ///
  /// In en, this message translates to:
  /// **'This article is no longer available.'**
  String get libraryGone;

  /// No description provided for @libraryLanguage.
  ///
  /// In en, this message translates to:
  /// **'This article is unavailable in your selected language. Choose an available version below.'**
  String get libraryLanguage;

  /// No description provided for @libraryReview.
  ///
  /// In en, this message translates to:
  /// **'Reviewed'**
  String get libraryReview;

  /// No description provided for @librarySource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get librarySource;

  /// No description provided for @librarySourceError.
  ///
  /// In en, this message translates to:
  /// **'Could not open this source.'**
  String get librarySourceError;

  /// No description provided for @libraryMore.
  ///
  /// In en, this message translates to:
  /// **'Load more articles'**
  String get libraryMore;

  /// No description provided for @libraryNote.
  ///
  /// In en, this message translates to:
  /// **'General educational information. For advice about your own crop, consult a qualified local specialist.'**
  String get libraryNote;

  /// No description provided for @libraryFind.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get libraryFind;

  /// No description provided for @modDismissed.
  ///
  /// In en, this message translates to:
  /// **'Report dismissed'**
  String get modDismissed;

  /// No description provided for @modHidden.
  ///
  /// In en, this message translates to:
  /// **'Listing hidden'**
  String get modHidden;

  /// No description provided for @modRestored.
  ///
  /// In en, this message translates to:
  /// **'Listing moderation restriction cleared'**
  String get modRestored;

  /// No description provided for @modSuspended.
  ///
  /// In en, this message translates to:
  /// **'Account suspended'**
  String get modSuspended;

  /// No description provided for @modReinstated.
  ///
  /// In en, this message translates to:
  /// **'Account reinstated'**
  String get modReinstated;

  /// No description provided for @decisionReason.
  ///
  /// In en, this message translates to:
  /// **'Reason (required)'**
  String get decisionReason;

  /// No description provided for @closureConflict.
  ///
  /// In en, this message translates to:
  /// **'The record or checklist has changed. Reload and check the blockers.'**
  String get closureConflict;

  /// No description provided for @resolveEstimate.
  ///
  /// In en, this message translates to:
  /// **'Did not occur'**
  String get resolveEstimate;

  /// No description provided for @resolveExplain.
  ///
  /// In en, this message translates to:
  /// **'Mark the whole estimate as not incurred? The original amount and all crop shares remain in history.'**
  String get resolveExplain;

  /// No description provided for @allSalesRecorded.
  ///
  /// In en, this message translates to:
  /// **'All applicable completed sales have been recorded.'**
  String get allSalesRecorded;

  /// No description provided for @allExpensesRecorded.
  ///
  /// In en, this message translates to:
  /// **'All applicable expenses have been recorded.'**
  String get allExpensesRecorded;

  /// No description provided for @excludeUnsold.
  ///
  /// In en, this message translates to:
  /// **'I confirm unsold produce contributes no revenue or final profit.'**
  String get excludeUnsold;

  /// No description provided for @closeCrop.
  ///
  /// In en, this message translates to:
  /// **'Close crop cycle'**
  String get closeCrop;

  /// No description provided for @reopenCrop.
  ///
  /// In en, this message translates to:
  /// **'Reopen crop cycle'**
  String get reopenCrop;

  /// No description provided for @reopenExplain.
  ///
  /// In en, this message translates to:
  /// **'The crop will return to harvested. Reports will show result to date until the checklist is completed again.'**
  String get reopenExplain;

  /// No description provided for @approachingAdvice.
  ///
  /// In en, this message translates to:
  /// **'Review unfinished work scheduled by the expected harvest date in the next seven days, including today.'**
  String get approachingAdvice;

  /// No description provided for @compareAdvice.
  ///
  /// In en, this message translates to:
  /// **'Compare live proposals on this listing. Cost completeness determines which offers can be ranked.'**
  String get compareAdvice;

  /// No description provided for @performanceAdvice.
  ///
  /// In en, this message translates to:
  /// **'Review the difference between the plan and the recorded outcome.'**
  String get performanceAdvice;

  /// No description provided for @expectedFigure.
  ///
  /// In en, this message translates to:
  /// **'Expected'**
  String get expectedFigure;

  /// No description provided for @recordedFigure.
  ///
  /// In en, this message translates to:
  /// **'Recorded'**
  String get recordedFigure;

  /// No description provided for @belowPlan.
  ///
  /// In en, this message translates to:
  /// **'Below plan'**
  String get belowPlan;

  /// No description provided for @abovePlan.
  ///
  /// In en, this message translates to:
  /// **'Above plan'**
  String get abovePlan;

  /// No description provided for @harvestDifference.
  ///
  /// In en, this message translates to:
  /// **'Recorded harvest minus expected harvest'**
  String get harvestDifference;

  /// No description provided for @cropAdvice.
  ///
  /// In en, this message translates to:
  /// **'Recommendations'**
  String get cropAdvice;

  /// No description provided for @noAdvice.
  ///
  /// In en, this message translates to:
  /// **'No current recommendations.'**
  String get noAdvice;

  /// No description provided for @adviceRule.
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get adviceRule;

  /// No description provided for @overdueAdvice.
  ///
  /// In en, this message translates to:
  /// **'Review this unfinished activity. Its planned date has passed.'**
  String get overdueAdvice;

  /// No description provided for @overrunAdvice.
  ///
  /// In en, this message translates to:
  /// **'Review spending. Recorded actual costs exceed the planned budget.'**
  String get overrunAdvice;

  /// No description provided for @missingAdvice.
  ///
  /// In en, this message translates to:
  /// **'Review the missing information before relying on the financial result.'**
  String get missingAdvice;

  /// No description provided for @adviceLimit.
  ///
  /// In en, this message translates to:
  /// **'Based on your records. Check uncertain field conditions with a qualified local adviser.'**
  String get adviceLimit;

  /// No description provided for @reviewRecord.
  ///
  /// In en, this message translates to:
  /// **'Review source record'**
  String get reviewRecord;

  /// No description provided for @dismissAdvice.
  ///
  /// In en, this message translates to:
  /// **'Dismiss suggestion'**
  String get dismissAdvice;

  /// No description provided for @adviceDismissed.
  ///
  /// In en, this message translates to:
  /// **'Suggestion dismissed.'**
  String get adviceDismissed;

  /// No description provided for @closureChecklist.
  ///
  /// In en, this message translates to:
  /// **'Crop closure checklist'**
  String get closureChecklist;

  /// No description provided for @cropFinancialReport.
  ///
  /// In en, this message translates to:
  /// **'Crop financial report'**
  String get cropFinancialReport;

  /// No description provided for @soldQuantityReport.
  ///
  /// In en, this message translates to:
  /// **'Quantity report'**
  String get soldQuantityReport;

  /// No description provided for @reportSeason.
  ///
  /// In en, this message translates to:
  /// **'Season'**
  String get reportSeason;

  /// No description provided for @harvestCompleteCheck.
  ///
  /// In en, this message translates to:
  /// **'Harvesting complete'**
  String get harvestCompleteCheck;

  /// No description provided for @blockingListing.
  ///
  /// In en, this message translates to:
  /// **'Open listing'**
  String get blockingListing;

  /// No description provided for @blockingOffer.
  ///
  /// In en, this message translates to:
  /// **'Pending accepted offer'**
  String get blockingOffer;

  /// No description provided for @unsoldRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded unsold quantity'**
  String get unsoldRecorded;

  /// No description provided for @reportPrintPreview.
  ///
  /// In en, this message translates to:
  /// **'Print preview'**
  String get reportPrintPreview;

  /// No description provided for @finalCropProfit.
  ///
  /// In en, this message translates to:
  /// **'Final recorded crop profit'**
  String get finalCropProfit;

  /// No description provided for @cropResultToDate.
  ///
  /// In en, this message translates to:
  /// **'Recorded result to date'**
  String get cropResultToDate;

  /// No description provided for @reportBasis.
  ///
  /// In en, this message translates to:
  /// **'Basis of report'**
  String get reportBasis;

  /// No description provided for @reportLimitations.
  ///
  /// In en, this message translates to:
  /// **'Based on Farmer records. Unsold produce earns no recorded revenue. Unrecorded family labour, rent or financing costs may affect the outcome.'**
  String get reportLimitations;

  /// No description provided for @printDialogOpened.
  ///
  /// In en, this message translates to:
  /// **'Print options opened. Check the device for job status.'**
  String get printDialogOpened;

  /// No description provided for @printUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unable to open device print options.'**
  String get printUnavailable;

  /// No description provided for @printSave.
  ///
  /// In en, this message translates to:
  /// **'Print or save'**
  String get printSave;

  /// No description provided for @correctSale.
  ///
  /// In en, this message translates to:
  /// **'Correct completed sale'**
  String get correctSale;

  /// No description provided for @saleCorrectionReason.
  ///
  /// In en, this message translates to:
  /// **'Reason for correction (required)'**
  String get saleCorrectionReason;

  /// No description provided for @missingSaleCosts.
  ///
  /// In en, this message translates to:
  /// **'Known outstanding selling costs'**
  String get missingSaleCosts;

  /// No description provided for @saleCostApplies.
  ///
  /// In en, this message translates to:
  /// **'Applies to this sale'**
  String get saleCostApplies;

  /// No description provided for @confirmSaleCosts.
  ///
  /// In en, this message translates to:
  /// **'Confirm selling costs complete'**
  String get confirmSaleCosts;

  /// No description provided for @saleCostsConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Selling costs confirmed by the Farmer'**
  String get saleCostsConfirmed;

  /// No description provided for @saleCorrected.
  ///
  /// In en, this message translates to:
  /// **'Sale correction recorded.'**
  String get saleCorrected;

  /// No description provided for @saleStale.
  ///
  /// In en, this message translates to:
  /// **'This sale changed. Reopen it to review the latest figures before correcting it.'**
  String get saleStale;

  /// No description provided for @addCropCycle.
  ///
  /// In en, this message translates to:
  /// **'Add crop cycle'**
  String get addCropCycle;

  /// No description provided for @costBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Estimated cost breakdown'**
  String get costBreakdown;

  /// No description provided for @missingPlans.
  ///
  /// In en, this message translates to:
  /// **'Cycles without a recorded budget'**
  String get missingPlans;

  /// No description provided for @dashboardEmpty.
  ///
  /// In en, this message translates to:
  /// **'No records yet'**
  String get dashboardEmpty;

  /// No description provided for @removeRow.
  ///
  /// In en, this message translates to:
  /// **'Remove allocation row'**
  String get removeRow;

  /// No description provided for @saleBatchMismatch.
  ///
  /// In en, this message translates to:
  /// **'Batch allocations must add up to the sold quantity.'**
  String get saleBatchMismatch;

  /// No description provided for @saleCompleted.
  ///
  /// In en, this message translates to:
  /// **'Sale completed'**
  String get saleCompleted;

  /// No description provided for @salesTitle.
  ///
  /// In en, this message translates to:
  /// **'Recorded sales'**
  String get salesTitle;

  /// No description provided for @recordSale.
  ///
  /// In en, this message translates to:
  /// **'Record sale'**
  String get recordSale;

  /// No description provided for @saleDetails.
  ///
  /// In en, this message translates to:
  /// **'Sale details'**
  String get saleDetails;

  /// No description provided for @saleBuyer.
  ///
  /// In en, this message translates to:
  /// **'Buyer description'**
  String get saleBuyer;

  /// No description provided for @saleDate.
  ///
  /// In en, this message translates to:
  /// **'Sale date'**
  String get saleDate;

  /// No description provided for @soldQuantity.
  ///
  /// In en, this message translates to:
  /// **'Sold quantity'**
  String get soldQuantity;

  /// No description provided for @achievedPrice.
  ///
  /// In en, this message translates to:
  /// **'Achieved price (PKR)'**
  String get achievedPrice;

  /// No description provided for @saleBatches.
  ///
  /// In en, this message translates to:
  /// **'Harvest allocations'**
  String get saleBatches;

  /// No description provided for @addBatch.
  ///
  /// In en, this message translates to:
  /// **'Add batch'**
  String get addBatch;

  /// No description provided for @sellingAlloc.
  ///
  /// In en, this message translates to:
  /// **'Allocate selling cost'**
  String get sellingAlloc;

  /// No description provided for @actualCosts.
  ///
  /// In en, this message translates to:
  /// **'Allocated recorded selling costs'**
  String get actualCosts;

  /// No description provided for @grossPreview.
  ///
  /// In en, this message translates to:
  /// **'Unconfirmed gross preview'**
  String get grossPreview;

  /// No description provided for @saleRevenue.
  ///
  /// In en, this message translates to:
  /// **'Recorded sale revenue'**
  String get saleRevenue;

  /// No description provided for @saleNet.
  ///
  /// In en, this message translates to:
  /// **'Recorded net proceeds'**
  String get saleNet;

  /// No description provided for @saleCostNote.
  ///
  /// In en, this message translates to:
  /// **'Based on allocated actual selling costs. Farmer-entered; not independently verified or final crop profit.'**
  String get saleCostNote;

  /// No description provided for @costIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Selling costs are incomplete; unknown amounts are excluded.'**
  String get costIncomplete;

  /// No description provided for @costComplete.
  ///
  /// In en, this message translates to:
  /// **'I have recorded and allocated all selling costs for this sale.'**
  String get costComplete;

  /// No description provided for @externalSale.
  ///
  /// In en, this message translates to:
  /// **'External sale'**
  String get externalSale;

  /// No description provided for @linkedOffer.
  ///
  /// In en, this message translates to:
  /// **'Linked accepted offer'**
  String get linkedOffer;

  /// No description provided for @linkCost.
  ///
  /// In en, this message translates to:
  /// **'Link actual selling expense'**
  String get linkCost;

  /// No description provided for @confirmSale.
  ///
  /// In en, this message translates to:
  /// **'Confirm sale record'**
  String get confirmSale;

  /// No description provided for @saleUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Sale outcome unconfirmed. Retry the same submission to check its receipt.'**
  String get saleUnconfirmed;

  /// No description provided for @noSales.
  ///
  /// In en, this message translates to:
  /// **'No recorded sales for this crop.'**
  String get noSales;

  /// No description provided for @cropShareCap.
  ///
  /// In en, this message translates to:
  /// **'Eligible crop-share cap'**
  String get cropShareCap;

  /// No description provided for @saleCostLeft.
  ///
  /// In en, this message translates to:
  /// **'Available for sale allocation'**
  String get saleCostLeft;

  /// No description provided for @saleChooseCycle.
  ///
  /// In en, this message translates to:
  /// **'Select crop cycle'**
  String get saleChooseCycle;

  /// No description provided for @saleHistory.
  ///
  /// In en, this message translates to:
  /// **'View recorded sales'**
  String get saleHistory;

  /// No description provided for @saleCostsHeader.
  ///
  /// In en, this message translates to:
  /// **'Selling expenses for this crop'**
  String get saleCostsHeader;

  /// No description provided for @saleCostTotal.
  ///
  /// In en, this message translates to:
  /// **'Allocated to sales'**
  String get saleCostTotal;

  /// No description provided for @confirmSaleMessage.
  ///
  /// In en, this message translates to:
  /// **'Record this completed sale and deduct the allocated harvest quantities?'**
  String get confirmSaleMessage;

  /// No description provided for @soldStockNotice.
  ///
  /// In en, this message translates to:
  /// **'Remaining stock accounts for recorded losses, completed sales and accepted reservations.'**
  String get soldStockNotice;

  /// No description provided for @compareOffers.
  ///
  /// In en, this message translates to:
  /// **'Compare offers'**
  String get compareOffers;

  /// No description provided for @highestEstimate.
  ///
  /// In en, this message translates to:
  /// **'Highest estimated net proceeds among complete offers'**
  String get highestEstimate;

  /// No description provided for @completeEstimates.
  ///
  /// In en, this message translates to:
  /// **'Complete estimates · ranked by total net proceeds'**
  String get completeEstimates;

  /// No description provided for @incompleteEstimates.
  ///
  /// In en, this message translates to:
  /// **'Incomplete estimates · unranked'**
  String get incompleteEstimates;

  /// No description provided for @compareNotice.
  ///
  /// In en, this message translates to:
  /// **'These are estimates. Comparison does not guarantee a return or reserve stock.'**
  String get compareNotice;

  /// No description provided for @maximumEstimate.
  ///
  /// In en, this message translates to:
  /// **'Maximum if missing costs were zero'**
  String get maximumEstimate;

  /// No description provided for @offerRank.
  ///
  /// In en, this message translates to:
  /// **'Rank'**
  String get offerRank;

  /// No description provided for @offerTie.
  ///
  /// In en, this message translates to:
  /// **'Tie'**
  String get offerTie;

  /// No description provided for @netPerMaund.
  ///
  /// In en, this message translates to:
  /// **'Estimated net per maund'**
  String get netPerMaund;

  /// No description provided for @proposedGross.
  ///
  /// In en, this message translates to:
  /// **'Proposed gross value'**
  String get proposedGross;

  /// No description provided for @knownCosts.
  ///
  /// In en, this message translates to:
  /// **'Known estimated selling costs'**
  String get knownCosts;

  /// No description provided for @missingCouldLead.
  ///
  /// In en, this message translates to:
  /// **'Missing costs could affect which offer leads.'**
  String get missingCouldLead;

  /// No description provided for @viewTerms.
  ///
  /// In en, this message translates to:
  /// **'View offer terms'**
  String get viewTerms;

  /// No description provided for @commissionPct.
  ///
  /// In en, this message translates to:
  /// **'Commission rate (% of gross value)'**
  String get commissionPct;

  /// No description provided for @mkIncomingOffers.
  ///
  /// In en, this message translates to:
  /// **'Incoming offers'**
  String get mkIncomingOffers;

  /// No description provided for @mkSubmittedOffers.
  ///
  /// In en, this message translates to:
  /// **'Submitted offers'**
  String get mkSubmittedOffers;

  /// No description provided for @availableOnly.
  ///
  /// In en, this message translates to:
  /// **'Available only'**
  String get availableOnly;

  /// No description provided for @closedByOwner.
  ///
  /// In en, this message translates to:
  /// **'Closed by listing owner'**
  String get closedByOwner;

  /// No description provided for @closedBySender.
  ///
  /// In en, this message translates to:
  /// **'Closed by sender'**
  String get closedBySender;

  /// No description provided for @closeEnquiry.
  ///
  /// In en, this message translates to:
  /// **'Close enquiry'**
  String get closeEnquiry;

  /// No description provided for @confirmEnquiryClose.
  ///
  /// In en, this message translates to:
  /// **'Close this enquiry? The message and response will remain in its history.'**
  String get confirmEnquiryClose;

  /// No description provided for @enquiryClosed.
  ///
  /// In en, this message translates to:
  /// **'Enquiry closed.'**
  String get enquiryClosed;

  /// No description provided for @mkOffers.
  ///
  /// In en, this message translates to:
  /// **'Crop offers'**
  String get mkOffers;

  /// No description provided for @mkSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit offer'**
  String get mkSubmit;

  /// No description provided for @mkVerbal.
  ///
  /// In en, this message translates to:
  /// **'Record verbal offer'**
  String get mkVerbal;

  /// No description provided for @mkAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get mkAccepted;

  /// No description provided for @mkProposed.
  ///
  /// In en, this message translates to:
  /// **'Proposed'**
  String get mkProposed;

  /// No description provided for @mkDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get mkDeclined;

  /// No description provided for @mkWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get mkWithdrawn;

  /// No description provided for @mkCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get mkCancelled;

  /// No description provided for @mkEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get mkEnded;

  /// No description provided for @mkAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept offer'**
  String get mkAccept;

  /// No description provided for @mkDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline offer'**
  String get mkDecline;

  /// No description provided for @mkWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw offer'**
  String get mkWithdraw;

  /// No description provided for @mkCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel accepted offer'**
  String get mkCancel;

  /// No description provided for @mkPrice.
  ///
  /// In en, this message translates to:
  /// **'Offered price (PKR)'**
  String get mkPrice;

  /// No description provided for @mkQty.
  ///
  /// In en, this message translates to:
  /// **'Offered quantity'**
  String get mkQty;

  /// No description provided for @mkValidity.
  ///
  /// In en, this message translates to:
  /// **'Validity in minutes (maximum 1,440)'**
  String get mkValidity;

  /// No description provided for @mkWarning.
  ///
  /// In en, this message translates to:
  /// **'A proposal reserves no stock. Maximum validity is 24 hours.'**
  String get mkWarning;

  /// No description provided for @mkManual.
  ///
  /// In en, this message translates to:
  /// **'Manual verbal offer · fixed 24 hours'**
  String get mkManual;

  /// No description provided for @mkInApp.
  ///
  /// In en, this message translates to:
  /// **'In-app offer'**
  String get mkInApp;

  /// No description provided for @mkCosts.
  ///
  /// In en, this message translates to:
  /// **'Estimated selling costs (PKR). Leave unknown costs blank.'**
  String get mkCosts;

  /// No description provided for @mkBuyer.
  ///
  /// In en, this message translates to:
  /// **'Buyer name (optional)'**
  String get mkBuyer;

  /// No description provided for @mkContact.
  ///
  /// In en, this message translates to:
  /// **'Buyer contact (optional)'**
  String get mkContact;

  /// No description provided for @mkNoOffers.
  ///
  /// In en, this message translates to:
  /// **'No matching offers.'**
  String get mkNoOffers;

  /// No description provided for @mkReserve.
  ///
  /// In en, this message translates to:
  /// **'Reserved quantity'**
  String get mkReserve;

  /// No description provided for @mkHistory.
  ///
  /// In en, this message translates to:
  /// **'Status history'**
  String get mkHistory;

  /// No description provided for @mkUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Stock unavailable. New enquiries and offers are blocked.'**
  String get mkUnavailable;

  /// No description provided for @mkNotice.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get mkNotice;

  /// No description provided for @mkNoNotice.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get mkNoNotice;

  /// No description provided for @mkExpiredOffer.
  ///
  /// In en, this message translates to:
  /// **'Offer expired'**
  String get mkExpiredOffer;

  /// No description provided for @mkExpiredListing.
  ///
  /// In en, this message translates to:
  /// **'Listing expired'**
  String get mkExpiredListing;

  /// No description provided for @mkOtherCost.
  ///
  /// In en, this message translates to:
  /// **'Other selling costs'**
  String get mkOtherCost;

  /// No description provided for @mkStatus.
  ///
  /// In en, this message translates to:
  /// **'Offer status'**
  String get mkStatus;

  /// No description provided for @mkListingId.
  ///
  /// In en, this message translates to:
  /// **'Listing number'**
  String get mkListingId;

  /// No description provided for @mkConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get mkConfirm;

  /// No description provided for @mkRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get mkRead;

  /// No description provided for @mkUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get mkUnread;

  /// No description provided for @mkReceived.
  ///
  /// In en, this message translates to:
  /// **'Offer received'**
  String get mkReceived;

  /// No description provided for @mkEnquiryReceived.
  ///
  /// In en, this message translates to:
  /// **'Enquiry received'**
  String get mkEnquiryReceived;

  /// No description provided for @mkEnquiryResponse.
  ///
  /// In en, this message translates to:
  /// **'Enquiry answered'**
  String get mkEnquiryResponse;

  /// No description provided for @mkListingClosed.
  ///
  /// In en, this message translates to:
  /// **'Listing closed'**
  String get mkListingClosed;

  /// No description provided for @mkListingRemoved.
  ///
  /// In en, this message translates to:
  /// **'Listing removed'**
  String get mkListingRemoved;

  /// No description provided for @mkOfferExpiry.
  ///
  /// In en, this message translates to:
  /// **'Offer expires'**
  String get mkOfferExpiry;

  /// No description provided for @marketProposedPrice.
  ///
  /// In en, this message translates to:
  /// **'Proposed price (PKR, optional)'**
  String get marketProposedPrice;

  /// No description provided for @marketContactUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This device could not open the contact action.'**
  String get marketContactUnavailable;

  /// No description provided for @marketWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Open WhatsApp'**
  String get marketWhatsApp;

  /// No description provided for @marketCall.
  ///
  /// In en, this message translates to:
  /// **'Open dialler'**
  String get marketCall;

  /// No description provided for @marketNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get marketNew;

  /// No description provided for @marketResponded.
  ///
  /// In en, this message translates to:
  /// **'Responded'**
  String get marketResponded;

  /// No description provided for @marketEnquiries.
  ///
  /// In en, this message translates to:
  /// **'Enquiries'**
  String get marketEnquiries;

  /// No description provided for @marketMessage.
  ///
  /// In en, this message translates to:
  /// **'Message (optional)'**
  String get marketMessage;

  /// No description provided for @marketOptionalQty.
  ///
  /// In en, this message translates to:
  /// **'Proposed quantity (optional)'**
  String get marketOptionalQty;

  /// No description provided for @marketEnquirySent.
  ///
  /// In en, this message translates to:
  /// **'Message saved.'**
  String get marketEnquirySent;

  /// No description provided for @marketSendEnquiry.
  ///
  /// In en, this message translates to:
  /// **'Send enquiry'**
  String get marketSendEnquiry;

  /// No description provided for @marketIncoming.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get marketIncoming;

  /// No description provided for @marketOutgoing.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get marketOutgoing;

  /// No description provided for @marketReply.
  ///
  /// In en, this message translates to:
  /// **'Respond'**
  String get marketReply;

  /// No description provided for @marketNoEnquiries.
  ///
  /// In en, this message translates to:
  /// **'No enquiries here yet.'**
  String get marketNoEnquiries;

  /// No description provided for @marketPriceUpdated.
  ///
  /// In en, this message translates to:
  /// **'Price updated'**
  String get marketPriceUpdated;

  /// No description provided for @marketExpires.
  ///
  /// In en, this message translates to:
  /// **'Listing expires'**
  String get marketExpires;

  /// No description provided for @marketFilters.
  ///
  /// In en, this message translates to:
  /// **'Listing filters'**
  String get marketFilters;

  /// No description provided for @marketAll.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get marketAll;

  /// No description provided for @marketApply.
  ///
  /// In en, this message translates to:
  /// **'Apply filters'**
  String get marketApply;

  /// No description provided for @marketDetails.
  ///
  /// In en, this message translates to:
  /// **'Listing details'**
  String get marketDetails;

  /// No description provided for @marketActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get marketActive;

  /// No description provided for @marketPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get marketPaused;

  /// No description provided for @marketClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get marketClosed;

  /// No description provided for @marketExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get marketExpired;

  /// No description provided for @marketUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get marketUnavailable;

  /// No description provided for @marketPartial.
  ///
  /// In en, this message translates to:
  /// **'Partially available'**
  String get marketPartial;

  /// No description provided for @marketDraftStatus.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get marketDraftStatus;

  /// No description provided for @marketPause.
  ///
  /// In en, this message translates to:
  /// **'Pause listing'**
  String get marketPause;

  /// No description provided for @marketResume.
  ///
  /// In en, this message translates to:
  /// **'Resume listing'**
  String get marketResume;

  /// No description provided for @marketClose.
  ///
  /// In en, this message translates to:
  /// **'Close listing'**
  String get marketClose;

  /// No description provided for @marketAdvertised.
  ///
  /// In en, this message translates to:
  /// **'Advertised quantity'**
  String get marketAdvertised;

  /// No description provided for @marketOptionalPrice.
  ///
  /// In en, this message translates to:
  /// **'Asking price (PKR, optional)'**
  String get marketOptionalPrice;

  /// No description provided for @marketStale.
  ///
  /// In en, this message translates to:
  /// **'Price may be outdated'**
  String get marketStale;

  /// No description provided for @marketContactForPrice.
  ///
  /// In en, this message translates to:
  /// **'Contact farmer for price'**
  String get marketContactForPrice;

  /// No description provided for @marketPerKg.
  ///
  /// In en, this message translates to:
  /// **'Per kg'**
  String get marketPerKg;

  /// No description provided for @marketPerMaund.
  ///
  /// In en, this message translates to:
  /// **'Per maund'**
  String get marketPerMaund;

  /// No description provided for @marketRemovePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get marketRemovePhoto;

  /// No description provided for @marketSelectPhoto.
  ///
  /// In en, this message translates to:
  /// **'Select a photo'**
  String get marketSelectPhoto;

  /// No description provided for @marketUploadPhoto.
  ///
  /// In en, this message translates to:
  /// **'Upload selected photo'**
  String get marketUploadPhoto;

  /// No description provided for @marketImageRules.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPG, PNG or WebP image up to 2 MB. Maximum five photos.'**
  String get marketImageRules;

  /// No description provided for @marketSearch.
  ///
  /// In en, this message translates to:
  /// **'Search listings'**
  String get marketSearch;

  /// No description provided for @marketFavourites.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get marketFavourites;

  /// No description provided for @marketEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit listing'**
  String get marketEdit;

  /// No description provided for @marketBilling.
  ///
  /// In en, this message translates to:
  /// **'Billing unit'**
  String get marketBilling;

  /// No description provided for @marketCategory.
  ///
  /// In en, this message translates to:
  /// **'Listing type'**
  String get marketCategory;

  /// No description provided for @marketTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get marketTitle;

  /// No description provided for @marketAvailability.
  ///
  /// In en, this message translates to:
  /// **'Availability'**
  String get marketAvailability;

  /// No description provided for @marketCreate.
  ///
  /// In en, this message translates to:
  /// **'Create listing'**
  String get marketCreate;

  /// No description provided for @marketPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get marketPublish;

  /// No description provided for @marketDraft.
  ///
  /// In en, this message translates to:
  /// **'Save draft'**
  String get marketDraft;

  /// No description provided for @marketReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get marketReport;

  /// No description provided for @marketReportOwner.
  ///
  /// In en, this message translates to:
  /// **'Report listing owner'**
  String get marketReportOwner;

  /// No description provided for @marketReason.
  ///
  /// In en, this message translates to:
  /// **'Reason for reporting'**
  String get marketReason;

  /// No description provided for @marketExplain.
  ///
  /// In en, this message translates to:
  /// **'Explanation (optional)'**
  String get marketExplain;

  /// No description provided for @marketReceipt.
  ///
  /// In en, this message translates to:
  /// **'Your report was received for admin review.'**
  String get marketReceipt;

  /// No description provided for @marketSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit report'**
  String get marketSubmit;

  /// No description provided for @marketEmpty.
  ///
  /// In en, this message translates to:
  /// **'No listings found.'**
  String get marketEmpty;

  /// No description provided for @marketNext.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get marketNext;

  /// No description provided for @marketPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get marketPrevious;

  /// No description provided for @marketItem.
  ///
  /// In en, this message translates to:
  /// **'Per item'**
  String get marketItem;

  /// No description provided for @marketHour.
  ///
  /// In en, this message translates to:
  /// **'Per hour'**
  String get marketHour;

  /// No description provided for @marketDay.
  ///
  /// In en, this message translates to:
  /// **'Per day'**
  String get marketDay;

  /// No description provided for @marketAcre.
  ///
  /// In en, this message translates to:
  /// **'Per acre'**
  String get marketAcre;

  /// No description provided for @marketJob.
  ///
  /// In en, this message translates to:
  /// **'Per job'**
  String get marketJob;

  /// No description provided for @marketFraud.
  ///
  /// In en, this message translates to:
  /// **'Suspected fraud'**
  String get marketFraud;

  /// No description provided for @marketMisleading.
  ///
  /// In en, this message translates to:
  /// **'Misleading information'**
  String get marketMisleading;

  /// No description provided for @marketAbuse.
  ///
  /// In en, this message translates to:
  /// **'Abusive or inappropriate content'**
  String get marketAbuse;

  /// No description provided for @marketSpam.
  ///
  /// In en, this message translates to:
  /// **'Spam'**
  String get marketSpam;

  /// No description provided for @marketOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get marketOther;

  /// No description provided for @marketInvalid.
  ///
  /// In en, this message translates to:
  /// **'Review this value.'**
  String get marketInvalid;

  /// No description provided for @sharedExpense.
  ///
  /// In en, this message translates to:
  /// **'Shared expense'**
  String get sharedExpense;

  /// No description provided for @sharedHint.
  ///
  /// In en, this message translates to:
  /// **'Allocate crop shares after saving. Unallocated amounts stay outside crop budgets.'**
  String get sharedHint;

  /// No description provided for @originalExpense.
  ///
  /// In en, this message translates to:
  /// **'Original expense'**
  String get originalExpense;

  /// No description provided for @savedAllocation.
  ///
  /// In en, this message translates to:
  /// **'Saved allocation'**
  String get savedAllocation;

  /// No description provided for @unallocated.
  ///
  /// In en, this message translates to:
  /// **'Unallocated'**
  String get unallocated;

  /// No description provided for @shareGuidance.
  ///
  /// In en, this message translates to:
  /// **'Enter each crop’s share. The total may be less than or equal to the original expense.'**
  String get shareGuidance;

  /// No description provided for @emptyShares.
  ///
  /// In en, this message translates to:
  /// **'No crop shares entered.'**
  String get emptyShares;

  /// No description provided for @shareReview.
  ///
  /// In en, this message translates to:
  /// **'Review the highlighted allocation rows.'**
  String get shareReview;

  /// No description provided for @cropShareAmount.
  ///
  /// In en, this message translates to:
  /// **'Crop share (PKR)'**
  String get cropShareAmount;

  /// No description provided for @shareLimit.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive share within the original expense limit.'**
  String get shareLimit;

  /// No description provided for @addShare.
  ///
  /// In en, this message translates to:
  /// **'Add crop share'**
  String get addShare;

  /// No description provided for @removeShare.
  ///
  /// In en, this message translates to:
  /// **'Remove row'**
  String get removeShare;

  /// No description provided for @noEligibleCrops.
  ///
  /// In en, this message translates to:
  /// **'No eligible crop cycles.'**
  String get noEligibleCrops;

  /// No description provided for @sharesSaved.
  ///
  /// In en, this message translates to:
  /// **'Crop shares saved. Affected budgets have been updated.'**
  String get sharesSaved;

  /// No description provided for @expAllocationLimit.
  ///
  /// In en, this message translates to:
  /// **'The amount is below the existing crop shares. Review the allocations.'**
  String get expAllocationLimit;

  /// No description provided for @expHeading.
  ///
  /// In en, this message translates to:
  /// **'Expenses & budget'**
  String get expHeading;

  /// No description provided for @expRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining budget'**
  String get expRemaining;

  /// No description provided for @expUtilization.
  ///
  /// In en, this message translates to:
  /// **'Budget utilization'**
  String get expUtilization;

  /// No description provided for @expActual.
  ///
  /// In en, this message translates to:
  /// **'Farmer-confirmed actual expenses'**
  String get expActual;

  /// No description provided for @expEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimated expenses'**
  String get expEstimate;

  /// No description provided for @expStatus.
  ///
  /// In en, this message translates to:
  /// **'Expense status'**
  String get expStatus;

  /// No description provided for @expEstimatedOne.
  ///
  /// In en, this message translates to:
  /// **'Estimated · awaiting confirmation'**
  String get expEstimatedOne;

  /// No description provided for @expActualOne.
  ///
  /// In en, this message translates to:
  /// **'Actual · confirmed by the farmer'**
  String get expActualOne;

  /// No description provided for @expExplain.
  ///
  /// In en, this message translates to:
  /// **'Estimated expenses are excluded from actual spending until you confirm them.'**
  String get expExplain;

  /// No description provided for @expConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm as actual'**
  String get expConfirm;

  /// No description provided for @expPrompt.
  ///
  /// In en, this message translates to:
  /// **'Confirm this amount as an actual expense?'**
  String get expPrompt;

  /// No description provided for @expUpdated.
  ///
  /// In en, this message translates to:
  /// **'Expense confirmed. The affected budgets have been updated.'**
  String get expUpdated;

  /// No description provided for @expCreate.
  ///
  /// In en, this message translates to:
  /// **'Record expense'**
  String get expCreate;

  /// No description provided for @expEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit expense'**
  String get expEdit;

  /// No description provided for @expDetail.
  ///
  /// In en, this message translates to:
  /// **'Expense details'**
  String get expDetail;

  /// No description provided for @expAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount (PKR)'**
  String get expAmount;

  /// No description provided for @expCategory.
  ///
  /// In en, this message translates to:
  /// **'Expense category'**
  String get expCategory;

  /// No description provided for @expPhase.
  ///
  /// In en, this message translates to:
  /// **'Cost phase'**
  String get expPhase;

  /// No description provided for @expGuidance.
  ///
  /// In en, this message translates to:
  /// **'The category suggests a phase. Choose the phase that applies to this expense.'**
  String get expGuidance;

  /// No description provided for @expDate.
  ///
  /// In en, this message translates to:
  /// **'Expense date'**
  String get expDate;

  /// No description provided for @expDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get expDescription;

  /// No description provided for @expPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get expPlanned;

  /// No description provided for @expSpent.
  ///
  /// In en, this message translates to:
  /// **'Actual spent'**
  String get expSpent;

  /// No description provided for @expOverrun.
  ///
  /// In en, this message translates to:
  /// **'Over budget'**
  String get expOverrun;

  /// No description provided for @expByPhase.
  ///
  /// In en, this message translates to:
  /// **'Actual expenses by phase'**
  String get expByPhase;

  /// No description provided for @expEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching expense records on this page.'**
  String get expEmpty;

  /// No description provided for @expNoActual.
  ///
  /// In en, this message translates to:
  /// **'No actual expenses recorded.'**
  String get expNoActual;

  /// No description provided for @expFilter.
  ///
  /// In en, this message translates to:
  /// **'All phases'**
  String get expFilter;

  /// No description provided for @expCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop cycle'**
  String get expCrop;

  /// No description provided for @expActivity.
  ///
  /// In en, this message translates to:
  /// **'Linked activity (optional)'**
  String get expActivity;

  /// No description provided for @expHarvest.
  ///
  /// In en, this message translates to:
  /// **'Linked harvest (optional)'**
  String get expHarvest;

  /// No description provided for @expNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get expNone;

  /// No description provided for @expUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get expUnavailable;

  /// No description provided for @expAdjust.
  ///
  /// In en, this message translates to:
  /// **'Confirm or correct the amount'**
  String get expAdjust;

  /// No description provided for @expAllocate.
  ///
  /// In en, this message translates to:
  /// **'Allocate across crops'**
  String get expAllocate;

  /// No description provided for @costCultivation.
  ///
  /// In en, this message translates to:
  /// **'Cultivation'**
  String get costCultivation;

  /// No description provided for @costHarvestPostHarvest.
  ///
  /// In en, this message translates to:
  /// **'Harvest & post-harvest'**
  String get costHarvestPostHarvest;

  /// No description provided for @costSelling.
  ///
  /// In en, this message translates to:
  /// **'Selling'**
  String get costSelling;

  /// No description provided for @costSeeds.
  ///
  /// In en, this message translates to:
  /// **'Seeds'**
  String get costSeeds;

  /// No description provided for @costFertilizer.
  ///
  /// In en, this message translates to:
  /// **'Fertilizer'**
  String get costFertilizer;

  /// No description provided for @costCropProtection.
  ///
  /// In en, this message translates to:
  /// **'Crop protection inputs'**
  String get costCropProtection;

  /// No description provided for @costLabour.
  ///
  /// In en, this message translates to:
  /// **'Labour'**
  String get costLabour;

  /// No description provided for @costMachinery.
  ///
  /// In en, this message translates to:
  /// **'Machinery'**
  String get costMachinery;

  /// No description provided for @costIrrigation.
  ///
  /// In en, this message translates to:
  /// **'Irrigation'**
  String get costIrrigation;

  /// No description provided for @costFuelElectricity.
  ///
  /// In en, this message translates to:
  /// **'Fuel and electricity'**
  String get costFuelElectricity;

  /// No description provided for @costCultivationActivities.
  ///
  /// In en, this message translates to:
  /// **'Cultivation activities'**
  String get costCultivationActivities;

  /// No description provided for @costHarvesting.
  ///
  /// In en, this message translates to:
  /// **'Harvesting'**
  String get costHarvesting;

  /// No description provided for @costStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get costStorage;

  /// No description provided for @costPackaging.
  ///
  /// In en, this message translates to:
  /// **'Packaging'**
  String get costPackaging;

  /// No description provided for @costTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get costTransport;

  /// No description provided for @costLoadingUnloading.
  ///
  /// In en, this message translates to:
  /// **'Loading and unloading'**
  String get costLoadingUnloading;

  /// No description provided for @costCommission.
  ///
  /// In en, this message translates to:
  /// **'Commission'**
  String get costCommission;

  /// No description provided for @costOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get costOther;

  /// No description provided for @lossRecords.
  ///
  /// In en, this message translates to:
  /// **'Batch losses'**
  String get lossRecords;

  /// No description provided for @lossQuantity.
  ///
  /// In en, this message translates to:
  /// **'Loss quantity'**
  String get lossQuantity;

  /// No description provided for @lossDate.
  ///
  /// In en, this message translates to:
  /// **'Loss date'**
  String get lossDate;

  /// No description provided for @lossHistory.
  ///
  /// In en, this message translates to:
  /// **'Loss history'**
  String get lossHistory;

  /// No description provided for @noLosses.
  ///
  /// In en, this message translates to:
  /// **'No losses recorded for this batch.'**
  String get noLosses;

  /// No description provided for @recordLoss.
  ///
  /// In en, this message translates to:
  /// **'Record loss'**
  String get recordLoss;

  /// No description provided for @correctLoss.
  ///
  /// In en, this message translates to:
  /// **'Correct loss'**
  String get correctLoss;

  /// No description provided for @reverseLoss.
  ///
  /// In en, this message translates to:
  /// **'Reverse loss'**
  String get reverseLoss;

  /// No description provided for @reverseLossPrompt.
  ///
  /// In en, this message translates to:
  /// **'Return this loss quantity to the batch? The original entry will remain in history.'**
  String get reverseLossPrompt;

  /// No description provided for @lossRestored.
  ///
  /// In en, this message translates to:
  /// **'Loss reversed. The quantity is available again.'**
  String get lossRestored;

  /// No description provided for @lossReversed.
  ///
  /// In en, this message translates to:
  /// **'Reversed'**
  String get lossReversed;

  /// No description provided for @lossTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This change would leave less than zero available. Check the updated balance.'**
  String get lossTooLarge;

  /// No description provided for @harvestRecords.
  ///
  /// In en, this message translates to:
  /// **'Harvest records'**
  String get harvestRecords;

  /// No description provided for @harvestBatches.
  ///
  /// In en, this message translates to:
  /// **'Harvest batches'**
  String get harvestBatches;

  /// No description provided for @harvestBatch.
  ///
  /// In en, this message translates to:
  /// **'Harvest batch'**
  String get harvestBatch;

  /// No description provided for @noHarvestBatches.
  ///
  /// In en, this message translates to:
  /// **'No harvests recorded for this crop cycle.'**
  String get noHarvestBatches;

  /// No description provided for @recordHarvest.
  ///
  /// In en, this message translates to:
  /// **'Record harvest'**
  String get recordHarvest;

  /// No description provided for @correctHarvest.
  ///
  /// In en, this message translates to:
  /// **'Correct harvest'**
  String get correctHarvest;

  /// No description provided for @harvestGrade.
  ///
  /// In en, this message translates to:
  /// **'Quality grade (optional)'**
  String get harvestGrade;

  /// No description provided for @harvestNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get harvestNotes;

  /// No description provided for @harvestDate.
  ///
  /// In en, this message translates to:
  /// **'Harvest date'**
  String get harvestDate;

  /// No description provided for @harvestQuantity.
  ///
  /// In en, this message translates to:
  /// **'Harvest quantity'**
  String get harvestQuantity;

  /// No description provided for @remainingQuantity.
  ///
  /// In en, this message translates to:
  /// **'Remaining quantity'**
  String get remainingQuantity;

  /// No description provided for @recordedHarvest.
  ///
  /// In en, this message translates to:
  /// **'Recorded harvest'**
  String get recordedHarvest;

  /// No description provided for @recordedLosses.
  ///
  /// In en, this message translates to:
  /// **'Recorded losses'**
  String get recordedLosses;

  /// No description provided for @stockSourcesNotice.
  ///
  /// In en, this message translates to:
  /// **'Remaining stock accounts for recorded losses and accepted offers. Sale records are not yet available.'**
  String get stockSourcesNotice;

  /// No description provided for @confirmCorrection.
  ///
  /// In en, this message translates to:
  /// **'Save the corrected values to this record?'**
  String get confirmCorrection;

  /// No description provided for @correctionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Correction history'**
  String get correctionsTitle;

  /// No description provided for @resetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get resetFilters;

  /// No description provided for @hasActivities.
  ///
  /// In en, this message translates to:
  /// **'Activities on this date'**
  String get hasActivities;

  /// No description provided for @expectedHarvestLabel.
  ///
  /// In en, this message translates to:
  /// **'Expected harvest'**
  String get expectedHarvestLabel;

  /// No description provided for @budgetHeading.
  ///
  /// In en, this message translates to:
  /// **'Planned operating budget'**
  String get budgetHeading;

  /// No description provided for @expensesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Expense records not yet available'**
  String get expensesUnavailable;

  /// No description provided for @seasonCaption.
  ///
  /// In en, this message translates to:
  /// **'{season} season'**
  String seasonCaption(String season);

  /// No description provided for @originalEntry.
  ///
  /// In en, this message translates to:
  /// **'Entered: {value}'**
  String originalEntry(String value);

  /// No description provided for @cropOverview.
  ///
  /// In en, this message translates to:
  /// **'Crop details'**
  String get cropOverview;

  /// No description provided for @cropDetails.
  ///
  /// In en, this message translates to:
  /// **'Crop information'**
  String get cropDetails;

  /// No description provided for @rupeePrefix.
  ///
  /// In en, this message translates to:
  /// **'Rs'**
  String get rupeePrefix;

  /// No description provided for @activityStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Activity status'**
  String get activityStatusLabel;

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity calendar'**
  String get calendarTitle;

  /// No description provided for @scheduleActivity.
  ///
  /// In en, this message translates to:
  /// **'Schedule activity'**
  String get scheduleActivity;

  /// No description provided for @activityType.
  ///
  /// In en, this message translates to:
  /// **'Activity type'**
  String get activityType;

  /// No description provided for @plannedDate.
  ///
  /// In en, this message translates to:
  /// **'Planned date'**
  String get plannedDate;

  /// No description provided for @completedDate.
  ///
  /// In en, this message translates to:
  /// **'Completion date'**
  String get completedDate;

  /// No description provided for @activityDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get activityDescription;

  /// No description provided for @anyDate.
  ///
  /// In en, this message translates to:
  /// **'All dates'**
  String get anyDate;

  /// No description provided for @anyStatus.
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get anyStatus;

  /// No description provided for @scheduledLabel.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get scheduledLabel;

  /// No description provided for @overdueLabel.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdueLabel;

  /// No description provided for @postponedLabel.
  ///
  /// In en, this message translates to:
  /// **'Postponed'**
  String get postponedLabel;

  /// No description provided for @cancelledLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelledLabel;

  /// No description provided for @completeAction.
  ///
  /// In en, this message translates to:
  /// **'Mark completed'**
  String get completeAction;

  /// No description provided for @postponeAction.
  ///
  /// In en, this message translates to:
  /// **'Postpone'**
  String get postponeAction;

  /// No description provided for @cancelActivity.
  ///
  /// In en, this message translates to:
  /// **'Cancel activity'**
  String get cancelActivity;

  /// No description provided for @activityEmpty.
  ///
  /// In en, this message translates to:
  /// **'No activities match these filters.'**
  String get activityEmpty;

  /// No description provided for @typePrep.
  ///
  /// In en, this message translates to:
  /// **'Field preparation'**
  String get typePrep;

  /// No description provided for @typePlant.
  ///
  /// In en, this message translates to:
  /// **'Planting'**
  String get typePlant;

  /// No description provided for @typeWater.
  ///
  /// In en, this message translates to:
  /// **'Irrigation'**
  String get typeWater;

  /// No description provided for @typeFeed.
  ///
  /// In en, this message translates to:
  /// **'Fertilizer application'**
  String get typeFeed;

  /// No description provided for @typePest.
  ///
  /// In en, this message translates to:
  /// **'Pest management'**
  String get typePest;

  /// No description provided for @typeHarvest.
  ///
  /// In en, this message translates to:
  /// **'Harvesting'**
  String get typeHarvest;

  /// No description provided for @typeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get typeOther;

  /// No description provided for @reminderBlocked.
  ///
  /// In en, this message translates to:
  /// **'Device notifications are turned off. Your activities remain in the calendar.'**
  String get reminderBlocked;

  /// No description provided for @alarmBlocked.
  ///
  /// In en, this message translates to:
  /// **'Allow exact alarms to receive reminders at 08:00.'**
  String get alarmBlocked;

  /// No description provided for @reminderUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Device reminders could not be updated. Your activity records are still available.'**
  String get reminderUnavailable;

  /// No description provided for @managePermissions.
  ///
  /// In en, this message translates to:
  /// **'Reminder permissions'**
  String get managePermissions;

  /// No description provided for @activitySaved.
  ///
  /// In en, this message translates to:
  /// **'Activity saved.'**
  String get activitySaved;

  /// No description provided for @staleActivity.
  ///
  /// In en, this message translates to:
  /// **'This activity changed. Review its latest state.'**
  String get staleActivity;

  /// No description provided for @editActivity.
  ///
  /// In en, this message translates to:
  /// **'Edit activity'**
  String get editActivity;

  /// No description provided for @todayLocal.
  ///
  /// In en, this message translates to:
  /// **'08:00 · device local time'**
  String get todayLocal;

  /// No description provided for @laterDate.
  ///
  /// In en, this message translates to:
  /// **'Choose a later planned date.'**
  String get laterDate;

  /// No description provided for @newCycle.
  ///
  /// In en, this message translates to:
  /// **'Create crop cycle'**
  String get newCycle;

  /// No description provided for @editCycle.
  ///
  /// In en, this message translates to:
  /// **'Edit crop cycle'**
  String get editCycle;

  /// No description provided for @cropName.
  ///
  /// In en, this message translates to:
  /// **'Crop name'**
  String get cropName;

  /// No description provided for @varietyName.
  ///
  /// In en, this message translates to:
  /// **'Variety'**
  String get varietyName;

  /// No description provided for @seasonName.
  ///
  /// In en, this message translates to:
  /// **'Season'**
  String get seasonName;

  /// No description provided for @sowingDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Sowing date'**
  String get sowingDateLabel;

  /// No description provided for @expectedDate.
  ///
  /// In en, this message translates to:
  /// **'Expected harvest date'**
  String get expectedDate;

  /// No description provided for @expectedQuantity.
  ///
  /// In en, this message translates to:
  /// **'Expected harvest quantity'**
  String get expectedQuantity;

  /// No description provided for @cropUnit.
  ///
  /// In en, this message translates to:
  /// **'Crop quantity unit'**
  String get cropUnit;

  /// No description provided for @unitKg.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get unitKg;

  /// No description provided for @unitMaund.
  ///
  /// In en, this message translates to:
  /// **'maund'**
  String get unitMaund;

  /// No description provided for @planBudget.
  ///
  /// In en, this message translates to:
  /// **'Planned operating budget (PKR)'**
  String get planBudget;

  /// No description provided for @startGrowing.
  ///
  /// In en, this message translates to:
  /// **'Mark as growing'**
  String get startGrowing;

  /// No description provided for @finishHarvest.
  ///
  /// In en, this message translates to:
  /// **'Mark harvesting complete'**
  String get finishHarvest;

  /// No description provided for @planStatus.
  ///
  /// In en, this message translates to:
  /// **'Cycle status'**
  String get planStatus;

  /// No description provided for @noRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded harvest and expenses will appear when those records are available.'**
  String get noRecorded;

  /// No description provided for @notRecorded.
  ///
  /// In en, this message translates to:
  /// **'Not recorded'**
  String get notRecorded;

  /// No description provided for @cycleUpdated.
  ///
  /// In en, this message translates to:
  /// **'Crop cycle updated.'**
  String get cycleUpdated;

  /// No description provided for @staleCycle.
  ///
  /// In en, this message translates to:
  /// **'The cycle state changed. Review the current record.'**
  String get staleCycle;

  /// No description provided for @wheatCrop.
  ///
  /// In en, this message translates to:
  /// **'Wheat'**
  String get wheatCrop;

  /// No description provided for @riceCrop.
  ///
  /// In en, this message translates to:
  /// **'Rice'**
  String get riceCrop;

  /// No description provided for @cottonCrop.
  ///
  /// In en, this message translates to:
  /// **'Cotton'**
  String get cottonCrop;

  /// No description provided for @maizeCrop.
  ///
  /// In en, this message translates to:
  /// **'Maize'**
  String get maizeCrop;

  /// No description provided for @sugarcaneCrop.
  ///
  /// In en, this message translates to:
  /// **'Sugarcane'**
  String get sugarcaneCrop;

  /// No description provided for @potatoCrop.
  ///
  /// In en, this message translates to:
  /// **'Potato'**
  String get potatoCrop;

  /// No description provided for @onionCrop.
  ///
  /// In en, this message translates to:
  /// **'Onion'**
  String get onionCrop;

  /// No description provided for @tomatoCrop.
  ///
  /// In en, this message translates to:
  /// **'Tomato'**
  String get tomatoCrop;

  /// No description provided for @mangoCrop.
  ///
  /// In en, this message translates to:
  /// **'Mango'**
  String get mangoCrop;

  /// No description provided for @citrusCrop.
  ///
  /// In en, this message translates to:
  /// **'Citrus'**
  String get citrusCrop;

  /// No description provided for @fodderCrop.
  ///
  /// In en, this message translates to:
  /// **'Fodder'**
  String get fodderCrop;

  /// No description provided for @pulsesCrop.
  ///
  /// In en, this message translates to:
  /// **'Pulses'**
  String get pulsesCrop;

  /// No description provided for @farmCreate.
  ///
  /// In en, this message translates to:
  /// **'Create farm'**
  String get farmCreate;

  /// No description provided for @farmEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit farm'**
  String get farmEdit;

  /// No description provided for @fieldCreate.
  ///
  /// In en, this message translates to:
  /// **'Add field'**
  String get fieldCreate;

  /// No description provided for @fieldEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit field'**
  String get fieldEdit;

  /// No description provided for @farmName.
  ///
  /// In en, this message translates to:
  /// **'Farm name'**
  String get farmName;

  /// No description provided for @fieldName.
  ///
  /// In en, this message translates to:
  /// **'Field name'**
  String get fieldName;

  /// No description provided for @farmLocation.
  ///
  /// In en, this message translates to:
  /// **'Location description'**
  String get farmLocation;

  /// No description provided for @landArea.
  ///
  /// In en, this message translates to:
  /// **'Recorded area'**
  String get landArea;

  /// No description provided for @landUnit.
  ///
  /// In en, this message translates to:
  /// **'Area unit'**
  String get landUnit;

  /// No description provided for @acreUnit.
  ///
  /// In en, this message translates to:
  /// **'Acre'**
  String get acreUnit;

  /// No description provided for @kanalUnit.
  ///
  /// In en, this message translates to:
  /// **'Kanal'**
  String get kanalUnit;

  /// No description provided for @soilNotes.
  ///
  /// In en, this message translates to:
  /// **'Soil notes (optional)'**
  String get soilNotes;

  /// No description provided for @waterNotes.
  ///
  /// In en, this message translates to:
  /// **'Water notes (optional)'**
  String get waterNotes;

  /// No description provided for @farmSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get farmSave;

  /// No description provided for @farmSaved.
  ///
  /// In en, this message translates to:
  /// **'Record saved.'**
  String get farmSaved;

  /// No description provided for @farmArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get farmArchived;

  /// No description provided for @farmArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get farmArchive;

  /// No description provided for @farmDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get farmDelete;

  /// No description provided for @farmCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get farmCancel;

  /// No description provided for @farmCount.
  ///
  /// In en, this message translates to:
  /// **'Fields'**
  String get farmCount;

  /// No description provided for @fieldList.
  ///
  /// In en, this message translates to:
  /// **'Fields'**
  String get fieldList;

  /// No description provided for @cycleHistory.
  ///
  /// In en, this message translates to:
  /// **'Crop cycles'**
  String get cycleHistory;

  /// No description provided for @emptyFarms.
  ///
  /// In en, this message translates to:
  /// **'Your farms will appear here. Create your first farm to add a field.'**
  String get emptyFarms;

  /// No description provided for @emptyFields.
  ///
  /// In en, this message translates to:
  /// **'This farm has no fields yet.'**
  String get emptyFields;

  /// No description provided for @emptyHistory.
  ///
  /// In en, this message translates to:
  /// **'No crop cycles recorded for this field.'**
  String get emptyHistory;

  /// No description provided for @farmDeleteWarning.
  ///
  /// In en, this message translates to:
  /// **'Deletion is permanent. All affected fields will also be deleted.'**
  String get farmDeleteWarning;

  /// No description provided for @fieldDeleteWarning.
  ///
  /// In en, this message translates to:
  /// **'This field will be permanently deleted.'**
  String get fieldDeleteWarning;

  /// No description provided for @archiveWarning.
  ///
  /// In en, this message translates to:
  /// **'Archiving preserves the history and makes the record read-only.'**
  String get archiveWarning;

  /// No description provided for @hasFarmHistory.
  ///
  /// In en, this message translates to:
  /// **'Linked history prevents deletion. You can archive the record once active cycles finish.'**
  String get hasFarmHistory;

  /// No description provided for @hasActiveCycles.
  ///
  /// In en, this message translates to:
  /// **'Finish the active crop cycles before archiving.'**
  String get hasActiveCycles;

  /// No description provided for @farmReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Archived records are read-only.'**
  String get farmReadOnly;

  /// No description provided for @fieldCountChanged.
  ///
  /// In en, this message translates to:
  /// **'The field count changed. Review the updated count and confirm again.'**
  String get fieldCountChanged;

  /// No description provided for @farmDeleted.
  ///
  /// In en, this message translates to:
  /// **'Record deleted.'**
  String get farmDeleted;

  /// No description provided for @farmArchivedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Record archived.'**
  String get farmArchivedSuccess;

  /// No description provided for @badArea.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive area with up to six decimal places.'**
  String get badArea;

  /// No description provided for @checkFarmValue.
  ///
  /// In en, this message translates to:
  /// **'Check this value.'**
  String get checkFarmValue;

  /// No description provided for @nextPageLabel.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get nextPageLabel;

  /// No description provided for @prevPageLabel.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get prevPageLabel;

  /// No description provided for @cropPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get cropPlanned;

  /// No description provided for @cropGrowing.
  ///
  /// In en, this message translates to:
  /// **'Growing'**
  String get cropGrowing;

  /// No description provided for @cropHarvested.
  ///
  /// In en, this message translates to:
  /// **'Harvested'**
  String get cropHarvested;

  /// No description provided for @cropCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get cropCompleted;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @accountCreated.
  ///
  /// In en, this message translates to:
  /// **'Account created. Sign in to continue.'**
  String get accountCreated;

  /// No description provided for @phoneEmail.
  ///
  /// In en, this message translates to:
  /// **'Phone number or email'**
  String get phoneEmail;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @passwordConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get passwordConfirm;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @passwordRecovery.
  ///
  /// In en, this message translates to:
  /// **'Password recovery'**
  String get passwordRecovery;

  /// No description provided for @recoveryHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter the email on your account. If your account has no email, contact an administrator and verify your registered phone number.'**
  String get recoveryHelp;

  /// No description provided for @sendReset.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get sendReset;

  /// No description provided for @resetSent.
  ///
  /// In en, this message translates to:
  /// **'If an account matches, a reset link will be sent.'**
  String get resetSent;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @temporaryPassword.
  ///
  /// In en, this message translates to:
  /// **'Replace your temporary password before continuing.'**
  String get temporaryPassword;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password updated. Sign in again.'**
  String get passwordChanged;

  /// No description provided for @farmer.
  ///
  /// In en, this message translates to:
  /// **'Farmer'**
  String get farmer;

  /// No description provided for @serviceProvider.
  ///
  /// In en, this message translates to:
  /// **'Service Provider'**
  String get serviceProvider;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Account type'**
  String get role;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phone;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @optionalEmail.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get optionalEmail;

  /// No description provided for @district.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get district;

  /// No description provided for @serviceArea.
  ///
  /// In en, this message translates to:
  /// **'Service area'**
  String get serviceArea;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Service categories'**
  String get categories;

  /// No description provided for @machinerySales.
  ///
  /// In en, this message translates to:
  /// **'Machinery sales'**
  String get machinerySales;

  /// No description provided for @machineryRental.
  ///
  /// In en, this message translates to:
  /// **'Machinery rental'**
  String get machineryRental;

  /// No description provided for @labour.
  ///
  /// In en, this message translates to:
  /// **'Labour'**
  String get labour;

  /// No description provided for @agriculturalServices.
  ///
  /// In en, this message translates to:
  /// **'Agricultural services'**
  String get agriculturalServices;

  /// No description provided for @noCategories.
  ///
  /// In en, this message translates to:
  /// **'No service categories are available.'**
  String get noCategories;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @farmerHome.
  ///
  /// In en, this message translates to:
  /// **'Farmer dashboard'**
  String get farmerHome;

  /// No description provided for @providerHome.
  ///
  /// In en, this message translates to:
  /// **'Service Provider dashboard'**
  String get providerHome;

  /// No description provided for @myFarm.
  ///
  /// In en, this message translates to:
  /// **'My Farm'**
  String get myFarm;

  /// No description provided for @marketplace.
  ///
  /// In en, this message translates to:
  /// **'Marketplace'**
  String get marketplace;

  /// No description provided for @myListings.
  ///
  /// In en, this message translates to:
  /// **'My Listings'**
  String get myListings;

  /// No description provided for @knowledge.
  ///
  /// In en, this message translates to:
  /// **'Knowledge'**
  String get knowledge;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @dueActivities.
  ///
  /// In en, this message translates to:
  /// **'Due activities'**
  String get dueActivities;

  /// No description provided for @budget.
  ///
  /// In en, this message translates to:
  /// **'Crop budget'**
  String get budget;

  /// No description provided for @harvest.
  ///
  /// In en, this message translates to:
  /// **'Available harvest'**
  String get harvest;

  /// No description provided for @offers.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get offers;

  /// No description provided for @cropDiscovery.
  ///
  /// In en, this message translates to:
  /// **'Crop discovery'**
  String get cropDiscovery;

  /// No description provided for @invalidReportTarget.
  ///
  /// In en, this message translates to:
  /// **'This report link is invalid. Open the listing, offer or profile and try again.'**
  String get invalidReportTarget;

  /// No description provided for @visibility.
  ///
  /// In en, this message translates to:
  /// **'Contact visibility'**
  String get visibility;

  /// No description provided for @hidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get hidden;

  /// No description provided for @dealContacts.
  ///
  /// In en, this message translates to:
  /// **'Deal contacts'**
  String get dealContacts;

  /// No description provided for @allSignedIn.
  ///
  /// In en, this message translates to:
  /// **'All signed-in users'**
  String get allSignedIn;

  /// No description provided for @visibilityHelp.
  ///
  /// In en, this message translates to:
  /// **'Your contact details are never shown on the public website.'**
  String get visibilityHelp;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved.'**
  String get saved;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @connecting.
  ///
  /// In en, this message translates to:
  /// **'Checking your session…'**
  String get connecting;

  /// No description provided for @connectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to connect. Try again.'**
  String get connectionFailed;

  /// No description provided for @invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'The sign-in details are incorrect.'**
  String get invalidCredentials;

  /// No description provided for @genericError.
  ///
  /// In en, this message translates to:
  /// **'The request could not be completed. Try again.'**
  String get genericError;

  /// No description provided for @tooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please try again later.'**
  String get tooMany;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get requiredField;

  /// No description provided for @invalidField.
  ///
  /// In en, this message translates to:
  /// **'Check this value and try again.'**
  String get invalidField;

  /// No description provided for @invalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number.'**
  String get invalidPhone;

  /// No description provided for @alreadyUsed.
  ///
  /// In en, this message translates to:
  /// **'This value is already in use.'**
  String get alreadyUsed;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get invalidEmail;

  /// No description provided for @passwordLength.
  ///
  /// In en, this message translates to:
  /// **'Use 8 to 72 characters without exceeding 72 bytes.'**
  String get passwordLength;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match.'**
  String get passwordMismatch;

  /// No description provided for @wrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Check your current password.'**
  String get wrongPassword;

  /// No description provided for @differentPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a different password.'**
  String get differentPassword;

  /// No description provided for @selectCategory.
  ///
  /// In en, this message translates to:
  /// **'Select at least one service category.'**
  String get selectCategory;

  /// No description provided for @forbidden.
  ///
  /// In en, this message translates to:
  /// **'This action is unavailable for your account.'**
  String get forbidden;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session has ended. Please sign in again.'**
  String get sessionExpired;

  /// No description provided for @configurationError.
  ///
  /// In en, this message translates to:
  /// **'A valid API address is required.'**
  String get configurationError;

  /// No description provided for @accountSection.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountSection;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ur'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ur':
      return AppLocalizationsUr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
