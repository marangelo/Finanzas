import '../core/dates.dart';
import '../core/money.dart';

/// Cuenta bancaria o de efectivo (Ahorro, Planilla...). Una sola moneda.
class Account {
  Account({
    this.id,
    required this.name,
    required this.currency,
    required this.balance,
    this.bank = '',
    this.color = 0xFF00897B,
  });

  final int? id;
  final String name;
  final String bank;
  final Currency currency;
  final int balance; // centavos
  final int color;

  factory Account.fromMap(Map<String, Object?> m) => Account(
    id: m['id'] as int,
    name: m['name'] as String,
    bank: (m['bank'] as String?) ?? '',
    currency: Currency.fromCode(m['currency'] as String),
    balance: m['balance'] as int,
    color: m['color'] as int,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'bank': bank,
    'currency': currency.code,
    'balance': balance,
    'color': color,
  };
}

/// Tarjeta de crédito: límite en US$, dos saldos separados (C$ y US$) y su
/// propio tipo de cambio.
class CreditCard {
  CreditCard({
    this.id,
    required this.name,
    this.bank = '',
    this.lastDigits = '',
    required this.limitUsd,
    required this.cutDay,
    required this.dueDay,
    required this.rate,
    this.balanceNio = 0,
    this.balanceUsd = 0,
    this.color = 0xFF3949AB,
  });

  final int? id;
  final String name;
  final String bank;
  final String lastDigits;
  final int limitUsd; // centavos US$
  final int cutDay; // día de corte
  final int dueDay; // día límite de pago (informativo)
  final double rate; // C$ por US$
  final int balanceNio; // deuda en C$ (centavos)
  final int balanceUsd; // deuda en US$ (centavos)
  final int color;

  /// Deuda total expresada en córdobas.
  int get totalDebtNio => balanceNio + (balanceUsd * rate).round();

  /// Crédito usado expresado en dólares.
  int get usedUsd => balanceUsd + (balanceNio / rate).round();

  int get availableUsd => limitUsd - usedUsd;

  double get usage => limitUsd <= 0 ? 0 : (usedUsd / limitUsd).clamp(0.0, 1.0);

  int balanceOf(Currency c) => c == Currency.nio ? balanceNio : balanceUsd;

  DateTime get nextCut => nextDayOfMonth(cutDay);
  DateTime get nextDue => nextDayOfMonth(dueDay);

  String get displayName => lastDigits.isEmpty ? name : '$name •••• $lastDigits';

  factory CreditCard.fromMap(Map<String, Object?> m) => CreditCard(
    id: m['id'] as int,
    name: m['name'] as String,
    bank: (m['bank'] as String?) ?? '',
    lastDigits: (m['last_digits'] as String?) ?? '',
    limitUsd: m['limit_usd'] as int,
    cutDay: m['cut_day'] as int,
    dueDay: m['due_day'] as int,
    rate: (m['rate'] as num).toDouble(),
    balanceNio: m['balance_nio'] as int,
    balanceUsd: m['balance_usd'] as int,
    color: m['color'] as int,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'bank': bank,
    'last_digits': lastDigits,
    'limit_usd': limitUsd,
    'cut_day': cutDay,
    'due_day': dueDay,
    'rate': rate,
    'balance_nio': balanceNio,
    'balance_usd': balanceUsd,
    'color': color,
  };

  CreditCard copyWith({double? rate}) => CreditCard(
    id: id,
    name: name,
    bank: bank,
    lastDigits: lastDigits,
    limitUsd: limitUsd,
    cutDay: cutDay,
    dueDay: dueDay,
    rate: rate ?? this.rate,
    balanceNio: balanceNio,
    balanceUsd: balanceUsd,
    color: color,
  );
}

enum CategoryKind {
  expense('expense', 'Gasto'),
  income('income', 'Ingreso');

  const CategoryKind(this.code, this.label);
  final String code;
  final String label;

  static CategoryKind fromCode(String c) =>
      CategoryKind.values.firstWhere((k) => k.code == c, orElse: () => CategoryKind.expense);
}

/// Segmentos de la regla 50/30/20 con que se clasifica cada gasto.
enum Segment {
  needs('needs', 'Necesidades', 'Necesidad', 50),
  wants('wants', 'Deseos', 'Deseo', 30),
  savings('savings', 'Ahorro', 'Ahorro', 20);

  const Segment(this.code, this.label, this.singular, this.percent);
  final String code;
  final String label;
  final String singular;
  final int percent;

  static Segment? fromCode(String? c) => Segment.values.where((s) => s.code == c).firstOrNull;
}

class Category {
  Category({this.id, required this.name, required this.icon, required this.color, required this.kind});

  final int? id;
  final String name;
  final String icon; // clave de kCategoryIcons
  final int color;
  final CategoryKind kind;

  factory Category.fromMap(Map<String, Object?> m) => Category(
    id: m['id'] as int,
    name: m['name'] as String,
    icon: m['icon'] as String,
    color: m['color'] as int,
    kind: CategoryKind.fromCode(m['kind'] as String),
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'icon': icon,
    'color': color,
    'kind': kind.code,
  };
}

enum BudgetPeriod {
  monthly('monthly', 'Mensual'),
  biweekly('biweekly', 'Quincenal');

  const BudgetPeriod(this.code, this.label);
  final String code;
  final String label;

  static BudgetPeriod fromCode(String? c) =>
      BudgetPeriod.values.firstWhere((p) => p.code == c, orElse: () => BudgetPeriod.monthly);
}

/// Límite de gasto para una o varias categorías en un período.
class Budget {
  Budget({
    this.id,
    required this.name,
    required this.amount,
    required this.currency,
    required this.period,
    required this.categoryIds,
    required this.icon,
    required this.color,
  });

  final int? id;
  final String name;
  final int amount; // centavos
  final Currency currency;
  final BudgetPeriod period;
  final List<int> categoryIds;
  final String icon;
  final int color;

  factory Budget.fromMap(Map<String, Object?> m) => Budget(
    id: m['id'] as int,
    name: m['name'] as String,
    amount: m['amount'] as int,
    currency: Currency.fromCode(m['currency'] as String),
    period: BudgetPeriod.fromCode(m['period'] as String?),
    categoryIds: ((m['category_ids'] as String?) ?? '').split(',').map(int.tryParse).whereType<int>().toList(),
    icon: m['icon'] as String,
    color: m['color'] as int,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'amount': amount,
    'currency': currency.code,
    'period': period.code,
    'category_ids': categoryIds.join(','),
    'icon': icon,
    'color': color,
  };
}

enum MovementType {
  expense('expense', 'Gasto'),
  income('income', 'Ingreso'),
  transfer('transfer', 'Transferencia'),
  cardPayment('card_payment', 'Pago de tarjeta');

  const MovementType(this.code, this.label);
  final String code;
  final String label;

  static MovementType fromCode(String c) =>
      MovementType.values.firstWhere((t) => t.code == c, orElse: () => MovementType.expense);
}

/// Un movimiento de dinero.
///
/// - expense: sale de [accountId] o se carga a [cardId] (al saldo de [currency]).
/// - income: entra a [accountId].
/// - transfer: sale [amount] de [accountId] y entra [toAmount] a [toAccountId].
/// - cardPayment: sale [amount] de [accountId] y baja [toAmount] del saldo
///   [toCurrency] de la tarjeta [cardId].
class Movement {
  Movement({
    this.id,
    required this.type,
    required this.amount,
    required this.currency,
    required this.date,
    this.categoryId,
    this.description = '',
    this.accountId,
    this.cardId,
    this.toAccountId,
    this.toAmount,
    this.toCurrency,
    this.rate,
    this.recurringId,
    this.segment,
  });

  final int? id;
  final MovementType type;
  final int amount;
  final Currency currency;
  final DateTime date;
  final int? categoryId;
  final String description;
  final int? accountId;
  final int? cardId;
  final int? toAccountId;
  final int? toAmount;
  final Currency? toCurrency;
  final double? rate;
  final int? recurringId;
  final Segment? segment; // 50/30/20, solo gastos

  factory Movement.fromMap(Map<String, Object?> m) => Movement(
    id: m['id'] as int,
    type: MovementType.fromCode(m['type'] as String),
    amount: m['amount'] as int,
    currency: Currency.fromCode(m['currency'] as String),
    date: DateTime.fromMillisecondsSinceEpoch(m['date'] as int),
    categoryId: m['category_id'] as int?,
    description: (m['description'] as String?) ?? '',
    accountId: m['account_id'] as int?,
    cardId: m['card_id'] as int?,
    toAccountId: m['to_account_id'] as int?,
    toAmount: m['to_amount'] as int?,
    toCurrency: m['to_currency'] == null ? null : Currency.fromCode(m['to_currency'] as String),
    rate: (m['rate'] as num?)?.toDouble(),
    recurringId: m['recurring_id'] as int?,
    segment: Segment.fromCode(m['segment'] as String?),
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'type': type.code,
    'amount': amount,
    'currency': currency.code,
    'date': date.millisecondsSinceEpoch,
    'category_id': categoryId,
    'description': description,
    'account_id': accountId,
    'card_id': cardId,
    'to_account_id': toAccountId,
    'to_amount': toAmount,
    'to_currency': toCurrency?.code,
    'rate': rate,
    'recurring_id': recurringId,
    'segment': type == MovementType.expense ? segment?.code : null,
  };
}

/// Gasto recurrente programado. No se aplica solo: el usuario lo autoriza.
class Recurring {
  Recurring({
    this.id,
    required this.name,
    this.kind = CategoryKind.expense,
    required this.amount,
    required this.currency,
    this.categoryId,
    this.accountId,
    this.cardId,
    required this.frequency,
    required this.dayOfMonth,
    required this.nextDue,
    this.endDate,
    this.active = true,
    this.note = '',
    this.segment,
  });

  final int? id;
  final String name;

  /// Gasto (sale dinero) o ingreso (entra dinero, ej. salario del 1 y 16).
  final CategoryKind kind;
  final int amount;
  final Currency currency;
  final int? categoryId;
  final int? accountId;
  final int? cardId;
  final Frequency frequency;
  final int dayOfMonth;
  final DateTime nextDue;
  final DateTime? endDate;
  final bool active;
  final String note;
  final Segment? segment; // 50/30/20, solo gastos

  int get daysLeft => daysUntil(nextDue);

  bool get isIncome => kind == CategoryKind.income;

  factory Recurring.fromMap(Map<String, Object?> m) => Recurring(
    id: m['id'] as int,
    name: m['name'] as String,
    kind: CategoryKind.fromCode((m['kind'] as String?) ?? 'expense'),
    amount: m['amount'] as int,
    currency: Currency.fromCode(m['currency'] as String),
    categoryId: m['category_id'] as int?,
    accountId: m['account_id'] as int?,
    cardId: m['card_id'] as int?,
    frequency: Frequency.fromCode(m['frequency'] as String),
    dayOfMonth: m['day_of_month'] as int,
    nextDue: DateTime.fromMillisecondsSinceEpoch(m['next_due'] as int),
    endDate: m['end_date'] == null ? null : DateTime.fromMillisecondsSinceEpoch(m['end_date'] as int),
    active: (m['active'] as int) == 1,
    note: (m['note'] as String?) ?? '',
    segment: Segment.fromCode(m['segment'] as String?),
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'kind': kind.code,
    'amount': amount,
    'currency': currency.code,
    'category_id': categoryId,
    'account_id': accountId,
    'card_id': cardId,
    'frequency': frequency.code,
    'day_of_month': dayOfMonth,
    'next_due': nextDue.millisecondsSinceEpoch,
    'end_date': endDate?.millisecondsSinceEpoch,
    'active': active ? 1 : 0,
    'note': note,
    'segment': isIncome ? null : segment?.code,
  };
}

/// Apariencia elegida: seguir al sistema, claro u oscuro.
enum AppTheme { system, light, dark }

class AppSettings {
  const AppSettings({
    this.warnDays = 3,
    this.defaultRate = kDefaultExchangeRate,
    this.biometric = true,
    this.theme = AppTheme.system,
  });

  final int warnDays;
  final double defaultRate;
  final bool biometric;
  final AppTheme theme;
}
