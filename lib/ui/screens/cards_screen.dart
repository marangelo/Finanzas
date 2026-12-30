import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/design.dart';
import 'home_shell.dart';
import 'movement_form_screen.dart';
import 'movement_list.dart';

class CardsScreen extends StatelessWidget {
  const CardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: kNavBarSpace),
        children: [
          PageHeader(
            title: 'Tarjetas',
            subtitle: state.cards.isEmpty
                ? 'Tus tarjetas de crédito.'
                : 'Deuda total: ${formatMoney(state.totalCardsDebtNio, Currency.nio)}',
            actions: [
              IconButton.filled(
                tooltip: 'Nueva tarjeta',
                style: IconButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: AppColors.onPrimary),
                icon: const Icon(Icons.add),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CardFormScreen())),
              ),
            ],
          ),
          if (state.cards.isEmpty)
            const EmptyState(
              icon: Icons.credit_card_outlined,
              text: 'Agrega tus tarjetas con su límite, fecha de corte y saldos actuales.',
            )
          else
            for (final c in state.cards)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                // La tarjeta viaja de la lista a su detalle.
                child: Hero(
                  tag: 'card-${c.id}',
                  child: CreditCardWidget(
                    card: c,
                    onTap: () =>
                        Navigator.push(context, MaterialPageRoute(builder: (_) => CardDetailScreen(cardId: c.id!))),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class CreditCardWidget extends StatelessWidget {
  const CreditCardWidget({super.key, required this.card, this.onTap});
  final CreditCard card;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final base = Color(card.color);
    final dark = Color.lerp(base, Colors.black, 0.22)!;
    const white = Colors.white;
    final dim = white.withValues(alpha: 0.75);
    final usageColor = card.usage >= 0.9 ? kRed : (card.usage >= 0.7 ? kYellow : white);

    return Material(
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [base, dark], begin: Alignment.topLeft, end: Alignment.bottomRight),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          card.name,
                          style: const TextStyle(color: white, fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                        if (card.bank.isNotEmpty) Text(card.bank, style: TextStyle(color: dim)),
                      ],
                    ),
                  ),
                  if (card.lastDigits.isNotEmpty)
                    Text('•••• ${card.lastDigits}', style: const TextStyle(color: white, letterSpacing: 1.5)),
                ],
              ),
              const SizedBox(height: 16),
              Text('Total adeudado (C\$)', style: TextStyle(color: dim, fontSize: 12)),
              Text(
                formatMoney(card.totalDebtNio, Currency.nio),
                style: const TextStyle(color: white, fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _mini('Saldo C\$', formatMoney(card.balanceNio, Currency.nio), dim)),
                  Expanded(child: _mini('Saldo US\$', formatMoney(card.balanceUsd, Currency.usd), dim)),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: card.usage,
                  minHeight: 6,
                  backgroundColor: white.withValues(alpha: 0.25),
                  color: usageColor,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Disponible ${formatMoney(card.availableUsd, Currency.usd)}',
                      style: TextStyle(color: dim, fontSize: 12),
                    ),
                  ),
                  Text(
                    'Límite ${formatMoney(card.limitUsd, Currency.usd)}',
                    style: TextStyle(color: dim, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Corte: ${fmtDateShort.format(card.nextCut)}  ·  Pagar antes de: ${fmtDateShort.format(card.nextDue)}',
                style: TextStyle(color: dim, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mini(String label, String value, Color dim) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(color: dim, fontSize: 12)),
      Text(
        value,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      ),
    ],
  );
}

class CardDetailScreen extends StatelessWidget {
  const CardDetailScreen({super.key, required this.cardId});
  final int cardId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final card = state.card(cardId);
    if (card == null) return const Scaffold(body: SizedBox.shrink());
    return Scaffold(
      appBar: appBar(
        context,
        card.name,
        actions: [
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CardFormScreen(card: card))),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MovementFormScreen(type: MovementType.expense, cardId: cardId),
          ),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Gasto', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: MovementList(
        cardId: cardId,
        header: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Hero(
                tag: 'card-$cardId',
                child: CreditCardWidget(card: card),
              ),
              const SizedBox(height: 4),
              const Padding(padding: EdgeInsets.fromLTRB(4, 20, 0, 10), child: FieldLabel('Pagar tarjeta')),
              Row(
                children: [
                  Expanded(
                    child: _PayButton(card: card, currency: Currency.nio),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PayButton(card: card, currency: Currency.usd),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GroupCard(
                margin: EdgeInsets.zero,
                children: [
                  ListTile(
                    leading: const _InfoIcon(Icons.currency_exchange),
                    title: const Text('Tipo de cambio'),
                    subtitle: Text('C\$ ${formatRate(card.rate)} por US\$1'),
                    trailing: const Icon(Icons.edit_outlined, size: 20),
                    onTap: () => _editRate(context, card),
                  ),
                  ListTile(
                    leading: const _InfoIcon(Icons.content_cut),
                    title: const Text('Fecha de corte'),
                    subtitle: Text('Día ${card.cutDay} de cada mes'),
                    trailing: Pill(fmtDateShort.format(card.nextCut)),
                  ),
                  ListTile(
                    leading: const _InfoIcon(Icons.event_busy_outlined),
                    title: const Text('Fecha límite de pago'),
                    subtitle: Text('Día ${card.dueDay} de cada mes'),
                    trailing: Pill(fmtDateShort.format(card.nextDue), color: AppColors.text),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editRate(BuildContext context, CreditCard card) async {
    final rate = await showRateDialog(
      context,
      title: 'Tipo de cambio',
      initial: card.rate,
      message: 'Valor que cobra el banco de esta tarjeta por cada dólar.',
    );
    if (rate == null || !context.mounted) return;
    await runSafe(context, () => context.read<AppState>().updateCardRate(card.id!, rate));
  }
}

class _PayButton extends StatelessWidget {
  const _PayButton({required this.card, required this.currency});
  final CreditCard card;
  final Currency currency;

  @override
  Widget build(BuildContext context) {
    final debt = card.balanceOf(currency);
    return SoftCard(
      padding: const EdgeInsets.all(16),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MovementFormScreen(
            type: MovementType.cardPayment,
            cardId: card.id,
            cardBucket: currency,
            accountId: context.read<AppState>().accounts.where((a) => a.currency == currency).firstOrNull?.id,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Saldo ${currency.symbol}', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
              const Spacer(),
              Icon(Icons.arrow_forward, size: 18, color: AppColors.primary),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(formatMoney(debt, currency), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: debt > 0 ? AppColors.primary : AppColors.tint,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              'Pagar ${currency.symbol}',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w700, color: debt > 0 ? AppColors.onPrimary : AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoIcon extends StatelessWidget {
  const _InfoIcon(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: AppColors.tint, borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, color: AppColors.primary, size: 20),
    );
  }
}

class CardFormScreen extends StatefulWidget {
  const CardFormScreen({super.key, this.card});
  final CreditCard? card;

  @override
  State<CardFormScreen> createState() => _CardFormScreenState();
}

class _CardFormScreenState extends State<CardFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _bank;
  late final TextEditingController _digits;
  late final TextEditingController _limit;
  late final TextEditingController _rate;
  late final TextEditingController _balNio;
  late final TextEditingController _balUsd;
  late int _cutDay;
  late int _dueDay;
  late int _color;

  bool get _editing => widget.card != null;

  @override
  void initState() {
    super.initState();
    final c = widget.card;
    final defaultRate = context.read<AppState>().settings.defaultRate;
    _name = TextEditingController(text: c?.name ?? '');
    _bank = TextEditingController(text: c?.bank ?? '');
    _digits = TextEditingController(text: c?.lastDigits ?? '');
    _limit = TextEditingController(text: c == null ? '' : centsToInput(c.limitUsd));
    _rate = TextEditingController(text: (c?.rate ?? defaultRate).toString());
    _balNio = TextEditingController(text: centsToInput(c?.balanceNio ?? 0));
    _balUsd = TextEditingController(text: centsToInput(c?.balanceUsd ?? 0));
    _cutDay = c?.cutDay ?? 15;
    _dueDay = c?.dueDay ?? 5;
    _color = c?.color ?? 0xFF1F2933;
  }

  @override
  void dispose() {
    for (final c in [_name, _bank, _digits, _limit, _rate, _balNio, _balUsd]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final card = CreditCard(
      id: widget.card?.id,
      name: _name.text.trim(),
      bank: _bank.text.trim(),
      lastDigits: _digits.text.trim(),
      limitUsd: parseCents(_limit.text)!,
      cutDay: _cutDay,
      dueDay: _dueDay,
      rate: parseRate(_rate.text)!,
      balanceNio: parseCents(_balNio.text) ?? 0,
      balanceUsd: parseCents(_balUsd.text) ?? 0,
      color: _color,
    );
    final ok = await runSafe(context, () => context.read<AppState>().saveCard(card));
    if (ok && mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final go = await confirmDialog(context, 'Eliminar tarjeta', '¿Eliminar "${widget.card!.name}"?');
    if (!go || !mounted) return;
    final ok = await runSafe(context, () => context.read<AppState>().deleteCard(widget.card!.id!));
    if (ok && mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Widget _dayPicker(String label, int value, ValueChanged<int> onChanged) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      menuMaxHeight: 320,
      items: [for (var d = 1; d <= 31; d++) DropdownMenuItem(value: d, child: Text('Día $d'))],
      onChanged: (v) => onChanged(v ?? value),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 18);
    return Scaffold(
      appBar: appBar(
        context,
        _editing ? 'Editar tarjeta' : 'Nueva tarjeta',
        actions: [
          if (_editing) IconButton(tooltip: 'Eliminar', icon: const Icon(Icons.delete_outline), onPressed: _delete),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nombre', hintText: 'Ej.: Visa Oro'),
              textCapitalization: TextCapitalization.words,
              validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe un nombre' : null,
            ),
            gap,
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _bank,
                    decoration: const InputDecoration(labelText: 'Banco'),
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _digits,
                    decoration: const InputDecoration(labelText: 'Últimos 4', counterText: ''),
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ),
              ],
            ),
            gap,
            AmountField(controller: _limit, currency: Currency.usd, label: 'Límite de crédito'),
            gap,
            Row(
              children: [
                Expanded(child: _dayPicker('Fecha de corte', _cutDay, (v) => setState(() => _cutDay = v))),
                const SizedBox(width: 12),
                Expanded(child: _dayPicker('Fecha límite de pago', _dueDay, (v) => setState(() => _dueDay = v))),
              ],
            ),
            gap,
            TextFormField(
              controller: _rate,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              decoration: InputDecoration(
                labelText: 'Tipo de cambio del banco',
                prefixText: r'C$ ',
                helperText: 'Oficial BCN 2026: ${formatRate(kDefaultExchangeRate)}. Pon el que cobra tu banco.',
              ),
              validator: (v) => parseRate(v ?? '') == null ? 'Tipo de cambio inválido' : null,
            ),
            gap,
            FieldLabel(_editing ? 'Saldos actuales (ajuste manual)' : 'Saldos actuales que debes'),
            Row(
              children: [
                Expanded(
                  child: AmountField(
                    controller: _balNio,
                    currency: Currency.nio,
                    label: 'Saldo C\$',
                    allowZero: true,
                    allowNegative: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AmountField(
                    controller: _balUsd,
                    currency: Currency.usd,
                    label: 'Saldo US\$',
                    allowZero: true,
                    allowNegative: true,
                  ),
                ),
              ],
            ),
            if (_editing)
              Padding(
                padding: EdgeInsets.only(top: 6, left: 4),
                child: Text(
                  'Los saldos se actualizan solos con gastos y pagos. Cámbialos solo para cuadrar con el estado de cuenta.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ),
            gap,
            const FieldLabel('Color'),
            ColorPicker(value: _color, onChanged: (c) => setState(() => _color = c)),
            const SizedBox(height: 28),
            PrimaryButton(label: 'Guardar', onPressed: _save),
          ],
        ),
      ),
    );
  }
}
