# FORNEA — App móvil

Aplicación móvil de **FORNEA** para clientes (Android e iOS), hecha con Flutter. Es el cliente móvil
de la plataforma existente: usa la misma API REST, los mismos usuarios (Supabase Auth), pedidos,
pagos y puntos que la web. **No tiene backend propio** y no calcula precios: todo lo decide el servidor.

## Requisitos

| Herramienta | Versión probada |
|---|---|
| Flutter (incluye Dart) | 3.50.1 estable · Dart 3.14.0 |
| Android Studio (SDK y emulador) | 2026.2.2 |
| VS Code + extensiones Dart y Flutter | 3.146 |
| Emulador Android | API 37 (x86_64) |

iOS solo se puede compilar en macOS con Xcode.

## Puesta en marcha

Desde la carpeta raíz del proyecto:

```powershell
flutter pub get      # descarga las dependencias
flutter run          # compila y abre la app en el emulador o el móvil conectado
```

En VS Code basta con elegir el dispositivo en la barra de estado y pulsar **F5**. Con la app en marcha,
al guardar un archivo se aplica la recarga en caliente.

### Servidor y cuentas: archivo de configuración

La app lee de un archivo JSON, al compilar, a qué servidor se conecta y con qué proyecto de
Supabase (las cuentas, las mismas que en la web):

| Variable | Para qué |
|---|---|
| `API_BASE_URL` | API REST |
| `WEB_BASE_URL` | Web: sirve las imágenes con rutas relativas (`/image/…`) |
| `SUPABASE_URL` | Proyecto de Supabase Auth (el mismo que la web) |
| `SUPABASE_PUBLISHABLE_KEY` | Clave **publicable** de Supabase (`sb_publishable_…`). Nunca la secreta |

Los archivos reales (`config/dev.json` para el móvil, `config/emulator.json` para el emulador)
**no se suben a Git**; en el repositorio solo está la plantilla `config/dev.example.json`. Para
crearlos, copia la plantilla y rellénala con los valores de `NEXT_PUBLIC_SUPABASE_*` de la web.

Antes de lanzar la app, arranca el backend y la web de `Pizzeria FORNO` (cada uno en su terminal):

```powershell
docker compose up -d                 # en Pizzeria FORNO (base de datos)
cd backend;  npm run dev             # API en http://localhost:4000
cd frontend; npm run dev             # web en http://localhost:3000
```

**En un móvil Android real por cable USB** (depuración USB activada; en Xiaomi también «Instalar
vía USB»). Desde la carpeta de la app, se crea un túnel por el cable para que el `localhost` del
móvil sea el del PC (repetirlo cada vez que se reconecta el cable) y se lanza:

```powershell
adb devices                                    # muestra el número de serie del móvil
adb reverse tcp:4000 tcp:4000                  # API
adb reverse tcp:3000 tcp:3000                  # web
flutter run -d <serie> --dart-define-from-file=config/dev.json
```

**En el emulador** (`10.0.2.2` es el `localhost` del PC visto desde él):
`flutter run --dart-define-from-file=config/emulator.json`.

**Desde VS Code** (▶ / F5): crea `.vscode/launch.json` (no se sube a Git) con una configuración por
entorno que pase `"args": ["--dart-define-from-file=config/dev.json"]` y elígela en «Ejecutar y
depurar». Con el botón ▶ sin esa opción, la app arranca sin cuentas.

Sin archivo, en debug la app usa el servidor local del emulador y funciona sin cuentas. En la
versión publicada todas las variables son **obligatorias**. HTTP sin cifrar solo se permite en debug
y solo hacia el PC de desarrollo (`android/app/src/debug/res/xml/network_security_config.xml`). La
sesión se guarda cifrada (Keystore en Android, Keychain en iOS).

## Comandos de calidad

| Comando | Qué hace |
|---|---|
| `dart format lib test integration_test` | Da formato al código |
| `flutter analyze` | Análisis estático (reglas en `analysis_options.yaml`) |
| `flutter test` | Ejecuta las pruebas de `test/` (sin red: el servidor se simula) |
| `flutter test --coverage` | Igual, y guarda la cobertura en `coverage/lcov.info` (ignorado por Git) |

Antes de dar por terminada una tarea, los tres primeros deben terminar sin errores.

`test/quality/` comprueba las pantallas principales en un móvil pequeño con la letra al 200 %
(sin desbordes) y las guías de accesibilidad de Flutter (tamaño táctil, etiquetas y contraste).

### Prueba de extremo a extremo (en el móvil)

`integration_test/cash_order_test.dart` usa la app real contra el **backend local**: inicia
sesión, añade un producto, crea un pedido **en efectivo** para recoger y lo cancela. Nunca usa el
pago online.

1. Crea `config/e2e.json` (ignorado por Git) copiando `config/dev.json` y añadiendo
   `"E2E_EMAIL"` y `"E2E_PASSWORD"` de una cuenta de pruebas con el perfil completo.
2. Con el móvil conectado, los túneles `adb reverse` activos y el backend en marcha:

```
flutter test integration_test/cash_order_test.dart -d <serie> --dart-define-from-file=config/e2e.json
```

## Versión de producción

Requiere `config/prod.json` (ignorado por Git; misma forma que `config/dev.example.json`, con
la API `https://api.forneapizzeria.es/api/v1` y la web `https://forneapizzeria.es`). En release la
app exige https y se niega a arrancar con direcciones `http://`.

```powershell
# Desde la carpeta del proyecto. APK para probar en un móvil (≈ 21 MB):
flutter build apk --release --target-platform android-arm64 --obfuscate --split-debug-info=build/symbols --dart-define-from-file=config/prod.json
```

- `--obfuscate` cambia los nombres internos del código Dart; `--split-debug-info` guarda aparte
  (en `build/symbols`) lo necesario para leer los errores. **Conserva esa carpeta de cada versión
  publicada**: sin ella no se pueden traducir los informes de fallos (`flutter symbolize`).
- R8 (en `android/app/build.gradle.kts`) reduce y ofusca la parte Android.
- Si el build falla con «package dev.flutter.plugins.integration_test does not exist» (pasa tras
  `flutter test` o la prueba de extremo a extremo): `flutter clean` y volver a compilar.
- Medir el rendimiento en el móvil: `flutter run --profile -d <serie> --dart-define-from-file=config/dev.json`
  y abrir DevTools (enlace que muestra la consola) → Performance. El modo profile solo permite
  HTTP sin cifrar hacia el PC (`localhost`), para poder medir contra el backend local.

### Firma de Android (Google Play)

El release se firma con la **clave de subida** del responsable del proyecto (Play App Signing:
Google guarda la clave definitiva). El `.jks` y `android/key.properties` NO están en Git
(`android/.gitignore`) y deben tener copia de seguridad: sin ellos no se pueden publicar
actualizaciones (Google puede cambiar la clave de subida, pero es un trámite lento).

1. Crear la clave (una sola vez), fuera del proyecto:
   `& "C:\Program Files\Android\Android Studio1\jbr\bin\keytool.exe" -genkeypair -v -keystore "$env:USERPROFILE\fornea-keys\upload-keystore.jks" -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
2. Copiar `android/key.properties.example` como `android/key.properties` y rellenarlo.
3. Compilar el paquete para Google Play:
   `flutter build appbundle --obfuscate --split-debug-info=build/symbols --dart-define-from-file=config/prod.json`
   → `build/app/outputs/bundle/release/app-release.aab`.
4. Comprobar la firma (desde Git Bash: en PowerShell la opción `-J` se rompe y el `keytool` en
   español falla al imprimir):
   `keytool -J-Duser.language=en -printcert -jarfile build/app/outputs/bundle/release/app-release.aab`
   → `Owner: CN=…` con el titular, no `CN=Android Debug`.

Sin `key.properties` el release se firma con la clave de depuración (Gradle avisa): sirve para
probar, pero Google Play lo rechaza.

### Icono y pantalla de arranque

Se generan desde `assets/branding/` (no se incluyen en la app) con
`flutter_launcher_icons.yaml` y `flutter_native_splash.yaml`. Si cambia el logotipo de la web:

```powershell
node tool/make_branding.cjs "<ruta de Pizzeria FORNO>\frontend" "<ruta de Pizzeria FORNO>\frontend\public\image\logo-fornea.webp" assets/branding
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

Después, desinstala la app del móvil antes de instalarla (el escritorio guarda el icono antiguo).

La pantalla de arranque nativa es solo blanca. Después, la app muestra su bienvenida
(`lib/features/splash/`): la pizza animada de `assets/animations/pizza.json` (Lottie) durante
5 s desde que está en pantalla; con «Quitar animaciones» en el sistema se entra directamente.

## Estructura

```
lib/
├── main.dart              # arranque: licencias de fuentes + ProviderScope
├── app.dart               # widget raíz: tema y router
├── core/                  # piezas compartidas por todas las funcionalidades
│   ├── theme/             # colores, espaciados, tipografías y tema de Material 3
│   ├── navigation/        # rutas, GoRouter (provider de Riverpod) y barra inferior
│   ├── widgets/           # componentes comunes: estados vacío, carga y error, etiquetas, imagen
│   └── formatting/        # formato de importes (solo presentación)
├── features/              # una carpeta por funcionalidad
│   ├── home/  catalog/  cart/  orders/  profile/
│   │   └── presentation/  # pantallas y widgets (más adelante: data/ y domain/)
└── dev/                   # pantallas SOLO de desarrollo (no se incluyen en la versión publicada)
assets/fonts/              # Inter y Barlow Condensed con sus licencias OFL
test/                      # pruebas, con la misma estructura que lib/
docs/                      # documentación del proyecto
android/  ios/             # proyectos nativos (identificador io.fornea.app)
```

La arquitectura (por funcionalidades, con MVVM y Riverpod) se describe en
[`docs/auditoria-fase-0.md`](docs/auditoria-fase-0.md), apartado 6.

## Documentación

| Tema | Dónde |
|---|---|
| Auditoría del backend, endpoints, carencias y plan | `docs/auditoria-fase-0.md` |
| Contrato de la API y guía para Flutter (proyecto web) | `Pizzeria FORNO/docs/api/` y `Pizzeria FORNO/docs/flutter/` |
