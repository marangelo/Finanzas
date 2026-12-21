import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/design.dart';
import 'movement_form_screen.dart';

enum _Period {
  thisMonth('Este mes'),
  lastMonth('Mes anterior'),
  last3('Últimos 3 meses'),
  all('Todo');

  const _Period(this.label);
  final String label;
}

/// Lista de movimientos de una cuenta o tarjeta, agrupados por día, con un
/// filtro rápido de período. Para rangos exactos está la pestaña Reportes.
class MovementList extends StatefulWidget {
  const MovementList({super.key, this.accountId, this.cardId, required this.header});

  final int? accountId;
  final int? cardId;
  final Widget header;

  @override
  State<MovementList> createState() => _MovementListState();
}

class _MovementListState extends State<MovementList> {
  _Period _period = _Period.thisMonth;
  Future<List<Movement>>? _future;
  int _revision = -1;

  void _query(AppState state) {
    final now = DateTime.now();
    DateTime? from;
    DateTime? to;
    switch (_period) {
      case _Period.thisMonth:
        from = startOfMonth(now);
      case _Period.lastMonth:
        from = DateTime(now.year, now.month - 1, 1);
        to = endOfDay(DateTime(now.year, now.month, 0));
      case _Period.last3:
        from = DateTime(now.year, now.month - 2, 1);
      case _Period.all:
        break;
    }
    _future = state.movements(from: from, to: to, accountId: widget.accountId, cardId: widget.cardId);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (_revision != state.revision || _future == null) {
      _revision = state.revision;
      _query(state);
    }
    return FutureBuilder<List<Movement>>(
      future: _future,
      builder: (context, snap) {
        final list = snap.data;
        final children = <Widget>[
          widget.header,
          const SectionTitle('Movimientos'),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final p in _Period.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(p.label),
                      selected: _period == p,
                      onSelected: (_) => setState(() {
                        _period = p;
                        _query(state);
                      }),
                    ),
                  ),
              ],
            ),
          ),
        ];
        if (list == null) {
          children.add(
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        } else if (list.isEmpty) {
          children.add(const EmptyState(icon: Icons.receipt_long, text: 'Sin movimientos en este período.'));
        } else {
          // Agrupa por día: encabezado con la fecha y una tarjeta con sus movimientos.
          final groups = <DateTime, List<Movement>>{};
          for (final m in list) {
            groups.putIfAbsent(dateOnly(m.date), () => []).add(m);
          }
          for (final entry in groups.entries) {
            children.add(
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 16, 8),
                child: Text(
                  fmtDateLong.format(entry.key),
                  style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            );
            children.add(
              GroupCard(
                children: [
                  for (final m in entry.value)
                    MovementTile(
                      movement: m,
                      showDate: false,
                      perspectiveAccountId: widget.accountId,
                      cardView: widget.cardId != null,
                      onTap: () => openMovement(context, m),
                    ),
                ],
              ),
            );
          }
        }
        children.add(const SizedBox(height: 32));
        return ListView(children: children);
      },
    );
  }
}
