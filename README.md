# Mis Tarjetas

App personal en Flutter (solo Android) para controlar cuentas y tarjetas de crédito en córdobas (C$) y dólares (US$). Los datos se guardan solo en el teléfono (SQLite) y la app se abre con la huella.

## Funciones
- **Cuentas** (Ahorro, Planilla...) con saldo y moneda. Ingresos, gastos y transferencias entre cuentas.
- **Tarjetas** con límite en US$, fecha de corte, fecha límite de pago (informativa) y tipo de cambio propio y editable.
  - Dos saldos separados (C$ y US$) y el total adeudado expresado en C$.
  - El pago se hace por separado para cada saldo, con una transferencia desde una cuenta.
- **Gastos** con monto, moneda, fecha y hora, y cuenta o tarjeta. La categoría es opcional.
- **Gastos del mes** en Inicio: cuánto llevas gastado con cada cuenta y tarjeta.
- **Recurrentes** semanales, quincenales (días 1 y 16), mensuales, bimestrales, trimestrales o anuales. No se aplican solos: tú los autorizas. Un semáforo muestra los días que faltan o los días de atraso.
- **Reportes** por rango de fechas, filtrando por cuenta o tarjeta, con totales y gastos por cuenta, tarjeta y categoría.

## Ejecutar en el teléfono
Usa `.\run_android.ps1`, o la configuración de VS Code *"Mis Tarjetas (usuario principal)"*. Las dos instalan la app solo en el usuario principal (`--device-user 0`), para que no aparezca duplicada en el perfil de trabajo, el segundo espacio o las apps duales.

Si ya quedó una copia en otro perfil:
```
adb shell pm list users
adb uninstall --user <id> dev.marangelo.tarjetas
```

## Estructura
```
lib/
  core/    monedas, fechas/recurrencia, íconos
  models/  Account, CreditCard, Category, Movement, Recurring
  data/    SQLite (database.dart) y repositorio con saldos transaccionales
  state/   AppState (provider)
  ui/      bloqueo con huella, tema, pantallas y widgets
```
