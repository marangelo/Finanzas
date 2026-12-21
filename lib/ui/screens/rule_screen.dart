import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/design.dart';
import 'budgets_screen.dart';

IconData segmentIcon(Segment s) => switch (s) {
  Segment.needs => Icons.home_outlined,
  Segment.wants => Icons.local_mall_outlined,
  Segment.savings => Icons.savings_outlined,
};

Color segmentColor(Segment s) => switch (s) {
  Segment.needs => const Color(0xFF1E88E5),
  Segment.wants => const Color(0xFFD81B60),
  Segment.savings => const Color(0xFF12855B),
};

/// Regla 50/30/20: compara lo gastado en necesidades, deseos y ahorro con los
/// ingresos reales del mes.
class RuleScreen extends StatefulWidget {
  const RuleScreen({super.key});

  @override
  State<RuleScreen> createState() => _RuleScreenState();
}

class _RuleScreenState extends State<RuleScreen> {
  int _revision = -1;
  late Future<RuleSummary> _future;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (_revision != state.revision) {
      _revision = state.revision;
      _future = state.ruleSummary();
    }
    return Scaffold(
      appBar: appBar(context, '50/30/20'),
      body: FutureBuilder<RuleSummary>(
        future: _future,
        builder: (context, snap) {
          final r = snap.data;
          if (r == null) return const Center(child: CircularProgressIndicator());
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              _IncomeCard(summary: r),
              const SizedBox(height: 12),
              if (r.pendingCount > 0) ...[
                SoftCard(
                  onTap: () => showPendingSheet(context),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.help_outline, color: kYellow),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${r.pendingCount} gasto(s) sin clasificar. Toca para clasificarlos.',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Icon(Icons.chevron_right, color: AppColors.textMuted),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              for (final s in Segment.values) ...[_SegmentCard(segment: s, summary: r), const SizedBox(height: 12)],
            ],
          );
        },
      ),
    );
  }
}

class _IncomeCard extends StatelessWidget {
  const _IncomeCard({required this.summary});
  final RuleSummary summary;

  @override
  Widget build(BuildContext context) {
    final r = summary;
    return SoftCard(
      gradient: kMintGradient,
      border: false,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            r.incomeFromRecurring ? 'Ingreso mensual (tus recurrentes de ingreso)' : 'Ingresos registrados este mes',
            style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            formatMoney(r.income, Currency.nio),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.5),
          ),
          const SizedBox(height: 10),
          if (r.income == 0)
            Text(
              'Programa tu salario como recurrente de ingreso para calcular la regla.',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            )
          else
            Row(
              children: [
                for (final s in Segment.values)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${s.label} ${s.percent}%', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            formatMoney(r.target(s), Currency.nio),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _SegmentCard extends StatelessWidget {
  const _SegmentCard({required this.segment, required this.summary});
  final Segment segment;
  final RuleSummary summary;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final s = segment;
    final r = summary;
    final spent = r.bySegment[s]!;
    final target = r.target(s);
    final ratio = target == 0 ? (spent > 0 ? 1.0 : 0.0) : spent / target;
    final isSavings = s == Segment.savings;
    // En ahorro llegar a la meta es bueno; en gastos, pasarse es malo.
    final color = isSavings ? (ratio >= 1 ? kGreen : kYellow) : budgetColor(ratio);
    final ofIncome = r.income == 0 ? 0 : (spent * 100 / r.income).round();
    final diff = target - spent;
    final String status;
    if (r.income == 0) {
      status = spent > 0 ? 'Gastado ${formatMoney(spent, Currency.nio)}' : 'Sin ingresos';
    } else if (isSavings) {
      status = diff <= 0 ? 'Meta cumplida' : 'Faltan ${formatMoney(diff, Currency.nio)}';
    } else {
      status = diff >= 0 ? 'Quedan ${formatMoney(diff, Currency.nio)}' : 'Excedido ${formatMoney(-diff, Currency.nio)}';
    }
    final cats = [
      for (final e in r.byCategory.entries)
        if (e.key.$1 == s)
          (state.category(e.key.$2)?.name ?? 'Sin categoría', state.category(e.key.$2)?.color, e.value),
    ]..sort((a, b) => b.$3.compareTo(a.$3));
    final recurrings = r.recurringItems[s]!;

    return SoftCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: segmentColor(s),
                child: Icon(segmentIcon(s), color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${s.label} · ${s.percent}%', style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      r.income == 0 ? 'Sin ingresos registrados' : 'El $ofIncome% de tus ingresos',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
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
                  '${formatMoney(spent, Currency.nio)} de ${formatMoney(target, Currency.nio)}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                status,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color == kYellow ? null : color),
              ),
            ],
          ),
          if (recurrings.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Recurrentes',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textMuted),
            ),
            const SizedBox(height: 4),
            for (final (x, monthly) in recurrings)
              _ItemLine(
                icon: Icons.autorenew,
                name: x.frequency == Frequency.monthly
                    ? x.name
                    : '${x.name} · ${formatMoney(x.amount, x.currency)} ${x.frequency.label.toLowerCase()}',
                amount: '${formatMoney(monthly, Currency.nio)}/mes',
              ),
          ],
          if (cats.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Otros gastos de este mes',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textMuted),
            ),
            const SizedBox(height: 4),
            for (final (name, color, v) in cats)
              _ItemLine(
                color: color == null ? AppColors.textMuted : Color(color),
                name: name,
                amount: formatMoney(v, Currency.nio),
              ),
          ],
          if (cats.isEmpty && recurrings.isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Aún no hay gastos clasificados como ${s.singular.toLowerCase()}.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _ItemLine extends StatelessWidget {
  const _ItemLine({required this.name, required this.amount, this.color, this.icon});
  final String name;
  final String amount;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          if (icon != null)
            Icon(icon, size: 14, color: AppColors.textMuted)
          else
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(name, style: const TextStyle(fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          Text(amount, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Hoja con los gastos que aún no tienen Necesidad / Deseo / Ahorro.
Future<void> showPendingSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, controller) {
        final state = context.watch<AppState>();
        return FutureBuilder<RuleSummary>(
          key: ValueKey(state.revision),
          future: state.ruleSummary(),
          builder: (context, snap) {
            final pending = snap.data?.pending ?? const <Movement>[];
            final pendingRec = snap.data?.pendingRecurrings ?? const <Recurring>[];
            return ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                Text('Gastos sin clasificar', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'Necesidad: lo indispensable. Deseo: lo que podrías recortar. Ahorro: lo que apartas.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                const SizedBox(height: 8),
                if (snap.hasData && pending.isEmpty && pendingRec.isEmpty)
                  const EmptyState(icon: Icons.check_circle_outline, text: 'Todos tus gastos están clasificados.'),
                for (final x in pendingRec)
                  _PendingItem(
                    title: x.name.isNotEmpty ? x.name : (state.category(x.categoryId)?.name ?? 'Recurrente'),
                    amount: formatMoney(x.amount, x.currency),
                    subtitle: 'Recurrente · ${x.frequency.label.toLowerCase()}',
                    value: x.segment,
                    onChanged: (s) => runSafe(context, () => state.setRecurringSegment(x, s)),
                  ),
                for (final m in pending)
                  _PendingItem(
                    title: m.description.isNotEmpty ? m.description : (state.category(m.categoryId)?.name ?? 'Gasto'),
                    amount: formatMoney(m.amount, m.currency),
                    subtitle: '${state.category(m.categoryId)?.name ?? 'Sin categoría'} · ${fmtDate.format(m.date)}',
                    value: m.segment,
                    onChanged: (s) => runSafe(context, () => state.setMovementSegment(m, s)),
                  ),
              ],
            );
          },
        );
      },
    ),
  );
}

class _PendingItem extends StatelessWidget {
  const _PendingItem({
    required this.title,
    required this.amount,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });
  final String title;
  final String amount;
  final String subtitle;
  final Segment? value;
  final ValueChanged<Segment?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(amount, style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          Text(subtitle, style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
          const SizedBox(height: 6),
          SegmentPicker(label: null, value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
