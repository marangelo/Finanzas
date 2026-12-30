import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/design.dart';
import '../widgets/spending.dart';
import 'home_shell.dart';
import 'movement_form_screen.dart';

/// Lista los movimientos por rango de fechas, filtrando por cuenta o tarjeta.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late DateTimeRange _range;
  String _quick = 'month';
  String _source = 'all'; // 'all', 'a:<id>' cuenta, 'c:<id>' tarjeta
  Set<MovementType> _types = {};
  Future<List<Movement>>? _future;
  int _revision = -1;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _range = DateTimeRange(start: startOfMonth(now), end: dateOnly(now));
  }

  int? get _accountId => _source.startsWith('a:') ? int.parse(_source.substring(2)) : null;
  int? get _cardId => _source.startsWith('c:') ? int.parse(_source.substring(2)) : null;

  void _query(AppState state) {
    _future = state.movements(
      from: dateOnly(_range.start),
      to: endOfDay(_range.end),
      accountId: _accountId,
      cardId: _cardId,
      types: _types,
    );
  }

  void _refresh() => setState(() => _query(context.read<AppState>()));

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: _range,
      helpText: 'Rango de fechas',
      saveText: 'Aplicar',
    );
    if (picked != null) {
      _quick = 'custom';
      _range = picked;
      _refresh();
    }
  }

  void _quickRange(String key) {
    _quick = key;
    final now = DateTime.now();
    switch (key) {
      case 'today':
        _range = DateTimeRange(start: dateOnly(now), end: dateOnly(now));
      case 'month':
        _range = DateTimeRange(start: startOfMonth(now), end: dateOnly(now));
      case 'last':
        _range = DateTimeRange(start: DateTime(now.year, now.month - 1, 1), end: DateTime(now.year, now.month, 0));
      case 'q1':
        // Primera quincena (1-15) del mes actual.
        _range = DateTimeRange(start: DateTime(now.year, now.month, 1), end: DateTime(now.year, now.month, 15));
      case 'q2':
        _range = DateTimeRange(
          start: DateTime(now.year, now.month, 16),
          end: DateTime(now.year, now.month, daysInMonth(now.year, now.month)),
        );
      case 'year':
        _range = DateTimeRange(start: DateTime(now.year, 1, 1), end: dateOnly(now));
    }
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (_revision != state.revision || _future == null) {
      _revision = state.revision;
      // Si se eliminó la cuenta/tarjeta filtrada, vuelve a "Todos".
      if ((_accountId != null && state.account(_accountId) == null) ||
          (_cardId != null && state.card(_cardId) == null)) {
        _source = 'all';
      }
      _query(state);
    }

    return SafeArea(
      bottom: false,
      child: FutureBuilder<List<Movement>>(
        future: _future,
        builder: (context, snap) {
          final list = snap.data;
          return ListView(
            padding: const EdgeInsets.only(bottom: kNavBarSpace),
            children: [
              const PageHeader(title: 'Reportes', subtitle: 'Tus movimientos por rango de fechas.'),
              _filters(state),
              if (list == null)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (list.isEmpty)
                const EmptyState(icon: Icons.search_off, text: 'No hay movimientos con estos filtros.')
              else ...[
                _Totals(movements: list),
                if (list.any((m) => m.type == MovementType.expense))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: SpendingBySource(title: 'Gastos por cuenta y tarjeta', movements: list),
                  ),
                _CategoryBreakdown(movements: list),
                SectionTitle('Detalle (${list.length})'),
                GroupCard(
                  children: [
                    for (final m in list)
                      MovementTile(
                        movement: m,
                        perspectiveAccountId: _accountId,
                        cardView: _cardId != null,
                        onTap: () => openMovement(context, m),
                      ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _filters(AppState state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Rangos rápidos como "slots" seleccionables.
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final q in const [
                  ('month', 'Este mes'),
                  ('q1', '1ª quincena'),
                  ('q2', '2ª quincena'),
                  ('last', 'Mes anterior'),
                  ('today', 'Hoy'),
                  ('year', 'Este año'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(q.$2),
                      selected: _quick == q.$1,
                      onSelected: (_) => _quickRange(q.$1),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SoftCard(
            onTap: _pickRange,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            borderColor: _quick == 'custom' ? AppColors.primary : AppColors.border,
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: AppColors.tint, borderRadius: BorderRadius.circular(12)),
                  child: Icon(Icons.calendar_month, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Rango de fechas', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                      Text(
                        '${fmtDate.format(_range.start)}  →  ${fmtDate.format(_range.end)}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.edit_calendar_outlined, color: AppColors.textMuted),
              ],
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('src-$_source'),
            initialValue: _source,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Cuenta o tarjeta'),
            items: [
              const DropdownMenuItem(value: 'all', child: Text('Todas las cuentas y tarjetas')),
              for (final a in state.accounts)
                DropdownMenuItem(value: 'a:${a.id}', child: Text('Cuenta: ${a.name} (${a.currency.symbol})')),
              for (final c in state.cards)
                DropdownMenuItem(value: 'c:${c.id}', child: Text('Tarjeta: ${c.displayName}')),
            ],
            onChanged: (v) {
              _source = v ?? 'all';
              _refresh();
            },
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final t in MovementType.values)
                FilterChip(
                  label: Text(t.label),
                  selected: _types.contains(t),
                  onSelected: (sel) {
                    _types = {..._types};
                    sel ? _types.add(t) : _types.remove(t);
                    _refresh();
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.movements});
  final List<Movement> movements;

  @override
  Widget build(BuildContext context) {
    final expenses = {for (final c in Currency.values) c: 0};
    final incomes = {for (final c in Currency.values) c: 0};
    final payments = {for (final c in Currency.values) c: 0};
    for (final m in movements) {
      switch (m.type) {
        case MovementType.expense:
          expenses[m.currency] = expenses[m.currency]! + m.amount;
        case MovementType.income:
          incomes[m.currency] = incomes[m.currency]! + m.amount;
        case MovementType.cardPayment:
          final c = m.toCurrency ?? m.currency;
          payments[c] = payments[c]! + (m.toAmount ?? m.amount);
        case MovementType.transfer:
          break;
      }
    }

    Widget row(String label, Map<Currency, int> values, Color color) {
      final parts = [
        for (final c in Currency.values)
          if (values[c]! != 0) formatMoney(values[c]!, c),
      ];
      if (parts.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(label)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final p in parts)
                  Text(
                    p,
                    style: TextStyle(color: color, fontWeight: FontWeight.w700),
                  ),
              ],
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              row('Gastos', expenses, expenseColor(context)),
              row('Ingresos', incomes, incomeColor(context)),
              row('Pagos a tarjetas', payments, Theme.of(context).colorScheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Solo muestra los gastos que tienen categoría (es opcional). El porcentaje
/// es sobre el gasto total, incluidos los que no la tienen.
class _CategoryBreakdown extends StatelessWidget {
  const _CategoryBreakdown({required this.movements});
  final List<Movement> movements;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final widgets = <Widget>[];
    for (final currency in Currency.values) {
      final sums = <int?, int>{};
      for (final m in movements) {
        if (m.type != MovementType.expense || m.currency != currency) continue;
        sums[m.categoryId] = (sums[m.categoryId] ?? 0) + m.amount;
      }
      final total = sums.values.fold(0, (a, b) => a + b);
      sums.removeWhere((id, _) => state.category(id) == null);
      if (sums.isEmpty) continue;
      final entries = sums.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      widgets.add(SectionTitle('Gastos por categoría (${currency.symbol})'));
      final rows = <Widget>[];
      for (final e in entries) {
        final cat = state.category(e.key)!;
        final pct = total == 0 ? 0.0 : e.value / total;
        final color = Color(cat.color);
        rows.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                CategoryAvatar(category: cat, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(cat.name, overflow: TextOverflow.ellipsis)),
                          Text(formatMoney(e.value, currency), style: const TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: pct,
                                minHeight: 6,
                                color: color,
                                backgroundColor: color.withValues(alpha: 0.15),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 40,
                            child: Text(
                              '${(pct * 100).toStringAsFixed(0)}%',
                              textAlign: TextAlign.end,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }
      widgets.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(children: rows),
          ),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: widgets);
  }
}
