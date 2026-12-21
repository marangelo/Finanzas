# Ejecuta la app en el telefono instalandola SOLO en el usuario principal (0).
# Evita que Android la instale tambien en el perfil de trabajo, "Segundo espacio"
# o "Apps duales" (eso es lo que provoca ver 2 apps instaladas).
#
# Uso:  .\run_android.ps1            -> modo debug
#       .\run_android.ps1 -Release   -> instala la version release
param([switch]$Release)

Write-Host "Perfiles de usuario en el telefono:" -ForegroundColor Cyan
adb shell pm list users

# Si quedo una copia en otro perfil, se puede quitar con (ejemplo usuario 10):
#   adb uninstall --user 10 dev.marangelo.tarjetas

if ($Release) {
    flutter build apk --release
    adb install -r --user 0 build\app\outputs\flutter-apk\app-release.apk
} else {
    flutter run --device-user 0
}
