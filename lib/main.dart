import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'data/database.dart';
import 'data/repository.dart';
import 'models/models.dart';
import 'state/app_state.dart';
import 'ui/lock_gate.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  final db = await AppDatabase.open();
  final state = AppState(Repository(db));
  await state.load();
  runApp(ChangeNotifierProvider.value(value: state, child: const TarjetasApp()));
}

class TarjetasApp extends StatefulWidget {
  const TarjetasApp({super.key});

  @override
  State<TarjetasApp> createState() => _TarjetasAppState();
}

class _TarjetasAppState extends State<TarjetasApp> with WidgetsBindingObserver {
  bool? _lastDark;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // El usuario cambió el modo oscuro del teléfono.
  @override
  void didChangePlatformBrightness() => setState(() {});

  bool _isDark(AppTheme t) => switch (t) {
    AppTheme.light => false,
    AppTheme.dark => true,
    AppTheme.system => WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark,
  };

  /// Los colores se leen de AppColors, así que al cambiar de modo se
  /// reconstruye todo el árbol (sin perder la navegación ni el desbloqueo).
  void _rebuildAll() {
    void mark(Element e) {
      e.markNeedsBuild();
      e.visitChildren(mark);
    }

    (context as Element).visitChildren(mark);
  }

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context.select<AppState, AppTheme>((s) => s.settings.theme));
    AppColors.dark = dark;
    if (_lastDark != null && _lastDark != dark) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _rebuildAll();
      });
    }
    _lastDark = dark;
    return MaterialApp(
      title: 'Mis Tarjetas',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      themeMode: ThemeMode.light,
      themeAnimationDuration: Duration.zero,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const LockGate(),
    );
  }
}
