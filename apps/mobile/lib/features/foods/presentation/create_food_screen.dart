import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/models/meal_type.dart';
import '../../../core/models/nutrients.dart';
import '../../../core/widgets/common.dart';
import '../data/food_providers.dart';
import '../domain/food.dart';

class CreateFoodScreen extends ConsumerStatefulWidget {
  const CreateFoodScreen({
    super.key,
    required this.meal,
    required this.date,
    this.barcode,
  });

  final MealType meal;
  final String date;

  /// Prefilled from an unknown scanned code; saved with the food.
  final String? barcode;

  @override
  ConsumerState<CreateFoodScreen> createState() => _CreateFoodScreenState();
}

class _CreateFoodScreenState extends ConsumerState<CreateFoodScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _brand = TextEditingController();
  final _portionName = TextEditingController();
  final _portionGrams = TextEditingController();
  final _nutrients = {
    for (final key in NutrientKey.values) key: TextEditingController(),
  };
  var _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _brand, _portionName, _portionGrams]) {
      c.dispose();
    }
    for (final c in _nutrients.values) {
      c.dispose();
    }
    super.dispose();
  }

  static num? _parse(String text) {
    final t = text.trim().replaceAll(',', '.');
    return t.isEmpty ? null : num.tryParse(t);
  }

  String? _optionalNumber(String? value) {
    final t = value?.trim() ?? '';
    if (t.isEmpty) return null;
    final n = _parse(t);
    return n == null || n < 0 ? context.l10n.invalidNumber : null;
  }

  String _fieldLabel(NutrientKey key) {
    final l10n = context.l10n;
    return switch (key) {
      NutrientKey.energyKcal => l10n.energyField,
      NutrientKey.proteinG => l10n.proteinField,
      NutrientKey.carbsG => l10n.carbsField,
      NutrientKey.fatG => l10n.fatField,
      NutrientKey.fiberG => l10n.fiberField,
      NutrientKey.sugarG => l10n.sugarField,
      NutrientKey.saturatedFatG => l10n.saturatedFatField,
      NutrientKey.sodiumMg => l10n.sodiumField,
    };
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final l10n = context.l10n;
    num? v(NutrientKey k) => _parse(_nutrients[k]!.text);
    final portionGrams = _parse(_portionGrams.text);
    final input = CreateFoodInput(
      name: _name.text.trim(),
      brand: _brand.text.trim(),
      barcode: widget.barcode,
      nutrientsPer100g: Nutrients(
        energyKcal: v(NutrientKey.energyKcal),
        proteinG: v(NutrientKey.proteinG),
        carbsG: v(NutrientKey.carbsG),
        fatG: v(NutrientKey.fatG),
        fiberG: v(NutrientKey.fiberG),
        sugarG: v(NutrientKey.sugarG),
        saturatedFatG: v(NutrientKey.saturatedFatG),
        sodiumMg: v(NutrientKey.sodiumMg),
      ),
      portions: [
        if (_portionName.text.trim().isNotEmpty &&
            portionGrams != null &&
            portionGrams > 0)
          NewPortion(label: _portionName.text.trim(), grams: portionGrams),
      ],
    );
    try {
      final food = await ref.read(foodRepositoryProvider).createFood(input);
      if (!mounted) return;
      context.pushReplacement(
        '/foods/${food.id}?meal=${widget.meal.name}&date=${widget.date}&origin=${widget.barcode == null ? 'manual' : 'barcode'}',
      );
    } catch (e) {
      if (mounted) {
        showMessage(context, failureMessage(l10n, e));
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final numberInput = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];
    const numberKeyboard = TextInputType.numberWithOptions(decimal: true);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.createFoodTitle)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                key: const Key('foodName'),
                controller: _name,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l10n.foodNameLabel),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? l10n.requiredField : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _brand,
                decoration: InputDecoration(labelText: l10n.brandLabel),
              ),
              if (widget.barcode != null) ...[
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('foodBarcode'),
                  initialValue: widget.barcode,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: l10n.barcodeLabel,
                    prefixIcon: const Icon(Icons.qr_code_scanner_rounded),
                    helperText: l10n.barcodeSavedWithFood,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SectionTitle(l10n.per100gSection),
              Text(
                l10n.optionalUnknownHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              for (final key in NutrientKey.values) ...[
                TextFormField(
                  key: Key('field_${key.name}'),
                  controller: _nutrients[key],
                  keyboardType: numberKeyboard,
                  inputFormatters: numberInput,
                  decoration: InputDecoration(labelText: _fieldLabel(key)),
                  validator: key == NutrientKey.energyKcal
                      ? (v) => (v?.trim().isEmpty ?? true)
                            ? l10n.requiredField
                            : _optionalNumber(v)
                      : _optionalNumber,
                ),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 8),
              SectionTitle(l10n.portionSection),
              TextFormField(
                controller: _portionName,
                decoration: InputDecoration(labelText: l10n.portionNameField),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _portionGrams,
                keyboardType: numberKeyboard,
                inputFormatters: numberInput,
                decoration: InputDecoration(labelText: l10n.portionGramsField),
                validator: _optionalNumber,
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('saveFood'),
                onPressed: _saving ? null : _save,
                child: Text(l10n.createFoodButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
