import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:tarjetas/core/money.dart';
import 'package:tarjetas/data/repository.dart';
import 'package:tarjetas/models/models.dart';
import 'package:tarjetas/state/app_state.dart';
import 'package:tarjetas/ui/screens/movement_form_screen.dart';
import 'package:tarjetas/ui/widgets/spending.dart';

class _FakeRepository implements Repository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _FakeState extends AppState {
  _FakeState() : super(_FakeRepository()) {
    accounts = [Account(id: 1, name: 'Planilla', currency: Currency.nio, balance: 100000, color: 0xFF12855B)];
    cards = [
      CreditCard(
        id: 1,
        name: 'Visa',
        limitUsd: 100000,
        cutDay: 5,
        dueDay: 20,
        rate: 36,
        color: 0xFF1E88E5,
      ),
    ];
  }

  final saved = <Movement>[];

  @override
  Future<void> addMovement(Movement m) async => saved.add(m);
}

Widget _app(AppState state, Widget home) => ChangeNotifierProvider<AppState>.value(
  value: state,
  child: MaterialApp(
    locale: const Locale('es'),
    supportedLocales: const [Locale('es')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: home,
  ),
);

Movement _expense(int amount, {Currency currency = Currency.nio, int? accountId, int? cardId}) => Movement(
  type: MovementType.expense,
  amount: amount,
  currency: currency,
  date: DateTime(2026, 1, 1),
  accountId: accountId,
  cardId: cardId,
);

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  testWidgets('un gasto se guarda solo con el monto, sin categoría', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final state = _FakeState();
    await tester.pumpWidget(_app(state, const MovementFormScreen(cardId: 1)));

    expect(find.textContaining('50/30/20'), findsNothing);
    await tester.enterText(find.widgetWithText(TextFormField, 'Monto'), '25');
    await tester.scrollUntilVisible(find.text('Guardar'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(state.saved, hasLength(1));
    expect(state.saved.single.amount, 2500);
    expect(state.saved.single.cardId, 1);
    expect(state.saved.single.categoryId, isNull);
  });

  testWidgets('los gastos se agrupan por cuenta y tarjeta, sin contar pagos', (tester) async {
    await tester.pumpWidget(
      _app(
        _FakeState(),
        Scaffold(
          body: SpendingBySource(
            title: 'Gastos del mes',
            movements: [
              _expense(5000, accountId: 1),
              _expense(10000, cardId: 1),
              _expense(1000, currency: Currency.usd, cardId: 1),
              Movement(
                type: MovementType.cardPayment,
                amount: 99900,
                currency: Currency.nio,
                date: DateTime(2026, 1, 1),
                accountId: 1,
                cardId: 1,
              ),
            ],
          ),
        ),
      ),
    );

    String both(int nio, int usd) => '${formatMoney(nio, Currency.nio)} + ${formatMoney(usd, Currency.usd)}';
    expect(find.text(both(15000, 1000)), findsOneWidget); // total
    expect(find.text(both(10000, 1000)), findsOneWidget); // Visa
    expect(find.text(formatMoney(5000, Currency.nio)), findsOneWidget); // Planilla
    final bars = tester.widgetList<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).toList();
    expect(bars.first.value, closeTo(46000 / 51000, 0.0001)); // la tarjeta va primero
  });
}
