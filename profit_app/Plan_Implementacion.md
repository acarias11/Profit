# Profit — Plan de implementación

Plan paso a paso para construir Profit con **Flutter + Firebase**. Está escrito para que se pueda ejecutar **una tarea a la vez**, incluso con modelos pequeños.

Documentos relacionados (léelos antes de empezar):
- `Profit_Spec.md`: qué hace la app.
- `Diseno.md`: colores, pantallas e imágenes.
- `Arquitectura_Firebase.md`: colecciones, reglas, índices y Cloud Functions.

---

## 0. Reglas para quien implemente (humano o modelo)

1. **Una tarea a la vez, en orden.** No saltes tareas ni adelantes trabajo de fases futuras.
2. **No inventes.** Nombres de colecciones, campos, colores y textos salen de los otros documentos. Si algo no está definido, pregunta.
3. **Dinero siempre como entero en centavos** (`amountCents`), nunca `double`.
4. **Fechas:** se guardan como `Timestamp` (UTC) más las llaves de texto `dateKey`, `monthKey`, `weekKey` definidas en la arquitectura. Zona horaria del usuario: `America/Tegucigalpa` (UTC-6, sin horario de verano).
5. **Cada tarea termina con su criterio de aceptación cumplido** y `flutter analyze` sin errores antes de pasar a la siguiente.
6. **La IA propone, el usuario confirma.** Nada generado por IA/OCR se guarda sin pantalla de confirmación.
7. Haz un commit por tarea con el mensaje `T##: descripción corta`.

---

## 1. Gráfico secuencial de tareas

```mermaid
flowchart TD
  subgraph F0[Fase 0 - Preparación]
    T01[T01 Proyecto Flutter y repo] --> T02[T02 Proyecto Firebase y FlutterFire]
    T02 --> T03[T03 Estructura y paquetes]
    T03 --> T04[T04 Tema y constantes]
  end
  subgraph F1[Fase 1 - Base]
    T05[T05 Splash y onboarding] --> T06[T06 Autenticación]
    T06 --> T07[T07 Navegación y sheet +]
    T07 --> T08[T08 Reglas e índices Firestore]
  end
  subgraph F2[Fase 2 - Transacciones]
    T09[T09 Modelos Dart] --> T10[T10 Repositorios]
    T10 --> T11[T11 Formulario gasto/ingreso]
    T11 --> T12[T12 Categorías y contextos]
    T12 --> T13[T13 Inicio dashboard]
    T13 --> T14[T14 Historial semanal]
  end
  subgraph F3[Fase 3 - Programaciones]
    T15[T15 Motor de reglas] --> T16[T16 Perfil y ajustes]
    T16 --> T17[T17 CF processDueSchedules]
    T17 --> T18[T18 Suscripciones CRUD]
    T18 --> T19[T19 CF recordatorios y FCM]
    T19 --> T20[T20 Dinero disponible por día]
  end
  subgraph F4[Fase 4 - Ahorro]
    T21[T21 Metas y aportes] --> T22[T22 Tanque líquido]
    T22 --> T23[T23 Plan inverso]
    T23 --> T24[T24 Sobres de presupuesto]
  end
  subgraph F5[Fase 5 - IA y OCR]
    T25[T25 Registro con IA] --> T26[T26 OCR de recibos]
    T26 --> T27[T27 Horas de vida]
    T27 --> T28[T28 Suscripciones olvidadas]
  end
  subgraph F6[Fase 6 - Extras]
    T29[T29 Simulador] --> T30[T30 Modo lo compro]
    T30 --> T31[T31 Resumen semanal]
    T31 --> T32[T32 Retos y rachas]
  end
  subgraph F7[Fase 7 - Cierre]
    T33[T33 Pruebas] --> T34[T34 Exportar CSV]
    T34 --> T35[T35 Pulido y accesibilidad]
    T35 --> T36[T36 Build de release]
  end
  F0 --> F1 --> F2 --> F3 --> F4 --> F5 --> F6 --> F7
```

Menús de restaurantes y widget de pantalla de inicio quedan **fuera del alcance inicial** (ver sección 10).

---

## 2. Fase 0 — Preparación

### T01 Proyecto Flutter y repositorio
- **Hacer:** `flutter create profit --org com.tuorg --platforms android,ios`; inicializar git; crear `.gitignore` estándar; primer commit.
- **Aceptación:** `flutter run` abre la app de ejemplo.

### T02 Proyecto Firebase y FlutterFire
- **Hacer:**
  1. Crear proyecto en la consola de Firebase y **cambiarlo al plan Blaze** (necesario para Cloud Functions; tiene capa gratuita).
  2. Activar: Authentication (Google y correo), Cloud Firestore (modo producción, región cercana, ej. `us-central1` o `nam5`), Storage, Cloud Messaging.
  3. Instalar CLI: `npm i -g firebase-tools` y `dart pub global activate flutterfire_cli`.
  4. Ejecutar `flutterfire configure` y seleccionar el proyecto.
  5. En la carpeta del repo: `firebase init` con Firestore, Functions (TypeScript), Storage y Emulators.
- **Aceptación:** existen `firebase.json`, `firestore.rules`, `firestore.indexes.json`, carpeta `functions/` y `lib/firebase_options.dart`.

### T03 Estructura de carpetas y paquetes
- **Paquetes (`pubspec.yaml`):** `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_messaging`, `firebase_storage`, `cloud_functions`, `firebase_ai`, `flutter_riverpod`, `go_router`, `fl_chart`, `intl`, `google_fonts`, `flutter_local_notifications`, `google_mlkit_text_recognition`, `image_picker`, `freezed_annotation`, `json_annotation` (dev: `build_runner`, `freezed`, `json_serializable`, `flutter_lints`), `google_sign_in`, `flutter_native_splash` (dev), `lucide_icons`.
- **Carpetas:**
```
lib/
  core/        theme/ routes/ utils/ widgets/
  data/        models/ repositories/ services/
  features/    home/ history/ savings/ subscriptions/ ai_entry/ add/ settings/ onboarding/ auth/
  main.dart
functions/src/   index.ts  schedules.ts  reminders.ts  users.ts  rules.ts
```
- **Aceptación:** `flutter pub get` sin errores y carpetas creadas.

### T04 Tema y constantes de diseño
- **Hacer:** copiar `AppColors` de `Diseno.md`; crear `AppTheme.dark()` con Material 3, fondo `background`, tarjetas `surface`, fuente Inter, y un widget `AppCard` (radio 20, borde `border`). Crear `Money.format(int cents, String currency)` con `intl`.
- **Aceptación:** una pantalla de prueba muestra una tarjeta con los colores correctos.

---

## 3. Fase 1 — Base

### T05 Splash y onboarding (estructura)
- **Hacer:** `flutter_native_splash` con fondo `#0B0F14` y el logo; pantalla de onboarding de 3 pasos con `PageView` (moneda, forma de pago, notificaciones). Por ahora solo guarda en memoria; la persistencia llega en T16.
- **Aceptación:** al abrir la app no hay pantalla blanca y el onboarding avanza.

### T06 Autenticación
- **Hacer:** inicio de sesión con Google y correo/contraseña; `authStateProvider` con Riverpod; redirección con `go_router` (sin sesión → login; con sesión → onboarding o inicio según `onboardingDone`).
- **Aceptación:** puedes iniciar y cerrar sesión; el usuario aparece en Authentication.

### T07 Navegación y sheet "+"
- **Hacer:** `StatefulShellRoute` con 4 ramas (Inicio, Historial, Ahorro, Suscripciones) y `NavigationBar` de 5 espacios con el botón central "+" (56 × 56, verde `#3DDC97`). El botón abre un `showModalBottomSheet` con las 4 opciones de `Diseno.md` (pantalla 4.5), por ahora sin acciones. El avatar abre la ruta `/settings`.
- **Aceptación:** el estado de cada pestaña se conserva al cambiar entre ellas.

### T08 Reglas e índices de Firestore
- **Hacer:** copiar `firestore.rules`, `storage.rules` y `firestore.indexes.json` de `Arquitectura_Firebase.md`; ejecutar `firebase deploy --only firestore:rules,firestore:indexes,storage`.
- **Aceptación:** con el emulador, un usuario no puede leer datos de otro (prueba manual o `@firebase/rules-unit-testing`).

---

## 4. Fase 2 — Transacciones

### T09 Modelos Dart
- **Hacer:** con `freezed`, crear `AppUser`, `Transaction`, `Category`, `Context`, `Schedule`, `ScheduleRule`, `Goal`, `Contribution`, `Envelope` exactamente con los campos de `Arquitectura_Firebase.md`. Incluir `fromFirestore`/`toFirestore`. Crear `DateKeys` con funciones `dateKey(DateTime)`, `monthKey(DateTime)`, `weekKey(DateTime)` (semana ISO, lunes a domingo) usando la zona `America/Tegucigalpa`.
- **Aceptación:** prueba unitaria: `weekKey(2026-11-28)` devuelve `2026-W48`.

### T10 Repositorios
- **Hacer:** `TransactionRepository` (crear, editar, borrar, `watchByRange(start,end)`, `watchByMonth(monthKey)`), `CategoryRepository`, `ContextRepository`. Todo bajo `users/{uid}/...`. Providers de Riverpod.
- **Aceptación:** crear una transacción de prueba aparece en Firestore con todos los campos y llaves de fecha.

### T11 Formulario de gasto/ingreso
- **Hacer:** pantalla `AddTransactionPage` con selector Gasto/Ingreso arriba, teclado numérico propio para el monto, categoría, contexto, fecha (por defecto hoy) y nota. Guardar con `source: manual`.
- **Aceptación:** registrar un gasto toma 3 toques o menos (monto, categoría, guardar).

### T12 Categorías y contextos
- **Hacer:** al crear la cuenta se siembran las categorías y contextos por defecto (lista en la arquitectura, función `onUserCreated`; mientras tanto sembrar desde la app si la colección está vacía). Pantalla para crear, editar y archivar (en Ajustes).
- **Aceptación:** el formulario de T11 lista las categorías sembradas.

### T13 Inicio (dashboard)
- **Hacer:** pantalla 4.1: balance del mes, ingresos, gastos, dona de gastos por categoría (`fl_chart` `PieChart`), tarjeta de horas de trabajo (se completa en T27, por ahora oculta) y alerta de cobro (se completa en T19).
- **Aceptación:** los números coinciden con la suma de las transacciones del mes.

### T14 Historial semanal
- **Hacer:** pantalla 4.4. Consulta por rango del mes; agrupa en cliente por `weekKey` (semanas lunes-domingo recortadas al mes). `BarChart` con la semana de mayor gasto en coral; al tocar una barra se muestra el desglose por día (expandible) y gastos individuales. Selector Semana/Mes/Año y chips de categoría filtran.
- **Aceptación:** tocar una barra despliega los gastos de esa semana y los totales cuadran.

---

## 5. Fase 3 — Programaciones (ingresos, gastos y suscripciones)

### T15 Motor de reglas
- **Hacer:** implementar `nextOccurrence(rule, from)` en **Dart** (`lib/core/utils/schedule_rules.dart`) y en **TypeScript** (`functions/src/rules.ts`) con la misma lógica y los mismos casos de prueba. Tipos de regla: `weekly`, `biweekly`, `monthly`, `monthly_days`, `every_n_days`; ajuste `none`, `previous_business_day`, `next_business_day`; día 31 en mes corto cae en el último día.
- **Casos de prueba obligatorios:** `monthly_days [11,26]` desde 2026-11-28 → 2026-12-11; `monthly_days [31]` desde 2026-02-01 → 2026-02-28; 26 de agosto 2026 es miércoles (sin ajuste) y 11 de octubre 2026 es domingo (con `previous_business_day` → viernes 9).
- **Aceptación:** las pruebas pasan en ambos lenguajes.

### T16 Perfil y ajustes
- **Hacer:** pantalla 4.7. Guardar en `users/{uid}`: moneda, horas por semana, notificaciones, tema. Sección de ingresos: crea/edita una `schedule` de `type: income` (nombre "Salario", monto, regla personalizada con los días elegidos, ajuste de fin de semana, `mode` fijo o variable). Conectar el onboarding (T05) para guardar esos datos y marcar `onboardingDone`.
- **Aceptación:** configurar días 11 y 26 crea una schedule con `nextDate` correcto.

### T17 Cloud Function `processDueSchedules`
- **Hacer:** función programada diaria (00:30, `America/Tegucigalpa`) como se describe en la arquitectura. Crea la transacción con id determinístico `{scheduleId}_{dateKey}`; si `mode == variable`, `status: pending`. Calcula y guarda el siguiente `nextDate`.
- **Aceptación:** en el emulador, ejecutar la función dos veces seguidas no duplica transacciones.

### T18 Suscripciones (CRUD)
- **Hacer:** pantalla 4.3: totales mensual/anual, próximos cobros, detalle editable (monto, ciclo, día, categoría, días de aviso), pausar y cancelar (`active: false`, nunca borrar). Botón para agregar suscripción.
- **Aceptación:** editar el monto cambia el total mensual al instante.

### T19 Recordatorios y FCM
- **Hacer:** registrar el token FCM en `users/{uid}/deviceTokens/{token}` al iniciar sesión; pedir permiso de notificaciones con contexto; función `sendSubscriptionReminders` diaria (09:00) según la arquitectura; mostrar la alerta ámbar en Inicio (T13).
- **Aceptación:** una suscripción con cobro mañana y `reminderDaysBefore = 1` dispara un push.

### T20 Dinero disponible por día
- **Hacer:** en Inicio, calcular `(balance disponible − gastos programados hasta el próximo pago) / días hasta el próximo pago` usando la próxima `schedule` de ingreso. Mostrar "Te quedan L X por día hasta tu próximo pago (en N días)".
- **Aceptación:** al cambiar la fecha de pago cambia el número de días.

---

## 6. Fase 4 — Ahorro

### T21 Metas y aportes
- **Hacer:** CRUD de metas (`goals`) y aportes (`contributions`). Un aporte actualiza `savedCents` de la meta en un **batch** (crear contribución + `FieldValue.increment`).
- **Aceptación:** aportar L 100 suma L 100 a la meta y crea el registro.

### T22 Tanque líquido
- **Hacer:** widget `LiquidTank` con `CustomPainter`: círculo recortado, dos ondas senoidales con desfase animado (`AnimationController` de 4 s en bucle) y el porcentaje al centro en texto oscuro. Debe animar la subida del nivel al cambiar el porcentaje.
- **Aceptación:** se ve como la pantalla 4.2.

### T23 Plan inverso
- **Hacer:** para una meta con fecha límite: `semanasRestantes = ceil(días hasta deadline / 7)`; `aportePorSemana = (target − saved) / semanasRestantes`. Estado: Adelantado / Al día / Atrasado comparando lo ahorrado con lo que debería llevar a la fecha.
- **Aceptación:** los números cambian al mover la fecha límite.

### T24 Sobres de presupuesto
- **Hacer:** `envelopes` por categoría y mes con `limitCents`; el gastado se calcula sumando transacciones de esa categoría y mes. Tanque que se vacía al gastar; aviso al llegar al 80 % y al 100 %.
- **Aceptación:** registrar un gasto reduce el nivel del sobre correspondiente.

---

## 7. Fase 5 — IA y OCR

### T25 Registro con IA (lenguaje natural)
- **Hacer:** con `firebase_ai` (Gemini vía Firebase AI Logic), enviar el texto del usuario con un prompt de sistema que exige **solo JSON**: `{type, amountCents, currency, categoryName, contextName, date, note}`. Validar el JSON; mapear nombres a ids existentes; mostrar la pantalla 4.6 con todo editable. Guardar con `source: ai` solo al tocar Guardar. Activar App Check.
- **Aceptación:** "gasté 250 en pizza con los panas" produce gasto de L 250, categoría Comida, contexto Amigos, fecha hoy.

### T26 OCR de recibos
- **Hacer:** `image_picker` + `google_mlkit_text_recognition` (en el dispositivo). Extraer texto, buscar el total (línea con "total" y el mayor monto), fecha y comercio; mostrar en la misma pantalla de confirmación con `source: ocr`. La imagen se sube a Storage solo si el usuario lo decide (`receipts/{uid}/{txId}.jpg`).
- **Aceptación:** una foto de un recibo prellena monto y comercio.

### T27 Horas de vida
- **Hacer:** `valorPorHora = ingresoMensual / (horasPorSemana × 4.33)`. Mostrar en Inicio y en el detalle de cada gasto "≈ X h de trabajo".
- **Aceptación:** cambiar las horas por semana en Ajustes cambia el resultado.

### T28 Detector de suscripciones olvidadas
- **Hacer:** registrar `lastUsedAt` (el usuario marca "la usé"); si pasan más de 45 días, mostrar la tarjeta violeta de la pantalla 4.3 con el total pagado acumulado (suma de transacciones de esa schedule).
- **Aceptación:** una suscripción sin uso por 60 días muestra la tarjeta.

---

## 8. Fase 6 — Extras

### T29 Simulador "qué pasa si"
Pantalla con deslizadores (cancelar suscripciones, ahorrar X más por mes) que recalcula la fecha de llegada a una meta en vivo.

### T30 Modo "¿lo compro?"
Antes de una compra grande: cooldown configurable de 24-48 h, impacto en metas y en horas de vida, y qué recortar para cubrirla.

### T31 Resumen semanal
Notificación del domingo y tarjeta tipo "Wrapped": día de más gasto, categoría top, racha sin gasto hormiga. Calculado en cliente al abrir la app.

### T32 Retos y rachas
Retos como "7 días sin delivery" sobre una categoría; racha mostrada en Inicio.

---

## 9. Fase 7 — Cierre

### T33 Pruebas
Pruebas unitarias de reglas, llaves de fecha, plan inverso y horas de vida; pruebas de las reglas de Firestore con emulador; una prueba de integración del flujo "agregar gasto".

### T34 Exportar CSV
En Ajustes → Datos: exportar transacciones a CSV (fecha, tipo, monto, categoría, contexto, nota) y compartir con la hoja nativa.

### T35 Pulido y accesibilidad
Revisar contraste, etiquetas semánticas en íconos, estados vacíos y de error, animaciones de transición, modo claro.

### T36 Build de release
Íconos y splash finales, firma de Android, `flutter build appbundle`, y perfil de TestFlight para iOS si aplica.

---

## 10. Fuera del alcance inicial

- **Menús de restaurantes:** no hay API pública fiable; si se hace, empezar con lugares favoritos cargados a mano o por foto, y que elegir platos cree un "gasto planeado".
- **Widget de pantalla de inicio** (`home_widget`).
- **Importar movimientos del banco.**

---

## 11. Orden sugerido en el tiempo

| Semana | Tareas |
|---|---|
| 1 | T01–T08 |
| 2 | T09–T12 |
| 3 | T13–T16 |
| 4 | T17–T20 |
| 5 | T21–T24 |
| 6 | T25–T28 |
| 7+ | T29–T36 |
