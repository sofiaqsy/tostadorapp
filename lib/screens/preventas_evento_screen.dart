import 'package:flutter/material.dart';
import '../services/tostador_service.dart';
import '../theme/app_theme.dart';

class PreventasEventoScreen extends StatefulWidget {
  final String eventId;
  const PreventasEventoScreen({super.key, required this.eventId});

  @override
  State<PreventasEventoScreen> createState() => _PreventasEventoScreenState();
}

class _PreventasEventoScreenState extends State<PreventasEventoScreen> {
  List<Map<String, dynamic>> _preventas = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await TostadorService.getPreventas(widget.eventId);
      if (mounted) setState(() { _preventas = data; _loading = false; });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Pre-ventas del Tueste',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: TColors.textPrimary),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loading ? null : _load,
            color: TColors.textSecondary,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: TColors.orange),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded,
                  color: TColors.red, size: 48),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (_preventas.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.coffee_outlined,
                  color: Colors.grey.shade300, size: 56),
              const SizedBox(height: 16),
              Text(
                'No hay pre-ventas para este tueste',
                style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 15),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: TColors.orange,
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        itemCount: _preventas.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) =>
            _PreventaCard(preventa: _preventas[i]),
      ),
    );
  }
}

// ── Pre-venta card ────────────────────────────────────────────────────────────

class _PreventaCard extends StatelessWidget {
  final Map<String, dynamic> preventa;
  const _PreventaCard({required this.preventa});

  String get _orderNumber =>
      preventa['order_number']?.toString() ?? '—';
  String get _customerName =>
      preventa['customer_name']?.toString() ?? 'Cliente';
  String get _customerPhone =>
      preventa['customer_phone']?.toString() ?? '';
  String get _status =>
      preventa['status']?.toString() ?? 'unknown';
  int get _totalCents =>
      (preventa['total_cents'] as num?)?.toInt() ?? 0;
  List<dynamic> get _items =>
      (preventa['order_items'] as List<dynamic>?) ?? [];

  String get _totalFormatted {
    final soles = _totalCents / 100.0;
    return 'S/ ${soles.toStringAsFixed(2)}';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'paid':            return TColors.green;
      case 'pending_payment': return TColors.planned;
      case 'cancelled':       return TColors.red;
      default:                return TColors.textMuted;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'paid':            return 'CONFIRMADO';
      case 'pending_payment': return 'PEND. PAGO';
      case 'pending':         return 'PENDIENTE';
      case 'cancelled':       return 'CANCELADO';
      default:                return status.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(_status);

    return Container(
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
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row: order number + status chip
            Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: TColors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.coffee_rounded,
                      color: TColors.orange, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _customerName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: TColors.textPrimary),
                      ),
                      Text(
                        'Pedido #$_orderNumber',
                        style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 12),
                      ),
                    ],
                  ),
                ),
                _StatusChip(
                    label: _statusLabel(_status),
                    color: statusColor),
              ],
            ),

            if (_customerPhone.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.phone_outlined,
                      size: 14, color: Colors.grey.shade400),
                  const SizedBox(width: 6),
                  Text(
                    _customerPhone,
                    style: TextStyle(
                        color: Colors.grey.shade500, fontSize: 13),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFE5E7EB)),
            const SizedBox(height: 12),

            // Products
            if (_items.isNotEmpty) ...[
              Text(
                'PRODUCTOS',
                style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2),
              ),
              const SizedBox(height: 8),
              ..._items.map((item) => _ProductRow(item: item as Map<String, dynamic>)),
              const SizedBox(height: 12),
            ],

            // Total
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'Total: ',
                  style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 13),
                ),
                Text(
                  _totalFormatted,
                  style: const TextStyle(
                      color: TColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withValues(alpha: 0.3)),
    ),
    child: Text(
      label,
      style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5),
    ),
  );
}

class _ProductRow extends StatelessWidget {
  final Map<String, dynamic> item;
  const _ProductRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final name     = item['product_name']?.toString() ?? '—';
    final qty      = (item['quantity'] as num?)?.toInt() ?? 1;
    final packSize = item['pack_size']?.toString();
    final unit     = item['unit']?.toString() ?? '';

    final detail = packSize != null && packSize.isNotEmpty
        ? '$qty x $packSize $unit'
        : '$qty $unit';

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Container(
            width: 6, height: 6,
            decoration: BoxDecoration(
              color: TColors.orange.withValues(alpha: 0.6),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                  fontSize: 13,
                  color: TColors.textPrimary,
                  fontWeight: FontWeight.w500),
            ),
          ),
          Text(
            detail.trim(),
            style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}
