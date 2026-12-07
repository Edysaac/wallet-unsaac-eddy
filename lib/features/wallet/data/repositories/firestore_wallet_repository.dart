import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/movement.dart';
import '../../domain/entities/wallet_summary.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../mappers/movement_firestore_mapper.dart';

/// Una instancia por sesión: ninguna operación puede cambiar de colección al salir.
class FirestoreWalletRepository implements WalletRepository {
  FirestoreWalletRepository(FirebaseFirestore db, this.uid)
    : _collection = db.collection('users').doc(uid).collection('transactions');
  final String uid;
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
  Stream<WalletSummary> watchSummary() => _ordered
      .snapshots(includeMetadataChanges: true)
      .where((snapshot) => !snapshot.metadata.hasPendingWrites)
      .map((snapshot) => _summary(snapshot));
  @override
  Stream<WalletSummary> watchDeleted() =>
      _ordered.snapshots().map((snapshot) => _summary(snapshot, deleted: true));
  @override
  Future<WalletSummary> softDelete(String id) async {
    final reference = _collection.doc(id);
    await _collection.firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (snapshot.exists && snapshot.data()?['deletedAt'] == null) {
        transaction.update(
          reference,
          _auditedUpdate(snapshot.data()!, {'deletedAt': Timestamp.now()}),
        );
      }
    });
    return loadSummary();
  }

  @override
  Future<WalletSummary> restoreMovement(String id) async {
    final reference = _collection.doc(id);
    await _collection.firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists) throw StateError('El movimiento no existe.');
      if (snapshot.data()?['deletedAt'] != null) {
        transaction.update(
          reference,
          _auditedUpdate(snapshot.data()!, {'deletedAt': null}),
        );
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
    final reference = _collection.doc(m.id);
    await _collection.firestore.runTransaction((transaction) async {
      if ((await transaction.get(reference)).exists) {
        throw StateError('El identificador ya existe.');
      }
      transaction.set(reference, {
        ...MovementFirestoreMapper.toMap(m),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdBy': uid,
      });
    });
    return loadSummary();
  }

  @override
  Future<WalletSummary> updateMovement(Movement m) async {
    final reference = _collection.doc(m.id);
    await _collection.firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists) throw StateError('El movimiento no existe.');
      final values = MovementFirestoreMapper.toMap(m)
        ..remove('createdAt')
        ..remove('updatedAt')
        ..remove('createdBy')
        ..remove('deletedAt');
      transaction.update(reference, _auditedUpdate(snapshot.data()!, values));
    });
    return loadSummary();
  }

  @override
  Future<WalletSummary> removeMovement(String id) async {
    return softDelete(id);
  }

  Map<String, dynamic> _auditedUpdate(
    Map<String, dynamic> previous,
    Map<String, dynamic> values,
  ) => {
    ...values,
    'updatedAt': FieldValue.serverTimestamp(),
    if (!previous.containsKey('createdAt'))
      'createdAt': FieldValue.serverTimestamp(),
    if (!previous.containsKey('createdBy')) 'createdBy': uid,
  };

  @override
  Future<WalletSummary> clearMovements() async {
    final docs = (await _collection.get()).docs
        .where((d) => d.data()['deletedAt'] == null)
        .toList();
    for (final doc in docs) {
      await softDelete(doc.id);
    }
    return loadSummary();
  }
}
