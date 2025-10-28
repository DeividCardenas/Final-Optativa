import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:restaurant_app/domain/entities/dish.dart';
import 'package:restaurant_app/domain/usecases/menu_usecases.dart';
import 'package:restaurant_app/core/constants.dart';

class WaiterMenuViewPage extends StatefulWidget {
  const WaiterMenuViewPage({super.key});

  @override
  State<WaiterMenuViewPage> createState() => _WaiterMenuViewPageState();
}

class _WaiterMenuViewPageState extends State<WaiterMenuViewPage> {
  late final GetAllDishesUseCase _getAll;
  List<Dish> _dishes = [];
  List<Dish> _filteredDishes = [];
  bool _loading = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _getAll = GetIt.I<GetAllDishesUseCase>();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await _getAll();
      setState(() {
        _dishes = list;
        _filteredDishes = list;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error cargando menú: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _filterDishes(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredDishes = _dishes;
      } else {
        _filteredDishes = _dishes
            .where((d) => d.name.toLowerCase().contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  String _formatCop(num valueUsd) {
    final cop = valueUsd * AppConstants.usdToCop;
    return '\$COP ${cop.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📖 Menú'),
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Barra de búsqueda
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    onChanged: _filterDishes,
                    decoration: InputDecoration(
                      hintText: 'Buscar plato...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                // Lista de platos
                Expanded(
                  child: _filteredDishes.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.menu_book,
                                size: 48,
                                color: Colors.grey.withOpacity(0.5),
                              ),
                              const SizedBox(height: 12),
                              Text(_searchQuery.isEmpty ? 'No hay platos' : 'No se encontraron platos'),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.builder(
                            itemCount: _filteredDishes.length,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemBuilder: (ctx, i) {
                              final d = _filteredDishes[i];
                              return _buildDishCard(d);
                            },
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildDishCard(Dish d) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icono del plato
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: const Color(0xFF0F62FE).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.restaurant_menu,
                color: Color(0xFF0F62FE),
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            // Info del plato
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const SizedBox(height: 6),
                  Text(
                    _formatCop(d.price),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F62FE),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            // Badge de info
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Disponible',
                style: TextStyle(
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
