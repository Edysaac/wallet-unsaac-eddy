import 'dashboard_data.dart';

abstract final class DashboardCsv {
  /// CSV con separador coma, decimales con punto y filas CRLF.
  static String encode(DashboardData data) {
    String category(String value) {
      // Evita interpretar categorías del usuario como fórmulas de una hoja.
      final safe = RegExp(r'^\s*[=+@-]').hasMatch(value) ? "'$value" : value;
      return '"${safe.replaceAll('"', '""')}"';
    }

    return [
      'categoria,total',
      for (final row in data.byCategory)
        '${category(row.category)},${row.total.toStringAsFixed(2)}',
      '',
    ].join('\r\n');
  }
}
