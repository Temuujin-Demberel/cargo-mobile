import 'package:flutter/material.dart';

import '../core/cargo_form_validators.dart';
import '../core/pricing.dart';
import 'cargo_ui.dart';

class WeightDialog extends StatefulWidget {
  const WeightDialog({
    super.key,
    required this.pricing,
    this.initialWeight,
  });

  final Pricing pricing;
  final double? initialWeight;

  @override
  State<WeightDialog> createState() => _WeightDialogState();
}

class _WeightDialogState extends State<WeightDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _weight;

  @override
  void initState() {
    super.initState();
    _weight = TextEditingController(
      text: widget.initialWeight?.toString() ?? '',
    );
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, CargoFormValidators.parseWeight(_weight.text));
  }

  @override
  Widget build(BuildContext context) {
    final value = CargoFormValidators.parseWeight(_weight.text);
    final price =
        value != null && CargoFormValidators.weight(_weight.text) == null
            ? widget.pricing.calculate(value)
            : null;

    return AlertDialog(
      title: const Text('Жин бүртгэх'),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _weight,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Жин',
                  suffixText: 'кг',
                  helperText: '0–1000 кг (0 орохгүй)',
                ),
                validator: CargoFormValidators.weight,
                onChanged: (_) => setState(() {}),
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              Text('Тариф: ${money(widget.pricing.tariff)} / кг'),
              const SizedBox(height: 8),
              const Text('Тооцоолсон үнэ'),
              Text(
                price == null ? '—' : money(price),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.primary,
                    ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Болих'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Хадгалах'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }
}
