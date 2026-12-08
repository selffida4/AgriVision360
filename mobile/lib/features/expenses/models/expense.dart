typedef CycleTarget = ({
  int id,
  int farmId,
  int fieldId,
  String label,
  bool editable,
});
typedef ExpenseLink = ({int id, String label, String? type});
typedef CropShare = ({int cycle, String amount});
typedef AllocationState = ({
  String amount,
  String allocated,
  String unallocated,
  String status,
  int version,
  List<CropShare> shares,
});
typedef ExpenseOptions = ({
  String? crop,
  bool editable,
  Map<String, String?> defaults,
  List<CycleTarget> cycles,
  List<ExpenseLink> activities,
  List<ExpenseLink> harvests,
});
typedef ExpenseInput = ({
  String amount,
  String date,
  String category,
  String phase,
  String description,
  String status,
  int? activity,
  int? harvest,
});
typedef ExpenseRecord = ({
  int id,
  int version,
  int cycle,
  ExpenseInput input,
  String cropAmount,
  bool shared,
});
typedef CropBudget = ({
  String? planned,
  String spent,
  int actualCount,
  String? remaining,
  String? utilization,
  String? overrun,
  Map<String, String> phases,
  Map<String, String> proportions,
});
typedef ExpensePage = ({
  String? crop,
  bool editable,
  CropBudget budget,
  List<ExpenseRecord> items,
  int page,
  int last,
});
