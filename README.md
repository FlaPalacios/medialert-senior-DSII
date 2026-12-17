# MediAlert Senior

Aplicación móvil Android de agenda de citas médicas y recordatorio de medicamentos para personas adultas mayores del Cusco. Trabajo final de Desarrollo de Software II (UAC), basado en el informe *MediAlert Senior* del curso de Análisis y Diseño de Sistemas de Información II.

> La aplicación no diagnostica, no receta, no cambia dosis y no reemplaza la indicación médica.

Explicación completa del proyecto (pantallas, arquitectura, Firebase, alarmas, SMS): [docs/GUIA_DEL_PROYECTO.md](docs/GUIA_DEL_PROYECTO.md).

Para instalarla sin cable: `flutter build apk --release` genera `build/app/outputs/flutter-apk/app-release.apk`, que se puede pasar al celular y abrir (hay que permitir "instalar apps de origen desconocido").

## Tecnología

- Flutter (Android 8.0 o superior) con Riverpod.
- Firebase Authentication (correo y contraseña) y Cloud Firestore con modo sin conexión.
- Alarmas programadas en el sistema operativo (`flutter_local_notifications`) a pantalla completa.
- Aviso al cuidador por SMS desde el propio teléfono (código nativo en `android/app/src/main/kotlin`).
- Plan gratuito de Firebase (Spark): no usa Cloud Functions ni servicios de pago.

## Cómo correrla en un celular

1. En el celular, activar **Opciones de desarrollador** y **Depuración USB**.
2. Conectarlo por USB a la laptop y aceptar el aviso de depuración en el celular.
3. En esta carpeta:

```powershell
flutter devices
flutter run
```

La primera vez la app pide permiso para notificaciones. En Android 14 o superior también puede abrir la pantalla para permitir **alarmas a pantalla completa**: hay que activarlo para que la alarma aparezca con el teléfono bloqueado.

## Estructura (Clean Architecture por módulos)

```
lib/
  core/                 tema, formatos, ajustes, servicios (alarmas, voz), componentes
  features/
    auth/               bienvenida, consentimiento, registro, ingreso, PIN y huella
    today/              pantalla "Hoy" y "¿Qué desea agregar?"
    appointments/       citas: asistente de 4 pasos, lista, detalle
    medications/        medicinas: lista, formulario, tomas
    alarm/              alarma a pantalla completa, toma registrada, "Mi semana"
    settings/           ajustes y perfil
  (cada módulo tiene domain/, data/ y presentation/)
```

## Requisitos cubiertos

| Requisito | Dónde |
|---|---|
| RF01-RF04 registro, consentimiento, PIN/huella/correo, perfil | `features/auth`, `features/settings/profile_screen.dart` |
| RF05-RF08 citas (sin fechas pasadas, editar, cancelar, asistencia) | `features/appointments` |
| RF09-RF11 medicinas, suspender, existencias | `features/medications` |
| RF13 recordatorio de cita configurable | `core/services/alarm_service.dart`, Ajustes |
| RF14-RF16 alarma, "Ya la tomé", aplazar 10 min (máx. 3), omitida a los 30 min | `features/alarm`, `medications/domain/medication.dart` |
| RF17 lectura en voz alta | `core/services/speech.dart` |
| RF18-RF20 Hoy, Mi semana | `features/today`, `features/alarm/presentation/week_screen.dart` |
| RF21-RF22 tamaño de letra y alto contraste | Ajustes, `core/theme/app_theme.dart` |
| RF24-RF25 familiar con autorización y SMS si se omite una toma | Ajustes, `MissedDoseReceiver.kt` |
| RF26 sin conexión | Firestore con caché local |
| RF27-RF28 borrar datos, aviso de límites | Ajustes, `LimitsNotice` |
| RF30 cómo llegar | Detalle de cita (Google Maps) |
| RNF13 cada usuario solo ve sus datos | `firestore.rules` |

Pendientes (prioridad media o baja): calendario mensual (RF19), volumen y tono propios de la alarma (RF23), foto del medicamento (RF12), lectura de receta con IA (RF29) y quechua (RNF20).

## Pruebas

```powershell
flutter test
```

Para probar sin tocar la base de datos real se puede usar el emulador local de Firebase (requiere Java 21 o superior):

```powershell
firebase emulators:start --only auth,firestore
flutter run --dart-define=FIREBASE_EMULATOR=true
```

Datos ficticios usados en el emulador local: usuaria *Rosa Quispe*, correo `rosa.prueba@example.com`, contraseña `prueba123`, PIN `1234`, familiar *Juan Quispe* `984123456`.
