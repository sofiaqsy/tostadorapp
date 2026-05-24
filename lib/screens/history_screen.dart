import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/roast_event.dart';
import '../services/tostador_service.dart';
import '../theme/app_theme.dart';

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
    if (reset) {
      _events.clear();
      _page = 0;
      _hasMore = true;
    }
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
      appBar: AppBar(
        title: const Text('Historial de Tuestes'),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: TColors.cream),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: TColors.orange))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline, color: TColors.muted, size: 48),
                      const SizedBox(height: 12),
                      Text(_error!, style: TextStyle(color: TColors.muted)),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => _load(reset: true),
                        child: Text('Reintentar', style: TextStyle(color: TColors.orange)),
                      ),
                    ],
                  ),
                )
              : _events.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.history_rounded, color: TColors.muted, size: 56),
                          const SizedBox(height: 12),
                          Text('Sin tuestes completados',
                              style: TextStyle(color: TColors.muted, fontSize: 16)),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => _load(reset: true),
                      color: TColors.orange,
                      backgroundColor: TColors.surface,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        itemCount: _events.length + (_hasMore ? 1 : 0),
                        itemBuilder: (_, i) {
                          if (i == _events.length) {
                            // Load more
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
                                    color: TColors.orange, strokeWidth: 2),
                              ),
                            );
                          }
                          return _HistoryCard(event: _events[i]);
                        },
                      ),
                    ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final RoastEvent event;
  const _HistoryCard({required this.event});

  @override
  Widget build(BuildContext context) {
    // Expiration = completedAt + 6 months
    final expiresAt = event.completedAt != null
        ? DateTime(event.completedAt!.year, event.completedAt!.month + 6,
            event.completedAt!.day)
        : null;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TColors.border),
      ),
      child: Row(
        children: [
          // Check icon
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: TColors.completed.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle_outline_rounded,
                color: TColors.completed, size: 24),
          ),
          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.farmName,
                    style: TextStyle(color: TColors.cream,
                        fontWeight: FontWeight.w700, fontSize: 14)),
                if (event.lotLabel.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(event.lotLabel,
                        style: TextStyle(color: TColors.muted, fontSize: 12)),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    if (event.completedAt != null)
                      _Chip(
                        icon: Icons.local_fire_department_outlined,
                        label: DateFormat('dd MMM yyyy', 'es').format(event.completedAt!),
                        color: TColors.orange,
                      ),
                    const SizedBox(width: 8),
                    if (expiresAt != null)
                      _Chip(
                        icon: Icons.event_available_rounded,
                        label: 'Vence ${DateFormat('dd MMM yyyy', 'es').format(expiresAt)}',
                        color: TColors.golden,
                      ),
                  ],
                ),
                if (event.mediaUrls.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        Icon(Icons.photo_library_outlined, size: 12, color: TColors.muted),
                        const SizedBox(width: 4),
                        Text('${event.mediaUrls.length} archivos',
                            style: TextStyle(color: TColors.muted, fontSize: 11)),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          Text('${event.greenInKg.toStringAsFixed(0)} kg',
              style: TextStyle(color: TColors.muted, fontSize: 13,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _Chip({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 10, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
      ],
    ),
  );
}
