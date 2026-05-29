class RoastEvent {
  final String id;
  final String farmId;
  final String farmName;
  final String status;
  final DateTime? roastedAt;
  final DateTime? completedAt;
  final double greenInKg;
  final double? roastedOutKg;
  final double? weightLossPct;
  final String? cachedLotCode;
  final int? cachedHarvestYear;
  final String notesText;
  final List<String> mediaUrls;
  final DateTime createdAt;

  // Stats de ventas (venidos del backend via event_offers + orders)
  final double kgOffered;
  final double kgReserved;
  final int preventaCount;

  const RoastEvent({
    required this.id,
    required this.farmId,
    required this.farmName,
    required this.status,
    this.roastedAt,
    this.completedAt,
    required this.greenInKg,
    this.roastedOutKg,
    this.weightLossPct,
    this.cachedLotCode,
    this.cachedHarvestYear,
    this.notesText = '',
    this.mediaUrls = const [],
    required this.createdAt,
    this.kgOffered = 0,
    this.kgReserved = 0,
    this.preventaCount = 0,
  });

  factory RoastEvent.fromJson(Map<String, dynamic> j) => RoastEvent(
    id:                j['id'] as String,
    farmId:            j['farm_id'] as String,
    farmName:          (j['farm_name'] as String?) ?? 'Finca',
    status:            (j['status'] as String?) ?? 'planned',
    roastedAt:         j['roasted_at'] != null ? DateTime.parse(j['roasted_at']) : null,
    completedAt:       j['completed_at'] != null ? DateTime.parse(j['completed_at']) : null,
    greenInKg:         double.tryParse(j['green_in_kg']?.toString() ?? '0') ?? 0,
    roastedOutKg:      j['roasted_out_kg'] != null ? double.tryParse(j['roasted_out_kg'].toString()) : null,
    weightLossPct:     j['weight_loss_pct'] != null ? double.tryParse(j['weight_loss_pct'].toString()) : null,
    cachedLotCode:     j['cached_lot_code'] as String?,
    cachedHarvestYear: j['cached_harvest_year'] as int?,
    notesText:         (j['notes_text'] as String?) ?? '',
    mediaUrls:         (j['media_urls'] as List?)?.map((e) => e.toString()).toList() ?? [],
    createdAt:         DateTime.parse(j['created_at'] as String),
    kgOffered:         double.tryParse(j['kg_offered']?.toString() ?? '0') ?? 0,
    kgReserved:        double.tryParse(j['kg_reserved']?.toString() ?? '0') ?? 0,
    preventaCount:     (j['preventa_count'] as num?)?.toInt() ?? 0,
  );

  bool get isPlanned    => status == 'planned';
  bool get isInProgress => status == 'in_progress';
  bool get isCompleted  => status == 'completed';

  /// kg que quedan disponibles para vender
  double get kgAvailable => (kgOffered - kgReserved).clamp(0, double.infinity);

  /// fracción vendida (0.0 – 1.0)
  double get pctVendido => kgOffered > 0 ? (kgReserved / kgOffered).clamp(0.0, 1.0) : 0;

  /// kg de café tostado: real si ya completó, estimado (85 %) si no
  double get estimatedRoastedKg => roastedOutKg ?? greenInKg * 0.85;

  /// true si hay datos de ventas cargados (cualquier métrica > 0)
  bool get hasSalesData => kgOffered > 0 || kgReserved > 0 || preventaCount > 0;

  String get lotLabel {
    final parts = <String>[];
    if (cachedHarvestYear != null) parts.add('$cachedHarvestYear');
    if (cachedLotCode != null && cachedLotCode!.isNotEmpty) parts.add(cachedLotCode!);
    return parts.join(' · ');
  }
}
