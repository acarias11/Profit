# Profit — Arquitectura de Firebase

Este documento describe **todo** el backend: servicios, colecciones de Firestore con cada campo, reglas de seguridad, índices, Cloud Functions, notificaciones y despliegue. Está escrito para copiar y pegar, así que los nombres de campos y colecciones son exactos. No los cambies sin actualizar también los modelos de Dart.

---

## 1. Servicios de Firebase

| Servicio | Para qué se usa |
|---|---|
| Authentication | Inicio de sesión con Google y correo/contraseña |
| Cloud Firestore | Base de datos (modo producción, región cercana, ej. `nam5`) |
| Cloud Functions (TypeScript, 2ª gen.) | Tareas programadas, recordatorios, siembra de datos |
| Cloud Scheduler | Lo crea Firebase automáticamente al desplegar funciones programadas |
| Cloud Messaging (FCM) | Notificaciones push |
| Storage | Imágenes de recibos (opcional) |
| Firebase AI Logic | Llamar a Gemini desde la app (registro por lenguaje natural) |
| App Check | Proteger Firestore, Storage y la IA de clientes falsos |

**Requisito:** el proyecto debe estar en el plan **Blaze** para desplegar Cloud Functions. Para uso personal el costo es casi cero (capa gratuita).

**Convenciones globales**
- **Dinero:** entero en centavos (`amountCents`). L 250.00 = `25000`. Nunca `double`.
- **Moneda:** código ISO en texto: `"HNL"` o `"USD"`.
- **Zona horaria:** `America/Tegucigalpa` (UTC−6, sin horario de verano).
- **Fechas:** cada fecha se guarda de dos formas: un `Timestamp` y una **llave de texto** (`dateKey = "2026-11-28"`). Las llaves sirven para consultar y agrupar sin problemas de zona horaria. El `Timestamp` se guarda a las **12:00 hora local** (18:00 UTC) del día.
- **Llaves de fecha:** `dateKey` `"YYYY-MM-DD"`; `monthKey` `"YYYY-MM"`; `weekKey` `"YYYY-Www"` (semana ISO, lunes a domingo, p. ej. `"2026-W48"`).
- **Ids:** automáticos de Firestore, excepto las transacciones generadas por programaciones (ver 3.2).
- **Todo cuelga de `users/{uid}`.** Un usuario solo puede leer y escribir sus propios datos.

---

## 2. Mapa de colecciones

```
config/
  holidays-HN                      (solo lectura para clientes)
users/{uid}
  transactions/{txId}
  categories/{categoryId}
  contexts/{contextId}
  schedules/{scheduleId}           (ingresos, gastos y suscripciones recurrentes)
  goals/{goalId}
    contributions/{contributionId}
  envelopes/{envelopeId}
  deviceTokens/{token}
```

---

## 3. Colecciones en detalle

### 3.1 `users/{uid}` (documento de perfil)

| Campo | Tipo | Req. | Descripción |
|---|---|---|---|
| `displayName` | string | sí | Nombre mostrado |
| `email` | string | no | Correo (si lo da el proveedor) |
| `photoUrl` | string | no | Foto del proveedor |
| `baseCurrency` | string | sí | `"HNL"` por defecto |
| `secondaryCurrency` | string | no | `"USD"` si maneja dos monedas |
| `timezone` | string | sí | `"America/Tegucigalpa"` |
| `workHoursPerWeek` | int | no | Para calcular el valor por hora (ej. 44) |
| `notificationPrefs` | map | sí | `{ enabled: bool, reminderHour: int, defaultDaysBefore: int }` (por defecto `true`, `9`, `1`) |
| `theme` | string | sí | `"dark"`, `"light"` o `"system"` (por defecto `"dark"`) |
| `onboardingDone` | bool | sí | `false` hasta terminar el onboarding |
| `createdAt` | timestamp | sí | Fecha de creación |

Ejemplo:
```json
{
  "displayName": "Angel",
  "baseCurrency": "HNL",
  "timezone": "America/Tegucigalpa",
  "workHoursPerWeek": 44,
  "notificationPrefs": { "enabled": true, "reminderHour": 9, "defaultDaysBefore": 1 },
  "theme": "dark",
  "onboardingDone": true,
  "createdAt": "<timestamp>"
}
```

### 3.2 `users/{uid}/transactions/{txId}`

| Campo | Tipo | Req. | Descripción |
|---|---|---|---|
| `type` | string | sí | `"income"` o `"expense"` |
| `amountCents` | int | sí | Mayor que 0 |
| `currency` | string | sí | `"HNL"` / `"USD"` |
| `categoryId` | string | sí | Id en `categories` |
| `contextId` | string | no | Id en `contexts` |
| `note` | string | no | Texto libre |
| `date` | timestamp | sí | Día de la transacción (12:00 hora local) |
| `dateKey` | string | sí | `"2026-11-28"` |
| `monthKey` | string | sí | `"2026-11"` |
| `weekKey` | string | sí | `"2026-W48"` |
| `source` | string | sí | `"manual"`, `"ai"`, `"ocr"` o `"schedule"` |
| `status` | string | sí | `"confirmed"` o `"pending"` |
| `scheduleId` | string | no | Si la generó una programación |
| `receiptPath` | string | no | Ruta en Storage del recibo |
| `createdAt` | timestamp | sí | |
| `updatedAt` | timestamp | sí | |

**Id determinístico para transacciones de programaciones:** `"{scheduleId}_{dateKey}"` (ej. `"abc123_2026-12-11"`). La función usa `create()` y si el documento ya existe lo ignora; así correr la función dos veces nunca duplica.

**Estado `pending`:** lo usan los ingresos de modo variable. El usuario confirma el monto real y se actualiza a `confirmed`. Los totales del dashboard solo suman `confirmed`.

Ejemplo:
```json
{
  "type": "expense", "amountCents": 25000, "currency": "HNL",
  "categoryId": "cat_comida", "contextId": "ctx_amigos", "note": "Pizza",
  "date": "<timestamp 2026-11-28 12:00 -06:00>",
  "dateKey": "2026-11-28", "monthKey": "2026-11", "weekKey": "2026-W48",
  "source": "ai", "status": "confirmed",
  "createdAt": "<timestamp>", "updatedAt": "<timestamp>"
}
```

### 3.3 `users/{uid}/categories/{categoryId}`

| Campo | Tipo | Req. | Descripción |
|---|---|---|---|
| `name` | string | sí | Ej. "Comida" |
| `icon` | string | sí | Clave de ícono (ej. `"utensils"`) |
| `colorHex` | string | sí | Ej. `"#FF6B6B"` |
| `type` | string | sí | `"expense"`, `"income"` o `"both"` |
| `sortOrder` | int | sí | Orden de aparición |
| `isDefault` | bool | sí | Sembrada por el sistema |
| `archived` | bool | sí | Oculta sin borrar (por defecto `false`) |

**Nunca borres una categoría con transacciones**: se archiva (`archived: true`).

### 3.4 `users/{uid}/contexts/{contextId}`

| Campo | Tipo | Req. | Descripción |
|---|---|---|---|
| `name` | string | sí | Ej. "Amigos" |
| `icon` | string | sí | Clave de ícono |
| `archived` | bool | sí | Por defecto `false` |

### 3.5 `users/{uid}/schedules/{scheduleId}`

Motor único para **ingresos, gastos recurrentes y suscripciones**.

| Campo | Tipo | Req. | Descripción |
|---|---|---|---|
| `type` | string | sí | `"income"`, `"expense"` o `"subscription"` |
| `name` | string | sí | Ej. "Salario", "Netflix" |
| `amountCents` | int | sí | Monto esperado |
| `currency` | string | sí | |
| `mode` | string | sí | `"fixed"` o `"variable"` |
| `categoryId` | string | no | Categoría de las transacciones generadas |
| `contextId` | string | no | |
| `rule` | map | sí | Ver abajo |
| `startDate` | string | sí | `dateKey` desde el cual rige |
| `endDate` | string | no | `dateKey` final (opcional) |
| `nextDate` | timestamp | sí | Próxima ocurrencia (12:00 hora local) |
| `nextDateKey` | string | sí | `dateKey` de la próxima ocurrencia (se usa en consultas) |
| `active` | bool | sí | `false` = pausada/cancelada (no se borra) |
| `reminderDaysBefore` | int | no | 1 a 3. Solo para `subscription` |
| `lastReminderForKey` | string | no | `nextDateKey` ya notificado (evita avisar dos veces) |
| `lastUsedAt` | timestamp | no | Última vez que el usuario marcó "la usé" |
| `note` | string | no | |
| `createdAt` / `updatedAt` | timestamp | sí | |

**`rule` (mapa):**

| Campo | Tipo | Descripción |
|---|---|---|
| `type` | string | `"weekly"`, `"biweekly"`, `"monthly"`, `"monthly_days"`, `"every_n_days"` |
| `days` | array de int | Días del mes (1-31). Para `monthly` (un solo día) y `monthly_days` (varios) |
| `weekday` | int | 1 (lunes) a 7 (domingo). Solo `weekly` |
| `intervalDays` | int | Solo `every_n_days` |
| `anchor` | string | `dateKey` de referencia. Solo `biweekly` y `every_n_days` |
| `adjust` | string | `"none"`, `"previous_business_day"` o `"next_business_day"` |

Reglas de comportamiento:
- Si un día no existe en el mes (31 en febrero), se usa el **último día del mes**.
- El ajuste solo trata fines de semana y los feriados de `config/holidays-HN`.
- Quincenal clásico = `monthly_days` con `days: [15, 30]` (30 cae al último día en febrero).

**Ejemplo, salario con pago los 11 y 26:**
```json
{
  "type": "income", "name": "Salario", "amountCents": 1250000, "currency": "HNL",
  "mode": "fixed", "categoryId": "cat_salario",
  "rule": { "type": "monthly_days", "days": [11, 26], "adjust": "previous_business_day" },
  "startDate": "2026-11-01",
  "nextDate": "<timestamp 2026-12-11 12:00 -06:00>", "nextDateKey": "2026-12-11",
  "active": true
}
```

**Ejemplo, suscripción:**
```json
{
  "type": "subscription", "name": "Netflix", "amountCents": 25000, "currency": "HNL",
  "mode": "fixed", "categoryId": "cat_suscripciones",
  "rule": { "type": "monthly", "days": [29], "adjust": "none" },
  "startDate": "2026-01-29", "nextDateKey": "2026-12-29",
  "nextDate": "<timestamp>", "active": true, "reminderDaysBefore": 1
}
```

### 3.6 `users/{uid}/goals/{goalId}` y `.../contributions/{id}`

**Meta:**

| Campo | Tipo | Req. | Descripción |
|---|---|---|---|
| `name` | string | sí | Ej. "Laptop nueva" |
| `targetCents` | int | sí | Monto objetivo |
| `savedCents` | int | sí | Acumulado (por defecto 0). Se actualiza con `FieldValue.increment` |
| `currency` | string | sí | |
| `deadlineKey` | string | no | `dateKey` de la fecha límite |
| `isPrimary` | bool | sí | Meta principal (la del tanque grande). Solo una |
| `icon` / `colorHex` | string | no | |
| `archived` | bool | sí | |
| `createdAt` | timestamp | sí | |

**Aporte (`contributions`):**

| Campo | Tipo | Req. |
|---|---|---|
| `amountCents` | int (puede ser negativo para retiros) | sí |
| `dateKey` | string | sí |
| `note` | string | no |
| `createdAt` | timestamp | sí |

Un aporte se guarda en un **batch**: crear la contribución + `goal.savedCents += amountCents`.

### 3.7 `users/{uid}/envelopes/{envelopeId}`

Id sugerido: `"{categoryId}_{monthKey}"` (uno por categoría y mes).

| Campo | Tipo | Descripción |
|---|---|---|
| `categoryId` | string | Categoría del sobre |
| `monthKey` | string | Mes al que aplica |
| `limitCents` | int | Tope del mes |
| `currency` | string | |

Lo gastado **no se guarda**: se calcula sumando transacciones `expense` `confirmed` de esa categoría y mes.

### 3.8 `users/{uid}/deviceTokens/{token}`

El id del documento es el token FCM.

| Campo | Tipo | Descripción |
|---|---|---|
| `platform` | string | `"android"` o `"ios"` |
| `updatedAt` | timestamp | Se refresca en cada inicio de sesión |

### 3.9 `config/holidays-HN`

Documento global (solo lectura para clientes, lo edita el administrador).
```json
{ "dates": ["2026-12-25", "2027-01-01"] }
```

### 3.10 Categorías y contextos por defecto (siembra)

**Gastos:** Comida, Transporte, Suscripciones, Hogar, Salud, Entretenimiento, Educación, Compras, Otros.
**Ingresos:** Salario, Freelance, Otros ingresos.
**Contextos:** Personal, Amigos, Trabajo, Familia, Pareja.

Ids sugeridos: `cat_comida`, `cat_transporte`, `cat_suscripciones`, `cat_salario`, `ctx_amigos`, etc. (prefijo `cat_` / `ctx_` + nombre en minúsculas sin tildes).

---

## 4. Reglas de seguridad de Firestore (`firestore.rules`)

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    function signedIn() { return request.auth != null; }
    function isOwner(uid) { return signedIn() && request.auth.uid == uid; }

    // Feriados: lectura para usuarios autenticados, escritura solo admin SDK.
    match /config/{doc} {
      allow read: if signedIn();
      allow write: if false;
    }

    match /users/{uid} {
      allow read, create, update: if isOwner(uid);
      allow delete: if false; // se borra con la función deleteAccountData

      match /transactions/{txId} {
        allow read, delete: if isOwner(uid);
        allow create, update: if isOwner(uid)
          && request.resource.data.type in ['income', 'expense']
          && request.resource.data.amountCents is int
          && request.resource.data.amountCents > 0
          && request.resource.data.status in ['confirmed', 'pending']
          && request.resource.data.source in ['manual', 'ai', 'ocr', 'schedule']
          && request.resource.data.dateKey is string
          && request.resource.data.monthKey is string
          && request.resource.data.weekKey is string;
      }

      match /goals/{goalId}/contributions/{cid} {
        allow read, write: if isOwner(uid);
      }

      match /{collection}/{docId} {
        allow read, write: if isOwner(uid)
          && collection in ['categories', 'contexts', 'schedules', 'goals',
                            'envelopes', 'deviceTokens'];
      }
    }
  }
}
```

Las Cloud Functions usan el Admin SDK, que **no pasa por estas reglas**.

### Reglas de Storage (`storage.rules`)

```
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /receipts/{uid}/{file} {
      allow read, write: if request.auth != null && request.auth.uid == uid
        && request.resource.size < 5 * 1024 * 1024
        && request.resource.contentType.matches('image/.*');
    }
  }
}
```

---

## 5. Índices (`firestore.indexes.json`)

Las consultas de un solo campo (por ejemplo `date` en un rango o `monthKey ==`) no necesitan índice manual. Estos sí:

```json
{
  "indexes": [
    { "collectionGroup": "transactions", "queryScope": "COLLECTION",
      "fields": [ { "fieldPath": "categoryId", "order": "ASCENDING" }, { "fieldPath": "date", "order": "DESCENDING" } ] },
    { "collectionGroup": "transactions", "queryScope": "COLLECTION",
      "fields": [ { "fieldPath": "type", "order": "ASCENDING" }, { "fieldPath": "date", "order": "DESCENDING" } ] },
    { "collectionGroup": "transactions", "queryScope": "COLLECTION",
      "fields": [ { "fieldPath": "contextId", "order": "ASCENDING" }, { "fieldPath": "date", "order": "DESCENDING" } ] },
    { "collectionGroup": "transactions", "queryScope": "COLLECTION",
      "fields": [ { "fieldPath": "scheduleId", "order": "ASCENDING" }, { "fieldPath": "date", "order": "DESCENDING" } ] },
    { "collectionGroup": "transactions", "queryScope": "COLLECTION",
      "fields": [ { "fieldPath": "status", "order": "ASCENDING" }, { "fieldPath": "date", "order": "DESCENDING" } ] },
    { "collectionGroup": "schedules", "queryScope": "COLLECTION_GROUP",
      "fields": [ { "fieldPath": "active", "order": "ASCENDING" }, { "fieldPath": "nextDateKey", "order": "ASCENDING" } ] },
    { "collectionGroup": "schedules", "queryScope": "COLLECTION_GROUP",
      "fields": [ { "fieldPath": "type", "order": "ASCENDING" }, { "fieldPath": "active", "order": "ASCENDING" }, { "fieldPath": "nextDateKey", "order": "ASCENDING" } ] }
  ],
  "fieldOverrides": []
}
```

### Consultas que usa cada pantalla

| Pantalla | Consulta | Índice |
|---|---|---|
| Inicio | `transactions` where `monthKey == actual` and `status == confirmed` | automático |
| Historial (mes) | `transactions` where `date >= inicioMes` and `date < inicioMesSiguiente` order by `date` desc | automático |
| Historial (filtro categoría) | igual + `categoryId == X` | `categoryId + date` |
| Detalle de suscripción | `transactions` where `scheduleId == X` order by `date` desc | `scheduleId + date` |
| Ingresos pendientes | `transactions` where `status == pending` | `status + date` |
| Suscripciones | `schedules` where `type == subscription` | automático |
| Función de cobros | `schedules` (grupo) where `active == true` and `nextDateKey <= hoy` | `active + nextDateKey` |
| Función de recordatorios | `schedules` (grupo) where `type == subscription`, `active == true`, `nextDateKey` en rango | `type + active + nextDateKey` |

El agrupado por semana del Historial se hace **en el cliente** usando `weekKey`.

---

## 6. Cloud Functions (TypeScript, 2ª generación)

Carpeta `functions/src/`. Dependencias: `firebase-admin`, `firebase-functions`. Región sugerida: la misma que Firestore.

### 6.1 `rules.ts` — cálculo de la próxima fecha

Trabaja con **fechas civiles de texto** (`"YYYY-MM-DD"`) para no sufrir con zonas horarias.

```ts
export type Rule = {
  type: 'weekly' | 'biweekly' | 'monthly' | 'monthly_days' | 'every_n_days';
  days?: number[]; weekday?: number; intervalDays?: number; anchor?: string;
  adjust: 'none' | 'previous_business_day' | 'next_business_day';
};

const pad = (n: number) => String(n).padStart(2, '0');
const key = (y: number, m: number, d: number) => `${y}-${pad(m)}-${pad(d)}`;
const parse = (k: string) => { const [y, m, d] = k.split('-').map(Number); return { y, m, d }; };
const daysInMonth = (y: number, m: number) => new Date(Date.UTC(y, m, 0)).getUTCDate();
export const addDays = (k: string, n: number) => {
  const { y, m, d } = parse(k);
  const t = new Date(Date.UTC(y, m - 1, d + n));
  return key(t.getUTCFullYear(), t.getUTCMonth() + 1, t.getUTCDate());
};
const isoWeekday = (k: string) => {
  const { y, m, d } = parse(k);
  const w = new Date(Date.UTC(y, m - 1, d)).getUTCDay();
  return w === 0 ? 7 : w;
};

function adjustDate(k: string, mode: Rule['adjust'], holidays: Set<string>): string {
  if (mode === 'none') return k;
  const step = mode === 'previous_business_day' ? -1 : 1;
  let c = k;
  while (isoWeekday(c) >= 6 || holidays.has(c)) c = addDays(c, step);
  return c;
}

// Siguiente fecha "cruda" (sin ajuste) estrictamente posterior a afterKey.
function nextRaw(rule: Rule, afterKey: string): string {
  switch (rule.type) {
    case 'weekly': {
      let c = addDays(afterKey, 1);
      while (isoWeekday(c) !== rule.weekday) c = addDays(c, 1);
      return c;
    }
    case 'biweekly':
    case 'every_n_days': {
      const n = rule.type === 'biweekly' ? 14 : rule.intervalDays!;
      let c = rule.anchor!;
      while (c <= afterKey) c = addDays(c, n);
      return c;
    }
    default: { // monthly y monthly_days
      const days = [...rule.days!].sort((a, b) => a - b);
      let { y, m } = parse(afterKey);
      for (let i = 0; i < 14; i++) {
        for (const d of days) {
          const c = key(y, m, Math.min(d, daysInMonth(y, m)));
          if (c > afterKey) return c;
        }
        m++; if (m > 12) { m = 1; y++; }
      }
      throw new Error('sin próxima fecha');
    }
  }
}

// Próxima ocurrencia (ya ajustada) estrictamente posterior a fromKey.
export function nextOccurrence(rule: Rule, fromKey: string, holidays = new Set<string>()): string {
  let cursor = fromKey;
  for (let i = 0; i < 400; i++) {
    const raw = nextRaw(rule, cursor);
    const adj = adjustDate(raw, rule.adjust, holidays);
    if (adj > fromKey) return adj;
    cursor = raw;
  }
  throw new Error('sin próxima fecha');
}

// Convierte "2026-12-11" al Timestamp de las 12:00 hora local (18:00 UTC).
export const noonLocal = (k: string) => new Date(`${k}T12:00:00-06:00`);
export const todayKey = () => new Date(Date.now() - 6 * 3600 * 1000).toISOString().slice(0, 10);
export const monthKeyOf = (k: string) => k.slice(0, 7);
export function weekKeyOf(k: string): string { // semana ISO
  const { y, m, d } = parse(k);
  const date = new Date(Date.UTC(y, m - 1, d));
  const day = date.getUTCDay() || 7;
  date.setUTCDate(date.getUTCDate() + 4 - day);
  const yearStart = new Date(Date.UTC(date.getUTCFullYear(), 0, 1));
  const week = Math.ceil(((date.getTime() - yearStart.getTime()) / 86400000 + 1) / 7);
  return `${date.getUTCFullYear()}-W${pad(week)}`;
}
```

**Pruebas obligatorias** (mismas en Dart):
| Entrada | Resultado esperado |
|---|---|
| `monthly_days [11,26]`, adjust `none`, desde `2026-11-28` | `2026-12-11` |
| `monthly_days [31]`, adjust `none`, desde `2026-02-01` | `2026-02-28` |
| `monthly_days [11,26]`, adjust `previous_business_day`, desde `2026-10-01` | `2026-10-09` (el 11 es domingo) |
| `weekKeyOf("2026-11-28")` | `2026-W48` |

### 6.2 `processDueSchedules` — crea las transacciones del día

Se ejecuta todos los días a las **00:30** hora de Honduras.

```ts
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { getFirestore, Timestamp, FieldValue } from 'firebase-admin/firestore';
import { nextOccurrence, noonLocal, todayKey, monthKeyOf, weekKeyOf } from './rules';

const db = getFirestore();

export const processDueSchedules = onSchedule(
  { schedule: '30 0 * * *', timeZone: 'America/Tegucigalpa' },
  async () => {
    const today = todayKey();
    const holidaysDoc = await db.doc('config/holidays-HN').get();
    const holidays = new Set<string>(holidaysDoc.data()?.dates ?? []);

    const snap = await db.collectionGroup('schedules')
      .where('active', '==', true)
      .where('nextDateKey', '<=', today).get();

    for (const doc of snap.docs) {
      const s = doc.data();
      const uid = doc.ref.parent.parent!.id;
      let due: string = s.nextDateKey;

      // Si la función estuvo caída, se ponen al día todas las fechas vencidas.
      while (due <= today) {
        if (s.endDate && due > s.endDate) { await doc.ref.update({ active: false }); break; }
        const txRef = db.doc(`users/${uid}/transactions/${doc.id}_${due}`);
        try {
          await txRef.create({
            type: s.type === 'income' ? 'income' : 'expense',
            amountCents: s.amountCents, currency: s.currency,
            categoryId: s.categoryId ?? null, contextId: s.contextId ?? null,
            note: s.name, date: Timestamp.fromDate(noonLocal(due)),
            dateKey: due, monthKey: monthKeyOf(due), weekKey: weekKeyOf(due),
            source: 'schedule', status: s.mode === 'variable' ? 'pending' : 'confirmed',
            scheduleId: doc.id,
            createdAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp(),
          });
        } catch (e: any) {
          if (e.code !== 6) throw e; // 6 = ALREADY_EXISTS: ya se creó, se ignora
        }
        due = nextOccurrence(s.rule, due, holidays);
      }
      await doc.ref.update({
        nextDateKey: due, nextDate: Timestamp.fromDate(noonLocal(due)),
        updatedAt: FieldValue.serverTimestamp(),
      });
    }
  });
```

### 6.3 `sendSubscriptionReminders` — recordatorios por FCM

Se ejecuta todos los días a las **09:00** hora de Honduras (para respetar `reminderHour` por usuario se puede cambiar a ejecución cada hora; en la versión inicial es una sola hora fija).

Lógica:
1. Consultar `schedules` (grupo) con `type == 'subscription'`, `active == true` y `nextDateKey` entre mañana y hoy + 3 días.
2. Por cada una: `diasFaltantes = nextDateKey − hoy`. Solo continuar si `diasFaltantes == (reminderDaysBefore ?? 1)` y `lastReminderForKey != nextDateKey`.
3. Leer los tokens de `users/{uid}/deviceTokens` (el `uid` sale de `doc.ref.parent.parent.id`) y verificar `notificationPrefs.enabled`.
4. Enviar con `getMessaging().sendEachForMulticast({ tokens, notification: { title: 'Netflix cobra mañana', body: 'L 250.00' }, data: { route: '/subscriptions' } })`.
5. Borrar los tokens que devuelvan `messaging/registration-token-not-registered`.
6. Guardar `lastReminderForKey = nextDateKey` en la schedule.

Texto del mensaje: título `"{name} cobra {mañana | en N días}"`, cuerpo `"{monto formateado}"`.

### 6.4 `onUserCreated` — siembra de datos

Disparador de autenticación (1ª generación: `functions.auth.user().onCreate`). Crea `users/{uid}` con los valores por defecto de 3.1 y, en un batch, las categorías y contextos de 3.10.

### 6.5 `deleteAccountData` — borrar cuenta

Función `onCall` que verifica `request.auth`, ejecuta `db.recursiveDelete(db.doc('users/' + uid))`, borra `receipts/{uid}/` en Storage y finalmente `getAuth().deleteUser(uid)`.

---

## 7. Notificaciones (FCM) en la app

1. Al iniciar sesión: `FirebaseMessaging.instance.requestPermission()` **solo después** de explicar para qué sirve (paso 3 del onboarding).
2. Obtener `getToken()` y guardarlo en `users/{uid}/deviceTokens/{token}` con `platform` y `updatedAt`.
3. Escuchar `onTokenRefresh` y repetir el guardado.
4. En primer plano mostrar la notificación con `flutter_local_notifications`; en segundo plano la muestra el sistema.
5. Al tocar la notificación, navegar a la ruta indicada en `data.route`.
6. **iOS:** subir la clave APNs (.p8) en Configuración del proyecto → Cloud Messaging.
7. **Android 13+:** declarar el permiso `POST_NOTIFICATIONS`.

---

## 8. IA (Firebase AI Logic)

La llamada a Gemini se hace **desde la app** con el paquete `firebase_ai`; no se necesita servidor propio. Activar **App Check** para proteger la cuota.

**Instrucción de sistema (resumen):**
> Eres un extractor de transacciones financieras. Recibes una frase en español y respondes **solo con JSON válido**, sin texto extra ni marcas de código, con exactamente estos campos: `type` (`"expense"` o `"income"`), `amountCents` (entero en centavos), `currency` (`"HNL"` por defecto), `categoryName` (una de las categorías enviadas), `contextName` (uno de los contextos enviados o `null`), `date` (`"YYYY-MM-DD"`, hoy si no se dice) y `note` (texto corto). Si no puedes determinar el monto, responde `{"error":"monto"}`.

**Flujo:** la app envía la frase + lista de nombres de categorías y contextos del usuario + la fecha de hoy → valida el JSON → mapea nombres a ids → muestra la pantalla de confirmación editable → guarda con `source: "ai"` solo al tocar Guardar.

**Privacidad:** a la IA solo se envía el texto de la transacción, nunca datos de cuenta, correo ni identificadores.

---

## 9. Pruebas locales y despliegue

```bash
# Emuladores (Auth, Firestore, Functions, Storage)
firebase emulators:start

# Desplegar por partes
firebase deploy --only firestore:rules,firestore:indexes
firebase deploy --only storage
firebase deploy --only functions
```

En Flutter, conectar a los emuladores en modo debug:
```dart
FirebaseFirestore.instance.useFirestoreEmulator('10.0.2.2', 8080); // Android emulator
await FirebaseAuth.instance.useAuthEmulator('10.0.2.2', 9099);
```

**Orden recomendado:** reglas e índices (T08) → funciones (T17 y T19) → verificar en la consola de Firebase que Cloud Scheduler creó los trabajos.

---

## 10. Checklist de seguridad y costos

- [ ] Reglas desplegadas y probadas con el emulador (un usuario no lee datos de otro).
- [ ] App Check activo para Firestore, Storage y Firebase AI Logic.
- [ ] No guardar números de tarjeta, cuentas bancarias ni documentos de identidad.
- [ ] Presupuesto y alertas de cobro configurados en Google Cloud.
- [ ] Las tareas programadas son 2 al día: costo prácticamente nulo en uso personal.
- [ ] Respaldo: exportación a CSV desde la app (T34).
