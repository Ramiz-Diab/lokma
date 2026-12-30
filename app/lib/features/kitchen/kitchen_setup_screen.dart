import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lokma/core/errors.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/kitchen_repository.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/core/geo.dart' show launchTowns;
import 'package:lokma/features/kitchen/kitchen_providers.dart';

/// Create (first time) or edit the cook's kitchen.
class KitchenSetupScreen extends ConsumerStatefulWidget {
  const KitchenSetupScreen({super.key});

  @override
  ConsumerState<KitchenSetupScreen> createState() => _KitchenSetupScreenState();
}

class _KitchenSetupScreenState extends ConsumerState<KitchenSetupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _bio = TextEditingController();
  final _address = TextEditingController();
  final _notes = TextEditingController();
  final _fee = TextEditingController(text: '10');
  String _town = launchTowns.first;
  bool _delivers = false;
  bool _busy = false;
  bool _loaded = false;
  String? _kitchenId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = ref.read(kitchenRepositoryProvider);
    final k = await ref.read(myKitchenProvider.future);
    if (k != null) {
      final p = await repo.myPrivate(k.id);
      _kitchenId = k.id;
      _name.text = k.name;
      _bio.text = k.bio;
      _town = launchTowns.contains(k.town) ? k.town : launchTowns.first;
      _delivers = k.delivers;
      _fee.text = (k.deliveryFeeAgorot ~/ 100).toString();
      _address.text = p?.address ?? '';
      _notes.text = p?.pickupNotes ?? '';
    }
    if (mounted) setState(() => _loaded = true);
  }

  @override
  void dispose() {
    for (final c in [_name, _bio, _address, _notes, _fee]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final input = KitchenInput(
      name: _name.text,
      bio: _bio.text,
      town: _town,
      delivers: _delivers,
      deliveryFeeAgorot: (int.tryParse(asciiDigits(_fee.text)) ?? 0) * 100,
      address: _address.text,
      pickupNotes: _notes.text,
    );
    try {
      final repo = ref.read(kitchenRepositoryProvider);
      if (_kitchenId == null) {
        await repo.createKitchen(input);
      } else {
        await repo.updateKitchen(_kitchenId!, input);
      }
      ref.invalidate(myKitchenProvider);
      if (mounted) {
        showSnack(context, l.saved);
        context.pop();
      }
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _dec(String label, {String? hint, String? helper}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        helperMaxLines: 2,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    String? required(String? v) =>
        (v == null || v.trim().length < 2) ? l.fieldRequired : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _kitchenId == null ? l.kitchenSetupTitle : l.kitchenEditTitle,
        ),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _name,
                    maxLength: 60,
                    validator: required,
                    decoration: _dec(l.kitchenName, hint: l.kitchenNameHint),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _bio,
                    maxLength: 500,
                    maxLines: 3,
                    decoration: _dec(l.kitchenBio),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _town,
                    decoration: _dec(l.townLabel),
                    items: launchTowns
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                    onChanged: (v) => setState(() => _town = v ?? _town),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _address,
                    maxLength: 300,
                    validator: required,
                    decoration: _dec(
                      l.kitchenAddress,
                      helper: l.kitchenAddressNote,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _notes,
                    maxLength: 300,
                    decoration: _dec(l.pickupNotes, hint: l.pickupNotesHint),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _delivers,
                    onChanged: (v) => setState(() => _delivers = v),
                    title: Text(l.delivers),
                  ),
                  if (_delivers)
                    SizedBox(
                      width: 160,
                      child: TextFormField(
                        controller: _fee,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: _dec(l.deliveryFee)
                            .copyWith(suffixText: '₪'),
                      ),
                    ),
                  const SizedBox(height: 24),
                  BusyButton(label: l.save, busy: _busy, onPressed: _save),
                  const SizedBox(height: 8),
                  Text(
                    l.kitchenAddressNote,
                    style: const TextStyle(
                      fontSize: 12,
                      color: LokmaColors.muted,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
    );
  }
}
