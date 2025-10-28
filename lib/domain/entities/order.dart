import 'package:equatable/equatable.dart';

class Order extends Equatable {
  final String id;
  final String? tableId;
  final String? tableName;
  final String? dishId;
  final String? customerName;
  final String status; // pendiente | en preparación | listo | entregado | pagado
  final int? quantity;
  final DateTime? createdAt;

  const Order({
    required this.id,
    this.tableId,
    this.tableName,
    this.dishId,
    this.customerName,
    required this.status,
    this.quantity,
    this.createdAt,
  });

  Order copyWith({String? status, int? quantity}) => Order(
        id: id,
        tableId: tableId,
        tableName: tableName,
        dishId: dishId,
        customerName: customerName,
        status: status ?? this.status,
        quantity: quantity ?? this.quantity,
        createdAt: createdAt,
      );

  @override
  List<Object?> get props => [id, tableId, tableName, dishId, customerName, status, quantity, createdAt];
}
