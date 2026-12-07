import 'dart:async';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Implementación de demostración con datos en memoria.
///
/// Simula latencia de red para que la interfaz muestre un estado de carga real.
/// No guarda cambios en disco: los datos se reinician al cerrar la aplicación.
class InMemoryWalletRepository implements WalletRepository {
  InMemoryWalletRepository({
    this.latency = const Duration(milliseconds: 350),
    List<Movement>? movements,
  }) : _movements = List<Movement>.of(movements ?? _demoMovements);

  final _changes = StreamController<WalletSummary>.broadcast();
  @override
  Stream<WalletSummary> watchSummary() => Stream.multi((listener) {
    final subscription = _changes.stream.listen(
      listener.add,
      onDone: listener.close,
    );
    listener.add(_snapshot());
    listener.onCancel = subscription.cancel;
  });
  @override
  Stream<WalletSummary> watchDeleted() => Stream.multi((listener) {
    WalletSummary trash() => WalletSummary(
      movements: List.unmodifiable(
        _movements.where((movement) => movement.deletedAt != null),
      ),
    );
    final subscription = _changes.stream.listen(
      (_) => listener.add(trash()),
      onDone: listener.close,
    );
    listener.add(trash());
    listener.onCancel = subscription.cancel;
  });
  @override
  Future<WalletSummary> softDelete(String id) async {
    await _simulateNetwork();
    final index = _movements.indexWhere((movement) => movement.id == id);
    if (index != -1 && _movements[index].deletedAt == null) {
      _movements[index] = _movements[index].copyWith(deletedAt: DateTime.now());
    }
    return _publish();
  }

  @override
  Future<WalletSummary> restoreMovement(String id) async {
    await _simulateNetwork();
    final index = _movements.indexWhere((movement) => movement.id == id);
    if (index == -1) throw StateError('El movimiento no existe.');
    _movements[index] = _movements[index].copyWith(restore: true);
    return _publish();
  }

  Future<void> dispose() => _changes.close();
  @override
  Stream<WalletSummary> watchMonth(DateTime month) {
    final start = month.isUtc
        ? DateTime.utc(month.year, month.month)
        : DateTime(month.year, month.month);
    final end = month.isUtc
        ? DateTime.utc(month.year, month.month + 1)
        : DateTime(month.year, month.month + 1);
    return watchSummary().map((summary) {
      final movements =
          summary.movements
              .where(
                (movement) =>
                    !movement.date.isBefore(start) &&
                    movement.date.isBefore(end),
              )
              .toList()
            ..sort((a, b) => b.date.compareTo(a.date));
      return WalletSummary(movements: List.unmodifiable(movements));
    });
  }

  WalletSummary _publish() {
    final summary = _snapshot();
    if (!_changes.isClosed) _changes.add(summary);
    return summary;
  }

  final Duration latency;
  final List<Movement> _movements;

  @override
  Future<WalletSummary> loadSummary() async {
    await _simulateNetwork();
    return _snapshot();
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    await _simulateNetwork();
    _movements.add(movement);
    return _publish();
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    await _simulateNetwork();
    final index = _movements.indexWhere((item) => item.id == movement.id);
    if (index == -1) {
      throw Exception('El movimiento que se intenta editar ya no existe.');
    }
    _movements[index] = movement;
    return _publish();
  }

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    return softDelete(movementId);
  }

  @override
  Future<WalletSummary> clearMovements() async {
    await _simulateNetwork();
    final now = DateTime.now();
    for (var i = 0; i < _movements.length; i++) {
      if (_movements[i].deletedAt == null) {
        _movements[i] = _movements[i].copyWith(deletedAt: now);
      }
    }
    return _publish();
  }

  Future<void> _simulateNetwork() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
  }

  // Copia inmutable: un cambio posterior no altera los estados ya emitidos.
  WalletSummary _snapshot() => WalletSummary(
    movements: List<Movement>.unmodifiable(
      _movements.where((movement) => movement.deletedAt == null),
    ),
  );

  static final List<Movement> _demoMovements = <Movement>[
    Movement(
      id: 'tx-001',
      title: 'Sueldo de prácticas',
      category: 'Trabajo',
      amount: 1200,
      type: MovementType.income,
      date: DateTime(2026, 11, 2),
    ),
    Movement(
      id: 'tx-002',
      title: 'Beca de comedor',
      category: 'Beca',
      amount: 450,
      type: MovementType.income,
      date: DateTime(2026, 11, 3),
    ),
    Movement(
      id: 'tx-003',
      title: 'Venta de apuntes',
      category: 'Ingreso extra',
      amount: 120,
      type: MovementType.income,
      date: DateTime(2026, 11, 5),
    ),
    Movement(
      id: 'tx-004',
      title: 'Pensión universitaria',
      category: 'Educación',
      amount: 350,
      type: MovementType.expense,
      date: DateTime(2026, 11, 4),
    ),
    Movement(
      id: 'tx-005',
      title: 'Pasajes al campus',
      category: 'Transporte',
      amount: 48,
      type: MovementType.expense,
      date: DateTime(2026, 11, 6),
    ),
    Movement(
      id: 'tx-006',
      title: 'Almuerzo en el comedor',
      category: 'Alimentación',
      amount: 7.50,
      type: MovementType.expense,
      date: DateTime(2026, 11, 6),
    ),
    Movement(
      id: 'tx-007',
      title: 'Plan de internet',
      category: 'Servicios',
      amount: 89.90,
      type: MovementType.expense,
      date: DateTime(2026, 11, 7),
    ),
  ];
}
