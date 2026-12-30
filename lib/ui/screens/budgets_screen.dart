import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/category_icons.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/design.dart';

/// Color según qué tan cerca del límite va el gasto.
Color budgetColor(double ratio) => ratio >= 1 ? kRed : (ratio >= 0.8 ? kYellow : kOk);

/// Barra de progreso redondeada.
class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.value, required this.color, this.height = 8});
  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value.clamp(0, 1).toDouble(),
        minHeight: height,
        color: color,
        backgroundColor: AppColors.surfaceAlt,
      ),
    );
  }
}

class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key});

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  int _revision = -1;
  late Future<Map<int, int>> _spent;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (_revision != state.revision) {
      _revision = state.revision;
      _spent = state.budgetSpending();
    }
    return Scaffold(
      appBar: appBar(
        context,
        'Presupuestos',
        actions: [
          IconButton.filled(
            tooltip: 'Nuevo presupuesto',
            style: IconButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: AppColors.onPrimary),
            icon: const Icon(Icons.add),
            onPressed: () => _open(context),
          ),
        ],
      ),
      body: FutureBuilder<Map<int, int>>(
        future: _spent,
        builder: (context, snap) {
          if (state.budgets.isEmpty) {
            return ListView(
              children: [
                const EmptyState(
                  icon: Icons.savings_outlined,
                  text: 'Crea un presupuesto, por ejemplo Transporte,\ny mira cuánto te queda en el mes o la quincena.',
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: PrimaryButton(label: 'Crear presupuesto', onPressed: () => _open(context)),
                ),
              ],
            );
          }
          final spent = snap.data ?? const {};
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              for (final b in state.budgets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: BudgetCard(budget: b, spent: spent[b.id] ?? 0, onTap: () => _open(context, b)),
                ),
            ],
          );
        },
      ),
    );
  }

  void _open(BuildContext context, [Budget? b]) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => BudgetFormScreen(existing: b)));
}

class BudgetCard extends StatelessWidget {
  const BudgetCard({super.key, required this.budget, required this.spent, this.onTap});
  final Budget budget;
  final int spent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final b = budget;
    final ratio = b.amount == 0 ? 0.0 : spent / b.amount;
    final color = budgetColor(ratio);
    final left = b.amount - spent;
    final (from, to) = state.budgetRange(b);
    final daysLeft = daysUntil(to);
    final cats = b.categoryIds.map(state.category).whereType<Category>().map((c) => c.name).join(', ');
    final text = Theme.of(context).textTheme;

    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: Color(b.color),
                child: Icon(categoryIcon(b.icon), color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.name, style: text.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(
                      '${b.period.label} · ${fmtDateShort.format(from)} – ${fmtDateShort.format(to)}'
                      ' · ${daysLeft <= 0 ? 'último día' : 'quedan $daysLeft días'}',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Text(
                '${(ratio * 100).round()}%',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ProgressBar(value: ratio, color: color),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${formatMoney(spent, b.currency)} de ${formatMoney(b.amount, b.currency)}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                left >= 0 ? 'Quedan ${formatMoney(left, b.currency)}' : 'Excedido ${formatMoney(-left, b.currency)}',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: left >= 0 ? kOk : kRed),
              ),
            ],
          ),
          if (cats.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              cats,
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

class BudgetFormScreen extends StatefulWidget {
  const BudgetFormScreen({super.key, this.existing});
  final Budget? existing;

  @override
  State<BudgetFormScreen> createState() => _BudgetFormScreenState();
}

class _BudgetFormScreenState extends State<BudgetFormScreen> {
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late Currency _currency;
  late BudgetPeriod _period;
  late Set<int> _cats;

  @override
  void initState() {
    super.initState();
    final b = widget.existing;
    _name = TextEditingController(text: b?.name ?? '');
    _amount = TextEditingController(text: b == null ? '' : centsToInput(b.amount));
    _currency = b?.currency ?? Currency.nio;
    _period = b?.period ?? BudgetPeriod.monthly;
    _cats = {...?b?.categoryIds};
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final state = context.read<AppState>();
    final amount = parseCents(_amount.text);
    if (_cats.isEmpty) return showSnack(context, 'Elige al menos una categoría');
    if (amount == null || amount <= 0) return showSnack(context, 'Escribe el monto del presupuesto');
    final first = state.category(_cats.first);
    var name = _name.text.trim();
    if (name.isEmpty) name = first?.name ?? 'Presupuesto';
    final budget = Budget(
      id: widget.existing?.id,
      name: name,
      amount: amount,
      currency: _currency,
      period: _period,
      categoryIds: _cats.toList(),
      icon: first?.icon ?? 'other',
      color: first?.color ?? 0xFF546E7A,
    );
    final ok = await runSafe(context, () => state.saveBudget(budget));
    if (ok && mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final go = await confirmDialog(context, 'Eliminar presupuesto', 'Tus gastos no se borran, solo el presupuesto.');
    if (!go || !mounted) return;
    final ok = await runSafe(context, () => context.read<AppState>().deleteBudget(widget.existing!.id!));
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final categories = state.categoriesOf(CategoryKind.expense);
    return Scaffold(
      appBar: appBar(
        context,
        widget.existing == null ? 'Nuevo presupuesto' : 'Editar presupuesto',
        actions: [
          if (widget.existing != null)
            IconButton(tooltip: 'Eliminar', icon: const Icon(Icons.delete_outline), onPressed: _delete),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Nombre', hintText: 'Ej. Transporte'),
          ),
          const SizedBox(height: 16),
          OptionTiles<Currency>(
            label: 'Moneda',
            value: _currency,
            onChanged: (c) => setState(() => _currency = c),
            items: const [
              OptionItem(value: Currency.nio, label: 'Córdobas'),
              OptionItem(value: Currency.usd, label: 'Dólares'),
            ],
          ),
          const SizedBox(height: 16),
          AmountField(controller: _amount, currency: _currency, label: 'Límite de gasto'),
          const SizedBox(height: 16),
          OptionTiles<BudgetPeriod>(
            label: 'Se reinicia',
            value: _period,
            onChanged: (p) => setState(() => _period = p),
            items: const [
              OptionItem(value: BudgetPeriod.monthly, label: 'Cada mes', caption: 'Del 1 a fin de mes'),
              OptionItem(value: BudgetPeriod.biweekly, label: 'Cada quincena', caption: '1 al 15 y 16 a fin de mes'),
            ],
          ),
          const SizedBox(height: 16),
          const FieldLabel('Categorías que cuentan'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in categories)
                FilterChip(
                  avatar: Icon(
                    categoryIcon(c.icon),
                    size: 18,
                    color: _cats.contains(c.id) ? AppColors.onPrimary : AppColors.onSurface(Color(c.color)),
                  ),
                  label: Text(c.name),
                  selected: _cats.contains(c.id),
                  onSelected: (v) => setState(() => v ? _cats.add(c.id!) : _cats.remove(c.id)),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Los gastos en otra moneda se convierten con el tipo de cambio de la tarjeta, '
            'o con el general si se pagaron desde una cuenta.',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted, height: 1.4),
          ),
          const SizedBox(height: 24),
          PrimaryButton(label: 'Guardar', arrow: false, onPressed: _save),
        ],
      ),
    );
  }
}
