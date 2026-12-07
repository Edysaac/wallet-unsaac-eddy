import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

void main() {
  final created = DateTime.utc(2026, 12, 6, 12);
  final updated = DateTime.utc(2026, 12, 7, 13);
  final movement = Movement(
    id: 'audited',
    title: 'Beca',
    category: 'Estudios',
    amount: 150,
    type: MovementType.income,
    date: created,
    createdAt: created,
    updatedAt: updated,
    createdBy: 'owner',
  );

  test(
    'mapper conserva las fechas de auditoría y autor con los tipos correctos',
    () {
      final data = MovementFirestoreMapper.toMap(movement);
      expect(data['createdAt'], Timestamp.fromDate(created));
      expect(data['updatedAt'], Timestamp.fromDate(updated));
      expect(data['createdBy'], 'owner');
      final restored = MovementFirestoreMapper.fromMap(movement.id, data);
      expect(restored.createdAt!.isAtSameMomentAs(created), isTrue);
      expect(restored.updatedAt!.isAtSameMomentAs(updated), isTrue);
      expect(restored.createdBy, movement.createdBy);
      expect(MovementFirestoreMapper.toMap(restored), data);
    },
  );
  test('editar o marcar borrado no altera metadatos de origen', () {
    final edited = movement.copyWith(title: 'Editado', deletedAt: updated);
    expect(edited.createdAt, created);
    expect(edited.updatedAt, updated);
    expect(edited.createdBy, 'owner');
    expect(
      MovementFirestoreMapper.toMap(
        MovementFirestoreMapper.fromMap(
          edited.id,
          MovementFirestoreMapper.toMap(edited),
        ),
      ),
      MovementFirestoreMapper.toMap(edited),
    );
  });
  test(
    'campos antiguos y marcas del servidor todavía pendientes se leen sin inventar autor',
    () {
      final data = MovementFirestoreMapper.toMap(movement)
        ..remove('createdAt')
        ..remove('updatedAt')
        ..remove('createdBy');
      final legacy = MovementFirestoreMapper.fromMap('legacy', data);
      expect(legacy.createdAt, isNull);
      expect(legacy.createdBy, isNull);
      data['createdAt'] = null;
      data['updatedAt'] = null;
      expect(
        MovementFirestoreMapper.fromMap('pending', data).updatedAt,
        isNull,
      );
    },
  );
}
