import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import 'design.dart';

/// Cuánto se gastó con cada cuenta y tarjeta. C$ y US$ se muestran por
/// separado; las barras y el orden comparan el equivalente en C$.
class SpendingBySource extends StatelessWidget {
  const SpendingBySource({super.key, required this.title, required this.movements, this.onAccount, this.onCard});

  final String title;

  /// Se ignoran los movimientos que no son gastos.
  final List<Movement> movements;
  final ValueChanged<int>? onAccount;
  final ValueChanged<int>? onCard;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final total = _Spent();
    final accounts = <int, _Spent>{};
    final cards = <int, _Spent>{};
    for (final m in movements.where((m) => m.type == MovementType.expense)) {
      final nio = state.amountIn(m, Currency.nio);
      total.add(m, nio);
      if (m.cardId != null) {
        cards.putIfAbsent(m.cardId!, _Spent.new).add(m, nio);
      } else if (m.accountId != null) {
        accounts.putIfAbsent(m.accountId!, _Spent.new).add(m, nio);
      }
    }

    final rows = [
      for (final e in cards.entries)
        if (state.card(e.key) case final c?)
          (
            spent: e.value,
            name: c.displayName,
            color: AppColors.onSurface(Color(c.color)),
            icon: Icons.credit_card_rounded,
            onTap: onCard == null ? null : () => onCard!(e.key),
          ),
      for (final e in accounts.entries)
        if (state.account(e.key) case final a?)
          (
            spent: e.value,
            name: a.name,
            color: AppColors.onSurface(Color(a.color)),
            icon: Icons.account_balance_wallet_rounded,
            onTap: onAccount == null ? null : () => onAccount!(e.key),
          ),
    ]..sort((a, b) => b.spent.nio.compareTo(a.spent.nio));

    return SoftCard(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18)),
                const SizedBox(height: 4),
                Text(total.label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                if (rows.isEmpty) Text('Sin gastos registrados.', style: TextStyle(color: AppColors.textMuted)),
              ],
            ),
          ),
          if (rows.isNotEmpty) const SizedBox(height: 6),
          for (final r in rows)
            InkWell(
              onTap: r.onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(r.icon, size: 18, color: r.color),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            r.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(r.spent.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: total.nio == 0 ? 0 : r.spent.nio / total.nio,
                        minHeight: 6,
                        color: r.color,
                        backgroundColor: AppColors.surfaceAlt,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Spent {
  final Map<Currency, int> _byCurrency = {};
  int nio = 0; // equivalente en C$

  void add(Movement m, int inNio) {
    _byCurrency[m.currency] = (_byCurrency[m.currency] ?? 0) + m.amount;
    nio += inNio;
  }

  String get label {
    final parts = [
      for (final c in Currency.values)
        if ((_byCurrency[c] ?? 0) != 0) formatMoney(_byCurrency[c]!, c),
    ];
    return parts.isEmpty ? formatMoney(0, Currency.nio) : parts.join(' + ');
  }
}
