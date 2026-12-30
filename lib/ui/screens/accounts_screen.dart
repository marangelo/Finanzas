import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/design.dart';
import 'home_shell.dart';
import 'movement_form_screen.dart';
import 'movement_list.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: kNavBarSpace),
        children: [
          PageHeader(
            title: 'Cuentas',
            subtitle: 'Tu dinero disponible en cada cuenta.',
            actions: [
              IconButton(
                tooltip: 'Transferir',
                icon: const Icon(Icons.swap_horiz),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MovementFormScreen(type: MovementType.transfer)),
                ),
              ),
              IconButton.filled(
                tooltip: 'Nueva cuenta',
                style: IconButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: AppColors.onPrimary),
                icon: const Icon(Icons.add),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountFormScreen())),
              ),
            ],
          ),
          if (state.accounts.isEmpty)
            const EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              text: 'Agrega tus cuentas (Ahorro, Planilla...) con su saldo actual.',
            )
          else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: SoftCard(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Row(
                  children: [
                    _Total(label: 'Total C\$', value: formatMoney(state.totalAccounts(Currency.nio), Currency.nio)),
                    Container(width: 1, height: 40, color: AppColors.border),
                    _Total(label: 'Total US\$', value: formatMoney(state.totalAccounts(Currency.usd), Currency.usd)),
                  ],
                ),
              ),
            ),
            const SectionTitle('Mis cuentas'),
            for (final a in state.accounts)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: _AccountCard(account: a),
              ),
          ],
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.account});
  final Account account;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.onSurface(Color(account.color));
    return SoftCard(
      padding: const EdgeInsets.all(14),
      onTap: () =>
          Navigator.push(context, MaterialPageRoute(builder: (_) => AccountDetailScreen(accountId: account.id!))),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16)),
            child: Icon(Icons.account_balance, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(account.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 2),
                Text(
                  [if (account.bank.isNotEmpty) account.bank, account.currency.label].join(' · '),
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              ],
            ),
          ),
          Text(
            formatMoney(account.balance, account.currency),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: account.balance < 0 ? AppColors.danger : AppColors.text,
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

class AccountDetailScreen extends StatelessWidget {
  const AccountDetailScreen({super.key, required this.accountId});
  final int accountId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final account = state.account(accountId);
    if (account == null) return const Scaffold(body: SizedBox.shrink());

    return Scaffold(
      appBar: appBar(
        context,
        account.name,
        actions: [
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => AccountFormScreen(account: account))),
          ),
        ],
      ),
      body: MovementList(
        accountId: accountId,
        header: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Column(
            children: [
              SoftCard(
                gradient: kTintGradient,
                border: false,
                radius: 26,
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Pill(
                      [if (account.bank.isNotEmpty) account.bank, account.currency.label].join(' · '),
                      color: AppColors.text,
                      background: AppColors.surface,
                      icon: Icons.account_balance,
                    ),
                    const SizedBox(height: 14),
                    const Text('Saldo disponible', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatMoney(account.balance, account.currency),
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: account.balance < 0 ? AppColors.danger : AppColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SoftCard(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                child: Row(
                  children: [
                    _ActionButton(
                      icon: Icons.south_west_rounded,
                      label: 'Ingreso',
                      onTap: () => _open(context, MovementType.income),
                    ),
                    _ActionButton(
                      icon: Icons.shopping_bag_outlined,
                      label: 'Gasto',
                      onTap: () => _open(context, MovementType.expense),
                    ),
                    _ActionButton(
                      icon: Icons.swap_horiz_rounded,
                      label: 'Transferir',
                      onTap: () => _open(context, MovementType.transfer),
                    ),
                    _ActionButton(
                      icon: Icons.credit_score,
                      label: 'Pagar tarjeta',
                      onTap: () => _open(context, MovementType.cardPayment),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, MovementType type) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => MovementFormScreen(type: type, accountId: accountId),
    ),
  );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Icon(icon, color: AppColors.primary, size: 26),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AccountFormScreen extends StatefulWidget {
  const AccountFormScreen({super.key, this.account});
  final Account? account;

  @override
  State<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends State<AccountFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _bank;
  late final TextEditingController _balance;
  late Currency _currency;
  late int _color;

  bool get _editing => widget.account != null;

  @override
  void initState() {
    super.initState();
    final a = widget.account;
    _name = TextEditingController(text: a?.name ?? '');
    _bank = TextEditingController(text: a?.bank ?? '');
    _balance = TextEditingController(text: a == null ? '' : centsToInput(a.balance));
    _currency = a?.currency ?? Currency.nio;
    _color = a?.color ?? 0xFF1E88E5;
  }

  @override
  void dispose() {
    _name.dispose();
    _bank.dispose();
    _balance.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final a = Account(
      id: widget.account?.id,
      name: _name.text.trim(),
      bank: _bank.text.trim(),
      currency: _currency,
      balance: parseCents(_balance.text) ?? 0,
      color: _color,
    );
    final ok = await runSafe(context, () => context.read<AppState>().saveAccount(a));
    if (ok && mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final go = await confirmDialog(context, 'Eliminar cuenta', '¿Eliminar "${widget.account!.name}"?');
    if (!go || !mounted) return;
    final ok = await runSafe(context, () => context.read<AppState>().deleteAccount(widget.account!.id!));
    if (ok && mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 18);
    return Scaffold(
      appBar: appBar(
        context,
        _editing ? 'Editar cuenta' : 'Nueva cuenta',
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
              decoration: const InputDecoration(labelText: 'Nombre', hintText: 'Ej.: Ahorro, Planilla'),
              textCapitalization: TextCapitalization.sentences,
              validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe un nombre' : null,
            ),
            gap,
            TextFormField(
              controller: _bank,
              decoration: const InputDecoration(labelText: 'Banco (opcional)'),
              textCapitalization: TextCapitalization.words,
            ),
            gap,
            OptionTiles<Currency>(
              label: _editing ? 'Moneda (no se puede cambiar)' : 'Moneda',
              value: _currency,
              // No se cambia la moneda de una cuenta que ya tiene historial.
              onChanged: _editing ? null : (v) => setState(() => _currency = v),
              items: [for (final c in Currency.values) OptionItem(value: c, label: c.symbol, caption: c.label)],
            ),
            gap,
            AmountField(
              controller: _balance,
              currency: _currency,
              label: _editing ? 'Saldo actual (ajuste manual)' : 'Saldo inicial',
              allowZero: true,
              allowNegative: true,
            ),
            if (_editing)
              Padding(
                padding: EdgeInsets.only(top: 6, left: 4),
                child: Text(
                  'El saldo se actualiza solo con cada movimiento. Cámbialo aquí solo para cuadrar con el banco.',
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
