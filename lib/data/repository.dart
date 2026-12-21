import 'package:sqflite/sqflite.dart';

import '../core/dates.dart';
import '../core/money.dart';
import '../models/models.dart';

/// Error de negocio con un mensaje para mostrar al usuario.
class AppException implements Exception {
  AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Acceso a datos. Todo cambio de saldo se hace dentro de una transacción
/// junto con el movimiento que lo provoca, para que nunca queden descuadrados.
class Repository {
  Repository(this.db);
  final Database db;

  // ---------------------------------------------------------------- Ajustes
  Future<AppSettings> loadSettings() async {
    final rows = await db.query('settings');
    final map = {for (final r in rows) r['key'] as String: r['value'] as String};
    return AppSettings(
      warnDays: int.tryParse(map['warn_days'] ?? '') ?? 3,
      defaultRate: double.tryParse(map['default_rate'] ?? '') ?? kDefaultExchangeRate,
      biometric: (map['biometric'] ?? '1') == '1',
      theme: AppTheme.values.firstWhere((t) => t.name == map['theme'], orElse: () => AppTheme.system),
    );
  }

  Future<void> saveSettings(AppSettings s) async {
    final b = db.batch();
    void put(String k, String v) =>
        b.insert('settings', {'key': k, 'value': v}, conflictAlgorithm: ConflictAlgorithm.replace);
    put('warn_days', s.warnDays.toString());
    put('default_rate', s.defaultRate.toString());
    put('biometric', s.biometric ? '1' : '0');
    put('theme', s.theme.name);
    await b.commit(noResult: true);
  }

  // ---------------------------------------------------------------- Cuentas
  Future<List<Account>> accounts() async =>
      (await db.query('accounts', orderBy: 'name COLLATE NOCASE')).map(Account.fromMap).toList();

  Future<void> saveAccount(Account a) async {
    if (a.id == null) {
      await db.insert('accounts', a.toMap());
    } else {
      await db.update('accounts', a.toMap(), where: 'id = ?', whereArgs: [a.id]);
    }
  }

  Future<void> deleteAccount(int id) async {
    final used = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM movements WHERE account_id = ? OR to_account_id = ?', [id, id]),
    );
    if ((used ?? 0) > 0) {
      throw AppException('La cuenta tiene movimientos. Elimina primero sus movimientos.');
    }
    await db.delete('accounts', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------------------------------------------- Tarjetas
  Future<List<CreditCard>> cards() async =>
      (await db.query('cards', orderBy: 'name COLLATE NOCASE')).map(CreditCard.fromMap).toList();

  Future<void> saveCard(CreditCard c) async {
    if (c.id == null) {
      await db.insert('cards', c.toMap());
    } else {
      await db.update('cards', c.toMap(), where: 'id = ?', whereArgs: [c.id]);
    }
  }

  Future<void> updateCardRate(int id, double rate) =>
      db.update('cards', {'rate': rate}, where: 'id = ?', whereArgs: [id]);

  Future<void> deleteCard(int id) async {
    final used = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM movements WHERE card_id = ?', [id]));
    if ((used ?? 0) > 0) {
      throw AppException('La tarjeta tiene movimientos. Elimina primero sus movimientos.');
    }
    await db.delete('cards', where: 'id = ?', whereArgs: [id]);
  }

  /// Cambia solo la clasificación 50/30/20 de un gasto (no afecta saldos).
  Future<void> setMovementSegment(int id, Segment? s) =>
      db.update('movements', {'segment': s?.code}, where: 'id = ?', whereArgs: [id]);

  /// Cambia solo la clasificación 50/30/20 de un recurrente.
  Future<void> setRecurringSegment(int id, Segment? s) =>
      db.update('recurrings', {'segment': s?.code}, where: 'id = ?', whereArgs: [id]);

  // ---------------------------------------------------------------- Presupuestos
  Future<List<Budget>> budgets() async =>
      (await db.query('budgets', orderBy: 'name COLLATE NOCASE')).map(Budget.fromMap).toList();

  Future<void> saveBudget(Budget b) async {
    if (b.id == null) {
      await db.insert('budgets', b.toMap());
    } else {
      await db.update('budgets', b.toMap(), where: 'id = ?', whereArgs: [b.id]);
    }
  }

  Future<void> deleteBudget(int id) => db.delete('budgets', where: 'id = ?', whereArgs: [id]);

  // ---------------------------------------------------------------- Categorías
  Future<List<Category>> categories() async =>
      (await db.query('categories', orderBy: 'name COLLATE NOCASE')).map(Category.fromMap).toList();

  Future<void> saveCategory(Category c) async {
    if (c.id == null) {
      await db.insert('categories', c.toMap());
    } else {
      await db.update('categories', c.toMap(), where: 'id = ?', whereArgs: [c.id]);
    }
  }

  Future<void> deleteCategory(int id) => db.delete('categories', where: 'id = ?', whereArgs: [id]);

  // ---------------------------------------------------------------- Recurrentes
  Future<List<Recurring>> recurrings() async =>
      (await db.query('recurrings', orderBy: 'active DESC, next_due ASC')).map(Recurring.fromMap).toList();

  Future<void> saveRecurring(Recurring r) async {
    if (r.id == null) {
      await db.insert('recurrings', r.toMap());
    } else {
      await db.update('recurrings', r.toMap(), where: 'id = ?', whereArgs: [r.id]);
    }
  }

  Future<void> deleteRecurring(int id) => db.delete('recurrings', where: 'id = ?', whereArgs: [id]);

  /// Autoriza el pago de un recurrente: registra el gasto y mueve el
  /// vencimiento al siguiente período.
  Future<void> authorizeRecurring(Recurring r, Movement m) async {
    await db.transaction((txn) async {
      await txn.insert('movements', m.toMap());
      await _apply(txn, m, 1);
      final next = nextDue(r.frequency, r.nextDue, r.dayOfMonth);
      final finished = r.endDate != null && next.isAfter(dateOnly(r.endDate!));
      await txn.update(
        'recurrings',
        {'next_due': next.millisecondsSinceEpoch, 'active': finished ? 0 : 1},
        where: 'id = ?',
        whereArgs: [r.id],
      );
    });
  }

  /// Salta un período sin registrar gasto.
  Future<void> skipRecurring(Recurring r) async {
    final next = nextDue(r.frequency, r.nextDue, r.dayOfMonth);
    final finished = r.endDate != null && next.isAfter(dateOnly(r.endDate!));
    await db.update(
      'recurrings',
      {'next_due': next.millisecondsSinceEpoch, 'active': finished ? 0 : 1},
      where: 'id = ?',
      whereArgs: [r.id],
    );
  }

  // ---------------------------------------------------------------- Movimientos
  Future<void> addMovement(Movement m) async {
    await db.transaction((txn) async {
      await txn.insert('movements', m.toMap());
      await _apply(txn, m, 1);
    });
  }

  Future<void> updateMovement(Movement old, Movement updated) async {
    await db.transaction((txn) async {
      await _apply(txn, old, -1);
      await txn.update('movements', updated.toMap(), where: 'id = ?', whereArgs: [old.id]);
      await _apply(txn, updated, 1);
    });
  }

  Future<void> deleteMovement(Movement m) async {
    await db.transaction((txn) async {
      await _apply(txn, m, -1);
      await txn.delete('movements', where: 'id = ?', whereArgs: [m.id]);
    });
  }

  /// Consulta movimientos por rango de fechas, opcionalmente de una cuenta
  /// (como origen o destino) o de una tarjeta.
  Future<List<Movement>> movements({
    DateTime? from,
    DateTime? to,
    int? accountId,
    int? cardId,
    Set<MovementType>? types,
    int? limit,
  }) async {
    final where = <String>[];
    final args = <Object?>[];
    if (from != null) {
      where.add('date >= ?');
      args.add(from.millisecondsSinceEpoch);
    }
    if (to != null) {
      where.add('date <= ?');
      args.add(to.millisecondsSinceEpoch);
    }
    if (accountId != null) {
      where.add('(account_id = ? OR to_account_id = ?)');
      args.addAll([accountId, accountId]);
    }
    if (cardId != null) {
      where.add('card_id = ?');
      args.add(cardId);
    }
    if (types != null && types.isNotEmpty) {
      where.add('type IN (${List.filled(types.length, '?').join(',')})');
      args.addAll(types.map((t) => t.code));
    }
    final rows = await db.query(
      'movements',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args,
      orderBy: 'date DESC, id DESC',
      limit: limit,
    );
    return rows.map(Movement.fromMap).toList();
  }

  // ---------------------------------------------------------------- Saldos
  /// Aplica (sign = 1) o revierte (sign = -1) el efecto de un movimiento.
  Future<void> _apply(Transaction txn, Movement m, int sign) async {
    switch (m.type) {
      case MovementType.expense:
        if (m.cardId != null) {
          await _addCard(txn, m.cardId!, m.currency, sign * m.amount);
        } else if (m.accountId != null) {
          await _addAccount(txn, m.accountId!, -sign * m.amount);
        }
      case MovementType.income:
        await _addAccount(txn, m.accountId!, sign * m.amount);
      case MovementType.transfer:
        await _addAccount(txn, m.accountId!, -sign * m.amount);
        await _addAccount(txn, m.toAccountId!, sign * (m.toAmount ?? m.amount));
      case MovementType.cardPayment:
        await _addAccount(txn, m.accountId!, -sign * m.amount);
        await _addCard(txn, m.cardId!, m.toCurrency ?? m.currency, -sign * (m.toAmount ?? m.amount));
    }
  }

  Future<void> _addAccount(Transaction txn, int id, int delta) =>
      txn.rawUpdate('UPDATE accounts SET balance = balance + ? WHERE id = ?', [delta, id]);

  Future<void> _addCard(Transaction txn, int id, Currency bucket, int delta) {
    final col = bucket == Currency.nio ? 'balance_nio' : 'balance_usd';
    return txn.rawUpdate('UPDATE cards SET $col = $col + ? WHERE id = ?', [delta, id]);
  }
}
