import 'package:flutter/material.dart';
import 'package:restaurant_app/injection_container.dart';
import 'package:restaurant_app/domain/entities/dish.dart';
import 'package:restaurant_app/domain/entities/dish_ingredient.dart';
import 'package:restaurant_app/domain/usecases/menu_usecases.dart';
import 'package:restaurant_app/domain/usecases/dish_ingredient_usecases.dart';

class RecipesPage extends StatefulWidget {
  const RecipesPage({super.key});

  @override
  State<RecipesPage> createState() => _RecipesPageState();
}

class _RecipesPageState extends State<RecipesPage> {
  GetAllDishesUseCase? _getAllDishes;
  GetDishIngredientsByDishUseCase? _getIngredientsByDish;
  CreateDishIngredientUseCase? _createIngredient;
  UpdateDishIngredientUseCase? _updateIngredient;
  DeleteDishIngredientUseCase? _deleteIngredient;

  final List<Dish> _dishes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    try {
      _getAllDishes = sl<GetAllDishesUseCase>();
      _getIngredientsByDish = sl<GetDishIngredientsByDishUseCase>();
      _createIngredient = sl<CreateDishIngredientUseCase>();
      _updateIngredient = sl<UpdateDishIngredientUseCase>();
      _deleteIngredient = sl<DeleteDishIngredientUseCase>();
      print('✅ All use cases loaded successfully');
    } catch (e) {
      print('❌ Error loading use cases: $e');
    }
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await _getAllDishes?.call() ?? [];
      _dishes
        ..clear()
        ..addAll(data);
    } catch (_) {
      _dishes.clear();
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _showIngredientsForDish(Dish dish) async {
    if (_getIngredientsByDish == null || _createIngredient == null || _updateIngredient == null || _deleteIngredient == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: Servicios no disponibles')),
      );
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (ctx) => _DishIngredientsPage(
        dish: dish,
        getIngredients: _getIngredientsByDish!,
        createIngredient: _createIngredient!,
        updateIngredient: _updateIngredient!,
        deleteIngredient: _deleteIngredient!,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestión de Recetas (Ingredientes por Plato)'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_dishes.isEmpty
              ? const Center(child: Text('No hay platos'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(8),
                    itemCount: _dishes.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, i) {
                      final d = _dishes[i];
                      return ListTile(
                        title: Text(d.name),
                        subtitle: Text(d.description),
                        trailing: const Icon(Icons.arrow_forward),
                        onTap: () => _showIngredientsForDish(d),
                      );
                    },
                  ),
                )),
    );
  }
}

class _DishIngredientsPage extends StatefulWidget {
  final Dish dish;
  final GetDishIngredientsByDishUseCase getIngredients;
  final CreateDishIngredientUseCase createIngredient;
  final UpdateDishIngredientUseCase updateIngredient;
  final DeleteDishIngredientUseCase deleteIngredient;

  const _DishIngredientsPage({
    required this.dish,
    required this.getIngredients,
    required this.createIngredient,
    required this.updateIngredient,
    required this.deleteIngredient,
  });

  @override
  State<_DishIngredientsPage> createState() => _DishIngredientsPageState();
}

class _DishIngredientsPageState extends State<_DishIngredientsPage> {
  final List<DishIngredient> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await widget.getIngredients.call(widget.dish.id);
      _items
        ..clear()
        ..addAll(data);
    } catch (_) {
      _items.clear();
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _onCreate() async {
    final res = await _showIngredientDialog();
    if (res == null) return;
    try {
      final created = await widget.createIngredient.call(
        dishId: widget.dish.id,
        ingredientId: res['ingredientId']!,
        quantityUsed: double.parse(res['quantity']!),
      );
      if (!mounted) return;
      setState(() => _items.add(created));
    } catch (_) {
      await _load();
    }
  }

  Future<void> _onEdit(DishIngredient di) async {
    final res = await _showIngredientDialog(initial: di);
    if (res == null) return;
    try {
      final updated = await widget.updateIngredient.call(
        dishId: widget.dish.id,
        ingredientId: di.ingredientId,
        quantityUsed: double.parse(res['quantity']!),
      );
      if (!mounted) return;
      setState(() {
        final idx = _items.indexWhere((e) => e.ingredientId == updated.ingredientId);
        if (idx >= 0) _items[idx] = updated;
      });
    } catch (_) {
      await _load();
    }
  }

  Future<void> _onDelete(DishIngredient di) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar'),
        content: Text('Eliminar ingrediente ${di.ingredientId}?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Sí')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.deleteIngredient.call(dishId: widget.dish.id, ingredientId: di.ingredientId);
      if (!mounted) return;
      setState(() => _items.removeWhere((e) => e.ingredientId == di.ingredientId));
    } catch (_) {
      await _load();
    }
  }

  Future<Map<String, String>?> _showIngredientDialog({DishIngredient? initial}) async {
    final ingredientCtrl = TextEditingController(text: initial?.ingredientId ?? '');
    final quantityCtrl = TextEditingController(text: initial?.quantityUsed.toString() ?? '');
    return showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(initial == null ? 'Agregar Ingrediente' : 'Editar Cantidad'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ingredientCtrl,
              decoration: const InputDecoration(labelText: 'Ingredient ID (UUID)'),
              enabled: initial == null,
            ),
            TextField(controller: quantityCtrl, decoration: const InputDecoration(labelText: 'Cantidad'), keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop({'ingredientId': ingredientCtrl.text, 'quantity': quantityCtrl.text}),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Ingredientes de ${widget.dish.name}'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_items.isEmpty
              ? const Center(child: Text('No hay ingredientes'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(8),
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, i) {
                      final di = _items[i];
                      return ListTile(
                        title: Text('Ingrediente: ${di.ingredientId}'),
                        subtitle: Text('Cantidad: ${di.quantityUsed}'),
                        onTap: () => _onEdit(di),
                        trailing: IconButton(icon: const Icon(Icons.delete), onPressed: () => _onDelete(di)),
                      );
                    },
                  ),
                )),
      floatingActionButton: FloatingActionButton(
        onPressed: _onCreate,
        child: const Icon(Icons.add),
      ),
    );
  }
}
