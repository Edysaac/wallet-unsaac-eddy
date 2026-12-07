import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Contrato de la capa de datos.
///
/// La presentación y el dominio dependen de esta abstracción, nunca de una
/// implementación concreta. En la Sesión 1 se usa una implementación en
/// memoria; en la Sesión 5 se sustituirá por Firestore sin tocar la interfaz.
abstract interface class WalletRepository {
  Stream<WalletSummary> watchSummary();
  Stream<WalletSummary> watchDeleted();
  Future<WalletSummary> restoreMovement(String movementId);
  Future<WalletSummary> softDelete(String movementId);

  /// Inicio del mes incluido; inicio del siguiente mes excluido.
  Stream<WalletSummary> watchMonth(DateTime month);
  Future<WalletSummary> loadSummary();

  Future<WalletSummary> addMovement(Movement movement);

  /// Reemplaza por id conservando la posición; falla si ya no existe.
  Future<WalletSummary> updateMovement(Movement movement);

  /// Idempotente: un identificador inexistente no modifica el resumen.
  Future<WalletSummary> removeMovement(String movementId);

  Future<WalletSummary> clearMovements();
}
