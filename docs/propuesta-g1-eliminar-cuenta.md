# Propuesta G1 — Eliminar la cuenta (`DELETE /me`)

**Estado:** aprobada e **implementada** (2026-12-01) en el backend, la web y la app, con dos
cambios respecto a esta propuesta:

1. La página pública es **`/eliminar-cuenta`** (no `/cuenta/eliminar`): todo `/cuenta/*` exige sesión.
2. `SUPABASE_SECRET_KEY` **no** se hace obligatoria (podría impedir arrancar producción si falta):
   sin ella `DELETE /me` responde `503 ACCOUNT_DELETION_UNAVAILABLE` y el servidor avisa al arrancar
   en producción. Para publicar la app, la clave debe estar configurada en el servidor.

También: las cuentas con roles de personal (incluido el administrador de la demostración) reciben
`409 STAFF_ACCOUNT`; el reintento es `npm run accounts:purge-auth`.

## 1. Por qué hace falta

- **Google Play** exige, en apps que permiten crear cuentas, poder eliminarla **desde la app** y
  además una **URL web** donde pedirlo sin tener la app instalada.
- **App Store** (directriz 5.1.1(v)) exige poder iniciar la eliminación desde la app.
- La política de privacidad de la web ya lo promete (apartado 4): «Puedes pedir su supresión en
  cualquier momento: se suprimirán o anonimizarán, salvo lo que debamos conservar por ley», y los
  pedidos, tickets y facturas se conservan los plazos legales (con carácter general, seis años).

Sin esto **no se puede publicar** la app (bloquea la Fase 10).

## 2. Lo que ya existe en el backend (leído, no modificado)

| Pieza | Situación |
|---|---|
| `Profile.deletedAt` | Existe. `ensureProfile` ya rechaza con `403 ACCOUNT_DISABLED` a un perfil con `deletedAt` |
| Pedidos, facturas, puntos, canjes, cupones usados | Relación `onDelete: Restrict` con el perfil: **no se puede borrar la fila del perfil** sin perder datos que la ley obliga a conservar |
| Direcciones, roles, carrito, claves de idempotencia | `onDelete: Cascade` (datos que sí se pueden borrar) |
| `SUPABASE_SECRET_KEY` | Variable opcional, hoy solo para subir imágenes; con ella el backend puede borrar el usuario de Supabase Auth (`auth.admin.deleteUser`) |
| `Profile.email` único | Si el perfil conservara el correo, esa persona **no podría volver a registrarse** con él (`409 ACCOUNT_CONFLICT`) |

Conclusión: la eliminación tiene que ser **anonimización + borrado lógico del perfil + borrado del
usuario en Supabase**, no un borrado físico.

## 3. Contrato propuesto

```
DELETE /api/v1/me
Authorization: Bearer <token>
Content-Type: application/json

{ "confirm": "ELIMINAR" }
```

- `confirm` evita borrados por error (una llamada accidental o repetida no basta).
- **204 No Content** si se ha eliminado.

| Error | Cuándo |
|---|---|
| `400 VALIDATION_ERROR` | Falta `confirm` o no es `ELIMINAR` |
| `409 ACTIVE_ORDERS` | Hay pedidos en curso (`PENDING_PAYMENT`, `NEW`, `ACCEPTED`, `PREPARING`, `READY`, `OUT_FOR_DELIVERY`): primero deben terminar o cancelarse |
| `409 STAFF_ACCOUNT` | La cuenta tiene roles de personal (`ADMIN`, `STAFF`, `KITCHEN`) o es `OWNER_EMAIL`: se gestiona desde la web por un administrador (regla 9 de la app) |
| `401` / `403 ACCOUNT_DISABLED` | Como en el resto de rutas |

## 4. Qué hace el servidor (una transacción)

| Dato | Acción |
|---|---|
| Perfil | `deletedAt = now()`; `email = deleted-<id>@deleted.invalid` (único y en minúsculas, libera el correo real); `fullName = "Cuenta eliminada"`; `username`, `phone`, `taxId` = `null`; `marketingConsent = false` |
| Direcciones | Borrado físico |
| Carrito y claves de idempotencia | Borrado físico |
| Roles | No aplica (las cuentas con roles se rechazan) |
| Pedidos **sin factura completa** | Anonimizar la copia del cliente: `customerName = "Cliente eliminado"`, `customerEmail` = el correo anónimo, `customerPhone` y `delivery*` (nombre, líneas, notas) = `null`; se conservan código postal, ciudad, importes, productos y estados (contabilidad y estadística) |
| Pedidos con **factura completa** (`Invoice` tipo `INVOICE`) | La factura **no se toca** (obligación fiscal: nombre, NIF y dirección del cliente deben conservarse). Del pedido se anonimizan teléfono, correo y notas de entrega |
| Tickets (`RECEIPT`, factura simplificada) | No llevan datos del cliente: se conservan |
| Puntos de FORNEA CLUB | La cuenta y el libro de movimientos se conservan (son inmutables y dependen de los pedidos), pero quedan **sin dueño identificable**; el saldo se pierde (avisarlo antes) |
| Recompensas `AVAILABLE` | Pasan a `CANCELLED` (sin devolver puntos) |
| Notificaciones pendientes | Se cancelan; en las enviadas se borra el cuerpo (`bodyText`, `bodyHtml`) y el `recipient` pasa al correo anónimo |
| Registro de auditoría | Se añade `ACCOUNT_DELETED` (sin datos personales) |

**Después** de confirmar la transacción, el servidor borra el usuario en Supabase Auth con la clave
secreta. Si esa llamada falla, la cuenta ya está desactivada y anonimizada (no puede usarse); el
fallo se registra y un script de mantenimiento (`scripts/`) reintenta los perfiles con `deletedAt`
cuyo usuario siga en Supabase. En producción `SUPABASE_SECRET_KEY` pasaría a ser **obligatoria**.

## 5. Web (también requiere autorización)

1. «Mi cuenta» → **«Eliminar mi cuenta»**, con la misma explicación y confirmación que la app.
2. Página pública **`/cuenta/eliminar`** (la URL que pide Google Play): explica qué se borra y qué
   se conserva, y permite hacerlo iniciando sesión (o indica el correo de contacto de la política
   de privacidad).

## 6. App (cuando exista el endpoint)

- Perfil → Más → **«Eliminar mi cuenta»** → pantalla que explica qué se borra, qué se conserva y
  que se pierden los puntos; el usuario escribe `ELIMINAR` para habilitar el botón.
- `AccountRepository.deleteAccount()` → `DELETE /me` con `{confirm}`; al recibir 204: cerrar sesión
  local, vaciar el carrito del móvil, volver a Inicio y mostrar «Tu cuenta se ha eliminado».
- Mensajes propios para `ACTIVE_ORDERS` y `STAFF_ACCOUNT`; sin red, no se da por eliminada.
- Pruebas de widget y del repositorio con `FakeHttpAdapter`.

## 7. Pruebas propuestas en el backend

- 204 y anonimización completa (perfil, pedidos, direcciones, notificaciones).
- Factura completa intacta; tickets intactos; libro de puntos intacto.
- 409 con pedido en curso; 409 con roles de personal o `OWNER_EMAIL`; 400 sin `confirm`.
- Tras eliminar: el token antiguo recibe 403 y el mismo correo puede registrarse de nuevo como
  cuenta nueva.
- Fallo simulado de Supabase: la cuenta queda desactivada y el script la recupera.

## 8. Decisiones que debe tomar el responsable

1. Autorizar el cambio del backend (`DELETE /me`, script de reintento, `SUPABASE_SECRET_KEY`
   obligatoria en producción).
2. Autorizar los cambios de la web (botón y página `/cuenta/eliminar`).
3. Confirmar los plazos y datos a conservar con un asesor (esta propuesta sigue la política de
   privacidad publicada, pero no es asesoramiento legal).
