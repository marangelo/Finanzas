import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../core/money.dart';

/// Abre la base de datos local (SQLite) y crea las tablas la primera vez.
class AppDatabase {
  static const _name = 'tarjetas.db';
  static const _version = 5;

  static Future<Database> open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, _name),
      version: _version,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _create,
      onUpgrade: _upgrade,
    );
  }

  /// Migraciones para bases creadas con versiones anteriores de la app.
  static Future<void> _upgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // v2: los recurrentes pueden ser gasto o ingreso.
      await db.execute("ALTER TABLE recurrings ADD COLUMN kind TEXT NOT NULL DEFAULT 'expense'");
    }
    if (oldVersion < 3) {
      // v3: presupuestos y clasificación 50/30/20 de las categorías.
      await db.execute('ALTER TABLE categories ADD COLUMN segment TEXT');
      await _createBudgets(db);
      await _seedSegments(db);
    }
    if (oldVersion < 4) {
      // v4: la clasificación 50/30/20 iba en cada gasto y recurrente. La app ya no
      // usa las columnas "segment"; se conservan para no migrar bases existentes.
      await db.execute('ALTER TABLE movements ADD COLUMN segment TEXT');
      await db.execute('ALTER TABLE recurrings ADD COLUMN segment TEXT');
    }
    if (oldVersion < 5) {
      // v5: la app deja el verde; se cambian los colores que ponía por defecto.
      const replaced = {
        0xFF12855B: 0xFF1E88E5,
        0xFF0B3D2E: 0xFF1F2933,
        0xFF00897B: 0xFF0277BD,
        0xFF43A047: 0xFF3949AB,
        0xFF7CB342: 0xFF8C2F39,
      };
      for (final table in ['accounts', 'cards', 'categories', 'budgets']) {
        for (final e in replaced.entries) {
          await db.update(table, {'color': e.value}, where: 'color = ?', whereArgs: [e.key]);
        }
      }
    }
  }

  static Future<void> _createBudgets(Database db) => db.execute('''
    CREATE TABLE budgets(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      amount INTEGER NOT NULL,
      currency TEXT NOT NULL,
      period TEXT NOT NULL DEFAULT 'monthly',
      category_ids TEXT NOT NULL DEFAULT '',
      icon TEXT NOT NULL,
      color INTEGER NOT NULL
    )
  ''');

  /// Categoría "Ahorro" para registrar lo que se aparta cada mes.
  static Future<void> _seedSegments(Database db) async {
    final saving = await db.query('categories', where: "name = 'Ahorro' AND kind = 'expense'", limit: 1);
    if (saving.isEmpty) {
      await db.insert('categories', {
        'name': 'Ahorro',
        'icon': 'savings',
        'color': 0xFF1E88E5,
        'kind': 'expense',
        'segment': 'savings',
      });
    }
  }

  static Future<void> _create(Database db, int version) async {
    final b = db.batch();
    b.execute('''
      CREATE TABLE accounts(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        bank TEXT NOT NULL DEFAULT '',
        currency TEXT NOT NULL,
        balance INTEGER NOT NULL DEFAULT 0,
        color INTEGER NOT NULL
      )''');
    b.execute('''
      CREATE TABLE cards(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        bank TEXT NOT NULL DEFAULT '',
        last_digits TEXT NOT NULL DEFAULT '',
        limit_usd INTEGER NOT NULL,
        cut_day INTEGER NOT NULL,
        due_day INTEGER NOT NULL,
        rate REAL NOT NULL,
        balance_nio INTEGER NOT NULL DEFAULT 0,
        balance_usd INTEGER NOT NULL DEFAULT 0,
        color INTEGER NOT NULL
      )''');
    b.execute('''
      CREATE TABLE categories(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        icon TEXT NOT NULL,
        color INTEGER NOT NULL,
        kind TEXT NOT NULL,
        segment TEXT
      )''');
    b.execute('''
      CREATE TABLE recurrings(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        kind TEXT NOT NULL DEFAULT 'expense',
        amount INTEGER NOT NULL,
        currency TEXT NOT NULL,
        category_id INTEGER REFERENCES categories(id) ON DELETE SET NULL,
        account_id INTEGER REFERENCES accounts(id) ON DELETE SET NULL,
        card_id INTEGER REFERENCES cards(id) ON DELETE SET NULL,
        frequency TEXT NOT NULL,
        day_of_month INTEGER NOT NULL,
        next_due INTEGER NOT NULL,
        end_date INTEGER,
        active INTEGER NOT NULL DEFAULT 1,
        note TEXT NOT NULL DEFAULT '',
        segment TEXT
      )''');
    b.execute('''
      CREATE TABLE movements(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        amount INTEGER NOT NULL,
        currency TEXT NOT NULL,
        date INTEGER NOT NULL,
        category_id INTEGER REFERENCES categories(id) ON DELETE SET NULL,
        description TEXT NOT NULL DEFAULT '',
        account_id INTEGER REFERENCES accounts(id),
        card_id INTEGER REFERENCES cards(id),
        to_account_id INTEGER REFERENCES accounts(id),
        to_amount INTEGER,
        to_currency TEXT,
        rate REAL,
        recurring_id INTEGER REFERENCES recurrings(id) ON DELETE SET NULL,
        segment TEXT
      )''');
    b.execute('CREATE INDEX idx_mov_date ON movements(date)');
    b.execute('CREATE INDEX idx_mov_account ON movements(account_id)');
    b.execute('CREATE INDEX idx_mov_to_account ON movements(to_account_id)');
    b.execute('CREATE INDEX idx_mov_card ON movements(card_id)');
    b.execute('CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)');

    // Configuración inicial.
    b.insert('settings', {'key': 'warn_days', 'value': '3'});
    b.insert('settings', {'key': 'default_rate', 'value': kDefaultExchangeRate.toString()});
    b.insert('settings', {'key': 'biometric', 'value': '1'});

    // Categorías iniciales (se pueden editar).
    const expense = [
      ['Alimentación', 'restaurant', 0xFFF4511E],
      ['Supermercado', 'cart', 0xFF3949AB],
      ['Transporte', 'car', 0xFF1E88E5],
      ['Combustible', 'gas', 0xFF6D4C41],
      ['Luz y agua', 'bolt', 0xFFFFB300],
      ['Internet y teléfono', 'wifi', 0xFF3949AB],
      ['Salud', 'health', 0xFFE53935],
      ['Educación', 'school', 0xFF8E24AA],
      ['Entretenimiento', 'movie', 0xFFD81B60],
      ['Ropa', 'clothes', 0xFF0277BD],
      ['Hogar', 'home', 0xFF8C2F39],
      ['Suscripciones', 'subscriptions', 0xFF546E7A],
      ['Otros gastos', 'other', 0xFF546E7A],
    ];
    const income = [
      ['Salario', 'salary', 0xFF1E88E5],
      ['Otros ingresos', 'money', 0xFF0277BD],
    ];
    for (final c in expense) {
      b.insert('categories', {'name': c[0], 'icon': c[1], 'color': c[2], 'kind': 'expense'});
    }
    for (final c in income) {
      b.insert('categories', {'name': c[0], 'icon': c[1], 'color': c[2], 'kind': 'income'});
    }
    await b.commit(noResult: true);
    await _createBudgets(db);
    await _seedSegments(db);
  }
}
