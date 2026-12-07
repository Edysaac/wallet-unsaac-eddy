import 'package:flutter/material.dart';
import '../../domain/entities/movement.dart';

/// El formulario devuelve una entidad; no conoce el Bloc ni Firestore.
class MovementFormSheet extends StatefulWidget {
  const MovementFormSheet({
    super.key,
    this.movement,
    this.initialType = MovementType.income,
  });
  final Movement? movement;
  final MovementType initialType;
  @override
  State<MovementFormSheet> createState() => _MovementFormSheetState();
}

class _MovementFormSheetState extends State<MovementFormSheet> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _category;
  late MovementType _type;
  late DateTime _date;
  @override
  void initState() {
    super.initState();
    final movement = widget.movement;
    _title = TextEditingController(text: movement?.title ?? '');
    _amount = TextEditingController(
      text: movement?.amount.toStringAsFixed(2) ?? '',
    );
    _category = TextEditingController(text: movement?.category ?? '');
    _type = movement?.type ?? widget.initialType;
    _date = movement?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _category.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final amount = double.parse(_amount.text.trim().replaceAll(',', '.'));
    final original = widget.movement;
    final result =
        original?.copyWith(
          title: _title.text.trim(),
          amount: amount,
          category: _category.text.trim(),
          type: _type,
          date: _date,
        ) ??
        Movement(
          id: 'tx-${DateTime.now().microsecondsSinceEpoch}',
          title: _title.text.trim(),
          amount: amount,
          category: _category.text.trim(),
          type: _type,
          date: _date,
        );
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.movement == null
                  ? 'Nuevo movimiento'
                  : 'Editar movimiento',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Título'),
              maxLength: 120,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Ingresa un título.' : null,
            ),
            TextFormField(
              controller: _amount,
              decoration: const InputDecoration(labelText: 'Monto (S/)'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (v) {
                final text = (v ?? '').trim();
                final amount = double.tryParse(text.replaceAll(',', '.'));
                return !RegExp(r'^\d+(?:[.,]\d{1,2})?$').hasMatch(text) ||
                        amount == null ||
                        !amount.isFinite ||
                        amount <= 0
                    ? 'Ingresa un monto mayor que cero con hasta 2 decimales.'
                    : null;
              },
            ),
            TextFormField(
              controller: _category,
              decoration: const InputDecoration(labelText: 'Categoría'),
              maxLength: 60,
            ),
            DropdownButtonFormField<MovementType>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Tipo'),
              items: const [
                DropdownMenuItem(
                  value: MovementType.income,
                  child: Text('Ingreso'),
                ),
                DropdownMenuItem(
                  value: MovementType.expense,
                  child: Text('Egreso'),
                ),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _type = v);
              },
            ),
            TextButton.icon(
              icon: const Icon(Icons.calendar_today),
              label: Text('${_date.day}/${_date.month}/${_date.year}'),
              onPressed: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(1900),
                  lastDate: DateTime(2200),
                );
                if (date != null && mounted) setState(() => _date = date);
              },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                Expanded(
                  child: FilledButton(
                    onPressed: _save,
                    child: const Text('Guardar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
