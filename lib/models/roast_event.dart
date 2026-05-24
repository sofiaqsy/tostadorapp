class RoastEvent {
  final String id;
  final String farmId;
  final String farmName;
  final String status;
  final DateTime? roastedAt;
  final DateTime? completedAt;
  final double greenInKg;
  final String? cachedLotCode;
  final int? cachedHarvestYear;
  final String notesText;
  final List<String> mediaUrls;
  final DateTime createdAt;

  const RoastEvent({
    required this.id,
    required this.farmId,
    required this.farmName,
    required this.status,
    this.roastedAt,
    this.completedAt,
    required this.greenInKg,
    this.cachedLotCode,
    this.cachedHarvestYear,
    this.notesText = '',
    this.mediaUrls = const [],
    required this.createdAt,
  });

  factory RoastEvent.fromJson(Map<String, dynamic> j) => RoastEvent(
    id:                j['id'] as String,
    farmId:            j['farm_id'] as String,
    farmName:          (j['farm_name'] as String?) ?? 'Finca',
    status:            (j['status'] as String?) ?? 'planned',
    roastedAt:         j['roasted_at'] != null ? DateTime.parse(j['roasted_at']) : null,
    completedAt:       j['completed_at'] != null ? DateTime.parse(j['completed_at']) : null,
    greenInKg:         double.tryParse(j['green_in_kg']?.toString() ?? '0') ?? 0,
    cachedLotCode:     j['cached_lot_code'] as String?,
    cachedHarvestYear: j['cached_harvest_year'] as int?,
    notesText:         (j['notes_text'] as String?) ?? '',
    mediaUrls:         (j['media_urls'] as List?)?.map((e) => e.toString()).toList() ?? [],
    createdAt:         DateTime.parse(j['created_at'] as String),
  );

  bool get isPlanned    => status == 'planned';
  bool get isInProgress => status == 'in_progress';
  bool get isCompleted  => status == 'completed';

  String get lotLabel {
    final parts = <String>[];
    if (cachedHarvestYear != null) parts.add('${cachedHarvestYear}');
    if (cachedLotCode != null && cachedLotCode!.isNotEmpty) parts.add(cachedLotCode!);
    return parts.join(' · ');
  }
}
