import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/movement.dart';
import '../../domain/entities/wallet_summary.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../mappers/movement_firestore_mapper.dart';

/// Una instancia por sesión: ninguna operación puede cambiar de colección al salir.
class FirestoreWalletRepository implements WalletRepository {
  FirestoreWalletRepository(FirebaseFirestore db, String uid)
    : _collection = db.collection('users').doc(uid).collection('transactions');
  final CollectionReference<Map<String, dynamic>> _collection;
  Query<Map<String, dynamic>> get _ordered =>
      _collection.orderBy('date', descending: true);
  WalletSummary _summary(
    QuerySnapshot<Map<String, dynamic>> snapshot, {
    bool deleted = false,
  }) => WalletSummary(
    movements: List.unmodifiable(
      snapshot.docs
          .where((d) => (d.data()['deletedAt'] != null) == deleted)
          .map((d) => MovementFirestoreMapper.fromMap(d.id, d.data())),
    ),
  );
  @override
  Stream<WalletSummary> watchSummary() =>
      _ordered.snapshots().map((snapshot) => _summary(snapshot));
  @override
  Stream<WalletSummary> watchDeleted() =>
      _ordered.snapshots().map((snapshot) => _summary(snapshot, deleted: true));
  @override
  Future<WalletSummary> softDelete(String id) async {
    final reference = _collection.doc(id);
    await _collection.firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (snapshot.exists && snapshot.data()?['deletedAt'] == null) {
        transaction.update(reference, {'deletedAt': Timestamp.now()});
      }
    });
    return loadSummary();
  }

  @override
  Stream<WalletSummary> watchMonth(DateTime month) {
    final start = month.isUtc
        ? DateTime.utc(month.year, month.month)
        : DateTime(month.year, month.month);
    final end = month.isUtc
        ? DateTime.utc(month.year, month.month + 1)
        : DateTime(month.year, month.month + 1);
    return _collection
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('date', isLessThan: Timestamp.fromDate(end))
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => _summary(snapshot));
  }

  @override
  Future<WalletSummary> loadSummary() async => _summary(await _ordered.get());
  @override
  Future<WalletSummary> addMovement(Movement m) async {
    await _collection.doc(m.id).set(MovementFirestoreMapper.toMap(m));
    return loadSummary();
  }

  @override
  Future<WalletSummary> updateMovement(Movement m) async {
    await _collection.doc(m.id).update(MovementFirestoreMapper.toMap(m));
    return loadSummary();
  }

  @override
  Future<WalletSummary> removeMovement(String id) async {
    return softDelete(id);
  }

  @override
  Future<WalletSummary> clearMovements() async {
    final docs = (await _collection.get()).docs
        .where((d) => d.data()['deletedAt'] == null)
        .toList();
    for (var start = 0; start < docs.length; start += 450) {
      final batch = _collection.firestore.batch();
      for (final doc in docs.skip(start).take(450)) {
        batch.update(doc.reference, {'deletedAt': Timestamp.now()});
      }
      await batch.commit();
    }
    return loadSummary();
  }
}
