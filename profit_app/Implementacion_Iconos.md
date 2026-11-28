# Profit — Cómo implementar los íconos

Guía paso a paso para poner el ícono de la app, el ícono de notificaciones y el splash en un proyecto Flutter. Cada paso dice **qué archivo tocar** y **qué escribir**. Hazlos en orden.

> **Reglas:** no cambies los nombres de los archivos, no edites los PNG y no inventes rutas. Si algo falla, ve a la sección 7 (problemas comunes).

---

## 1. Archivos que vas a usar

Están en la carpeta `Profit_Icons/` que viene junto a este documento.

| Archivo | Tamaño | Para qué sirve |
|---|---|---|
| `png/app_icon_1024.png` | 1024×1024, opaco | Ícono principal (iOS y Play Store) |
| `png/android_foreground_1024.png` | 1024×1024, transparente | Capa frontal del ícono adaptivo de Android |
| `png/android_background_1024.png` | 1024×1024, color `#0B0F14` | Fondo del ícono adaptivo (opcional: se puede usar solo el color) |
| `png/android_monochrome_1024.png` | 1024×1024, blanco sobre transparente | Ícono temático de Android 13+ |
| `png/splash_logo_512.png` | 512×512, transparente | Logo del splash |
| `android_notification/drawable-*/ic_notification.png` | 24 a 96 px, blanco sobre transparente | Ícono pequeño de notificaciones |
| `svg/*.svg` | vectorial | Fuentes editables (no se usan en la app) |

Colores de marca: fondo `#0B0F14`, verde `#3DDC97`.

---

## 2. Paso 1 — Copiar los archivos al proyecto

1. Crea la carpeta `assets/icons/` en la raíz del proyecto Flutter.
2. Copia ahí estos cuatro archivos de `png/`:
   - `app_icon_1024.png`
   - `android_foreground_1024.png`
   - `android_monochrome_1024.png`
   - `splash_logo_512.png`
3. No hace falta registrar `assets/icons/` en la sección `assets:` del `pubspec.yaml`: los paquetes de abajo leen los archivos directamente, no la app en ejecución.

Resultado esperado:
```
profit/
  assets/icons/
    app_icon_1024.png
    android_foreground_1024.png
    android_monochrome_1024.png
    splash_logo_512.png
```

---

## 3. Paso 2 — Ícono de la app (Android e iOS)

### 3.1 Agregar el paquete

Edita `pubspec.yaml`. En `dev_dependencies` agrega (o ejecuta `flutter pub add --dev flutter_launcher_icons`):

```yaml
dev_dependencies:
  flutter_launcher_icons: any
```

### 3.2 Configuración

Al final del `pubspec.yaml` (al nivel de `flutter:` y `dev_dependencies:`, sin sangría) agrega:

```yaml
flutter_launcher_icons:
  android: true
  ios: true
  image_path: "assets/icons/app_icon_1024.png"
  remove_alpha_ios: true
  adaptive_icon_background: "#0B0F14"
  adaptive_icon_foreground: "assets/icons/android_foreground_1024.png"
  adaptive_icon_foreground_inset: 0
  adaptive_icon_monochrome: "assets/icons/android_monochrome_1024.png"
```

Qué hace cada línea:
- `image_path`: ícono para iOS y para Android antiguo.
- `remove_alpha_ios: true`: quita la transparencia, que la App Store no acepta.
- `adaptive_icon_background`: color de fondo del ícono adaptivo de Android.
- `adaptive_icon_foreground`: capa frontal (el tanque).
- `adaptive_icon_foreground_inset: 0`: el tanque ya viene con margen de seguridad dentro del PNG; con `0` no se encoge de nuevo. **Si tu versión del paquete marca error por una clave desconocida, borra esta línea.**
- `adaptive_icon_monochrome`: ícono para el tema dinámico de Android 13+.

### 3.3 Generar

```bash
dart run flutter_launcher_icons
```

Debe terminar con un mensaje de éxito y modificar `android/app/src/main/res/mipmap-*` y `ios/Runner/Assets.xcassets/AppIcon.appiconset`.

### 3.4 Nombre de la app (opcional pero recomendado)

- **Android:** en `android/app/src/main/AndroidManifest.xml`, en la etiqueta `<application>`, deja `android:label="Profit"`.
- **iOS:** en `ios/Runner/Info.plist`, la clave `CFBundleDisplayName` con el valor `Profit`.

---

## 4. Paso 3 — Ícono de notificaciones (Android)

Android exige que el ícono pequeño de una notificación sea **blanco sobre transparente**. Por eso se usa un archivo aparte y no el ícono de la app (si usas el de la app se ve como un cuadrado blanco).

### 4.1 Copiar los íconos por densidad

Copia las cinco carpetas de `Profit_Icons/android_notification/` dentro de `android/app/src/main/res/`:

```
android/app/src/main/res/
  drawable-mdpi/ic_notification.png      (24 px)
  drawable-hdpi/ic_notification.png      (36 px)
  drawable-xhdpi/ic_notification.png     (48 px)
  drawable-xxhdpi/ic_notification.png    (72 px)
  drawable-xxxhdpi/ic_notification.png   (96 px)
```

Si alguna carpeta ya existe, solo agrega el archivo dentro.

### 4.2 Color de acento

Crea o edita `android/app/src/main/res/values/colors.xml`:

```xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="notification_color">#3DDC97</color>
</resources>
```

Si el archivo ya existe, agrega solo la línea `<color ...>` dentro de `<resources>`.

### 4.3 Manifiesto (FCM)

En `android/app/src/main/AndroidManifest.xml`, **dentro** de `<application>` (antes de `</application>`):

```xml
<meta-data
    android:name="com.google.firebase.messaging.default_notification_icon"
    android:resource="@drawable/ic_notification" />
<meta-data
    android:name="com.google.firebase.messaging.default_notification_color"
    android:resource="@color/notification_color" />
```

Con esto, las notificaciones push que llegan con la app cerrada usan el ícono y el color correctos.

### 4.4 Notificaciones locales (app abierta)

Cuando uses `flutter_local_notifications` (para mostrar notificaciones con la app en primer plano), inicialízalo con el mismo ícono:

```dart
const androidInit = AndroidInitializationSettings('@drawable/ic_notification');
const initSettings = InitializationSettings(android: androidInit);
await flutterLocalNotificationsPlugin.initialize(initSettings);
```

Y en el detalle de cada notificación:

```dart
const androidDetails = AndroidNotificationDetails(
  'profit_reminders',          // id del canal
  'Recordatorios',             // nombre del canal
  icon: '@drawable/ic_notification',
  color: Color(0xFF3DDC97),
);
```

---

## 5. Paso 4 — Splash con el logo

Si ya configuraste `flutter_native_splash` en la tarea T05 del plan, solo actualiza la imagen. Si no, agrégalo:

```bash
flutter pub add --dev flutter_native_splash
```

En `pubspec.yaml`:

```yaml
flutter_native_splash:
  color: "#0B0F14"
  image: assets/icons/splash_logo_512.png
  android_12:
    color: "#0B0F14"
    image: assets/icons/android_foreground_1024.png
```

Generar:

```bash
dart run flutter_native_splash:create
```

Notas:
- `splash_logo_512.png` es para Android antiguo e iOS; en Android 12+ se usa la sección `android_12`.
- No añadas retrasos artificiales: el splash se quita cuando Firebase termina de iniciar (ver `Plan_Implementacion.md`, tarea T05).

---

## 6. Paso 5 — Verificación

Marca cada punto antes de dar la tarea por terminada:

- [ ] `flutter clean && flutter pub get` sin errores.
- [ ] `flutter run` en Android: el ícono del launcher muestra el tanque verde sobre fondo oscuro.
- [ ] Mantén presionado el ícono y arrástralo: en launchers con máscara circular o cuadrada el tanque **no se corta**.
- [ ] Android 13+ con "íconos temáticos" activado: aparece el tanque monocromático con los colores del sistema.
- [ ] Al abrir la app no hay pantalla blanca; se ve el fondo `#0B0F14` con el logo.
- [ ] Notificación de prueba (consola de Firebase → Cloud Messaging → "Enviar mensaje de prueba"): el ícono pequeño es el tanque blanco, con acento verde, **no** un cuadrado blanco.
- [ ] iOS (si aplica): `flutter build ios` no se queja de canal alfa y el ícono se ve en el simulador.

---

## 7. Problemas comunes

| Problema | Causa | Solución |
|---|---|---|
| El ícono no cambia en el teléfono | El sistema guarda el ícono anterior | Desinstala la app y vuelve a instalarla; luego `flutter clean` y `flutter run` |
| Error "unknown key" en `flutter_launcher_icons` | Versión del paquete sin esa opción | Quita `adaptive_icon_foreground_inset` o `adaptive_icon_monochrome`, o actualiza el paquete |
| El tanque se ve muy pequeño o muy grande en Android | Se aplicó dos veces el margen | Confirma `adaptive_icon_foreground_inset: 0` |
| App Store rechaza el ícono por transparencia | Falta quitar el canal alfa | Confirma `remove_alpha_ios: true` y vuelve a ejecutar el generador |
| La notificación muestra un cuadrado blanco | Se está usando el ícono de la app o el PNG no es blanco puro | Usa `ic_notification` (blanco sobre transparente) y revisa el manifiesto del paso 4.3 |
| El ícono temático no aparece | Solo funciona en Android 13+ con la opción activada | Actívala en Ajustes → Fondo de pantalla y estilo → Íconos temáticos |
| Error "resource not found" al compilar | Carpeta mal ubicada | `ic_notification.png` debe estar en `res/drawable-*`, no en `mipmap-*` |

---

## 8. Cambiar el ícono más adelante

1. Reemplaza los PNG de `assets/icons/` **conservando los mismos nombres y tamaños**.
2. Vuelve a ejecutar `dart run flutter_launcher_icons` y `dart run flutter_native_splash:create`.
3. Desinstala la app del dispositivo y vuelve a instalarla para ver el cambio.
