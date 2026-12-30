import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/category_icons.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/design.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  CategoryKind _kind = CategoryKind.expense;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final list = state.categoriesOf(_kind);
    return Scaffold(
      appBar: appBar(
        context,
        'Categorías',
        actions: [
          IconButton.filled(
            tooltip: 'Nueva categoría',
            style: IconButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: AppColors.onPrimary),
            icon: const Icon(Icons.add),
            onPressed: () => showCategoryEditor(context, kind: _kind),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: OptionTiles<CategoryKind>(
              value: _kind,
              onChanged: (k) => setState(() => _kind = k),
              items: const [
                OptionItem(value: CategoryKind.expense, label: 'Gastos', icon: Icons.shopping_bag_outlined),
                OptionItem(value: CategoryKind.income, label: 'Ingresos', icon: Icons.south_west_rounded),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (list.isEmpty)
            const EmptyState(icon: Icons.category_outlined, text: 'No hay categorías.')
          else
            GroupCard(
              children: [
                for (final cat in list)
                  ListTile(
                    leading: CategoryAvatar(category: cat),
                    title: Text(cat.name),
                    trailing: Icon(Icons.chevron_right, color: AppColors.textMuted),
                    onTap: () => showCategoryEditor(context, category: cat, kind: _kind),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

Future<void> showCategoryEditor(BuildContext context, {Category? category, required CategoryKind kind}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _CategoryEditor(category: category, kind: kind),
  );
}

class _CategoryEditor extends StatefulWidget {
  const _CategoryEditor({this.category, required this.kind});
  final Category? category;
  final CategoryKind kind;

  @override
  State<_CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends State<_CategoryEditor> {
  late final TextEditingController _name;
  late String _icon;
  late int _color;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.category?.name ?? '');
    _icon = widget.category?.icon ?? 'other';
    _color = widget.category?.color ?? kPalette.first;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return showSnack(context, 'Escribe un nombre');
    final cat = Category(id: widget.category?.id, name: name, icon: _icon, color: _color, kind: widget.kind);
    final ok = await runSafe(context, () => context.read<AppState>().saveCategory(cat));
    if (ok && mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final go = await confirmDialog(
      context,
      'Eliminar categoría',
      'Los movimientos con "${widget.category!.name}" quedarán sin categoría.',
    );
    if (!go || !mounted) return;
    final ok = await runSafe(context, () => context.read<AppState>().deleteCategory(widget.category!.id!));
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final color = Color(_color);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.viewInsetsOf(context).bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.category == null ? 'Nueva categoría de ${widget.kind.label.toLowerCase()}' : 'Editar categoría',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              autofocus: widget.category == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Nombre',
                prefixIcon: Icon(categoryIcon(_icon), color: color),
              ),
            ),
            const SizedBox(height: 16),
            Text('Ícono', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in kCategoryIcons.entries)
                  InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => setState(() => _icon = e.key),
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: e.key == _icon ? color : color.withValues(alpha: 0.12),
                      child: Icon(e.value, size: 20, color: e.key == _icon ? Colors.white : color),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Color', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            ColorPicker(value: _color, onChanged: (c) => setState(() => _color = c)),
            const SizedBox(height: 24),
            Row(
              children: [
                if (widget.category != null)
                  TextButton.icon(
                    onPressed: _delete,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Eliminar'),
                  ),
                const Spacer(),
                FilledButton(onPressed: _save, child: const Text("Guardar")),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
