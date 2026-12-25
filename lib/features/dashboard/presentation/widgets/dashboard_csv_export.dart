import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/entities/dashboard_data.dart';
import '../../domain/entities/dashboard_csv.dart';

class DashboardCsvExport extends StatefulWidget {
  const DashboardCsvExport({
    super.key,
    required this.data,
    required this.hidden,
  });
  final DashboardData data;
  final bool hidden;
  @override
  State<DashboardCsvExport> createState() => _DashboardCsvExportState();
}

class _DashboardCsvExportState extends State<DashboardCsvExport> {
  bool _copying = false;
  Future<void> _copy() async {
    if (_copying || widget.hidden || widget.data.isEmpty) return;
    final csv = DashboardCsv.encode(widget.data);
    setState(() => _copying = true);
    try {
      await Clipboard.setData(ClipboardData(text: csv));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'CSV copiado. Puedes pegarlo en un documento u hoja de cálculo.',
          ),
        ),
      );
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo copiar el CSV. Inténtalo nuevamente.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _copying = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      OutlinedButton.icon(
        key: const ValueKey('dashboard_export_csv'),
        onPressed: widget.hidden || widget.data.isEmpty || _copying
            ? null
            : _copy,
        icon: const Icon(Icons.copy_outlined),
        label: Text(_copying ? 'Copiando…' : 'Copiar categorías en CSV'),
      ),
      const Text(
        'Solo categorías y totales de los filtros seleccionados. No incluye títulos, fechas individuales, identificadores ni datos de tu cuenta.',
      ),
      if (widget.hidden)
        const Text('Muestra los montos para habilitar la exportación.'),
      const SizedBox(height: 16),
    ],
  );
}
