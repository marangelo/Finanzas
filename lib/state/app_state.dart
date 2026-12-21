import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../core/dates.dart';
import '../core/money.dart';
import '../data/repository.dart';
import '../models/models.dart';

/// Estado global de la app. Mantiene en memoria cuentas, tarjetas, categorías
/// y recurrentes (son pocos registros) y avisa a la UI cuando algo cambia.
/// Los movimientos se consultan bajo demanda a la base de datos.
class AppState extends ChangeNotifier {
  AppState(this.repo);
  final Repository repo;

  List<Account> accounts = [];
  List<CreditCard> cards = [];
  List<Category> categories = [];
  List<Recurring> recurrings = [];
  List<Budget> budgets = [];
  AppSettings settings = const AppSettings();

  /// Aumenta cada vez que cambian los movimientos, para que las pantallas
  /// que los listan vuelvan a consultar.
  int revision = 0;

  Future<void> load() async {
    settings = await repo.loadSettings();
    await _reload();
  }

  Future<void> _reload() async {
    final results = await Future.wait([
      repo.accounts(),
      repo.cards(),
      repo.categories(),
      repo.recurrings(),
      repo.budgets(),
    ]);
    accounts = results[0] as List<Account>;
    cards = results[1] as List<CreditCard>;
    categories = results[2] as List<Category>;
    recurrings = results[3] as List<Recurring>;
    budgets = results[4] as List<Budget>;
    revision++;
    notifyListeners();
  }

  // -------------------------------------------------------------- Búsquedas
  Account? account(int? id) => id == null ? null : accounts.where((a) => a.id == id).firstOrNull;
  CreditCard? card(int? id) => id == null ? null : cards.where((c) => c.id == id).firstOrNull;
  Category? category(int? id) => id == null ? null : categories.where((c) => c.id == id).firstOrNull;

  List<Category> categoriesOf(CategoryKind kind) => categories.where((c) => c.kind == kind).toList();

  int totalAccounts(Currency c) => accounts.where((a) => a.currency == c).fold(0, (sum, a) => sum + a.balance);

  int get totalCardsDebtNio => cards.fold(0, (sum, c) => sum + c.totalDebtNio);

  List<Recurring> get activeRecurrings {
    final list = recurrings.where((r) => r.active).toList();
    list.sort((a, b) => a.nextDue.compareTo(b.nextDue));
    return list;
  }

  // -------------------------------------------------------------- Ajustes
  Future<void> saveSettings(AppSettings s) async {
    await repo.saveSettings(s);
    settings = s;
    notifyListeners();
  }

  // -------------------------------------------------------------- CRUD
  Future<void> saveAccount(Account a) async {
    await repo.saveAccount(a);
    await _reload();
  }

  Future<void> deleteAccount(int id) async {
    await repo.deleteAccount(id);
    await _reload();
  }

  Future<void> saveCard(CreditCard c) async {
    await repo.saveCard(c);
    await _reload();
  }

  Future<void> updateCardRate(int id, double rate) async {
    await repo.updateCardRate(id, rate);
    await _reload();
  }

  Future<void> deleteCard(int id) async {
    await repo.deleteCard(id);
    await _reload();
  }

  Future<void> saveCategory(Category c) async {
    await repo.saveCategory(c);
    await _reload();
  }

  Future<void> deleteCategory(int id) async {
    await repo.deleteCategory(id);
    await _reload();
  }

  Future<void> saveBudget(Budget b) async {
    await repo.saveBudget(b);
    await _reload();
  }

  Future<void> deleteBudget(int id) async {
    await repo.deleteBudget(id);
    await _reload();
  }

  /// Clasifica un gasto ya registrado en Necesidad / Deseo / Ahorro.
  Future<void> setMovementSegment(Movement m, Segment? s) async {
    await repo.setMovementSegment(m.id!, s);
    await _reload();
  }

  // -------------------------------------------------------------- Presupuestos y 50/30/20
  /// Monto de un movimiento expresado en [target]. Los gastos con tarjeta usan
  /// el tipo de cambio de esa tarjeta; el resto, el tipo de cambio general.
  int amountIn(Movement m, Currency target) {
    final rate = m.rate ?? card(m.cardId)?.rate ?? settings.defaultRate;
    return convertCents(m.amount, m.currency, target, rate);
  }

  (DateTime, DateTime) budgetRange(Budget b, [DateTime? now]) =>
      periodRange(biweekly: b.period == BudgetPeriod.biweekly, now: now ?? DateTime.now());

  /// Lo gastado en el período actual de cada presupuesto (id -> centavos).
  Future<Map<int, int>> budgetSpending() async {
    final now = DateTime.now();
    final expenses = await movements(from: startOfMonth(now), to: endOfMonth(now), types: {MovementType.expense});
    return {
      for (final b in budgets)
        b.id!: () {
          final (from, to) = budgetRange(b, now);
          return expenses
              .where((m) => b.categoryIds.contains(m.categoryId) && !m.date.isBefore(from) && !m.date.isAfter(to))
              .fold(0, (sum, m) => sum + amountIn(m, b.currency));
        }(),
    };
  }

  Future<void> setRecurringSegment(Recurring r, Segment? s) async {
    await repo.setRecurringSegment(r.id!, s);
    await _reload();
  }

  /// Monto mensual equivalente de un recurrente, en C$.
  int monthlyNio(Recurring r) =>
      (convertCents(r.amount, r.currency, Currency.nio, card(r.cardId)?.rate ?? settings.defaultRate) *
              r.frequency.perMonth)
          .round();

  /// Plan mensual 50/30/20 en C$: la base es tu ingreso recurrente (salario)
  /// llevado a mensual; cuentan los recurrentes de gasto clasificados (en su
  /// equivalente mensual) y los demás gastos clasificados de este mes.
  Future<RuleSummary> ruleSummary() async {
    final now = DateTime.now();
    final list = await movements(
      from: startOfMonth(now),
      to: endOfMonth(now),
      types: {MovementType.expense, MovementType.income},
    );
    final active = recurrings.where((r) => r.active).toList();

    var income = active.where((r) => r.isIncome).fold(0, (sum, r) => sum + monthlyNio(r));
    final fromRecurring = income > 0;
    if (!fromRecurring) {
      income = list.where((m) => m.type == MovementType.income).fold(0, (sum, m) => sum + amountIn(m, Currency.nio));
    }

    final bySegment = {for (final s in Segment.values) s: 0};
    final recurringItems = {for (final s in Segment.values) s: <(Recurring, int)>[]};
    final pendingRecurrings = <Recurring>[];
    for (final r in active.where((r) => !r.isIncome)) {
      final seg = r.segment;
      if (seg == null) {
        pendingRecurrings.add(r);
      } else {
        final v = monthlyNio(r);
        bySegment[seg] = bySegment[seg]! + v;
        recurringItems[seg]!.add((r, v));
      }
    }

    // Gastos sueltos de este mes (los que vienen de un recurrente ya se
    // contaron arriba, así que no se suman dos veces).
    final pending = <Movement>[];
    final byCategory = <(Segment, int?), int>{};
    for (final m in list.where((m) => m.type == MovementType.expense && m.recurringId == null)) {
      final seg = m.segment;
      if (seg == null) {
        pending.add(m);
        continue;
      }
      final v = amountIn(m, Currency.nio);
      bySegment[seg] = bySegment[seg]! + v;
      byCategory[(seg, m.categoryId)] = (byCategory[(seg, m.categoryId)] ?? 0) + v;
    }
    return RuleSummary(
      income: income,
      incomeFromRecurring: fromRecurring,
      bySegment: bySegment,
      recurringItems: recurringItems,
      byCategory: byCategory,
      pending: pending,
      pendingRecurrings: pendingRecurrings,
    );
  }

  Future<void> saveRecurring(Recurring r) async {
    await repo.saveRecurring(r);
    await _reload();
  }

  Future<void> deleteRecurring(int id) async {
    await repo.deleteRecurring(id);
    await _reload();
  }

  Future<void> authorizeRecurring(Recurring r, Movement m) async {
    await repo.authorizeRecurring(r, m);
    await _reload();
  }

  Future<void> skipRecurring(Recurring r) async {
    await repo.skipRecurring(r);
    await _reload();
  }

  Future<void> addMovement(Movement m) async {
    await repo.addMovement(m);
    await _reload();
  }

  Future<void> updateMovement(Movement old, Movement updated) async {
    await repo.updateMovement(old, updated);
    await _reload();
  }

  Future<void> deleteMovement(Movement m) async {
    await repo.deleteMovement(m);
    await _reload();
  }

  Future<List<Movement>> movements({
    DateTime? from,
    DateTime? to,
    int? accountId,
    int? cardId,
    Set<MovementType>? types,
    int? limit,
  }) => repo.movements(from: from, to: to, accountId: accountId, cardId: cardId, types: types, limit: limit);
}

class RuleSummary {
  RuleSummary({
    required this.income,
    required this.incomeFromRecurring,
    required this.bySegment,
    required this.recurringItems,
    required this.byCategory,
    required this.pending,
    required this.pendingRecurrings,
  });

  final int income; // ingreso mensual en C$
  final bool incomeFromRecurring; // true: sale de los recurrentes de ingreso
  final Map<Segment, int> bySegment; // total mensual por segmento en C$
  final Map<Segment, List<(Recurring, int)>> recurringItems; // recurrente y su monto mensual en C$
  final Map<(Segment, int?), int> byCategory; // gastos sueltos de este mes
  final List<Movement> pending; // gastos sueltos de este mes sin clasificar
  final List<Recurring> pendingRecurrings; // recurrentes de gasto sin clasificar

  int get pendingCount => pending.length + pendingRecurrings.length;

  int target(Segment s) => (income * s.percent / 100).round();
}
