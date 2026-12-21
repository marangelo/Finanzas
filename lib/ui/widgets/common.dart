import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/category_icons.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../theme.dart';

/// Insignia del semáforo: píldora suave con punto de color y los días.
class Semaphore extends StatelessWidget {
  const Semaphore({super.key, required this.days, required this.warnDays, this.compact = false});

  final int days;
  final int warnDays;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = switch (lightFor(days, warnDays)) {
      Light.green => kGreen,
      Light.yellow => kYellow,
      Light.red => kRed,
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 12, vertical: 5),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(100)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            compact ? (days < 0 ? '${-days} d vencido' : (days == 0 ? 'Hoy' : '$days d')) : daysText(days),
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

/// Ícono de categoría. Por defecto en un cuadro redondeado con fondo suave;
/// con [filled] es un círculo de color sólido con el ícono en blanco.
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({
    super.key,
    this.category,
    this.fallback = Icons.swap_horiz,
    this.size = 44,
    this.filled = false,
    this.badge,
    this.color,
  });

  final Category? category;
  final IconData fallback;
  final double size;
  final bool filled;

  /// Ícono pequeño en la esquina (ej. repetición en los recurrentes).
  final IconData? badge;

  /// Color cuando no hay categoría.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = category != null ? Color(category!.color) : (color ?? AppColors.primary);
    final icon = Icon(
      category != null ? categoryIcon(category!.icon) : fallback,
      color: filled ? Colors.white : c,
      size: size * 0.5,
    );
    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: filled ? c : c.withValues(alpha: 0.12),
        shape: filled ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: filled ? null : BorderRadius.circular(size * 0.32),
      ),
      child: icon,
    );
    if (badge == null) return avatar;
    return SizedBox(
      width: size + 4,
      height: size + 4,
      child: Stack(
        children: [
          avatar,
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * 0.42,
              height: size * 0.42,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(badge, size: size * 0.28, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Título de sección ("Accesos rápidos", "Próximos pagos"...) con acción opcional.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.actionText, this.onAction});
  final String text;
  final Widget? trailing;
  final String? actionText;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 12, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          if (actionText != null)
            TextButton(
              onPressed: onAction,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [Text(actionText!), const SizedBox(width: 4), const Icon(Icons.arrow_forward, size: 16)],
              ),
            ),
          ?trailing,
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 32),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: AppColors.mint, shape: BoxShape.circle),
            child: Icon(icon, size: 34, color: AppColors.primary),
          ),
          const SizedBox(height: 14),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, height: 1.4),
          ),
        ],
      ),
    );
  }
}

/// Fila de un movimiento en las listas.
class MovementTile extends StatelessWidget {
  const MovementTile({
    super.key,
    required this.movement,
    this.onTap,
    this.perspectiveAccountId,
    this.cardView = false,
    this.showDate = true,
  });

  final Movement movement;
  final VoidCallback? onTap;

  /// Si la lista es de una cuenta, indica si la transferencia entra o sale.
  final int? perspectiveAccountId;

  /// En la vista de una tarjeta los pagos se muestran como abono.
  final bool cardView;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final m = movement;
    final category = state.category(m.categoryId);

    String title;
    String subtitle;
    int shownAmount = m.amount;
    Currency shownCurrency = m.currency;
    bool positive;
    IconData fallback = Icons.swap_horiz;

    switch (m.type) {
      case MovementType.expense:
        title = m.description.isNotEmpty ? m.description : (category?.name ?? 'Gasto');
        subtitle = m.cardId != null
            ? (state.card(m.cardId)?.name ?? 'Tarjeta')
            : (state.account(m.accountId)?.name ?? 'Cuenta');
        positive = false;
        fallback = Icons.shopping_bag_outlined;
      case MovementType.income:
        title = m.description.isNotEmpty ? m.description : (category?.name ?? 'Ingreso');
        subtitle = state.account(m.accountId)?.name ?? 'Cuenta';
        positive = true;
        fallback = Icons.south_west;
      case MovementType.transfer:
        final from = state.account(m.accountId)?.name ?? '?';
        final to = state.account(m.toAccountId)?.name ?? '?';
        title = m.description.isNotEmpty ? m.description : 'Transferencia';
        subtitle = '$from → $to';
        final incoming = perspectiveAccountId != null && perspectiveAccountId == m.toAccountId;
        positive = incoming;
        if (incoming) {
          shownAmount = m.toAmount ?? m.amount;
          shownCurrency = m.toCurrency ?? m.currency;
        }
      case MovementType.cardPayment:
        final card = state.card(m.cardId)?.name ?? 'Tarjeta';
        final bucket = (m.toCurrency ?? m.currency).symbol;
        title = 'Pago $card ($bucket)';
        subtitle = 'Desde ${state.account(m.accountId)?.name ?? '?'}';
        fallback = Icons.credit_score;
        positive = cardView;
        if (positive) {
          shownAmount = m.toAmount ?? m.amount;
          shownCurrency = m.toCurrency ?? m.currency;
        }
    }

    final color = positive ? incomeColor(context) : expenseColor(context);
    final dateText = showDate ? fmtDateTime.format(m.date) : fmtTime.format(m.date);

    return ListTile(
      onTap: onTap,
      leading: CategoryAvatar(category: category, fallback: fallback),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text('$subtitle · $dateText', maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Text(
        '${positive ? '+' : '−'} ${formatMoney(shownAmount, shownCurrency)}',
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Campo para montos con teclado numérico.
class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.controller,
    required this.currency,
    this.label = 'Monto',
    this.onChanged,
    this.allowZero = false,
    this.allowNegative = false,
  });

  final TextEditingController controller;
  final Currency currency;
  final String label;
  final ValueChanged<String>? onChanged;
  final bool allowZero;
  final bool allowNegative;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: true, signed: allowNegative),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(allowNegative ? r'[-0-9.,]' : r'[0-9.,]'))],
      decoration: InputDecoration(labelText: label, prefixText: '${currency.symbol} '),
      onChanged: onChanged,
      validator: (v) {
        final cents = parseCents(v ?? '');
        if (cents == null) return 'Escribe un monto válido';
        if (!allowNegative && cents < 0) return 'El monto no puede ser negativo';
        if (!allowZero && cents == 0) return 'El monto debe ser mayor a cero';
        return null;
      },
    );
  }
}

/// Selector de fecha y hora.
class DateTimeField extends StatelessWidget {
  const DateTimeField({super.key, required this.value, required this.onChanged, this.withTime = true, this.label});

  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final bool withTime;
  final String? label;

  Future<void> _pick(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: value,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !context.mounted) return;
    if (!withTime) {
      onChanged(DateTime(date.year, date.month, date.day));
      return;
    }
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(value));
    final t = time ?? TimeOfDay.fromDateTime(value);
    onChanged(DateTime(date.year, date.month, date.day, t.hour, t.minute));
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _pick(context),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label ?? (withTime ? 'Fecha y hora' : 'Fecha'),
          suffixIcon: const Icon(Icons.event),
        ),
        child: Text(withTime ? fmtDateTime.format(value) : fmtDate.format(value)),
      ),
    );
  }
}

/// Selector de color simple.
class ColorPicker extends StatelessWidget {
  const ColorPicker({super.key, required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final c in kPalette)
          GestureDetector(
            onTap: () => onChanged(c),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Color(c),
                shape: BoxShape.circle,
                border: Border.all(
                  color: c == value ? Theme.of(context).colorScheme.onSurface : Colors.transparent,
                  width: 3,
                ),
              ),
              child: c == value ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
            ),
          ),
      ],
    );
  }
}

Future<bool> confirmDialog(BuildContext context, String title, String message, {String ok = 'Eliminar'}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(ok)),
      ],
    ),
  );
  return result ?? false;
}

void showSnack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Ejecuta una acción mostrando el error (si lo hay) en un SnackBar.
Future<bool> runSafe(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    return true;
  } catch (e) {
    if (context.mounted) showSnack(context, e.toString());
    return false;
  }
}

/// Diálogo para editar un tipo de cambio. El controlador vive en el estado del
/// diálogo y se libera cuando termina la animación de cierre.
Future<double?> showRateDialog(
  BuildContext context, {
  required String title,
  required double initial,
  String? message,
}) {
  return showDialog<double>(
    context: context,
    builder: (_) => _RateDialog(title: title, initial: initial, message: message),
  );
}

class _RateDialog extends StatefulWidget {
  const _RateDialog({required this.title, required this.initial, this.message});
  final String title;
  final double initial;
  final String? message;

  @override
  State<_RateDialog> createState() => _RateDialogState();
}

class _RateDialogState extends State<_RateDialog> {
  late final TextEditingController _ctrl = TextEditingController(text: widget.initial.toString());
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() {
    final rate = parseRate(_ctrl.text);
    if (rate == null) {
      setState(() => _error = 'Escribe un tipo de cambio válido');
      return;
    }
    Navigator.pop(context, rate);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.message != null) ...[Text(widget.message!), const SizedBox(height: 12)],
          TextField(
            controller: _ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            decoration: InputDecoration(prefixText: r'C$ ', errorText: _error),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => setState(() {
              _ctrl.text = kDefaultExchangeRate.toString();
              _error = null;
            }),
            child: Text('Usar oficial BCN (${formatRate(kDefaultExchangeRate)})'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _save, child: const Text('Guardar')),
      ],
    );
  }
}

/// Selector de la regla 50/30/20 para un gasto. Tocar de nuevo la opción
/// elegida la quita (queda sin clasificar).
class SegmentPicker extends StatelessWidget {
  const SegmentPicker({super.key, required this.value, required this.onChanged, this.label = 'Regla 50/30/20'});
  final Segment? value;
  final ValueChanged<Segment?> onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[Text(label!, style: Theme.of(context).textTheme.labelLarge), const SizedBox(height: 8)],
        Row(
          children: [
            for (final s in Segment.values) ...[
              if (s != Segment.values.first) const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: SizedBox(
                    width: double.infinity,
                    child: Text('${s.singular} ${s.percent}%', textAlign: TextAlign.center),
                  ),
                  selected: value == s,
                  onSelected: (v) => onChanged(v ? s : null),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
