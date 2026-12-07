import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/movement.dart';

abstract final class MovementFirestoreMapper {
  static Map<String, dynamic> toMap(Movement m) => {
    if (m.createdAt != null) 'createdAt': Timestamp.fromDate(m.createdAt!),
    if (m.updatedAt != null) 'updatedAt': Timestamp.fromDate(m.updatedAt!),
    if (m.createdBy != null) 'createdBy': m.createdBy,
    'title': m.title,
    'category': m.category,
    'amount': m.amount,
    'type': m.type.name,
    'date': Timestamp.fromDate(m.date),
    'deletedAt': m.deletedAt == null ? null : Timestamp.fromDate(m.deletedAt!),
  };
  static Movement fromMap(String id, Map<String, dynamic> data) {
    final date = data['date'];
    final amount = data['amount'];
    return Movement(
      id: id,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
      createdBy: data['createdBy'] is String ? data['createdBy'] : null,
      deletedAt: data['deletedAt'] is Timestamp
          ? (data['deletedAt'] as Timestamp).toDate()
          : null,
      title: data['title'] is String ? data['title'] : 'Sin título',
      category: data['category'] is String ? data['category'] : '',
      amount: amount is num && amount.isFinite ? amount.toDouble() : 0,
      type: data['type'] == 'income'
          ? MovementType.income
          : MovementType.expense,
      date: date is Timestamp
          ? date.toDate()
          : DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
