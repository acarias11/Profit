# Profit — Íconos de la app

Concepto: el **tanque líquido** de la app (círculo con olas) en verde menta `#3DDC97` sobre fondo oscuro `#0B0F14`. Es el mismo elemento del gráfico de ahorro y de la animación del splash.

| Archivo (`png/`) | Uso |
|---|---|
| `app_icon_1024.png` | Ícono principal (iOS, Play Store). Fondo opaco, sin esquinas redondeadas (el sistema las aplica) |
| `android_foreground_1024.png` | Capa frontal del ícono adaptivo de Android (transparente, contenido dentro de la zona segura) |
| `android_background_1024.png` | Capa de fondo del ícono adaptivo (color sólido) |
| `android_monochrome_1024.png` | Ícono temático de Android 13+ |
| `notification_96.png` | Ícono pequeño de notificaciones (blanco sobre transparente) |

Las fuentes vectoriales están en `svg/`.

## Configuración con `flutter_launcher_icons`

1. Copia los PNG a `assets/icons/` y agrega al `pubspec.yaml`:

```yaml
dev_dependencies:
  flutter_launcher_icons: any

flutter_launcher_icons:
  android: true
  ios: true
  image_path: "assets/icons/app_icon_1024.png"
  remove_alpha_ios: true
  adaptive_icon_background: "#0B0F14"
  adaptive_icon_foreground: "assets/icons/android_foreground_1024.png"
  adaptive_icon_monochrome: "assets/icons/android_monochrome_1024.png"
```

2. Ejecuta `dart run flutter_launcher_icons`.

## Ícono de notificaciones (FCM, Android)

1. Copia `notification_96.png` a `android/app/src/main/res/drawable/ic_notification.png`.
2. En `android/app/src/main/AndroidManifest.xml`, dentro de `<application>`:

```xml
<meta-data
    android:name="com.google.firebase.messaging.default_notification_icon"
    android:resource="@drawable/ic_notification" />
<meta-data
    android:name="com.google.firebase.messaging.default_notification_color"
    android:resource="@color/notification_color" />
```

3. Crea `android/app/src/main/res/values/colors.xml`:

```xml
<resources>
    <color name="notification_color">#3DDC97</color>
</resources>
```

## Splash

Para `flutter_native_splash` puedes reutilizar `android_foreground_1024.png` como imagen del splash sobre el color `#0B0F14`.
