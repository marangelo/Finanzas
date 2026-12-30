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

  // -------------------------------------------------------------- Presupuestos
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
