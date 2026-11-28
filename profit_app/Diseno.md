# Profit — Diseño

Este documento define el diseño visual de la app. Las imágenes están en la carpeta `images/` (junto a este archivo) y se enlazan con rutas relativas. Todas las pantallas miden 390 × 844 px (exportadas a 2x).

> **Regla para quien implemente:** los valores de este documento son la fuente de verdad. No inventes colores, tamaños ni textos. Si falta algo, pregunta antes de decidir.

---

## 1. Colorimetría

Diseño **dark-first** (modo oscuro por defecto). El modo claro se hace después con los mismos roles semánticos.

| Rol | Hex | Uso |
|---|---|---|
| `background` | `#0B0F14` | Fondo de toda pantalla |
| `surface` | `#151B23` | Tarjetas, bottom nav, sheets |
| `surfaceAlt` | `#1E2733` | Avatar, burbuja de mensaje, segmento activo |
| `border` | `#222B36` | Bordes de tarjetas y separadores |
| `borderStrong` | `#2E3945` | Chips, botones secundarios, barras inactivas |
| `textPrimary` | `#F2F5F8` | Texto principal |
| `textMuted` | `#9AA6B2` | Texto secundario, etiquetas, íconos inactivos |
| `income` / `primary` | `#3DDC97` | Ingresos, ahorro, acción principal, ítem activo del nav, botón "+" |
| `expense` | `#FF6B6B` | Gastos, barra destacada del historial, "Cerrar sesión" |
| `ai` | `#7C5CFF` | Todo lo que sea IA u OCR |
| `aiSoft` | `#C9BEFF` | Texto sobre fondo violeta tenue |
| `warning` | `#FFB84D` | Alertas de cobro próximo |
| `info` | `#5AA9FF` | Categoría "Suscripciones" en la dona |

Fondos tintados (para alertas y tarjetas de IA), siempre con la misma fórmula: color base con opacidad.

| Uso | Fondo | Borde |
|---|---|---|
| Alerta de cobro | `#FFB84D` al 12 % | `#FFB84D` al 35 % |
| Detección / IA | `#7C5CFF` al 12-14 % | `#7C5CFF` al 45-55 % |
| Etiqueta "Gasto" | `#FF6B6B` al 15 % | — |

**Reglas de color**
- Verde = entra dinero, coral = sale dinero. Nunca uses rojo/verde como única señal: acompáñalo con signo `+` / `−` o un ícono (daltonismo).
- Violeta solo para IA/OCR. No lo uses para nada más.
- Texto sobre verde menta (`#3DDC97`) o violeta sólido siempre en `#0B0F14` (verde) o blanco (violeta).
- Contraste mínimo 4.5:1 en texto normal.

### Constantes en Dart

```dart
import 'package:flutter/material.dart';

class AppColors {
  static const background = Color(0xFF0B0F14);
  static const surface = Color(0xFF151B23);
  static const surfaceAlt = Color(0xFF1E2733);
  static const border = Color(0xFF222B36);
  static const borderStrong = Color(0xFF2E3945);
  static const textPrimary = Color(0xFFF2F5F8);
  static const textMuted = Color(0xFF9AA6B2);
  static const income = Color(0xFF3DDC97);
  static const expense = Color(0xFFFF6B6B);
  static const ai = Color(0xFF7C5CFF);
  static const aiSoft = Color(0xFFC9BEFF);
  static const warning = Color(0xFFFFB84D);
  static const info = Color(0xFF5AA9FF);
}
```

---

## 2. Tipografía, espaciado y forma

- **Fuente:** Inter (Google Fonts, paquete `google_fonts`). Para montos usar números tabulares: `FontFeature.tabularFigures()`.
- **Tamaños:** título de pantalla 22 / 700; monto grande 34 / 700; monto de tarjeta 16-24 / 600-700; cuerpo 14; etiqueta secundaria 12-13; texto de nav 11.
- **Padding horizontal de pantalla:** 20.
- **Separación vertical entre tarjetas:** 12-14.
- **Radios:** tarjetas grandes 20; tarjetas internas y alertas 16; botones y campos 12; chips 16; avatar y botón "+" circulares.
- **Zona táctil mínima:** 44 × 44 (el botón "+" mide 56 × 56).
- **Íconos:** trazo de 1.8, estilo outline (usar `lucide_icons` o equivalentes). Nada de emojis como íconos.

---

## 3. Navegación

Material 3 `NavigationBar`, 84 px de alto, con 5 destinos. El botón central "+" sobresale 26 px hacia arriba y abre el sheet de la pantalla 5.

| Posición | Destino | Ícono |
|---|---|---|
| 1 | Inicio | casa |
| 2 | Historial | reloj |
| 3 | **+** | más (botón circular verde) |
| 4 | Ahorro | gota |
| 5 | Suscripciones | flechas circulares |

El perfil y los ajustes **no** están en el nav: se abren desde el avatar (círculo con la inicial) arriba a la derecha de Inicio. Las pantallas 6 y 7 se muestran sin bottom nav (pantalla completa con botón de volver).

---

## 4. Pantallas

### 4.1 Inicio
![Inicio](images/01-inicio.png)

- Saludo con el nombre y el mes actual; avatar abre Perfil y ajustes.
- Tarjeta de balance del mes (monto grande, variación vs. mes anterior en verde si sube).
- Dos mini tarjetas: Ingresos (verde, `+`) y Gastos (coral, `−`).
- Dona de gastos por categoría con leyenda y porcentajes (cada categoría con color propio, siempre con su etiqueta de texto).
- Tarjeta "Tus gastos de este mes equivalen a X horas de trabajo".
- Alerta ámbar del próximo cobro de suscripción (solo si hay uno en los próximos días).

### 4.2 Ahorro
![Ahorro](images/02-ahorro.png)

- Meta principal en un tanque circular que se llena con una ola animada (el porcentaje va dentro del agua, texto oscuro).
- Tarjeta de plan inverso: "Para el [fecha] aparta L X por semana" y etiqueta de estado (Adelantado / Al día / Atrasado).
- Lista de otras metas con barra de progreso.

### 4.3 Suscripciones
![Suscripciones](images/03-suscripciones.png)

- Totales por mes y por año.
- Lista de próximos cobros (inicial de la suscripción en un cuadro de color, fecha, monto). El más cercano se resalta en ámbar.
- Tarjeta violeta "Detectado por Profit" para una suscripción sin uso, con botones Cancelar y Mantener.
- Tocar una suscripción abre su detalle editable (monto, ciclo, día de cobro, categoría, días de aviso, pausar, cancelar).

### 4.4 Historial
![Historial](images/04-historial.png)

- Selector Semana / Mes / Año y chips de categoría.
- Gráfico de barras por semana; la semana más alta va en coral y con su monto encima.
- Al tocar una barra se muestra el desglose: días de esa semana (expandibles) y, dentro de cada día, los gastos individuales con su categoría.
- Los montos de gasto van en coral.

### 4.5 Menú del botón "+"
![Menú Agregar](images/05-menu-agregar.png)

Bottom sheet sobre fondo oscurecido con cuatro opciones: **Hablar o escribir con IA** (tarjeta violeta grande), **Escanear recibo**, **Gasto**, **Ingreso**. Gasto e Ingreso abren el mismo formulario con un selector arriba.

### 4.6 Registrar con IA
![Registrar con IA](images/06-agregar-ia.png)

- La frase del usuario aparece como burbuja.
- La IA propone una tarjeta con tipo, monto, categoría, contexto, fecha y nota. **Siempre es editable y nada se guarda hasta tocar Guardar.**
- Barra inferior con campo de texto, botón de cámara (OCR) y botón de micrófono (violeta).

### 4.7 Perfil y ajustes
![Perfil y ajustes](images/07-perfil.png)

Secciones: **Ingresos y fechas de pago** (salario, monto por pago, ajuste de fin de semana, tipo fijo/variable, horas por semana), **General** (moneda, notificaciones, apariencia) y **Datos y cuenta** (exportar CSV, cerrar sesión en coral).

---

## 5. Splash y onboarding

- **Splash nativo** (`flutter_native_splash`): fondo `#0B0F14` y logo centrado. Dura lo que tarda en inicializar Firebase; sin retrasos artificiales.
- **Animación opcional** del logo como tanque llenándose (Rive o Lottie), menos de 1.5 s.
- **Onboarding** de máximo 3 pantallas: (1) moneda, (2) cómo te pagan (días y monto, con opción personalizada), (3) permiso de notificaciones con explicación.

---

## 6. Notas de implementación

- Los datos de las imágenes son de ejemplo (montos, nombres de suscripciones, fechas). No los guardes ni los uses como valores por defecto.
- El gráfico líquido se implementa con `CustomPainter` (dos ondas senoidales con desfase animado) recortado por un círculo.
- La dona y las barras se implementan con `fl_chart`.
- Los mockups editables viven en el lienzo de diseño de Claude; estas imágenes son una exportación de referencia.
