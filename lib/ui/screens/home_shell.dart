import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'accounts_screen.dart';
import 'cards_screen.dart';
import 'dashboard_screen.dart';
import 'movement_form_screen.dart';
import 'reports_screen.dart';

/// Espacio inferior que deben dejar las listas para no quedar bajo la barra.
const double kNavBarSpace = 120;

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _go(int i) {
    if (i == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    // Solo se construye la pestaña visible para ahorrar recursos.
    final body = switch (_index) {
      0 => DashboardScreen(onNavigate: _go),
      1 => const AccountsScreen(),
      2 => const CardsScreen(),
      _ => const ReportsScreen(),
    };
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(0);
      },
      child: Scaffold(
        extendBody: true,
        body: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200),
          child: KeyedSubtree(key: ValueKey(_index), child: body),
        ),
        bottomNavigationBar: _FloatingNavBar(index: _index, onSelect: _go, onAdd: () => showNewMovementSheet(context)),
      ),
    );
  }
}

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({required this.index, required this.onSelect, required this.onAdd});

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        child: Container(
          height: 74,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: AppColors.border),
            boxShadow: kSoftShadow,
          ),
          child: Row(
            children: [
              _item(0, Icons.home_outlined, Icons.home_rounded, 'Inicio'),
              _item(1, Icons.account_balance_wallet_outlined, Icons.account_balance_wallet, 'Cuentas'),
              Expanded(
                child: Center(
                  child: Semantics(
                    button: true,
                    label: 'Nuevo movimiento',
                    child: GestureDetector(
                      onTap: onAdd,
                      child: Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(Icons.add_rounded, color: AppColors.onPrimary, size: 32),
                      ),
                    ),
                  ),
                ),
              ),
              _item(2, Icons.credit_card_outlined, Icons.credit_card, 'Tarjetas'),
              _item(3, Icons.bar_chart_outlined, Icons.bar_chart_rounded, 'Reportes'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int i, IconData icon, IconData selectedIcon, String label) {
    final selected = index == i;
    final color = selected ? AppColors.primary : AppColors.textMuted;
    return Expanded(
      child: InkResponse(
        onTap: () => onSelect(i),
        radius: 36,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: selected ? 52 : 32,
              height: 30,
              decoration: BoxDecoration(
                color: selected ? AppColors.tint : AppColors.tint.withValues(alpha: 0),
                borderRadius: BorderRadius.circular(100),
              ),
              child: Icon(selected ? selectedIcon : icon, color: color, size: 24),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontFamily: kFont,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
