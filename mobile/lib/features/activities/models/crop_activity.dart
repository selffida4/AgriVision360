class CropActivity {
  const CropActivity({
    required this.id,
    required this.cycleId,
    required this.farmId,
    required this.fieldId,
    required this.type,
    required this.date,
    required this.status,
    required this.overdue,
    required this.version,
    required this.readOnly,
    this.description,
    this.completed,
  });
  final int id, cycleId, farmId, fieldId, version;
  final String type, date, status;
  final String? description, completed;
  final bool overdue, readOnly;
  bool get active => status == 'scheduled' || status == 'postponed';
}

class ActivityDraft {
  const ActivityDraft(this.type, this.date, this.description);
  final String type, date, description;
}

typedef ActivityPage = ({List<CropActivity> items, int page, int last});
