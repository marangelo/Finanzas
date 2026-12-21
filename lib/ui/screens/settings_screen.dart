import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/design.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.settings;

    void save({int? warnDays, double? defaultRate, bool? biometric, AppTheme? theme}) {
      runSafe(
        context,
        () => state.saveSettings(
          AppSettings(
            warnDays: warnDays ?? s.warnDays,
            defaultRate: defaultRate ?? s.defaultRate,
            biometric: biometric ?? s.biometric,
            theme: theme ?? s.theme,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: appBar(context, 'Ajustes'),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const SectionTitle('Apariencia'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OptionTiles<AppTheme>(
              value: s.theme,
              onChanged: (t) => save(theme: t),
              items: const [
                OptionItem(value: AppTheme.system, label: 'Sistema', icon: Icons.brightness_auto_outlined),
                OptionItem(value: AppTheme.light, label: 'Claro', icon: Icons.light_mode_outlined),
                OptionItem(value: AppTheme.dark, label: 'Oscuro', icon: Icons.dark_mode_outlined),
              ],
            ),
          ),
          const SectionTitle('Seguridad'),
          GroupCard(
            children: [
              SwitchListTile(
                secondary: const _SettingIcon(Icons.fingerprint),
                title: const Text('Pedir huella al abrir'),
                subtitle: const Text('También al volver después de 1 minuto fuera'),
                value: s.biometric,
                onChanged: (v) => save(biometric: v),
              ),
            ],
          ),
          const SectionTitle('Semáforo de recurrentes'),
          GroupCard(
            children: [
              ListTile(
                leading: const _SettingIcon(Icons.traffic_outlined),
                title: const Text('Amarillo desde'),
                subtitle: Text('${s.warnDays} día(s) antes del vencimiento'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.remove, size: 18),
                      onPressed: s.warnDays > 0 ? () => save(warnDays: s.warnDays - 1) : null,
                    ),
                    SizedBox(
                      width: 28,
                      child: Text(
                        '${s.warnDays}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: s.warnDays < 30 ? () => save(warnDays: s.warnDays + 1) : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SectionTitle('Tipo de cambio'),
          GroupCard(
            children: [
              ListTile(
                leading: const _SettingIcon(Icons.currency_exchange),
                title: const Text('Tipo de cambio general'),
                subtitle: Text('C\$ ${formatRate(s.defaultRate)} por US\$1'),
                trailing: Icon(Icons.chevron_right, color: AppColors.textMuted),
                onTap: () async {
                  final rate = await showRateDialog(context, title: 'Tipo de cambio general', initial: s.defaultRate);
                  if (rate != null) save(defaultRate: rate);
                },
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(22, 10, 22, 0),
            child: Text(
              'Se usa para nuevas tarjetas y transferencias entre monedas. Cada tarjeta tiene su propio '
              'tipo de cambio, editable desde su detalle, porque cada banco cobra un valor distinto.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4),
            ),
          ),
          const SectionTitle('Datos'),
          const GroupCard(
            children: [
              ListTile(
                leading: _SettingIcon(Icons.phone_android),
                title: Text('Almacenamiento local'),
                subtitle: Text('Toda la información se guarda solo en este teléfono.'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingIcon extends StatelessWidget {
  const _SettingIcon(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, color: AppColors.primary, size: 20),
    );
  }
}
