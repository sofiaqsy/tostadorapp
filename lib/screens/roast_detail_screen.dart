import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/roast_event.dart';
import '../theme/app_theme.dart';
import '../widgets/media_viewer.dart';
import 'preventas_evento_screen.dart';

class RoastDetailScreen extends StatelessWidget {
  final RoastEvent event;
  const RoastDetailScreen({super.key, required this.event});

  DateTime? get _expiresAt => event.completedAt == null
      ? null
      : DateTime(event.completedAt!.year,
          event.completedAt!.month + 6, event.completedAt!.day);

  bool get _isExpired =>
      _expiresAt != null && _expiresAt!.isBefore(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final mediaItems = event.mediaUrls
        .map((url) => MediaItem.fromUrl(url))
        .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          // AppBar con nombre de finca
          SliverAppBar(
            pinned: true,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.farmName,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: TColors.textPrimary)),
                if (event.lotLabel.isNotEmpty)
                  Text(event.lotLabel,
                      style: TextStyle(
                          color: Colors.grey.shade500, fontSize: 11)),
              ],
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Badge de estado
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: TColors.completed.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle_outline_rounded,
                            color: TColors.completed, size: 16),
                        const SizedBox(width: 6),
                        const Text('COMPLETADO',
                            style: TextStyle(
                                color: TColors.completed,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5)),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Sección: Información del tueste ──
                  _SectionTitle('Informacion del tueste'),
                  const SizedBox(height: 12),
                  _InfoCard(children: [
                    _InfoRow(
                      icon: Icons.input_rounded,
                      label: 'Cafe verde (entrada)',
                      value: '${event.greenInKg.toStringAsFixed(1)} kg',
                    ),
                    if (event.roastedOutKg != null)
                      _InfoRow(
                        icon: Icons.output_rounded,
                        label: 'Cafe tostado (salida)',
                        value: '${event.roastedOutKg!.toStringAsFixed(1)} kg',
                        highlight: true,
                      ),
                    if (event.weightLossPct != null)
                      _InfoRow(
                        icon: Icons.trending_down_rounded,
                        label: 'Merma',
                        value: '${event.weightLossPct!.toStringAsFixed(1)} %',
                      ),
                    if (event.cachedHarvestYear != null)
                      _InfoRow(
                        icon: Icons.calendar_month_rounded,
                        label: 'Cosecha',
                        value: '${event.cachedHarvestYear}',
                      ),
                    if (event.cachedLotCode != null &&
                        event.cachedLotCode!.isNotEmpty)
                      _InfoRow(
                        icon: Icons.tag_rounded,
                        label: 'Lote',
                        value: event.cachedLotCode!,
                      ),
                  ]),

                  // ── Sección: Estado de ventas ──────────────────────────────
                  if (event.hasSalesData) ...[
                    const SizedBox(height: 20),
                    _SectionTitle('Estado de ventas'),
                    const SizedBox(height: 12),
                    _SalesCard(event: event),
                  ],

                  const SizedBox(height: 20),

                  // ── Sección: Fechas ──
                  _SectionTitle('Fechas'),
                  const SizedBox(height: 12),
                  _InfoCard(children: [
                    if (event.roastedAt != null)
                      _InfoRow(
                        icon: Icons.local_fire_department_rounded,
                        label: 'Inicio de tueste',
                        value: DateFormat("dd MMM yyyy  HH:mm", 'es')
                            .format(event.roastedAt!),
                        valueColor: TColors.orange,
                      ),
                    if (event.completedAt != null)
                      _InfoRow(
                        icon: Icons.check_circle_outline_rounded,
                        label: 'Finalizado',
                        value: DateFormat("dd MMM yyyy  HH:mm", 'es')
                            .format(event.completedAt!),
                        valueColor: TColors.completed,
                      ),
                    if (_expiresAt != null)
                      _InfoRow(
                        icon: Icons.event_available_rounded,
                        label: 'Vencimiento',
                        value: DateFormat("dd MMM yyyy", 'es')
                            .format(_expiresAt!),
                        valueColor: _isExpired
                            ? TColors.red
                            : Colors.amber.shade700,
                        valueSuffix: _isExpired ? '  VENCIDO' : null,
                      ),
                    if (event.roastedAt != null && event.completedAt != null)
                      _InfoRow(
                        icon: Icons.timer_outlined,
                        label: 'Duracion',
                        value: _formatDuration(
                            event.completedAt!
                                .difference(event.roastedAt!)),
                      ),
                  ]),

                  // ── Sección: Notas ──
                  if (event.notesText.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    _SectionTitle('Notas del tostador'),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Text(
                        event.notesText,
                        style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 14,
                            height: 1.5),
                      ),
                    ),
                  ],

                  // ── Sección: Evidencias ──
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      _SectionTitle('Evidencias'),
                      const Spacer(),
                      if (mediaItems.isNotEmpty)
                        Text(
                          '${mediaItems.length} archivo${mediaItems.length == 1 ? '' : 's'}',
                          style: TextStyle(
                              color: Colors.grey.shade500, fontSize: 12),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (mediaItems.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.photo_library_outlined,
                              color: Colors.grey.shade300, size: 40),
                          const SizedBox(height: 8),
                          Text('Sin evidencias registradas',
                              style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 13)),
                        ],
                      ),
                    )
                  else ...[
                    // Grid de thumbnails 3 columnas
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: mediaItems.length,
                      itemBuilder: (_, i) => MediaThumbnail(
                        item: mediaItems[i],
                        size: double.infinity,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            fullscreenDialog: true,
                            builder: (_) => MediaFullscreenViewer(
                              items: mediaItems,
                              initialIndex: i,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Botón ver todas a pantalla completa
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          fullscreenDialog: true,
                          builder: (_) => MediaFullscreenViewer(
                              items: mediaItems, initialIndex: 0),
                        ),
                      ),
                      icon: const Icon(Icons.fullscreen_rounded),
                      label: const Text('Ver en pantalla completa'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        side: BorderSide(color: Colors.grey.shade300),
                        foregroundColor: TColors.textSecondary,
                      ),
                    ),
                  ],

                  // ── Sección: Pre-ventas ──
                  const SizedBox(height: 24),
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            PreventasEventoScreen(eventId: event.id),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: TColors.orange.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: TColors.orange.withValues(alpha: 0.25)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40, height: 40,
                            decoration: BoxDecoration(
                              color: TColors.orange.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.coffee_rounded,
                                color: TColors.orange, size: 22),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Text(
                              'Ver pre-ventas',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: TColors.textPrimary,
                                  fontSize: 14),
                            ),
                          ),
                          Icon(Icons.arrow_forward_ios_rounded,
                              size: 14, color: Colors.grey.shade400),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    if (d.inHours > 0) {
      return '${d.inHours}h ${d.inMinutes % 60}min';
    }
    return '${d.inMinutes}min ${d.inSeconds % 60}s';
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _SalesCard extends StatelessWidget {
  final RoastEvent event;
  const _SalesCard({required this.event});

  @override
  Widget build(BuildContext context) {
    final pct     = event.pctVendido;
    final pctText = '${(pct * 100).toStringAsFixed(0)}%';

    // Color de la barra según % vendido
    final barColor = pct >= 0.9
        ? TColors.green
        : pct >= 0.5
            ? TColors.orange
            : TColors.blue;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Fila de kg y porcentaje
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${event.kgReserved.toStringAsFixed(1)} kg vendidos',
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: TColors.textPrimary),
                    ),
                    Text(
                      event.kgOffered > 0
                          ? 'de ${event.kgOffered.toStringAsFixed(1)} kg ofertados'
                          : 'reservados en pre-ventas',
                      style: TextStyle(
                          color: Colors.grey.shade500, fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (event.kgOffered > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: barColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    pctText,
                    style: TextStyle(
                        color: barColor,
                        fontSize: 20,
                        fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),

          if (event.kgOffered > 0) ...[
            const SizedBox(height: 12),

            // Barra de progreso
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: pct,
                backgroundColor: Colors.grey.shade100,
                color: barColor,
                minHeight: 10,
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Stats en fila: disponible + pre-ventas
          Row(
            children: [
              _StatChip(
                icon: Icons.inventory_2_outlined,
                label: 'Disponible',
                value: '${event.kgAvailable.toStringAsFixed(1)} kg',
                color: Colors.grey.shade600,
              ),
              if (event.preventaCount > 0) ...[
                const SizedBox(width: 10),
                _StatChip(
                  icon: Icons.coffee_rounded,
                  label: 'Pre-ventas',
                  value: '${event.preventaCount}',
                  color: TColors.orange,
                ),
              ],
            ],
          ),

        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _StatChip({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: color),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
            ],
          ),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: color)),
        ],
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: TColors.textSecondary,
          letterSpacing: 0.3));
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;
  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) => Container(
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
    child: Column(
      children: List.generate(children.length, (i) => Column(
        children: [
          children[i],
          if (i < children.length - 1)
            Divider(height: 1, color: Colors.grey.shade100,
                indent: 52, endIndent: 16),
        ],
      )),
    ),
  );
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final String? valueSuffix;
  /// Si true, resalta el valor con color naranja (usado para kg de salida)
  final bool highlight;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.valueSuffix,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Row(
      children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: highlight
                ? TColors.orange.withValues(alpha: 0.08)
                : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18,
              color: highlight ? TColors.orange : Colors.grey.shade500),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(label,
              style: TextStyle(
                  color: Colors.grey.shade600, fontSize: 13)),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value,
                style: TextStyle(
                    color: valueColor ??
                        (highlight ? TColors.orange : TColors.textPrimary),
                    fontSize: 13,
                    fontWeight: FontWeight.w700)),
            if (valueSuffix != null)
              Text(valueSuffix!,
                  style: TextStyle(
                      color: TColors.red,
                      fontSize: 10,
                      fontWeight: FontWeight.w700)),
          ],
        ),
      ],
    ),
  );
}
