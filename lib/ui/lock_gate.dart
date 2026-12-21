import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import 'screens/home_shell.dart';
import 'theme.dart';
import 'widgets/design.dart';

/// Pide la huella al abrir la app y al volver a ella después de un rato en
/// segundo plano. Se puede desactivar en Ajustes.
class LockGate extends StatefulWidget {
  const LockGate({super.key});

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  static const _relockAfter = Duration(seconds: 60);

  final _auth = LocalAuthentication();
  bool _unlocked = false;
  bool _authenticating = false;
  String? _message;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!context.read<AppState>().settings.biometric) {
      _unlocked = true;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _authenticate());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // El diálogo de huella también pausa la app: se ignora mientras está abierto.
    if (_authenticating) return;
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed && _pausedAt != null) {
      final away = DateTime.now().difference(_pausedAt!);
      _pausedAt = null;
      if (_unlocked && away >= _relockAfter && context.read<AppState>().settings.biometric) {
        setState(() => _unlocked = false);
        _authenticate();
      }
    }
  }

  Future<void> _authenticate() async {
    if (_authenticating) return;
    setState(() {
      _authenticating = true;
      _message = null;
    });
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) {
        // Sin huella ni bloqueo de pantalla configurado: no se puede proteger.
        setState(() {
          _unlocked = true;
          _message = null;
        });
        return;
      }
      final ok = await _auth.authenticate(
        localizedReason: 'Usa tu huella para entrar a Mis Tarjetas',
        biometricOnly: false, // permite usar el PIN del teléfono si la huella falla
        persistAcrossBackgrounding: true,
      );
      setState(() {
        _unlocked = ok;
        if (!ok) _message = 'No se pudo verificar. Intenta de nuevo.';
      });
    } on LocalAuthException catch (e) {
      final noLock =
          e.code == LocalAuthExceptionCode.noCredentialsSet || e.code == LocalAuthExceptionCode.noBiometricHardware;
      setState(() {
        if (noLock) {
          _unlocked = true;
        } else {
          _message = e.code == LocalAuthExceptionCode.userCanceled
              ? 'Cancelado. Toca el botón para intentar de nuevo.'
              : 'Error de autenticación: ${e.code.name}';
        }
      });
    } catch (e) {
      setState(() => _message = 'Error de autenticación: $e');
    } finally {
      if (mounted) setState(() => _authenticating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_unlocked) return const HomeShell();
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [kMintGradient.colors.first, AppColors.background],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 32),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(color: AppColors.surface, shape: BoxShape.circle, boxShadow: kSoftShadow),
                  child: Icon(Icons.credit_card, size: 52, color: AppColors.primary),
                ),
                const SizedBox(height: 28),
                const Text('Mis Tarjetas', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(
                  'Tus cuentas y tarjetas,\nbajo control.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 16, height: 1.4),
                ),
                const Spacer(),
                if (_message != null) ...[
                  Text(
                    _message!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.danger),
                  ),
                  const SizedBox(height: 16),
                ],
                PrimaryButton(
                  label: 'Desbloquear con huella',
                  icon: Icons.fingerprint,
                  arrow: false,
                  onPressed: _authenticating ? null : _authenticate,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
