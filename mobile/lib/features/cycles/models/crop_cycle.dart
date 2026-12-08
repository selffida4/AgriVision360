class CropCycle {
  const CropCycle({
    required this.id,
    required this.status,
    required this.harvestingComplete,
    this.parentArchived = false,
    this.crop,
    this.variety,
    this.season,
    this.sowingDate,
    this.expectedDate,
    this.quantity,
    this.expectedKg,
    this.recordedKg,
    this.actualSpent,
    this.farmName,
    this.fieldName,
    this.allowedActions = const [],
    this.unit,
    this.budget,
  });
  final int id;
  final List<String> allowedActions;
  final String? farmName, fieldName;
  final String status;
  final bool harvestingComplete;
  final bool parentArchived;
  final String? crop,
      variety,
      season,
      sowingDate,
      expectedDate,
      quantity,
      expectedKg,
      recordedKg,
      actualSpent,
      unit,
      budget;
}

class CropPlan {
  const CropPlan({
    required this.crop,
    required this.variety,
    required this.season,
    required this.sowingDate,
    required this.expectedDate,
    required this.quantity,
    required this.unit,
    required this.budget,
  });
  final String crop,
      variety,
      season,
      sowingDate,
      expectedDate,
      quantity,
      budget;
  final String? unit;
}

typedef CyclePage = ({
  bool parentArchived,
  List<CropCycle> items,
  List<String> suggestions,
  int page,
  int last,
});
