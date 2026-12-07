class FarmRecord {
  const FarmRecord(
    this.id,
    this.name,
    this.location,
    this.archived,
    this.fieldCount,
    this.fields,
  );
  final int id;
  final String name;
  final String location;
  final bool archived;
  final int fieldCount;
  final List<FieldRecord> fields;
}

class FieldRecord {
  const FieldRecord(
    this.id,
    this.farmId,
    this.name,
    this.location,
    this.area,
    this.unit,
    this.soil,
    this.water,
    this.archived,
    this.cycleCount,
    this.cycleHistory,
  );
  final int id, farmId, cycleCount;
  final String name, location, area, unit;
  final String? soil, water;
  final bool archived;
  final List<({int id, String status})> cycleHistory;
}

class FarmDraft {
  const FarmDraft(this.name, this.location);
  final String name, location;
}

class FieldDraft extends FarmDraft {
  const FieldDraft(
    super.name,
    super.location,
    this.area,
    this.unit,
    this.soil,
    this.water,
  );
  final String area, unit, soil, water;
}

typedef FarmsPage = ({List<FarmRecord> items, int page, int lastPage});
