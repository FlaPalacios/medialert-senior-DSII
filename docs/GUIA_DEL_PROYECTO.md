# MediAlert Senior: guía para explicar el proyecto

## 1. Qué es

App Android para personas adultas mayores del Cusco que:

- guarda sus **citas médicas** y se las recuerda antes de la fecha,
- les avisa con una **alarma fuerte a pantalla completa** a la hora de cada medicina,
- registra si tomaron la medicina, y si no la confirman en 30 minutos **avisa por SMS a un familiar** que ellos autorizaron.

Se diseñó para personas con poca experiencia digital: letra grande, botones grandes, pocos pasos por pantalla, lectura en voz alta y alto contraste.

Límite ético que se muestra en la app (RF28): **no diagnostica, no receta, no cambia dosis y no reemplaza al médico.**

## 2. Pantallas (las 15 del diseño en Figma)

| # | Pantalla | Qué hace |
|---|---|---|
| 01 | Bienvenida | Explica qué datos se guardan y para qué. El usuario acepta el consentimiento. |
| 02 | Registro / Ingreso / PIN | Cuenta con correo y contraseña. Después, un PIN de 4 dígitos (y huella opcional) para entrar rápido. |
| 03 | Hoy | Saludo, próxima medicina con botón "Ya la tomé", próxima cita, tomas del día y aviso si una medicina se acaba. |
| 04 | ¿Qué desea agregar? | Elegir entre cita o medicina. |
| 05-07 | Nueva cita | Asistente de 4 pasos (motivo, lugar, día, hora) y confirmación "¡Cita guardada!". |
| 08-09 | Mis citas / Detalle | Lista de próximas y pasadas. Cómo llegar (Google Maps), cambiar fecha, cancelar, marcar asistencia. |
| 10-11 | Mis medicinas / Formulario | Nombre, dosis como dice la receta, horarios, fechas, quién la indicó y cantidad que queda. |
| 12 | Alarma | Pantalla completa aunque el celular esté bloqueado: "Ya la tomé" o "Recordar en 10 minutos" (máximo 3 veces). |
| 13 | Toma registrada | Confirmación positiva después de tomar la medicina. |
| 14 | Mi semana | Cuadro de 7 días: tomada, omitida o pendiente, y resumen de citas. |
| 15 | Ajustes | Tamaño de letra, alto contraste, voz, probar alarma, avisos de citas, huella, familiar, perfil, cerrar sesión y borrar datos. |

## 3. Arquitectura

**Clean Architecture por módulos (features).** Cada módulo tiene tres capas:

- `domain/`: las clases del negocio (`Appointment`, `Medication`, `DoseRecord`, `UserProfile`) y sus reglas. Por ejemplo, cuándo una toma está pendiente, tomada u omitida. No dependen de Firebase ni de la interfaz.
- `data/`: los **repositorios**, que leen y escriben en Firebase. La interfaz nunca habla directo con Firestore.
- `presentation/`: las pantallas (widgets de Flutter).

```
lib/
  main.dart            arranca Firebase, idioma español y alarmas
  app.dart             tema, tamaño de letra, pantalla inicial
  core/                tema y colores, formatos de fecha, ajustes, servicios (alarmas, voz), componentes comunes
  features/
    auth/              registro, ingreso, PIN, huella, perfil
    today/             pantalla Hoy
    appointments/      citas
    medications/       medicinas y tomas
    alarm/             alarma, toma registrada, Mi semana
    settings/          ajustes
android/app/src/main/kotlin/   código nativo para el SMS al familiar
```

**Manejo de estado: Riverpod.** Los datos se exponen como "providers". Cuando algo cambia en Firestore (por ejemplo, se agrega una medicina), el provider avisa y las pantallas se redibujan solas. Las alarmas también se reprograman automáticamente.

## 4. Cómo se conecta con Firebase

1. Se creó el proyecto **medialert-senior-c8c08** en la consola de Firebase (plan gratuito Spark).
2. Con la herramienta **FlutterFire CLI** (`flutterfire configure`) se registró la app Android y se generaron:
   - `lib/firebase_options.dart`: las claves públicas del proyecto.
   - `android/app/google-services.json`: el mismo dato, en el formato que usa Android.
3. En `main.dart`, `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` conecta la app al arrancar.

Estos archivos de configuración no son secretos. Identifican el proyecto, y la seguridad la dan las reglas del punto 4.3.

### 4.1 Firebase Authentication
Registro e ingreso con **correo y contraseña** (`createUserWithEmailAndPassword`, `signInWithEmailAndPassword`) y recuperación de contraseña por correo. Cada usuario recibe un identificador único (`uid`).

### 4.2 Cloud Firestore (base de datos)
Base de datos NoSQL de documentos. Todo lo de un usuario vive debajo de su `uid`:

```
users/{uid}                      perfil: nombre, año de nacimiento, familiar, consentimiento
users/{uid}/appointments/{id}    citas: motivo, lugar, fecha y hora, profesional, asistió
users/{uid}/medications/{id}     medicinas: nombre, dosis, horarios, fechas, quién la indicó, cantidad
users/{uid}/doses/{id}           tomas confirmadas o aplazadas
```

**Funciona sin internet (RF26).** Firestore guarda una copia local. Si no hay señal, la app sigue funcionando y sincroniza cuando vuelve la conexión.

### 4.3 Reglas de seguridad (`firestore.rules`)
```
match /users/{uid}/{document=**} {
  allow read, write: if request.auth != null && request.auth.uid == uid;
}
```
Cada persona solo puede leer y escribir sus propios datos (RNF13). Se publicaron con `firebase deploy --only firestore:rules`.

## 5. Cómo funcionan las alarmas

- Al guardar una medicina, la app programa en **Android** (no en un servidor) las alarmas de los próximos 7 días. Lo hace con `flutter_local_notifications`, usando alarmas exactas y a pantalla completa.
- Por eso suenan **aunque la app esté cerrada, el celular bloqueado o sin internet**.
- Cada toma tiene un estado calculado: *pendiente* hasta 30 minutos después de la hora, luego *omitida*, salvo que se confirme (*tomada*).
- Las citas tienen dos recordatorios configurables (por defecto 1 día antes y 2 horas antes).

## 6. Aviso al familiar por SMS (sin costo de servidor)

Para no pagar servicios (Cloud Functions o Twilio requieren plan de pago), el aviso sale **del propio celular**:

1. El usuario registra a su familiar y **autoriza** el aviso en Ajustes (RF24: consentimiento explícito).
2. Por cada toma se programa, con el `AlarmManager` de Android, una revisión 30 minutos después.
3. Si a esa hora la toma no está confirmada, un `BroadcastReceiver` en Kotlin (`MissedDoseReceiver.kt`) envía el SMS con `SmsManager`.

El SMS se cobra como un mensaje normal del plan del usuario.

## 7. Seguridad y privacidad

- **PIN** de 4 dígitos guardado cifrado en el celular (`flutter_secure_storage`, que usa el Keystore de Android). Nunca se sube a internet.
- **Huella** opcional (`local_auth`).
- **Borrar todos mis datos** (RF27): elimina citas, medicinas, tomas, perfil y la cuenta.
- Consentimiento explícito al inicio y para el aviso al familiar.
- En las pruebas solo se usaron datos ficticios (RNF15).

## 8. Tecnologías usadas

| Paquete | Para qué |
|---|---|
| Flutter / Dart | Framework de la app (Android 8.0 o superior) |
| firebase_core, firebase_auth, cloud_firestore | Conexión, cuentas y base de datos |
| flutter_riverpod | Manejo de estado |
| flutter_local_notifications + timezone | Alarmas y recordatorios a la hora de Lima |
| flutter_secure_storage | Guardar el PIN cifrado |
| local_auth | Huella digital |
| shared_preferences | Ajustes del usuario (letra, contraste, voz) |
| flutter_tts | Lectura en voz alta en español |
| url_launcher | Abrir Google Maps ("Cómo llegar") |
| intl, flutter_localizations | Fechas y textos en español |
| google_fonts | Tipografía Nunito de la guía de estilo |
| Kotlin (nativo) | Envío del SMS al familiar |

**Guía de estilo:** colores primario `#015364`, fondo `#F8F8FF`, éxito `#047857`, error `#B91C1C` y advertencia `#F59E0B`. Fuente Nunito. Texto base de 18 y botones de al menos 56 de alto.

## 9. Pruebas

- **Pruebas unitarias** (`flutter test`) de la lógica de tomas: estados pendiente, tomada y omitida, aplazar, fechas de inicio y fin.
- **Pruebas en emulador** con el **Firebase Emulator Suite**, una base de datos local para no ensuciar la real. Se probaron registro, PIN, alarma con la pantalla bloqueada, aplazar, confirmar, citas, ajustes y SMS al familiar.
- `flutter analyze` sin advertencias.

## 10. Qué falta (prioridad media y baja del informe)

Calendario mensual (RF19), volumen y tono propios de la alarma (RF23), foto del medicamento (RF12), lectura de receta con IA (RF29) e idioma quechua (RNF20).

## 11. Preguntas que podría hacer el profesor

- **¿Por qué las alarmas no dependen de internet?** Se programan en el sistema operativo del celular, no en un servidor.
- **¿Qué pasa si se pierde la conexión?** Firestore trabaja con su copia local y sincroniza después.
- **¿Cómo evitan que un usuario vea datos de otro?** Con las reglas de Firestore, que comparan el `uid` del usuario con la ruta de los datos.
- **¿Por qué SMS desde el celular y no notificaciones push al familiar?** Las push necesitan que el familiar tenga la app y un servidor (Cloud Functions, plan de pago). El SMS llega a cualquier celular, incluso uno básico, y cuesta cero en infraestructura.
- **¿Por qué Riverpod?** Separa la lógica de la interfaz, actualiza la pantalla cuando cambian los datos y es el que pedía el informe.
- **¿Cuánto cuesta mantenerla?** Nada: plan gratuito Spark de Firebase, que alcanza para miles de usuarios en lectura y escritura diaria.
