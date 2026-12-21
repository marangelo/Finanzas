import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/design.dart';

/// Abre el formulario para ver/editar un movimiento existente.
Future<void> openMovement(BuildContext context, Movement m) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => MovementFormScreen(existing: m)));

/// Menú para crear un movimiento nuevo.
Future<void> showNewMovementSheet(BuildContext context, {int? accountId, int? cardId}) async {
  Widget option(BuildContext c, MovementType t, IconData icon, String title, String caption) => SoftCard(
    onTap: () => Navigator.pop(c, t),
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(14)),
          child: Icon(icon, color: AppColors.primary),
        ),
        const SizedBox(height: 12),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        const SizedBox(height: 2),
        Text(caption, style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
      ],
    ),
  );
  final type = await showModalBottomSheet<MovementType>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 14),
              child: Text('Nuevo movimiento', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            ),
            Row(
              children: [
                Expanded(
                  child: option(c, MovementType.expense, Icons.shopping_bag_outlined, 'Gasto', 'Con cuenta o tarjeta'),
                ),
                const SizedBox(width: 12),
                Expanded(child: option(c, MovementType.income, Icons.south_west_rounded, 'Ingreso', 'Salario u otros')),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: option(c, MovementType.transfer, Icons.swap_horiz_rounded, 'Transferir', 'Entre tus cuentas'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: option(c, MovementType.cardPayment, Icons.credit_score, 'Pagar tarjeta', 'Desde una cuenta'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (type == null || !context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => MovementFormScreen(type: type, accountId: accountId, cardId: cardId),
    ),
  );
}

class MovementFormScreen extends StatefulWidget {
  const MovementFormScreen({
    super.key,
    this.type = MovementType.expense,
    this.existing,
    this.accountId,
    this.cardId,
    this.cardBucket,
    this.recurring,
  });

  final MovementType type;
  final Movement? existing;
  final int? accountId;
  final int? cardId;

  /// Para pagos de tarjeta: saldo (C$ o US$) que se va a pagar.
  final Currency? cardBucket;

  /// Si viene, el formulario autoriza este gasto recurrente.
  final Recurring? recurring;

  @override
  State<MovementFormScreen> createState() => _MovementFormScreenState();
}

class _MovementFormScreenState extends State<MovementFormScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _toAmount = TextEditingController();
  final _rate = TextEditingController();
  final _description = TextEditingController();

  late MovementType _type;
  bool _useCard = false; // gasto con tarjeta o con cuenta
  int? _accountId;
  int? _cardId;
  int? _toAccountId;
  int? _categoryId;
  Segment? _segment;
  Currency _cardCurrency = Currency.nio; // moneda del gasto con tarjeta / saldo a pagar
  DateTime _date = DateTime.now();
  bool _saving = false;

  AppState get _state => context.read<AppState>();

  @override
  void initState() {
    super.initState();
    final state = _state;
    final e = widget.existing;
    final r = widget.recurring;
    if (e != null) {
      _type = e.type;
      _accountId = e.accountId;
      _cardId = e.cardId;
      _toAccountId = e.toAccountId;
      _categoryId = e.categoryId;
      _segment = e.segment;
      _date = e.date;
      _amount.text = centsToInput(e.amount);
      _description.text = e.description;
      _useCard = e.type == MovementType.expense && e.cardId != null;
      if (e.type == MovementType.cardPayment) {
        _cardCurrency = e.toCurrency ?? e.currency;
      } else if (_useCard) {
        _cardCurrency = e.currency;
      }
      if (e.rate != null) _rate.text = e.rate!.toString();
      if (e.toAmount != null) _toAmount.text = centsToInput(e.toAmount!);
    } else if (r != null) {
      // Un recurrente de ingreso registra un ingreso; uno de gasto, un gasto.
      _type = r.isIncome ? MovementType.income : MovementType.expense;
      _accountId = r.accountId;
      _cardId = r.cardId;
      _useCard = !r.isIncome && r.cardId != null;
      _cardCurrency = r.currency;
      _categoryId = r.categoryId;
      _segment = r.segment;
      _amount.text = centsToInput(r.amount);
      _description.text = r.name;
    } else {
      _type = widget.type;
      _accountId = widget.accountId;
      _cardId = widget.cardId;
      _useCard = widget.cardId != null && widget.type == MovementType.expense;
      if (widget.cardBucket != null) _cardCurrency = widget.cardBucket!;
    }

    _accountId ??= state.accounts.firstOrNull?.id;
    _cardId ??= state.cards.firstOrNull?.id;
    if (_type == MovementType.transfer) {
      _toAccountId ??= state.accounts.where((a) => a.id != _accountId).firstOrNull?.id;
    }
    if (_rate.text.isEmpty) _rate.text = _defaultRate().toString();
  }

  @override
  void dispose() {
    _amount.dispose();
    _toAmount.dispose();
    _rate.dispose();
    _description.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ Cálculos
  Account? get _account => _state.account(_accountId);
  Account? get _toAccount => _state.account(_toAccountId);
  CreditCard? get _card => _state.card(_cardId);

  double _defaultRate() {
    if (_type == MovementType.cardPayment && _card != null) return _card!.rate;
    if (_type == MovementType.expense && _useCard && _card != null) return _card!.rate;
    return _state.settings.defaultRate;
  }

  /// Moneda en la que se escribe el monto principal.
  Currency get _currency {
    if (_type == MovementType.expense && _useCard) return _cardCurrency;
    return _account?.currency ?? Currency.nio;
  }

  /// Moneda de destino cuando hay conversión (transferencia o pago).
  Currency? get _targetCurrency => switch (_type) {
    MovementType.transfer => _toAccount?.currency,
    MovementType.cardPayment => _cardCurrency,
    _ => null,
  };

  bool get _needsRate => _targetCurrency != null && _targetCurrency != _currency;

  void _recalcTarget() {
    if (!_needsRate) return;
    final cents = parseCents(_amount.text);
    final rate = parseRate(_rate.text);
    if (cents == null || rate == null) return;
    _toAmount.text = centsToInput(convertCents(cents, _currency, _targetCurrency!, rate));
  }

  // ------------------------------------------------------------ Guardar
  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final amount = parseCents(_amount.text)!;
    double? rate;
    int? toAmount;
    Currency? toCurrency;

    switch (_type) {
      case MovementType.expense:
        if (_useCard ? _card == null : _account == null) {
          return showSnack(context, _useCard ? 'Primero agrega una tarjeta' : 'Primero agrega una cuenta');
        }
      case MovementType.income:
        if (_account == null) return showSnack(context, 'Primero agrega una cuenta');
      case MovementType.transfer:
        if (_account == null || _toAccount == null) return showSnack(context, 'Necesitas dos cuentas');
        if (_accountId == _toAccountId) return showSnack(context, 'La cuenta de origen y destino deben ser distintas');
        toCurrency = _toAccount!.currency;
      case MovementType.cardPayment:
        if (_account == null || _card == null) return showSnack(context, 'Necesitas una cuenta y una tarjeta');
        toCurrency = _cardCurrency;
    }

    if (toCurrency != null) {
      if (toCurrency != _currency) {
        rate = parseRate(_rate.text);
        toAmount = parseCents(_toAmount.text);
        if (rate == null || toAmount == null || toAmount <= 0) {
          return showSnack(context, 'Revisa el tipo de cambio y el monto convertido');
        }
      } else {
        toAmount = amount;
      }
    }

    // Aviso si el pago supera la deuda de ese saldo.
    if (_type == MovementType.cardPayment) {
      var debt = _card!.balanceOf(_cardCurrency);
      final e = widget.existing;
      if (e != null && e.cardId == _cardId && (e.toCurrency ?? e.currency) == _cardCurrency) {
        debt += e.toAmount ?? e.amount;
      }
      if (toAmount! > debt) {
        final go = await confirmDialog(
          context,
          'Pago mayor que la deuda',
          'La deuda en ${_cardCurrency.symbol} es ${formatMoney(debt, _cardCurrency)} y vas a pagar '
              '${formatMoney(toAmount, _cardCurrency)}. El saldo quedará a tu favor. ¿Continuar?',
          ok: 'Continuar',
        );
        if (!go) return;
      }
    }

    final isCardExpense = _type == MovementType.expense && _useCard;
    final usesCategory = _type == MovementType.expense || _type == MovementType.income;
    final m = Movement(
      id: widget.existing?.id,
      type: _type,
      amount: amount,
      currency: _currency,
      date: _date,
      categoryId: usesCategory ? _categoryId : null,
      description: _description.text.trim(),
      accountId: isCardExpense ? null : _accountId,
      cardId: (isCardExpense || _type == MovementType.cardPayment) ? _cardId : null,
      toAccountId: _type == MovementType.transfer ? _toAccountId : null,
      toAmount: toAmount,
      toCurrency: toCurrency,
      rate: rate,
      recurringId: widget.recurring?.id ?? widget.existing?.recurringId,
      segment: _type == MovementType.expense ? _segment : null,
    );

    if (!mounted) return;
    setState(() => _saving = true);
    final ok = await runSafe(context, () async {
      if (widget.recurring != null) {
        await _state.authorizeRecurring(widget.recurring!, m);
      } else if (widget.existing != null) {
        await _state.updateMovement(widget.existing!, m);
      } else {
        await _state.addMovement(m);
      }
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.pop(context, true);
  }

  Future<void> _delete() async {
    final go = await confirmDialog(
      context,
      'Eliminar movimiento',
      'Se eliminará el movimiento y se revertirá su efecto en los saldos.',
    );
    if (!go || !mounted) return;
    final ok = await runSafe(context, () => _state.deleteMovement(widget.existing!));
    if (ok && mounted) Navigator.pop(context, true);
  }

  // ------------------------------------------------------------ UI
  String get _title {
    if (widget.recurring != null) return widget.recurring!.isIncome ? 'Autorizar ingreso' : 'Autorizar pago';
    final prefix = widget.existing != null ? 'Editar' : 'Nuevo';
    return switch (_type) {
      MovementType.expense => '$prefix gasto',
      MovementType.income => '$prefix ingreso',
      MovementType.transfer => widget.existing != null ? 'Editar transferencia' : 'Nueva transferencia',
      MovementType.cardPayment => widget.existing != null ? 'Editar pago de tarjeta' : 'Pagar tarjeta',
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    const gap = SizedBox(height: 18);

    return Scaffold(
      appBar: appBar(
        context,
        _title,
        actions: [
          if (widget.existing != null)
            IconButton(tooltip: 'Eliminar', icon: const Icon(Icons.delete_outline), onPressed: _delete),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            if (widget.recurring != null) ...[
              SoftCard(
                gradient: kMintGradient,
                border: false,
                child: Row(
                  children: [
                    Icon(Icons.event_repeat, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.recurring!.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(
                            'Revisa el monto y la fecha antes de autorizar.',
                            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              gap,
            ],
            ..._sourceFields(state),
            gap,
            AmountField(
              controller: _amount,
              currency: _currency,
              label: _type == MovementType.cardPayment ? 'Monto que sale de la cuenta' : 'Monto',
              onChanged: (_) => setState(_recalcTarget),
            ),
            if (_type == MovementType.cardPayment && _card != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: ActionChip(
                  avatar: Icon(Icons.done_all, size: 18, color: AppColors.primary),
                  label: Text('Pagar todo: ${formatMoney(_card!.balanceOf(_cardCurrency), _cardCurrency)}'),
                  onPressed: _payAll,
                ),
              ),
            ],
            if (_needsRate) ...[
              gap,
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _rate,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Tipo de cambio', prefixText: r'C$ '),
                      onChanged: (_) => setState(_recalcTarget),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AmountField(
                      controller: _toAmount,
                      currency: _targetCurrency!,
                      label: _type == MovementType.cardPayment ? 'Abono a la tarjeta' : 'Monto que entra',
                    ),
                  ),
                ],
              ),
            ],
            gap,
            if (_type == MovementType.expense || _type == MovementType.income) ...[_categoryField(state), gap],
            if (_type == MovementType.expense) ...[
              SegmentPicker(value: _segment, onChanged: (s) => setState(() => _segment = s)),
              gap,
            ],
            DateTimeField(value: _date, onChanged: (d) => setState(() => _date = d)),
            gap,
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(labelText: 'Descripción (opcional)'),
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 28),
            PrimaryButton(
              label: widget.recurring != null ? 'Autorizar y registrar' : 'Guardar',
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }

  void _payAll() {
    final card = _card;
    if (card == null) return;
    final debt = card.balanceOf(_cardCurrency);
    if (_needsRate) {
      final rate = parseRate(_rate.text) ?? card.rate;
      _toAmount.text = centsToInput(debt);
      _amount.text = centsToInput(convertCents(debt, _cardCurrency, _currency, rate));
    } else {
      _amount.text = centsToInput(debt);
    }
    setState(() {});
  }

  List<Widget> _sourceFields(AppState state) {
    const gap = SizedBox(height: 18);
    switch (_type) {
      case MovementType.expense:
        return [
          OptionTiles<bool>(
            label: 'Pagado con',
            value: _useCard,
            onChanged: (v) => setState(() {
              _useCard = v;
              if (_useCard) _rate.text = _defaultRate().toString();
            }),
            items: const [
              OptionItem(
                value: false,
                label: 'Cuenta',
                icon: Icons.account_balance_wallet_outlined,
                caption: 'Débito / efectivo',
              ),
              OptionItem(value: true, label: 'Tarjeta', icon: Icons.credit_card, caption: 'Crédito'),
            ],
          ),
          gap,
          if (_useCard) ...[
            _cardField(state),
            gap,
            _currencySelector('Moneda del gasto'),
          ] else
            _accountField(state, label: 'Cuenta'),
        ];
      case MovementType.income:
        return [_accountField(state, label: 'Cuenta que recibe')];
      case MovementType.transfer:
        return [_accountField(state, label: 'Desde la cuenta'), gap, _toAccountField(state)];
      case MovementType.cardPayment:
        return [
          _cardField(state),
          gap,
          _currencySelector('Saldo a pagar', showDebt: true),
          gap,
          _accountField(state, label: 'Pagar desde la cuenta'),
        ];
    }
  }

  Widget _currencySelector(String label, {bool showDebt = false}) {
    final card = _card;
    return OptionTiles<Currency>(
      label: label,
      value: _cardCurrency,
      onChanged: (v) => setState(() {
        _cardCurrency = v;
        _recalcTarget();
      }),
      items: [
        for (final c in Currency.values)
          OptionItem(
            value: c,
            label: c.symbol,
            caption: showDebt && card != null ? 'Debe ${formatMoney(card.balanceOf(c), c)}' : c.label,
          ),
      ],
    );
  }

  Widget _accountField(AppState state, {required String label}) {
    if (state.accounts.isEmpty) {
      return const Text('No tienes cuentas. Agrega una en la pestaña Cuentas.');
    }
    return DropdownButtonFormField<int>(
      key: ValueKey('acc-$_accountId'),
      initialValue: _accountId,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final a in state.accounts)
          DropdownMenuItem(
            value: a.id,
            child: Text('${a.name}  (${formatMoney(a.balance, a.currency)})', overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) => setState(() {
        _accountId = v;
        if (_type == MovementType.transfer && _toAccountId == v) {
          _toAccountId = state.accounts.where((a) => a.id != v).firstOrNull?.id;
        }
        _recalcTarget();
      }),
    );
  }

  Widget _toAccountField(AppState state) {
    final options = state.accounts.where((a) => a.id != _accountId).toList();
    if (options.isEmpty) return const Text('Necesitas otra cuenta para transferir.');
    return DropdownButtonFormField<int>(
      key: ValueKey('to-$_toAccountId-$_accountId'),
      initialValue: options.any((a) => a.id == _toAccountId) ? _toAccountId : null,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Hacia la cuenta'),
      items: [
        for (final a in options)
          DropdownMenuItem(
            value: a.id,
            child: Text('${a.name}  (${a.currency.symbol})', overflow: TextOverflow.ellipsis),
          ),
      ],
      validator: (v) => v == null ? 'Selecciona la cuenta destino' : null,
      onChanged: (v) => setState(() {
        _toAccountId = v;
        _recalcTarget();
      }),
    );
  }

  Widget _cardField(AppState state) {
    if (state.cards.isEmpty) {
      return const Text('No tienes tarjetas. Agrega una en la pestaña Tarjetas.');
    }
    return DropdownButtonFormField<int>(
      key: ValueKey('card-$_cardId'),
      initialValue: _cardId,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Tarjeta'),
      items: [
        for (final c in state.cards)
          DropdownMenuItem(
            value: c.id,
            child: Text(c.displayName, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) => setState(() {
        _cardId = v;
        _rate.text = _defaultRate().toString();
        _recalcTarget();
      }),
    );
  }

  Widget _categoryField(AppState state) {
    final kind = _type == MovementType.income ? CategoryKind.income : CategoryKind.expense;
    final options = state.categoriesOf(kind);
    return DropdownButtonFormField<int>(
      key: ValueKey('cat-$kind'),
      initialValue: options.any((c) => c.id == _categoryId) ? _categoryId : null,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Categoría'),
      items: [
        for (final c in options)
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
    );
  }
}
