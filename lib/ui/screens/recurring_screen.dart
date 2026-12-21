import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/design.dart';
import 'movement_form_screen.dart';

/// Color del semáforo para un recurrente activo.
Color recurringColor(Recurring r, int warnDays) => switch (lightFor(r.daysLeft, warnDays)) {
  Light.green => kGreen,
  Light.yellow => kYellow,
  Light.red => kRed,
};

enum _Filter { all, income, expense }

class RecurringScreen extends StatefulWidget {
  const RecurringScreen({super.key});

  @override
  State<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends State<RecurringScreen> {
  _Filter _filter = _Filter.all;

  bool _matches(Recurring r) => switch (_filter) {
    _Filter.all => true,
    _Filter.income => r.isIncome,
    _Filter.expense => !r.isIncome,
  };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final allActive = state.activeRecurrings;
    final active = allActive.where(_matches).toList();
    final inactive = state.recurrings.where((r) => !r.active && _matches(r)).toList();

    return Scaffold(
      appBar: appBar(context, 'Recurrentes'),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 76),
        child: FloatingActionButton(
          tooltip: 'Nuevo recurrente',
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecurringFormScreen())),
          child: const Icon(Icons.add),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.only(top: 4, bottom: 120),
              children: [
                if (state.recurrings.isEmpty)
                  const EmptyState(
                    icon: Icons.event_repeat,
                    text:
                        'Programa lo que se repite: salario, servicios, suscripciones...\n'
                        'Tú lo autorizas cuando ocurre.',
                  )
                else if (active.isEmpty && inactive.isEmpty)
                  const EmptyState(icon: Icons.filter_alt_off_outlined, text: 'No hay recurrentes de este tipo.'),
                for (final r in active)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: RecurringCard(recurring: r),
                  ),
                if (inactive.isNotEmpty) ...[
                  const SectionTitle('Finalizados o pausados'),
                  for (final r in inactive)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: RecurringCard(recurring: r),
                    ),
                ],
              ],
            ),
            // Filtro inferior: Todos / Ingresos / Gastos.
            Positioned(
              left: 16,
              right: 16,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: AppColors.border),
                  boxShadow: kSoftShadow,
                ),
                child: Row(
                  children: [
                    for (final f in _Filter.values)
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _filter = f),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _filter == f ? AppColors.primary : Colors.transparent,
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Text(
                              switch (f) {
                                _Filter.all => 'Todos',
                                _Filter.income => 'Ingresos',
                                _Filter.expense => 'Gastos',
                              },
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: _filter == f ? Colors.white : AppColors.text,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignedAmount extends StatelessWidget {
  const _SignedAmount(this.r, {this.size = 15});
  final Recurring r;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Text(
      '${r.isIncome ? '+' : '−'}${formatMoney(r.amount, r.currency)}',
      style: TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: size,
        color: r.isIncome ? AppColors.primary : AppColors.danger,
      ),
    );
  }
}

/// Texto del vencimiento coloreado con el semáforo.
class _DueText extends StatelessWidget {
  const _DueText(this.r);
  final Recurring r;

  @override
  Widget build(BuildContext context) {
    final warn = context.read<AppState>().settings.warnDays;
    if (!r.active) return Text('Inactivo', style: TextStyle(fontSize: 12, color: AppColors.textMuted));
    final days = r.daysLeft;
    final color = recurringColor(r, warn);
    return Text(
      days > 7 ? fmtDate.format(r.nextDue) : relativeDue(days),
      style: TextStyle(
        fontSize: 12,
        fontWeight: days <= warn ? FontWeight.w700 : FontWeight.w500,
        color: days > warn ? AppColors.textMuted : color,
      ),
    );
  }
}

/// Fila compacta para listas (Inicio): ícono, nombre, categoría, monto y vencimiento.
class RecurringRow extends StatelessWidget {
  const RecurringRow({super.key, required this.recurring});
  final Recurring recurring;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final r = recurring;
    final cat = state.category(r.categoryId);
    return InkWell(
      onTap: () => showRecurringActions(context, r),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            CategoryAvatar(
              category: cat,
              filled: true,
              size: 44,
              fallback: r.isIncome ? Icons.south_west_rounded : Icons.event_repeat,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    cat?.name ?? (r.isIncome ? 'Ingreso' : 'Gasto'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [_SignedAmount(r), const SizedBox(height: 2), _DueText(r)],
            ),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta completa para la pantalla de recurrentes.
class RecurringCard extends StatelessWidget {
  const RecurringCard({super.key, required this.recurring});
  final Recurring recurring;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final r = recurring;
    final cat = state.category(r.categoryId);
    final warn = state.settings.warnDays;
    final source = r.cardId != null ? state.card(r.cardId)?.name : state.account(r.accountId)?.name;
    final light = r.active ? lightFor(r.daysLeft, warn) : null;

    return SoftCard(
      onTap: () => showRecurringActions(context, r),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  r.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
              if (light != null)
                Icon(
                  switch (light) {
                    Light.red => Icons.warning_rounded,
                    Light.yellow => Icons.history_toggle_off_rounded,
                    Light.green => Icons.schedule_rounded,
                  },
                  size: 22,
                  color: recurringColor(r, warn),
                )
              else
                Pill('Inactivo', color: AppColors.textMuted),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              CategoryAvatar(
                category: cat,
                filled: true,
                size: 46,
                badge: Icons.autorenew_rounded,
                fallback: r.isIncome ? Icons.south_west_rounded : Icons.event_repeat,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cat?.name ?? (r.isIncome ? 'Ingreso' : 'Gasto'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                    const SizedBox(height: 2),
                    Text(r.frequency.label, style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [_SignedAmount(r, size: 16), const SizedBox(height: 2), _DueText(r)],
              ),
            ],
          ),
          if (source != null || r.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (source != null) ...[
                  Icon(
                    r.cardId != null ? Icons.credit_card : Icons.account_balance_wallet_outlined,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(source, style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ],
                if (r.note.isNotEmpty) ...[
                  if (source != null) const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '"${r.note}"',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.textMuted),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Acciones de un recurrente: autorizar, saltar, editar, eliminar.
Future<void> showRecurringActions(BuildContext context, Recurring r) async {
  final state = context.read<AppState>();
  final cat = state.category(r.categoryId);
  final action = await showModalBottomSheet<String>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CategoryAvatar(
                  category: cat,
                  filled: true,
                  size: 50,
                  fallback: r.isIncome ? Icons.south_west_rounded : Icons.event_repeat,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
                      Text(
                        '${r.isIncome ? 'Ingreso' : 'Gasto'} · ${r.frequency.label}',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _SignedAmount(r),
                    const SizedBox(height: 4),
                    if (r.active) Semaphore(days: r.daysLeft, warnDays: state.settings.warnDays, compact: true),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (r.active) ...[
              PrimaryButton(
                label: r.isIncome ? 'Autorizar ingreso' : 'Autorizar pago',
                icon: Icons.task_alt,
                onPressed: () => Navigator.pop(c, 'pay'),
              ),
              const SizedBox(height: 10),
            ],
            GroupCard(
              margin: EdgeInsets.zero,
              children: [
                if (r.active)
                  ListTile(
                    leading: const Icon(Icons.skip_next_outlined),
                    title: const Text('Saltar este período'),
                    subtitle: Text(
                      'Pasa al siguiente vencimiento sin registrar ${r.isIncome ? 'el ingreso' : 'el gasto'}',
                    ),
                    onTap: () => Navigator.pop(c, 'skip'),
                  ),
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Editar'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(c, 'edit'),
                ),
                ListTile(
                  leading: Icon(Icons.delete_outline, color: AppColors.danger),
                  title: Text('Eliminar', style: TextStyle(color: AppColors.danger)),
                  onTap: () => Navigator.pop(c, 'delete'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (!context.mounted || action == null) return;
  switch (action) {
    case 'pay':
      await Navigator.push(context, MaterialPageRoute(builder: (_) => MovementFormScreen(recurring: r)));
    case 'skip':
      final go = await confirmDialog(
        context,
        'Saltar período',
        'El vencimiento pasará de ${fmtDate.format(r.nextDue)} a '
            '${fmtDate.format(nextDue(r.frequency, r.nextDue, r.dayOfMonth))}.',
        ok: 'Saltar',
      );
      if (go && context.mounted) await runSafe(context, () => state.skipRecurring(r));
    case 'edit':
      await Navigator.push(context, MaterialPageRoute(builder: (_) => RecurringFormScreen(recurring: r)));
    case 'delete':
      final go = await confirmDialog(
        context,
        'Eliminar recurrente',
        '¿Eliminar "${r.name}"? Los movimientos ya registrados se conservan.',
      );
      if (go && context.mounted) await runSafe(context, () => state.deleteRecurring(r.id!));
  }
}

class RecurringFormScreen extends StatefulWidget {
  const RecurringFormScreen({super.key, this.recurring});
  final Recurring? recurring;

  @override
  State<RecurringFormScreen> createState() => _RecurringFormScreenState();
}

class _RecurringFormScreenState extends State<RecurringFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late Frequency _frequency;
  late DateTime _nextDue;
  DateTime? _endDate;
  CategoryKind _kind = CategoryKind.expense;
  Segment? _segment;
  bool _useCard = false;
  int? _accountId;
  int? _cardId;
  int? _categoryId;
  Currency _cardCurrency = Currency.nio;
  bool _active = true;

  bool get _editing => widget.recurring != null;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final r = widget.recurring;
    _name = TextEditingController(text: r?.name ?? '');
    _amount = TextEditingController(text: r == null ? '' : centsToInput(r.amount));
    _note = TextEditingController(text: r?.note ?? '');
    _frequency = r?.frequency ?? Frequency.monthly;
    _nextDue = r?.nextDue ?? dateOnly(DateTime.now());
    _endDate = r?.endDate;
    _kind = r?.kind ?? CategoryKind.expense;
    _useCard = r?.cardId != null;
    _accountId = r?.accountId ?? state.accounts.firstOrNull?.id;
    _cardId = r?.cardId ?? state.cards.firstOrNull?.id;
    _categoryId = r?.categoryId;
    _segment = r?.segment;
    _cardCurrency = r?.currency ?? Currency.nio;
    _active = r?.active ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  bool get _isIncome => _kind == CategoryKind.income;

  /// Los ingresos siempre entran a una cuenta, nunca a una tarjeta.
  bool get _cardSelected => _useCard && !_isIncome;

  Currency get _currency {
    if (_cardSelected) return _cardCurrency;
    return context.read<AppState>().account(_accountId)?.currency ?? Currency.nio;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_cardSelected ? _cardId == null : _accountId == null) {
      return showSnack(context, _cardSelected ? 'Primero agrega una tarjeta' : 'Primero agrega una cuenta');
    }
    final due = alignStart(_frequency, _nextDue);
    // Conserva el día original (ej. 31) si el vencimiento no cambió y quedó
    // ajustado a un mes corto.
    final old = widget.recurring;
    final day = old != null && dateOnly(old.nextDue) == due ? old.dayOfMonth : due.day;
    final r = Recurring(
      id: widget.recurring?.id,
      name: _name.text.trim(),
      kind: _kind,
      amount: parseCents(_amount.text)!,
      currency: _currency,
      categoryId: _categoryId,
      accountId: _cardSelected ? null : _accountId,
      cardId: _cardSelected ? _cardId : null,
      frequency: _frequency,
      dayOfMonth: day,
      nextDue: due,
      endDate: _endDate,
      active: _active,
      note: _note.text.trim(),
      segment: _isIncome ? null : _segment,
    );
    final ok = await runSafe(context, () => context.read<AppState>().saveRecurring(r));
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    const gap = SizedBox(height: 18);
    final categories = state.categoriesOf(_kind);

    return Scaffold(
      appBar: appBar(context, _editing ? 'Editar recurrente' : 'Nuevo recurrente'),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            TextFormField(
              controller: _name,
              decoration: InputDecoration(
                labelText: 'Nombre',
                hintText: _isIncome ? 'Ej.: Salario, Alquiler cobrado' : 'Ej.: Internet, Netflix, Luz',
              ),
              textCapitalization: TextCapitalization.sentences,
              validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe un nombre' : null,
            ),
            gap,
            OptionTiles<CategoryKind>(
              label: 'Tipo',
              value: _kind,
              onChanged: (k) => setState(() {
                _kind = k;
                // La categoría elegida puede no ser del nuevo tipo.
                if (context.read<AppState>().category(_categoryId)?.kind != k) _categoryId = null;
              }),
              items: const [
                OptionItem(
                  value: CategoryKind.expense,
                  label: 'Gasto',
                  icon: Icons.north_east_rounded,
                  caption: 'Sale dinero',
                ),
                OptionItem(
                  value: CategoryKind.income,
                  label: 'Ingreso',
                  icon: Icons.south_west_rounded,
                  caption: 'Entra dinero',
                ),
              ],
            ),
            gap,
            if (!_isIncome) ...[
              OptionTiles<bool>(
                label: 'Se paga con',
                value: _useCard,
                onChanged: (v) => setState(() => _useCard = v),
                items: const [
                  OptionItem(
                    value: false,
                    label: 'Cuenta',
                    icon: Icons.account_balance_wallet_outlined,
                    caption: 'Débito',
                  ),
                  OptionItem(value: true, label: 'Tarjeta', icon: Icons.credit_card, caption: 'Crédito'),
                ],
              ),
              gap,
            ],
            if (_cardSelected) ...[
              if (state.cards.isEmpty)
                const Text('No tienes tarjetas registradas.')
              else
                DropdownButtonFormField<int>(
                  initialValue: _cardId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Tarjeta'),
                  items: [for (final c in state.cards) DropdownMenuItem(value: c.id, child: Text(c.displayName))],
                  onChanged: (v) => setState(() => _cardId = v),
                ),
              gap,
              OptionTiles<Currency>(
                label: 'Moneda',
                value: _cardCurrency,
                onChanged: (v) => setState(() => _cardCurrency = v),
                items: [for (final c in Currency.values) OptionItem(value: c, label: c.symbol, caption: c.label)],
              ),
            ] else if (state.accounts.isEmpty)
              const Text('No tienes cuentas registradas.')
            else
              DropdownButtonFormField<int>(
                initialValue: _accountId,
                isExpanded: true,
                decoration: InputDecoration(labelText: _isIncome ? 'Cuenta que recibe' : 'Cuenta'),
                items: [
                  for (final a in state.accounts)
                    DropdownMenuItem(value: a.id, child: Text('${a.name} (${a.currency.symbol})')),
                ],
                onChanged: (v) => setState(() => _accountId = v),
              ),
            gap,
            AmountField(controller: _amount, currency: _currency, label: 'Monto estimado'),
            gap,
            DropdownButtonFormField<int>(
              key: ValueKey('cat-$_kind'),
              initialValue: categories.any((c) => c.id == _categoryId) ? _categoryId : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Categoría'),
              items: [
                for (final c in categories)
                  DropdownMenuItem(
                    value: c.id,
                    child: Row(
                      children: [
                        CategoryAvatar(category: c, size: 28),
                        const SizedBox(width: 12),
                        Expanded(child: Text(c.name, overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                  ),
              ],
              validator: (v) => v == null ? 'Selecciona una categoría' : null,
              onChanged: (v) => setState(() => _categoryId = v),
            ),
            gap,
            if (!_isIncome) ...[SegmentPicker(value: _segment, onChanged: (s) => setState(() => _segment = s)), gap],
            const FieldLabel('Se repite'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in Frequency.values)
                  ChoiceChip(
                    label: Text(f.label),
                    selected: _frequency == f,
                    onSelected: (_) => setState(() => _frequency = f),
                  ),
              ],
            ),
            gap,
            DateTimeField(
              value: _nextDue,
              withTime: false,
              label: _editing ? 'Próximo vencimiento' : 'Primer vencimiento',
              onChanged: (d) => setState(() => _nextDue = d),
            ),
            if (_frequency == Frequency.biweekly && _nextDue.day != 1 && _nextDue.day != 16)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 4),
                child: Text(
                  'Quincenal usa los días 1 y 16. Se ajustará al ${fmtDate.format(alignStart(_frequency, _nextDue))}.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ),
            gap,
            if (_endDate == null)
              OutlinedButton.icon(
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _nextDue.add(const Duration(days: 365)),
                    firstDate: _nextDue,
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setState(() => _endDate = d);
                },
                icon: const Icon(Icons.event),
                label: const Text('Agregar fecha de fin (opcional)'),
              )
            else
              Align(
                alignment: Alignment.centerLeft,
                child: InputChip(
                  label: Text('Termina: ${fmtDate.format(_endDate!)}'),
                  onDeleted: () => setState(() => _endDate = null),
                ),
              ),
            if (_editing) ...[
              gap,
              SoftCard(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: SwitchListTile(
                  title: const Text('Activo'),
                  subtitle: const Text('Desactívalo para pausarlo sin borrarlo'),
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                ),
              ),
            ],
            gap,
            TextFormField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Nota (opcional)'),
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 28),
            PrimaryButton(label: 'Guardar', onPressed: _save),
          ],
        ),
      ),
    );
  }
}
