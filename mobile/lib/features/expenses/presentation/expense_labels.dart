import '../../../l10n/app_localizations.dart';

String expenseLabel(AppLocalizations l, String code) => switch (code) {
  'cultivation' => l.costCultivation,
  'harvest_post_harvest' => l.costHarvestPostHarvest,
  'selling' => l.costSelling,
  'seeds' => l.costSeeds,
  'fertilizer' => l.costFertilizer,
  'crop_protection' => l.costCropProtection,
  'labour' => l.costLabour,
  'machinery' => l.costMachinery,
  'irrigation' => l.costIrrigation,
  'fuel_electricity' => l.costFuelElectricity,
  'cultivation_activities' => l.costCultivationActivities,
  'harvesting' => l.costHarvesting,
  'storage' => l.costStorage,
  'packaging' => l.costPackaging,
  'transport' => l.costTransport,
  'loading_unloading' => l.costLoadingUnloading,
  'commission' => l.costCommission,
  'other' => l.costOther,
  _ => l.expUnavailable,
};
