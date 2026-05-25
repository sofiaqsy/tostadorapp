import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/roast_event.dart';
import '../services/tostador_service.dart';
import '../theme/app_theme.dart';
import 'roast_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  final String profileId;
  const HistoryScreen({super.key, required this.profileId});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final List<RoastEvent> _events = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _page = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) { _events.clear(); _page = 0; _hasMore = true; }
    setState(() { _loading = reset || _events.isEmpty; _error = null; });
    try {
      final batch = await TostadorService.getHistory(
          profileId: widget.profileId, page: _page);
      setState(() {
        _events.addAll(batch);
        _hasMore = batch.length == 20;
        _page++;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Historial de Tuestes'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: TColors.blue))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline,
                          color: Colors.grey.shade400, size: 48),
                      const SizedBox(height: 12),
                      Text(_error!,
                          style: TextStyle(color: Colors.grey.shade600),
                          textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      OutlinedButton(
                          onPressed: () => _load(reset: true),
                          child: const Text('Reintentar')),
                    ],
                  ),
                )
              : _events.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.history_rounded,
                              color: Colors.grey.shade300, size: 64),
                          const SizedBox(height: 12),
                          Text('Sin tuestes completados',
                              style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 16)),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => _load(reset: true),
                      color: TColors.blue,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        itemCount: _events.length + (_hasMore ? 1 : 0),
                        itemBuilder: (_, i) {
                          if (i == _events.length) {
                            if (!_loadingMore) {
                              Future.microtask(() async {
                                setState(() => _loadingMore = true);
                                await _load();
                                if (mounted) setState(() => _loadingMore = false);
                              });
                            }
                            return const Padding(
                              padding: EdgeInsets.all(20),
                              child: Center(
                                  child: CircularProgressIndicator(
                                      color: TColors.blue, strokeWidth: 2)),
                            );
                          }
                          return _HistoryCard(
                            event: _events[i],
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => RoastDetailScreen(
                                    event: _events[i]),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final RoastEvent event;
  final VoidCallback? onTap;
  const _HistoryCard({required this.event, this.onTap});

  @override
  Widget build(BuildContext context) {
    final expiresAt = event.completedAt != null
        ? DateTime(event.completedAt!.year,
            event.completedAt!.month + 6, event.completedAt!.day)
        : null;
    final isExpired =
        expiresAt != null && expiresAt.isBefore(DateTime.now());

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                color: TColors.green.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_outline_rounded,
                  color: TColors.green, size: 24),
            ),
            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(event.farmName,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: TColors.textPrimary)),
                  if (event.lotLabel.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(event.lotLabel,
                          style: TextStyle(
                              color: Colors.grey.shade500, fontSize: 12)),
                    ),
                  const SizedBox(height: 8),

                  // Fecha y vencimiento
                  Wrap(spacing: 6, runSpacing: 4, children: [
                    if (event.completedAt != null)
                      _Chip(
                        icon: Icons.local_fire_department_outlined,
                        label: DateFormat('dd MMM yyyy', 'es')
                            .format(event.completedAt!),
                        color: TColors.orange,
                      ),
                    if (expiresAt != null)
                      _Chip(
                        icon: isExpired
                            ? Icons.warning_amber_rounded
                            : Icons.event_available_rounded,
                        label: isExpired
                            ? 'Vencido'
                            : 'Vence ${DateFormat('dd MMM', 'es').format(expiresAt)}',
                        color: isExpired
                            ? TColors.red
                            : Colors.amber.shade700,
                      ),
                  ]),

                  // Indicador de evidencias
                  if (event.mediaUrls.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Icon(Icons.photo_library_outlined,
                              size: 13, color: Colors.grey.shade400),
                          const SizedBox(width: 4),
                          Text(
                            '${event.mediaUrls.length} foto${event.mediaUrls.length == 1 ? '' : 's'}',
                            style: TextStyle(
                                color: Colors.grey.shade400, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // Kg + chevron
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${event.greenInKg.toStringAsFixed(0)} kg',
                    style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Icon(Icons.chevron_right_rounded,
                    color: Colors.grey.shade300, size: 20),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _Chip(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 10, color: color),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(
                color: color, fontSize: 10, fontWeight: FontWeight.w600)),
      ],
    ),
  );
}
