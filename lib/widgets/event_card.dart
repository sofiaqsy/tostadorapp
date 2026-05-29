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
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive
                ? TColors.orange.withValues(alpha: 0.4)
                : Colors.grey.shade200,
            width: isActive ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Icon
              Container(
                width: 46, height: 46,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isActive
                      ? Icons.local_fire_department_rounded
                      : Icons.coffee_rounded,
                  color: statusColor, size: 24,
                ),
              ),
              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(event.farmName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: TColors.textPrimary)),
                    const SizedBox(height: 3),
                    if (event.lotLabel.isNotEmpty)
                      Text(event.lotLabel,
                          style: TextStyle(
                              color: Colors.grey.shade500, fontSize: 12)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _InfoChip(
                            icon: Icons.scale_rounded,
                            label: '${event.greenInKg.toStringAsFixed(0)} kg verde'),
                        const SizedBox(width: 8),
                        if (event.roastedAt != null)
                          _InfoChip(
                              icon: Icons.calendar_today_rounded,
                              label: DateFormat('dd MMM', 'es')
                                  .format(event.roastedAt!)),
                        if (event.mediaUrls.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          _InfoChip(
                              icon: Icons.photo_library_outlined,
                              label: '${event.mediaUrls.length}'),
                        ],
                      ],
                    ),
                    if (event.hasSalesData) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _InfoChip(
                            icon: Icons.shopping_bag_outlined,
                            label: '${event.kgReserved.toStringAsFixed(1)} / ${event.kgOffered.toStringAsFixed(1)} kg vendidos',
                          ),
                          if (event.preventaCount > 0) ...[
                            const SizedBox(width: 8),
                            _InfoChip(
                              icon: Icons.coffee_rounded,
                              label: '${event.preventaCount} pre-venta${event.preventaCount == 1 ? '' : 's'}',
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      TColors.statusLabel(event.status),
                      style: TextStyle(
                          color: statusColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Icon(Icons.chevron_right_rounded,
                      color: Colors.grey.shade400, size: 20),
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
      Icon(icon, size: 12, color: Colors.grey.shade500),
      const SizedBox(width: 4),
      Text(label,
          style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
    ],
  );
}
