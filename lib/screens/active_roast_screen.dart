import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../models/roast_event.dart';
import '../services/tostador_service.dart';
import '../theme/app_theme.dart';

class ActiveRoastScreen extends StatefulWidget {
  final RoastEvent event;
  final String profileId;
  const ActiveRoastScreen(
      {super.key, required this.event, required this.profileId});

  @override
  State<ActiveRoastScreen> createState() => _ActiveRoastScreenState();
}

class _ActiveRoastScreenState extends State<ActiveRoastScreen> {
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
    _event = widget.event;
    _remoteUrls.addAll(_event.mediaUrls);
    if (_event.notesText.isNotEmpty) _notesCtrl.text = _event.notesText;
    if (_event.isInProgress && _event.roastedAt != null) {
      _elapsed = DateTime.now().difference(_event.roastedAt!);
      _startTimer();
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1),
        (_) { if (mounted) setState(() => _elapsed += const Duration(seconds: 1)); });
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
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Finalizar tueste'),
        content: const Text(
            'Se marcara como completado. La fecha de vencimiento se calculara automaticamente (+6 meses).'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Finalizar')),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _completing = true);
    try {
      await TostadorService.completeEvent(
          eventId: _event.id,
          profileId: widget.profileId,
          notesText: _notesCtrl.text.trim());
      _timer?.cancel();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Tueste finalizado correctamente'),
          backgroundColor: TColors.green));
      Navigator.of(context).pop(true);
    } catch (e) {
      _showError(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _completing = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: TColors.red));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalMedia = _remoteUrls.length;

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
                  _SectionLabel('EVIDENCIA DEL TUESTE'),
                  const SizedBox(height: 10),

                  // Add media button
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
                                    strokeWidth: 2, color: TColors.orange))
                          else if (totalMedia > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: TColors.orange.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text('$totalMedia',
                                  style: const TextStyle(
                                      color: TColors.orange,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14)),
                            ),
                        ],
                      ),
                    ),
                  ),

                  // Thumbnails
                  if (_localMedia.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 80,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _localMedia.length,
                        itemBuilder: (_, i) => Container(
                          margin: const EdgeInsets.only(right: 8),
                          width: 80, height: 80,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: TColors.orange.withValues(alpha: 0.4)),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.file(_localMedia[i],
                              fit: BoxFit.cover),
                        ),
                      ),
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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(
            event.isInProgress
                ? Icons.local_fire_department_rounded
                : Icons.schedule_rounded,
            color: color, size: 22),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(TColors.statusLabel(event.status),
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.w800,
                      fontSize: 13, letterSpacing: 0.5)),
              Text('${event.greenInKg.toStringAsFixed(0)} kg de cafe verde',
                  style: TextStyle(
                      color: Colors.grey.shade600, fontSize: 12)),
            ],
          ),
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
