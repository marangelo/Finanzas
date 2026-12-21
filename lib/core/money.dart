import 'package:intl/intl.dart';

/// Monedas que maneja la app. Los montos se guardan siempre en centavos (int)
/// para evitar errores de redondeo con double.
enum Currency {
  nio('NIO', r'C$', 'Córdobas'),
  usd('USD', r'US$', 'Dólares');

  const Currency(this.code, this.symbol, this.label);

  final String code;
  final String symbol;
  final String label;

  static Currency fromCode(String code) =>
      Currency.values.firstWhere((c) => c.code == code, orElse: () => Currency.nio);
}

/// Tipo de cambio oficial BCN 2026 (deslizamiento 0 %). Cada tarjeta guarda el
/// suyo y se puede editar, porque cada banco cobra un valor distinto.
const double kDefaultExchangeRate = 36.6243;

final NumberFormat _amountFormat = NumberFormat('#,##0.00', 'en_US');
final NumberFormat _rateFormat = NumberFormat('#,##0.0000', 'en_US');

String formatMoney(int cents, Currency currency) => '${currency.symbol} ${_amountFormat.format(cents / 100)}';

String formatAmount(int cents) => _amountFormat.format(cents / 100);

String formatRate(double rate) => _rateFormat.format(rate);

/// Convierte texto escrito por el usuario ("1,250.50") a centavos.
int? parseCents(String text) {
  final clean = text.replaceAll(',', '').replaceAll(' ', '').trim();
  if (clean.isEmpty) return null;
  final value = double.tryParse(clean);
  if (value == null) return null;
  return (value * 100).round();
}

double? parseRate(String text) {
  final value = double.tryParse(text.replaceAll(',', '').trim());
  if (value == null || value <= 0) return null;
  return value;
}

/// Centavos sin separador de miles, para precargar campos de texto.
String centsToInput(int cents) => (cents / 100).toStringAsFixed(2);

/// Convierte un monto entre monedas con el tipo de cambio C$ por US$.
int convertCents(int cents, Currency from, Currency to, double rate) {
  if (from == to) return cents;
  if (from == Currency.usd) return (cents * rate).round();
  return (cents / rate).round();
}
