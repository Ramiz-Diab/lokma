import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/kitchen_repository.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/data/ai.dart';
import 'package:lokma/features/f1_ai_search/widgets/ai_panel.dart';
import 'package:lokma/features/kitchen/kitchen_providers.dart';
import 'package:lokma/features/f4_dish_editor/widgets/ai_draft_note.dart';
import 'package:lokma/features/f4_dish_editor/widgets/allergen_section.dart';
import 'package:lokma/features/f4_dish_editor/widgets/dish_photo_picker.dart';
import 'package:lokma/features/f4_dish_editor/widgets/tag_picker.dart';

/// Parses "45", "45.5", "٤٥" into agorot. Returns null if outside 1..1000 ₪.
int? parsePriceAgorot(String input) {
  final v = double.tryParse(asciiDigits(input.trim()).replaceAll(',', '.'));
  if (v == null || v < 1 || v > 1000) return null;
  return (v * 100).round();
}

class DishEditScreen extends ConsumerStatefulWidget {
  final Dish? dish;
  const DishEditScreen({super.key, this.dish});

  @override
  ConsumerState<DishEditScreen> createState() => _DishEditScreenState();
}

class _DishEditScreenState extends ConsumerState<DishEditScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.dish?.name);
  late final _ingredients = TextEditingController(
    text: widget.dish?.ingredients,
  );
  late final _desc = TextEditingController(text: widget.dish?.description);
  late final _price = TextEditingController(
    text: widget.dish == null
        ? ''
        : formatShekels(widget.dish!.priceAgorot).replaceAll(' ₪', ''),
  );
  late Set<DishTag> _tags = {...?widget.dish?.tags};
  late Set<Allergen> _allergens = {...?widget.dish?.allergens};
  late bool _confirmed = widget.dish?.allergensConfirmed ?? false;
  late bool _active = widget.dish?.isActive ?? true;
  late String? _photoPath = widget.dish?.photoPath;
  Uint8List? _newPhoto;
  String _newPhotoExt = 'jpg';
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _ingredients, _desc, _price]) {
      c.dispose();
    }
    super.dispose();
  }

  AiDraft? _draft;
  bool _drafting = false;

  /// AI writes a description, suggests a price range, tags and likely allergens.
  /// Allergens are pre-selected as suggestions only: the confirmation box stays
  /// unchecked so the cook must review them herself.
  Future<void> _aiDraft() async {
    final l = AppLocalizations.of(context);
    if (_name.text.trim().length < 2) {
      showSnack(context, l.aiDraftNeedName);
      return;
    }
    setState(() => _drafting = true);
    try {
      final d = await ref
          .read(aiRepositoryProvider)
          .draft(
            _name.text.trim(),
            _ingredients.text.trim(),
            ref.read(localeProvider).languageCode,
          );
      if (!mounted) return;
      var replace = true;
      if (_desc.text.trim().isNotEmpty) {
        replace = await confirmDialog(
          context,
          message: l.replaceDescription,
          confirmLabel: l.replace,
        );
      }
      setState(() {
        _draft = d;
        if (replace) _desc.text = d.description;
        if (_price.text.trim().isEmpty) {
          _price.text = formatShekels(d.suggestedAgorot).replaceAll(' ₪', '');
        }
        _tags = {..._tags, ...d.tags};
        _allergens = {..._allergens, ...d.allergens};
        _confirmed = false;
      });
      if (mounted) showSnack(context, l.aiDraftDone);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e, l));
    } finally {
      if (mounted) setState(() => _drafting = false);
    }
  }

  /// Any change to what's in the dish requires a fresh allergen confirmation.
  void _invalidateConfirmation() {
    if (_confirmed) setState(() => _confirmed = false);
  }

  Future<void> _pickPhoto() async {
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (x == null) return;
    final bytes = await x.readAsBytes();
    setState(() {
      _newPhoto = bytes;
      _newPhotoExt = x.name.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
    });
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    final kitchen = await ref.read(myKitchenProvider.future);
    if (kitchen == null) return;
    setState(() => _busy = true);
    try {
      final repo = ref.read(kitchenRepositoryProvider);
      if (_newPhoto != null) {
        _photoPath = await repo.uploadPhoto(
          kitchen.id,
          _newPhoto!,
          _newPhotoExt,
        );
      }
      final input = DishInput(
        name: _name.text,
        description: _desc.text,
        ingredients: _ingredients.text,
        priceAgorot: parsePriceAgorot(_price.text)!,
        tags: _tags,
        allergens: _allergens,
        allergensConfirmed: _confirmed,
        photoPath: _photoPath,
        isActive: _active,
      );
      if (widget.dish == null) {
        await repo.createDish(kitchen.id, input);
      } else {
        await repo.updateDish(widget.dish!.id, input);
      }
      ref.invalidate(myDishesProvider);
      if (mounted) {
        showSnack(context, _confirmed ? l.saved : l.allergensMustConfirm);
        context.pop();
      }
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final yes = await confirmDialog(
      context,
      title: l.deleteDishConfirm,
      confirmLabel: l.delete,
    );
    if (!yes || !mounted) return;
    try {
      await ref.read(kitchenRepositoryProvider).deleteDish(widget.dish!.id);
      ref.invalidate(myDishesProvider);
      if (mounted) context.pop();
    } catch (e) {
      // Dishes that already have orders can't be deleted: hide them instead.
      await ref
          .read(kitchenRepositoryProvider)
          .setActive(widget.dish!.id, false);
      ref.invalidate(myDishesProvider);
      if (mounted) context.pop();
    }
  }

  InputDecoration _dec(String label, {String? hint}) => InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final editing = widget.dish != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? l.editDish : l.addDish),
        actions: [
          if (editing)
            IconButton(
              tooltip: l.deleteDish,
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DishPhotoPicker(
              newPhoto: _newPhoto,
              photoUrl: _photoPath == null
                  ? null
                  : ref
                        .read(kitchenRepositoryProvider)
                        .publicPhotoUrl(_photoPath!),
              onTap: _pickPhoto,
            ),
            if (_newPhoto == null && _photoPath == null) ...[
              const SizedBox(height: 10),
              TipNote(text: l.photoTip),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              maxLength: 80,
              validator: (v) =>
                  (v == null || v.trim().length < 2) ? l.fieldRequired : null,
              decoration: _dec(l.dishName, hint: l.dishNameHint),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _ingredients,
              maxLength: 500,
              maxLines: 2,
              onChanged: (_) => _invalidateConfirmation(),
              decoration: _dec(l.dishIngredients, hint: l.dishIngredientsHint),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: FilledButton(
                key: const Key('aiDraftButton'),
                style: FilledButton.styleFrom(
                  backgroundColor: LokmaColors.aiPurple,
                ),
                onPressed: _drafting ? null : _aiDraft,
                child: Text(_drafting ? l.aiDrafting : l.aiWriteForMe),
              ),
            ),
            if (_draft != null) AiDraftNote(draft: _draft!),
            const SizedBox(height: 12),
            TextFormField(
              controller: _desc,
              maxLength: 1000,
              maxLines: 4,
              decoration: _dec(l.dishDescription),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: 180,
              child: TextFormField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,]')),
                ],
                validator: (v) =>
                    parsePriceAgorot(v ?? '') == null ? l.priceInvalid : null,
                decoration: _dec(l.price).copyWith(suffixText: '₪'),
              ),
            ),
            const SizedBox(height: 16),
            Text(l.tags, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            TagPicker(
              selected: _tags,
              onChanged: (t, v) => setState(() {
                _tags = {..._tags};
                v ? _tags.add(t) : _tags.remove(t);
              }),
            ),
            const SizedBox(height: 20),
            AllergenSection(
              allergens: _allergens,
              confirmed: _confirmed,
              onToggle: (a, v) {
                setState(() {
                  _allergens = {..._allergens};
                  v ? _allergens.add(a) : _allergens.remove(a);
                });
                _invalidateConfirmation();
              },
              onConfirm: (v) => setState(() => _confirmed = v),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _active,
              onChanged: (v) => setState(() => _active = v),
              title: Text(_active ? l.dishActive : l.dishHidden),
            ),
            const SizedBox(height: 16),
            BusyButton(label: l.save, busy: _busy, onPressed: _save),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
