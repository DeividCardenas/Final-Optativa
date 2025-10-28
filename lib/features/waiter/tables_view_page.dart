import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:restaurant_app/domain/entities/dining_table.dart';
import 'package:restaurant_app/domain/usecases/table_usecases.dart';

class WaiterTablesViewPage extends StatefulWidget {
  const WaiterTablesViewPage({super.key});

  @override
  State<WaiterTablesViewPage> createState() => _WaiterTablesViewPageState();
}

class _WaiterTablesViewPageState extends State<WaiterTablesViewPage> {
  late final GetAllTablesUseCase _getAll;
  late final UpdateTableUseCase _update;
  List<DiningTable> _tables = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _getAll = GetIt.I<GetAllTablesUseCase>();
    _update = GetIt.I<UpdateTableUseCase>();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await _getAll();
      setState(() => _tables = list);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error cargando mesas: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changeStatus(DiningTable table) async {
    const statusOptions = ['libre', 'ocupada', 'reservada'];
    String? newStatus = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Cambiar estado de Mesa ${table.code}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: statusOptions.map((status) {
            return RadioListTile<String>(
              title: Text(status),
              value: status,
              groupValue: table.status,
              onChanged: (v) => Navigator.of(ctx).pop(v),
            );
          }).toList(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancelar')),
        ],
      ),
    );

    if (newStatus == null || newStatus == table.status) return;

    try {
      final updated = await _update(
        id: table.id,
        code: table.code,
        capacity: table.capacity,
        status: newStatus,
      );
      setState(() {
        final idx = _tables.indexWhere((t) => t.id == table.id);
        if (idx >= 0) _tables[idx] = updated;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Mesa ${table.code} ahora está: $newStatus')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error actualizando estado: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final occupiedCount = _tables.where((t) => t.status == 'ocupada').length;
    final freeCount = _tables.where((t) => t.status == 'libre').length;
    final reservedCount = _tables.where((t) => t.status == 'reservada').length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('🪑 Mesas'),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: Column(
                children: [
                  // Resumen
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildTableStat(
                            label: 'Ocupadas',
                            count: occupiedCount,
                            color: const Color(0xFF0F62FE),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTableStat(
                            label: 'Libres',
                            count: freeCount,
                            color: const Color(0xFF10B981),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTableStat(
                            label: 'Reservadas',
                            count: reservedCount,
                            color: const Color(0xFFF59E0B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Grid de mesas
                  Expanded(
                    child: GridView.builder(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1,
                      ),
                      padding: const EdgeInsets.all(16),
                      itemCount: _tables.length,
                      itemBuilder: (ctx, i) {
                        final t = _tables[i];
                        return _buildTableTile(t);
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildTableStat({
    required String label,
    required int count,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: const Color(0xFF6B7280),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableTile(DiningTable t) {
    Color statusColor;
    IconData statusIcon;
    String statusLabel;

    if (t.status == 'ocupada') {
      statusColor = const Color(0xFF0F62FE);
      statusIcon = Icons.people;
      statusLabel = 'Ocupada';
    } else if (t.status == 'reservada') {
      statusColor = const Color(0xFFF59E0B);
      statusIcon = Icons.event_note;
      statusLabel = 'Reservada';
    } else {
      statusColor = const Color(0xFF10B981);
      statusIcon = Icons.check_circle_outline;
      statusLabel = 'Libre';
    }

    return GestureDetector(
      onTap: () => _changeStatus(t),
      child: Container(
        decoration: BoxDecoration(
          color: statusColor.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: statusColor.withOpacity(0.3),
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(statusIcon, color: statusColor, size: 28),
            const SizedBox(height: 8),
            Text(
              'Mesa ${t.code}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Cap: ${t.capacity}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                statusLabel,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
