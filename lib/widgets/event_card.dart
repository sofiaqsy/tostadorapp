import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/roast_event.dart';
import '../theme/app_theme.dart';

class EventCard extends StatelessWidget {
  final RoastEvent event;
  final VoidCallback? onTap;

  const EventCard({super.key, required this.event, this.onTap});

  @override
  Widget build(BuildContext context) {
    final statusColor = TColors.statusColor(event.status);
    final isActive    = event.isInProgress;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: TColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive ? TColors.orange.withOpacity(0.6) : TColors.border,
            width: isActive ? 1.5 : 1,
          ),
          boxShadow: isActive
              ? [BoxShadow(color: TColors.orange.withOpacity(0.12), blurRadius: 12, offset: const Offset(0, 4))]
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Status dot / icon
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isActive ? Icons.local_fire_department_rounded : Icons.coffee_rounded,
                  color: statusColor, size: 22,
                ),
              ),
              const SizedBox(width: 12),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Farm name
                    Text(event.farmName,
                        style: TextStyle(
                            color: TColors.cream, fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 3),
                    // Lot info
                    if (event.lotLabel.isNotEmpty)
                      Text(event.lotLabel,
                          style: TextStyle(color: TColors.muted, fontSize: 12)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        // Kg
                        _InfoChip(
                          icon: Icons.scale_rounded,
                          label: '${event.greenInKg.toStringAsFixed(0)} kg',
                        ),
                        const SizedBox(width: 8),
                        // Date
                        if (event.roastedAt != null)
                          _InfoChip(
                            icon: Icons.calendar_today_rounded,
                            label: DateFormat('dd MMM', 'es').format(event.roastedAt!),
                          ),
                        if (isActive && event.mediaUrls.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          _InfoChip(
                            icon: Icons.photo_library_outlined,
                            label: '${event.mediaUrls.length}',
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // Status badge + chevron
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      TColors.statusLabel(event.status),
                      style: TextStyle(
                          color: statusColor, fontSize: 10, fontWeight: FontWeight.w700,
                          letterSpacing: 0.5),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Icon(Icons.chevron_right_rounded, color: TColors.muted, size: 20),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 12, color: TColors.muted),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(color: TColors.muted, fontSize: 12)),
    ],
  );
}
