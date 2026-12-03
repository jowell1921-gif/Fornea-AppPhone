# Formularios de Play Console — FORNEA (demo)

Respuestas para Play Console → **Panel → «Configura tu aplicación»** (o Política → Contenido de la
aplicación). Sacadas del código de la app (`pubspec.yaml`, manifiesto, pantallas) y del backend
(versión 1.0.0+1, 2026-12-03). Si la app cambia lo que recoge, hay que actualizarlas.

## 1. Política de privacidad

`https://forneapizzeria.es/legal/privacidad`

## 2. Acceso a la aplicación

- **«Todas o algunas funciones están restringidas»** (pedidos, perfil y puntos piden iniciar sesión).
- Instrucciones (nombre: «Cuenta de demostración»):
  - Usuario: el correo de la cuenta «Cliente Demo» (lo escribe el propietario; no va en el repositorio).
  - Contraseña: la de esa cuenta (ídem).
  - Texto de ayuda: «Perfil → Iniciar sesión → con correo. La app es una demostración: los pedidos
    no se preparan y los pagos con tarjeta usan Stripe en modo prueba (tarjeta 4242 4242 4242 4242,
    cualquier fecha futura y CVC). También se puede pagar en efectivo.»
- ¿Inicio de sesión con varios pasos u OTP? **No.**

## 3. Anuncios

**No**, la app no contiene anuncios (no hay ningún SDK de publicidad).

## 4. Clasificación del contenido (cuestionario IARC)

- Correo: `hola@lowbitkode.com`.
- Categoría: **«Todos los demás tipos de aplicaciones»** (no es juego ni red social).
- Violencia, miedo, sexualidad, lenguaje, drogas, apuestas: **No** a todo.
- ¿Los usuarios pueden interactuar o comunicarse entre sí? **No.**
- ¿Comparte la ubicación del usuario con otros usuarios? **No.**
- ¿Permite comprar productos digitales? **No** (solo comida, bienes físicos).
- ¿Alcohol o tabaco? **Sí, alcohol:** la carta de demostración vende «Cerveza lager»
  (`seed-demo-data.ts`). Tabaco: No.
- Resultado esperado: una clasificación algo mayor (p. ej. PEGI 12 / Adolescentes) por la referencia
  al alcohol. Es correcto declararlo: ocultarlo puede suponer la retirada de la app.

## 5. Público objetivo y contenido

- Edades: **18 y más** (hay pagos y cuentas; así la app no entra en la política de Familias).
- ¿Puede atraer a niños sin querer? **No.**

## 6. Seguridad de los datos

### Preguntas generales

| Pregunta | Respuesta |
|---|---|
| ¿Recoge o comparte datos de los tipos obligatorios? | **Sí** |
| ¿Se cifran todos los datos en tránsito? | **Sí** (solo HTTPS; el release rechaza http) |
| Métodos para crear cuenta | **Nombre de usuario y contraseña** (correo) y **OAuth** (Google) |
| URL para eliminar la cuenta | `https://forneapizzeria.es/eliminar-cuenta` |
| ¿Permite borrar algunos datos sin borrar la cuenta? | **Sí** (direcciones, carrito) |

**Compartir:** **ninguno.** Supabase, Stripe, Railway y Vercel actúan como proveedores de
servicios del responsable; Google no lo considera «compartir». La app no lleva analítica,
publicidad ni informes de fallos.

### Datos recogidos

| Tipo (Play) | Dato real | ¿Obligatorio? | Finalidad |
|---|---|---|---|
| Información personal → **Nombre** | Nombre completo (perfil, pedidos, factura) | Obligatorio | Funcionalidad, Gestión de la cuenta |
| Información personal → **Correo** | Correo de la cuenta | Obligatorio | Funcionalidad, Gestión de la cuenta, Comunicaciones (correos del pedido) |
| Información personal → **ID de usuario** | Identificador de Supabase | Obligatorio | Funcionalidad, Gestión de la cuenta |
| Información personal → **Dirección** | Direcciones de entrega y de facturación | Opcional | Funcionalidad |
| Información personal → **Teléfono** | Teléfono del perfil y del pedido | Opcional | Funcionalidad |
| Información personal → **Otra información** | NIF/CIF (solo al pedir factura completa) | Opcional | Funcionalidad, Prevención de fraudes, seguridad y cumplimiento |
| Información financiera → **Historial de compras** | Pedidos, importes, puntos FORNEA CLUB | Obligatorio | Funcionalidad, Gestión de la cuenta, Prevención de fraudes, seguridad y cumplimiento |
| Actividad en apps → **Otro contenido generado por el usuario** | Notas del pedido y de la línea | Opcional | Funcionalidad |

Para cada uno: **recogido: sí · compartido: no · tratado de forma efímera: no**.

**No** se recoge: ubicación (el código postal lo escribe el usuario y va dentro de «Dirección»),
datos de tarjeta (se introducen en la página de Stripe, la app nunca los ve), contactos, fotos,
archivos, identificadores del dispositivo, analítica ni diagnósticos.

## 7. Otras declaraciones

| Formulario | Respuesta |
|---|---|
| Aplicación gubernamental | No |
| Funciones financieras | Ninguna (pago de comida mediante Stripe, no es app financiera) |
| Salud | No |
| Aplicación de noticias | No |
| ID de publicidad | No se usa |
