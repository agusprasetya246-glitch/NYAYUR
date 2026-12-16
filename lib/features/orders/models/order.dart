import 'package:nyayur/core/data/order_status.dart';
import 'package:nyayur/core/data/user_role.dart';

import 'order_item.dart';

/// Baris tabel `orders` (ARCHITECTURE 4.3).
class Order {
  const Order({
    required this.id,
    required this.code,
    required this.buyerId,
    required this.farmerId,
    required this.status,
    this.note,
    required this.total,
    this.reason,
    this.cancelledBy,
    required this.createdAt,
    this.acceptedAt,
    this.readyAt,
    this.completedAt,
    this.cancelledAt,
    this.items = const [],
  });

  final String id;
  final String code;
  final String buyerId;
  final String farmerId;
  final OrderStatus status;
  final String? note;
  final int total;
  final String? reason;
  final UserRole? cancelledBy;
  final DateTime createdAt;
  final DateTime? acceptedAt;
  final DateTime? readyAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  final List<OrderItem> items;

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'buyer_id': buyerId,
    'farmer_id': farmerId,
    'status': status.name,
    'note': note,
    'total': total,
    'reason': reason,
    'cancelled_by': cancelledBy?.name,
    'created_at': createdAt.toIso8601String(),
    'accepted_at': acceptedAt?.toIso8601String(),
    'ready_at': readyAt?.toIso8601String(),
    'completed_at': completedAt?.toIso8601String(),
    'cancelled_at': cancelledAt?.toIso8601String(),
    if (items.isNotEmpty)
      'order_items': items.map((item) => item.toJson()).toList(),
  };

  factory Order.fromJson(Map<String, dynamic> json) {
    final rawItems = json['order_items'] as List<dynamic>? ?? const [];
    final cancelledBy = json['cancelled_by'] as String?;
    return Order(
      id: json['id'] as String,
      code: json['code'] as String,
      buyerId: json['buyer_id'] as String,
      farmerId: json['farmer_id'] as String,
      status: OrderStatus.values.byName(json['status'] as String),
      note: json['note'] as String?,
      total: json['total'] as int,
      reason: json['reason'] as String?,
      cancelledBy: cancelledBy == null
          ? null
          : UserRole.values.byName(cancelledBy),
      createdAt: DateTime.parse(json['created_at'] as String),
      acceptedAt: _parseDate(json['accepted_at']),
      readyAt: _parseDate(json['ready_at']),
      completedAt: _parseDate(json['completed_at']),
      cancelledAt: _parseDate(json['cancelled_at']),
      items: rawItems
          .map((item) => OrderItem.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  static DateTime? _parseDate(Object? value) =>
      value == null ? null : DateTime.parse(value as String);
}
