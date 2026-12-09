class HarvestBalance {
  const HarvestBalance(
    this.harvestedKg,
    this.remainingKg,
    this.remainingMaund,
    this.lossKg, [
    this.reservedKg,
    this.soldKg,
  ]);
  final String harvestedKg, remainingKg, remainingMaund;
  final String? lossKg;
  final String? reservedKg;
  final String? soldKg;
}

typedef LossInput = ({
  String date,
  String quantity,
  String unit,
  String details,
});
typedef RecordedLoss = ({int id, int version, LossInput input, bool reversed});
typedef LossPage = ({
  List<RecordedLoss> items,
  HarvestBalance balance,
  bool editable,
  int page,
  int last,
});

class HarvestBatch {
  const HarvestBatch(
    this.id,
    this.version,
    this.date,
    this.quantity,
    this.unit,
    this.grade,
    this.notes,
    this.balance,
  );
  final int id, version;
  final String date, quantity, unit;
  final String? grade, notes;
  final HarvestBalance balance;
}

typedef HarvestOverview = ({
  String? crop,
  bool editable,
  HarvestBalance balance,
  List<HarvestBatch> items,
  int page,
  int last,
});
typedef HarvestRevision = ({String at, String before, String after});
typedef HarvestDetail = ({
  String? crop,
  bool editable,
  HarvestBatch batch,
  List<HarvestRevision> history,
});
typedef HarvestInput = ({
  String date,
  String quantity,
  String unit,
  String grade,
  String notes,
});
