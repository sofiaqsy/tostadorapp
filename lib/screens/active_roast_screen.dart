import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../models/roast_event.dart';
import '../services/tostador_service.dart';
import '../theme/app_theme.dart';
import '../widgets/media_viewer.dart';
import 'preventas_evento_screen.dart';

class ActiveRoastScreen extends StatefulWidget {
  final RoastEvent event;
  final String profileId;
  const ActiveRoastScreen(
      {super.key, required this.event, required this.profileId});

  @override
  State<ActiveRoastScreen> createState() => _ActiveRoastScreenState();
}

class _ActiveRoastScreenState extends State<ActiveRoastScreen>
    with WidgetsBindingObserver {
  late RoastEvent _event;
  final _notesCtrl  = TextEditingController();
  final _picker     = ImagePicker();
  final _localMedia = <File>[];
  final _remoteUrls = <String>[];

  bool _starting   = false;
  bool _uploading  = false;
  bool _completing = false;

  Timer? _timer;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _event = widget.event;
    debugPrint('[ActiveRoastScreen] initState eventId=${_event.id} status=${_event.status} isPlanned=${_event.isPlanned} isInProgress=${_event.isInProgress}');
    _remoteUrls.addAll(_event.mediaUrls);
    if (_event.notesText.isNotEmpty) _notesCtrl.text = _event.notesText;
    if (_event.isInProgress && _event.roastedAt != null) {
      _elapsed = DateTime.now().difference(_event.roastedAt!);
      _startTimer();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _event.isInProgress && _event.roastedAt != null) {
      setState(() => _elapsed = DateTime.now().difference(_event.roastedAt!));
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _event.roastedAt != null) {
        setState(() => _elapsed = DateTime.now().difference(_event.roastedAt!));
      }
    });
  }

  String get _timerStr {
    final h = _elapsed.inHours;
    final m = _elapsed.inMinutes % 60;
    final s = _elapsed.inSeconds % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _startRoast() async {
    debugPrint('[ActiveRoastScreen] _startRoast tapped eventId=${_event.id} profileId=${widget.profileId}');
    setState(() => _starting = true);
    try {
      final roastedAt = await TostadorService.startEvent(
          eventId: _event.id, profileId: widget.profileId);
      setState(() {
        _event = RoastEvent(
          id: _event.id, farmId: _event.farmId, farmName: _event.farmName,
          status: 'in_progress', roastedAt: roastedAt,
          completedAt: null, greenInKg: _event.greenInKg,
          cachedLotCode: _event.cachedLotCode,
          cachedHarvestYear: _event.cachedHarvestYear,
          notesText: _event.notesText, mediaUrls: _event.mediaUrls,
          createdAt: _event.createdAt,
        );
        _elapsed = Duration.zero;
      });
      _startTimer();
    } catch (e) {
      _showError(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _pickMedia(ImageSource source, {bool video = false}) async {
    try {
      XFile? file;
      if (video) {
        file = await _picker.pickVideo(
            source: source, maxDuration: const Duration(minutes: 5));
      } else {
        file = await _picker.pickImage(source: source, imageQuality: 80);
      }
      if (file == null) return;
      final f = File(file.path);
      setState(() { _localMedia.add(f); _uploading = true; });
      try {
        final url = await TostadorService.uploadMedia(
            eventId: _event.id, profileId: widget.profileId, file: f);
        setState(() => _remoteUrls.add(url));
      } finally {
        if (mounted) setState(() => _uploading = false);
      }
    } catch (e) {
      _showError(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _showMediaPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              width: 36, height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2)),
            ),
            _PickerOption(
                icon: Icons.photo_camera_rounded,
                label: 'Tomar foto',
                onTap: () { Navigator.pop(ctx); _pickMedia(ImageSource.camera); }),
            _PickerOption(
                icon: Icons.videocam_rounded,
                label: 'Grabar video',
                onTap: () { Navigator.pop(ctx); _pickMedia(ImageSource.camera, video: true); }),
            _PickerOption(
                icon: Icons.photo_library_rounded,
                label: 'Galeria de fotos',
                onTap: () { Navigator.pop(ctx); _pickMedia(ImageSource.gallery); }),
            _PickerOption(
                icon: Icons.video_library_rounded,
                label: 'Galeria de videos',
                onTap: () { Navigator.pop(ctx); _pickMedia(ImageSource.gallery, video: true); }),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _completeRoast() async {
    final outKgCtrl = TextEditingController();

    final outKg = await showDialog<double>(
      context: context,
      builder: (ctx) => _OutKgDialog(
        greenInKg: _event.greenInKg,
        controller: outKgCtrl,
      ),
    );

    // Diferimos el dispose un frame para que Flutter termine de desmontar
    // el diálogo antes de que el controlador sea destruido.
    WidgetsBinding.instance.addPostFrameCallback((_) => outKgCtrl.dispose());

    if (outKg == null) return;

    setState(() => _completing = true);
    try {
      final result = await TostadorService.completeEvent(
          eventId: _event.id,
          profileId: widget.profileId,
          outKg: outKg,
          notesText: _notesCtrl.text.trim());
      _timer?.cancel();
      if (!mounted) return;

      final preventasConfirmadas =
          (result['preventasConfirmadas'] as num?)?.toInt() ?? 0;

      if (preventasConfirmadas > 0) {
        // Show pre-ventas confirmation dialog before popping
        final eventId = _event.id;
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: const Text(
              'Tueste Finalizado ✅',
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: TColors.textPrimary),
            ),
            content: Text(
              'Se confirmaron $preventasConfirmadas pre-venta${preventasConfirmadas == 1 ? '' : 's'} automáticamente.',
              style: TextStyle(
                  color: Colors.grey.shade600, fontSize: 14),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cerrar'),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) =>
                        PreventasEventoScreen(eventId: eventId),
                  ));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: TColors.orange,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.coffee_rounded, size: 18),
                label: const Text('Ver pre-ventas'),
              ),
            ],
          ),
        );
        if (mounted) Navigator.of(context).pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Tueste finalizado correctamente'),
            backgroundColor: TColors.green));
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      _showError(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _completing = false);
    }
  }

  Future<void> _deleteMedia(int index) async {
    final item = _allMediaItems[index];

    // Solo se pueden eliminar archivos ya subidos (con URL remota)
    if (item.url == null) {
      // Archivo local aún no subido — quitar de la lista local
      final localIdx = _localMedia.indexOf(item.file!);
      if (localIdx >= 0) setState(() => _localMedia.removeAt(localIdx));
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar archivo'),
        content: const Text('Se eliminara permanentemente este archivo del tueste.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(foregroundColor: TColors.red),
              child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      final newUrls = await TostadorService.deleteMedia(
        eventId: _event.id,
        profileId: widget.profileId,
        url: item.url!,
      );
      setState(() {
        _remoteUrls
          ..clear()
          ..addAll(newUrls);
      });
    } catch (e) {
      _showError(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: TColors.red));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _notesCtrl.dispose();
    super.dispose();
  }

  /// Combina archivos locales + URLs remotas en una lista unificada de MediaItem.
  /// Los archivos locales aún no subidos van primero; los remotos confirman la subida.
  List<MediaItem> get _allMediaItems {
    final List<MediaItem> items = [];
    // Primero los remotos (ya confirmados en el servidor)
    for (final url in _remoteUrls) {
      items.add(MediaItem.fromUrl(url));
    }
    // Locales pendientes de subida (los que aún no tienen URL remota)
    final pendingCount = _localMedia.length - _remoteUrls.length;
    if (pendingCount > 0) {
      for (int i = _localMedia.length - pendingCount; i < _localMedia.length; i++) {
        items.add(MediaItem.fromFile(_localMedia[i]));
      }
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded),
              onPressed: () => Navigator.of(context).pop(false),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_event.farmName,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800,
                        color: TColors.textPrimary)),
                if (_event.lotLabel.isNotEmpty)
                  Text(_event.lotLabel,
                      style: TextStyle(
                          color: Colors.grey.shade500, fontSize: 11)),
              ],
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status banner
                  _StatusBanner(event: _event),
                  const SizedBox(height: 20),

                  // Timer
                  if (_event.isInProgress) ...[
                    _TimerCard(
                        timerStr: _timerStr, roastedAt: _event.roastedAt),
                    const SizedBox(height: 20),
                  ],

                  // Media section
                  Row(
                    children: [
                      _SectionLabel('EVIDENCIA DEL TUESTE'),
                      const Spacer(),
                      if (_allMediaItems.isNotEmpty)
                        Text('${_allMediaItems.length} archivo${_allMediaItems.length == 1 ? '' : 's'}',
                            style: TextStyle(
                                color: Colors.grey.shade500, fontSize: 11)),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Botón agregar media
                  GestureDetector(
                    onTap: _showMediaPicker,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 46, height: 46,
                            decoration: BoxDecoration(
                              color: TColors.orange.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.add_a_photo_rounded,
                                color: TColors.orange, size: 24),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Agregar foto o video',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: TColors.textPrimary)),
                                Text('Camara o galeria',
                                    style: TextStyle(
                                        color: Colors.grey.shade500,
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                          if (_uploading)
                            const SizedBox(
                                width: 20, height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: TColors.orange)),
                        ],
                      ),
                    ),
                  ),

                  // Galería de evidencias (locales + remotas)
                  if (_allMediaItems.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    MediaGalleryRow(
                      items: _allMediaItems,
                      thumbnailSize: 90,
                      onDelete: (_event.isPlanned || _event.isInProgress)
                          ? _deleteMedia
                          : null,
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Notes
                  _SectionLabel('NOTAS (OPCIONAL)'),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Temperatura, observaciones...',
                    ),
                  ),

                  const SizedBox(height: 32),

                  // CTA button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: _event.isPlanned
                        ? ElevatedButton.icon(
                            onPressed: _starting ? null : _startRoast,
                            icon: _starting
                                ? const SizedBox(
                                    width: 20, height: 20,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2))
                                : const Icon(Icons.play_arrow_rounded),
                            label: const Text('Iniciar Tueste',
                                style: TextStyle(fontSize: 16,
                                    fontWeight: FontWeight.w700)),
                          )
                        : ElevatedButton.icon(
                            onPressed: _completing ? null : _completeRoast,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: TColors.green,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                            ),
                            icon: _completing
                                ? const SizedBox(
                                    width: 20, height: 20,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2))
                                : const Icon(Icons.check_rounded),
                            label: const Text('Finalizar Tueste',
                                style: TextStyle(fontSize: 16,
                                    fontWeight: FontWeight.w700)),
                          ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _StatusBanner extends StatelessWidget {
  final RoastEvent event;
  const _StatusBanner({required this.event});

  @override
  Widget build(BuildContext context) {
    final color = TColors.statusColor(event.status);
    final estKg = event.greenInKg * 0.85;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Fila de estado ──────────────────────────────────────
          Row(
            children: [
              Icon(
                event.isInProgress
                    ? Icons.local_fire_department_rounded
                    : Icons.schedule_rounded,
                color: color, size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(TColors.statusLabel(event.status),
                        style: TextStyle(
                            color: color, fontWeight: FontWeight.w800,
                            fontSize: 13, letterSpacing: 0.5)),
                    const SizedBox(height: 2),
                    // Entrada → salida estimada
                    Row(
                      children: [
                        Icon(Icons.input_rounded, size: 12, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text('${event.greenInKg.toStringAsFixed(1)} kg verde',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                        const SizedBox(width: 6),
                        Icon(Icons.arrow_forward_rounded, size: 12, color: Colors.grey.shade400),
                        const SizedBox(width: 6),
                        Icon(Icons.output_rounded, size: 12, color: TColors.orange),
                        const SizedBox(width: 4),
                        Text('~${estKg.toStringAsFixed(1)} kg tostado est.',
                            style: const TextStyle(
                                color: TColors.orange,
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          // ── Stats de ventas (siempre si hay alguna métrica) ───
          if (event.hasSalesData) ...[
            const SizedBox(height: 12),
            Divider(height: 1, color: color.withValues(alpha: 0.2)),
            const SizedBox(height: 12),

            // Fila: kg vendidos / ofertados (o solo reservados si no hay total)
            Row(
              children: [
                Icon(Icons.shopping_bag_outlined, size: 14, color: Colors.grey.shade600),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    event.kgOffered > 0
                        ? '${event.kgReserved.toStringAsFixed(1)} kg vendidos de ${event.kgOffered.toStringAsFixed(1)} kg ofertados'
                        : '${event.kgReserved.toStringAsFixed(1)} kg vendidos',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  ),
                ),
                if (event.kgOffered > 0)
                  Text(
                    '${(event.pctVendido * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                        color: color,
                        fontSize: 13,
                        fontWeight: FontWeight.w800),
                  ),
              ],
            ),

            // Barra de progreso (solo si hay total conocido)
            if (event.kgOffered > 0) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: event.pctVendido,
                  backgroundColor: Colors.grey.shade200,
                  color: color,
                  minHeight: 7,
                ),
              ),
            ],

            // Kg disponibles + pre-ventas
            const SizedBox(height: 8),
            Row(
              children: [
                if (event.kgOffered > 0) ...[
                  Icon(Icons.inventory_2_outlined, size: 13, color: Colors.grey.shade500),
                  const SizedBox(width: 5),
                  Text(
                    '${event.kgAvailable.toStringAsFixed(1)} kg disponibles',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                  const SizedBox(width: 14),
                ],
                if (event.preventaCount > 0) ...[
                  const Icon(Icons.coffee_rounded, size: 13, color: TColors.orange),
                  const SizedBox(width: 5),
                  Text(
                    '${event.preventaCount} pre-venta${event.preventaCount == 1 ? '' : 's'}',
                    style: const TextStyle(
                        color: TColors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TimerCard extends StatelessWidget {
  final String timerStr;
  final DateTime? roastedAt;
  const _TimerCard({required this.timerStr, this.roastedAt});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 28),
    decoration: BoxDecoration(
      color: Colors.grey.shade50,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.grey.shade200),
    ),
    child: Column(
      children: [
        Text('TIEMPO DE TUESTE',
            style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 10, letterSpacing: 2,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        Text(timerStr,
            style: const TextStyle(
                color: TColors.orange,
                fontSize: 48, fontWeight: FontWeight.w800,
                letterSpacing: 4)),
        if (roastedAt != null) ...[
          const SizedBox(height: 8),
          Text(
            'Iniciado ${DateFormat("HH:mm 'del' dd MMM", "es").format(roastedAt!)}',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
        ],
      ],
    ),
  );
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: TextStyle(
          color: Colors.grey.shade500, fontSize: 11,
          fontWeight: FontWeight.w700, letterSpacing: 1.2));
}

class _PickerOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _PickerOption(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        color: TColors.blue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: TColors.blue, size: 20),
    ),
    title: Text(label,
        style: const TextStyle(fontWeight: FontWeight.w500)),
    onTap: onTap,
  );
}

// ── Diálogo de kg de salida ────────────────────────────────────────────────────
// Widget separado para que el controller viva dentro del ciclo de vida del
// diálogo y no haya conflictos de dispose.
class _OutKgDialog extends StatefulWidget {
  final double greenInKg;
  final TextEditingController controller;
  const _OutKgDialog({required this.greenInKg, required this.controller});

  @override
  State<_OutKgDialog> createState() => _OutKgDialogState();
}

class _OutKgDialogState extends State<_OutKgDialog> {
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Finalizar tueste'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ingresa los kg de cafe tostado que salieron del proceso.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: widget.controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Kg tostado (salida)',
              hintText: 'Ej: ${(widget.greenInKg * 0.85).toStringAsFixed(1)}',
              suffixText: 'kg',
            ),
            autofocus: true,
          ),
          const SizedBox(height: 8),
          Text(
            'Entrada: ${widget.greenInKg.toStringAsFixed(1)} kg',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar')),
        ElevatedButton(
            onPressed: () {
              final val = double.tryParse(
                  widget.controller.text.trim().replaceAll(',', '.'));
              if (val == null || val <= 0) return;
              Navigator.pop(context, val);
            },
            child: const Text('Finalizar')),
      ],
    );
  }
}
