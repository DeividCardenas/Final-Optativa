import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:restaurant_app/domain/entities/dining_table.dart';
import 'package:restaurant_app/domain/entities/reservation.dart';
import 'package:restaurant_app/domain/usecases/table_usecases.dart';
import 'package:restaurant_app/domain/usecases/reservation_usecases.dart';

class WaiterReservationsPage extends StatefulWidget {
  const WaiterReservationsPage({super.key});

  @override
  State<WaiterReservationsPage> createState() => _WaiterReservationsPageState();
}

class _WaiterReservationsPageState extends State<WaiterReservationsPage> {
  late final GetAllTablesUseCase _getTables;
  late final GetReservationsByTableUseCase _getByTable;
  late final CreateReservationUseCase _create;
  late final DeleteReservationUseCase _delete;

  List<DiningTable> _tables = [];
  List<Reservation> _reservations = [];
  DiningTable? _selectedTable;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _getTables = GetIt.I<GetAllTablesUseCase>();
    _getByTable = GetIt.I<GetReservationsByTableUseCase>();
    _create = GetIt.I<CreateReservationUseCase>();
    _delete = GetIt.I<DeleteReservationUseCase>();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final tables = await _getTables();
      _tables = tables;
      _selectedTable = _selectedTable ?? (_tables.isNotEmpty ? _tables.first : null);
      if (_selectedTable != null) {
        _reservations = await _getByTable(_selectedTable!.id);
      }
      setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickTable(DiningTable? t) async {
    setState(() => _selectedTable = t);
    if (t != null) {
      setState(() => _loading = true);
      _reservations = await _getByTable(t.id);
      setState(() => _loading = false);
    }
  }

  Future<void> _createReservation() async {
    if (_tables.isEmpty) return;
    final customerCtrl = TextEditingController();
    final personasCtrl = TextEditingController(text: '2');
    DateTime when = DateTime.now().add(const Duration(hours: 1));
    int party = 2;
    DiningTable? table = _selectedTable ?? _tables.first;

    final res = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('📅 Nueva Reservación'),
        contentPadding: const EdgeInsets.all(20),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Selector de mesa
              DropdownButtonFormField<DiningTable>(
                decoration: InputDecoration(
                  labelText: 'Mesa',
                  prefixIcon: const Icon(Icons.table_bar),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                initialValue: table,
                items: _tables.map((t) => DropdownMenuItem(value: t, child: Text('Mesa ${t.code} (Cap: ${t.capacity})'))).toList(),
                onChanged: (v) => table = v,
              ),
              const SizedBox(height: 16),
              // Cliente
              TextField(
                controller: customerCtrl,
                decoration: InputDecoration(
                  labelText: 'Nombre del Cliente',
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Personas
              TextField(
                controller: personasCtrl,
                decoration: InputDecoration(
                  labelText: 'Número de Personas',
                  prefixIcon: const Icon(Icons.group),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                keyboardType: TextInputType.number,
                onChanged: (v) => party = int.tryParse(v) ?? party,
              ),
              const SizedBox(height: 16),
              // Fecha y hora
              GestureDetector(
                onTap: () async {
                  final date = await showDatePicker(
                    context: ctx,
                    initialDate: when,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 30)),
                  );
                  if (date != null) {
                    if (ctx.mounted) {
                      final time = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay.fromDateTime(when),
                      );
                      if (time != null) {
                        when = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                      }
                    }
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          when.toString().substring(0, 16),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop({
              'table': table,
              'name': customerCtrl.text.trim(),
              'party': party,
              'at': when,
            }),
            child: const Text('Crear'),
          ),
        ],
      ),
    );

    if (res == null) return;
    final t = res['table'] as DiningTable;
    final name = (res['name'] as String).trim();
    final partySize = res['party'] as int;
    final at = res['at'] as DateTime;

    try {
      final created = await _create(tableId: t.id, customerName: name, reservedAt: at, partySize: partySize, status: 'confirmada');
      setState(() => _reservations.insert(0, created));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error creando: $e')));
      }
    }
  }

  Future<void> _deleteReservation(Reservation r) async {
    try {
      await _delete(r.id);
      setState(() => _reservations.removeWhere((x) => x.id == r.id));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error eliminando: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📅 Reservaciones'),
        elevation: 0,
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          IconButton(onPressed: _createReservation, icon: const Icon(Icons.add)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Selector de mesa
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: const Color(0xFF6B7280).withOpacity(0.3),
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: DropdownButton<DiningTable>(
                      value: _selectedTable,
                      hint: const Text('Selecciona mesa'),
                      underline: const SizedBox(),
                      isExpanded: true,
                      items: _tables
                          .map((t) => DropdownMenuItem(
                                value: t,
                                child: Text('Mesa ${t.code} (Cap: ${t.capacity})'),
                              ))
                          .toList(),
                      onChanged: _pickTable,
                    ),
                  ),
                ),
                // Lista de reservaciones
                Expanded(
                  child: _reservations.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.event_note,
                                size: 48,
                                color: Colors.grey.withOpacity(0.5),
                              ),
                              const SizedBox(height: 12),
                              const Text('No hay reservaciones para esta mesa'),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.builder(
                            itemCount: _reservations.length,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemBuilder: (ctx, i) {
                              final r = _reservations[i];
                              return _buildReservationCard(r);
                            },
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildReservationCard(Reservation r) {
    final dateStr = r.reservedAt.toLocal().toString().substring(0, 16);
    final timeStr = r.reservedAt.toLocal().toString().substring(11, 16);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.person,
                color: Color(0xFFF59E0B),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.customerName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$dateStr a las $timeStr · ${r.partySize} personas',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      r.status.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFF59E0B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Delete button
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: () => _deleteReservation(r),
            ),
          ],
        ),
      ),
    );
  }
}
