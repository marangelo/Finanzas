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
import 'accounts_screen.dart';
import 'cards_screen.dart';
import 'categories_screen.dart';
import 'home_shell.dart';
import 'movement_form_screen.dart';
import 'budgets_screen.dart';
import 'recurring_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Future<List<Movement>>? _recent;
  late Future<Map<int, int>> _budgetSpent;
  late Future<List<Movement>> _monthExpenses;
  int _revision = -1;

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Buenos días';
    if (h < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  void _push(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  Future<void> _addAccountOrCard() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 14),
                child: Text('Agregar', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              ),
              OptionTiles<String>(
                value: '',
                onChanged: (v) => Navigator.pop(c, v),
                items: const [
                  OptionItem(
                    value: 'account',
                    label: 'Cuenta',
                    icon: Icons.account_balance_wallet_outlined,
                    caption: 'Ahorro, planilla, efectivo',
                  ),
                  OptionItem(value: 'card', label: 'Tarjeta', icon: Icons.credit_card, caption: 'Tarjeta de crédito'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    _push(choice == 'card' ? const CardFormScreen() : const AccountFormScreen());
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (_revision != state.revision) {
      _revision = state.revision;
      _recent = state.movements(limit: 8);
      _budgetSpent = state.budgetSpending();
      final now = DateTime.now();
      _monthExpenses = state.movements(from: startOfMonth(now), to: endOfMonth(now), types: {MovementType.expense});
    }
    final upcoming = state.activeRecurrings.take(5).toList();
    final text = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: kNavBarSpace),
        children: [
          // ---------------------------------------------------------- Saludo
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('👋 $_greeting', style: text.titleLarge?.copyWith(fontSize: 22)),
                      const SizedBox(height: 2),
                      Text(
                        'Tus cuentas y tarjetas, bajo control.',
                        style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Ajustes',
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: () => _push(const SettingsScreen()),
                ),
              ],
            ),
          ),

          // ---------------------------------------------------------- Resumen
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: SoftCard(
              gradient: kTintGradient,
              border: false,
              radius: 24,
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
              child: Row(
                children: [
                  _Metric(label: 'Cuentas C\$', cents: state.totalAccounts(Currency.nio), currency: Currency.nio),
                  const _MetricDivider(),
                  _Metric(label: 'Cuentas US\$', cents: state.totalAccounts(Currency.usd), currency: Currency.usd),
                  const _MetricDivider(),
                  _Metric(
                    label: 'Deuda tarjetas',
                    cents: state.totalCardsDebtNio,
                    currency: Currency.nio,
                    color: state.totalCardsDebtNio > 0 ? AppColors.danger : null,
                  ),
                ],
              ),
            ),
          ),

          // ---------------------------------------------------------- Mis cuentas
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 16, 10),
            child: Row(
              children: [
                Expanded(child: Text('Mis cuentas', style: text.titleMedium?.copyWith(fontSize: 18))),
                IconButton(
                  tooltip: 'Ver cuentas',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => widget.onNavigate(1),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LayoutBuilder(
              builder: (context, box) {
                const gap = 6.0;
                final w = (box.maxWidth - gap * 2) / 3;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final a in state.accounts)
                      _WalletTile(
                        width: w,
                        color: Color(a.color),
                        icon: Icons.account_balance_wallet_rounded,
                        name: a.name,
                        value: formatMoney(a.balance, a.currency),
                        onTap: () => _push(AccountDetailScreen(accountId: a.id!)),
                      ),
                    for (final c in state.cards)
                      _WalletTile(
                        width: w,
                        color: Color(c.color),
                        icon: Icons.credit_card_rounded,
                        name: c.name,
                        // La deuda se muestra en negativo, total en C$.
                        value: c.totalDebtNio == 0
                            ? formatMoney(0, Currency.nio)
                            : '-${formatMoney(c.totalDebtNio, Currency.nio)}',
                        onTap: () => _push(CardDetailScreen(cardId: c.id!)),
                      ),
                    _AddTile(width: w, onTap: _addAccountOrCard),
                  ],
                );
              },
            ),
          ),

          // ---------------------------------------------------------- Gastos del mes
          if (state.accounts.isNotEmpty || state.cards.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              child: FutureBuilder<List<Movement>>(
                future: _monthExpenses,
                builder: (context, snap) => SpendingBySource(
                  title: 'Gastos del mes',
                  movements: snap.data ?? const [],
                  onAccount: (id) => _push(AccountDetailScreen(accountId: id)),
                  onCard: (id) => _push(CardDetailScreen(cardId: id)),
                ),
              ),
            ),

          // ---------------------------------------------------------- Accesos
          const SizedBox(height: 18),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _ShortcutChip(
                  icon: Icons.event_repeat,
                  label: 'Recurrentes',
                  onTap: () => _push(const RecurringScreen()),
                ),
                _ShortcutChip(
                  icon: Icons.savings_outlined,
                  label: 'Presupuestos',
                  onTap: () => _push(const BudgetsScreen()),
                ),
                _ShortcutChip(icon: Icons.bar_chart_rounded, label: 'Reportes', onTap: () => widget.onNavigate(3)),
                _ShortcutChip(
                  icon: Icons.swap_horiz_rounded,
                  label: 'Transferir',
                  onTap: () => _push(const MovementFormScreen(type: MovementType.transfer)),
                ),
                _ShortcutChip(
                  icon: Icons.credit_score,
                  label: 'Pagar tarjeta',
                  onTap: () => _push(const MovementFormScreen(type: MovementType.cardPayment)),
                ),
                _ShortcutChip(
                  icon: Icons.category_outlined,
                  label: 'Categorías',
                  onTap: () => _push(const CategoriesScreen()),
                ),
              ],
            ),
          ),

          // ---------------------------------------------------------- Recurrentes
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
            child: SoftCard(
              padding: const EdgeInsets.only(top: 6, bottom: 6),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 4, 4),
                    child: Row(
                      children: [
                        Expanded(child: Text('Próximos recurrentes', style: text.titleMedium?.copyWith(fontSize: 18))),
                        TextButton(onPressed: () => _push(const RecurringScreen()), child: const Text('Ver todos')),
                      ],
                    ),
                  ),
                  if (upcoming.isEmpty)
                    ListTile(
                      leading: Icon(Icons.event_available, color: AppColors.primary),
                      title: const Text('Programa tu salario, luz, internet...'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _push(const RecurringFormScreen()),
                    )
                  else
                    for (var i = 0; i < upcoming.length; i++) ...[
                      if (i > 0) const Divider(indent: 74, endIndent: 16),
                      RecurringRow(recurring: upcoming[i]),
                    ],
                ],
              ),
            ),
          ),

          // ---------------------------------------------------------- Presupuestos
          if (state.budgets.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              child: FutureBuilder<Map<int, int>>(
                future: _budgetSpent,
                builder: (context, snap) {
                  final spent = snap.data ?? const <int, int>{};
                  return SoftCard(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text('Presupuestos', style: text.titleMedium?.copyWith(fontSize: 18))),
                            TextButton(onPressed: () => _push(const BudgetsScreen()), child: const Text('Ver todos')),
                          ],
                        ),
                        for (final b in state.budgets) _BudgetLine(budget: b, spent: spent[b.id] ?? 0),
                      ],
                    ),
                  );
                },
              ),
            ),

          // ---------------------------------------------------------- Movimientos
          SectionTitle('Últimos movimientos', actionText: 'Ver reporte', onAction: () => widget.onNavigate(3)),
          FutureBuilder<List<Movement>>(
            future: _recent,
            builder: (context, snap) {
              final list = snap.data;
              if (list == null) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (list.isEmpty) {
                return const EmptyState(
                  icon: Icons.receipt_long,
                  text: 'Aún no hay movimientos.\nToca + para registrar el primero.',
                );
              }
              return GroupCard(
                children: [for (final m in list) MovementTile(movement: m, onTap: () => openMovement(context, m))],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.cents, required this.currency, this.color});
  final String label;
  final int cents;
  final Currency currency;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              // Al registrar algo, el saldo corre hasta el nuevo valor.
              child: TweenAnimationBuilder<int>(
                tween: IntTween(begin: cents, end: cents),
                duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (_, v, _) => Text(
                  formatMoney(v, currency),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: color ?? AppColors.text,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider();
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 34, color: AppColors.primary.withValues(alpha: 0.15));
}

/// Mosaico de color de una cuenta o tarjeta (cuadrícula "Mis cuentas").
class _WalletTile extends StatelessWidget {
  const _WalletTile({
    required this.width,
    required this.color,
    required this.icon,
    required this.name,
    required this.value,
    required this.onTap,
  });

  final double width;
  final Color color;
  final IconData icon;
  final String name;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 50,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 13, color: Colors.white),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 1),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.width, required this.onTap});
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 50,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Agregar',
                style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
              ),
              SizedBox(width: 6),
              Icon(Icons.add, color: AppColors.primary, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// Acceso en forma de píldora con ícono y contador opcional.
class _ShortcutChip extends StatelessWidget {
  const _ShortcutChip({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: AppColors.surface,
        shape: StadiumBorder(side: BorderSide(color: AppColors.border)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(icon, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fila compacta de presupuesto para Inicio.
class _BudgetLine extends StatelessWidget {
  const _BudgetLine({required this.budget, required this.spent});
  final Budget budget;
  final int spent;

  @override
  Widget build(BuildContext context) {
    final ratio = budget.amount == 0 ? 0.0 : spent / budget.amount;
    final color = budgetColor(ratio);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  budget.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${formatMoney(spent, budget.currency)} / ${formatMoney(budget.amount, budget.currency)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ratio >= 1 ? kRed : AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ProgressBar(value: ratio, color: color, height: 6),
        ],
      ),
    );
  }
}
