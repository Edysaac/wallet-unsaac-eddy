import 'dart:io';
import 'dart:isolate';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

WalletSummary makeSummary(int count) => WalletSummary(
  movements: List.unmodifiable(
    List.generate(
      count,
      (i) => Movement(
        id: 'bench-$i',
        title: 'Movimiento sintético $i',
        category: 'Categoría ${i % 24}',
        amount: (1 + i % 100).toDouble(),
        type: i.isEven ? MovementType.income : MovementType.expense,
        date: DateTime.utc(2026, 1, 1).add(Duration(days: (i * 37) % 365)),
      ),
    ),
  ),
);

// En Flutter nativo compute usa Isolate.run. Medimos esa alternativa sin
// introducir Flutter en el dominio ni depender de una prueba de widgets.
Future<DashboardData> offThread(WalletSummary summary) =>
    Isolate.run(() => DashboardCalculator.build(summary));

void verifyResult(DashboardData data, int count) {
  if (data.movementCount != count ||
      data.income != count / 100 * 2500 ||
      data.expenses != count / 100 * 2550 ||
      data.balance != -count / 2 ||
      data.byCategory.length != 24 ||
      data.byMonth.length != 12 ||
      data.byDay.length != 365 ||
      data.byDay.last.balance != data.balance) {
    throw StateError(
      'El resultado del benchmark no coincide con los datos conocidos.',
    );
  }
}

String statistics(List<int> micros) {
  final sorted = [...micros]..sort();
  final middle = sorted.length ~/ 2;
  final median = sorted.length.isEven
      ? (sorted[middle - 1] + sorted[middle]) / 2 / 1000
      : sorted[middle] / 1000;
  final p95 = sorted[(sorted.length * .95).ceil() - 1] / 1000;
  final mean = sorted.reduce((a, b) => a + b) / sorted.length / 1000;
  return 'mediana ${median.toStringAsFixed(3)} ms | p95 ${p95.toStringAsFixed(3)} ms | media ${mean.toStringAsFixed(3)} ms';
}

Future<void> main() async {
  const samples = 40;
  const warmups = 20;
  stdout.writeln('DashboardCalculator.build — benchmark sintético');
  stdout.writeln(
    'Dart ${Platform.version.split(' ').first} | ${Platform.operatingSystem} | ${Platform.numberOfProcessors} procesadores lógicos',
  );
  stdout.writeln(
    '$warmups calentamientos por modo y tamaño; $samples muestras; tiempos en ms.',
  );
  stdout.writeln(
    'Directo vs Isolate.run (incluye arranque, transferencia, cálculo y retorno).',
  );
  for (final count in [1000, 10000]) {
    // Generación de datos y verificaciones fuera del intervalo cronometrado.
    final summary = makeSummary(count);
    final expected = DashboardCalculator.build(summary);
    verifyResult(expected, count);
    for (var i = 0; i < warmups; i++) {
      verifyResult(DashboardCalculator.build(summary), count);
      final result = await offThread(summary);
      verifyResult(result, count);
      if (result != expected) {
        throw StateError('Las series del isolate difieren.');
      }
    }
    final direct = <int>[];
    final isolated = <int>[];
    Future<void> measure(bool useIsolate) async {
      final clock = Stopwatch()..start();
      final result = useIsolate
          ? await offThread(summary)
          : DashboardCalculator.build(summary);
      clock.stop();
      (useIsolate ? isolated : direct).add(clock.elapsedMicroseconds);
      verifyResult(result, count);
      if (result != expected) {
        throw StateError('Las series calculadas difieren.');
      }
    }

    // Alternar el orden evita ejecutar todas las muestras de un modo primero.
    for (var i = 0; i < samples; i++) {
      await measure(i.isOdd);
      await measure(i.isEven);
    }
    stdout.writeln(
      '\n$count movimientos | 24 categorías | 12 meses | 365 días',
    );
    stdout.writeln('DIRECTO: ${statistics(direct)}');
    stdout.writeln('ISOLATE: ${statistics(isolated)}');
    stdout.writeln('Resultados y series equivalentes: OK.');
  }
  stdout.writeln(
    '\nNo mide FPS, red ni renderizado. Comparar AOT con AOT en el mismo equipo.',
  );
}
