import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:fornea/app.dart';
import 'package:fornea/core/config/app_config.dart';
import 'package:fornea/core/network/retry_policy.dart';
import 'package:fornea/core/theme/font_licenses.dart';
import 'package:fornea/dev/sample_account_source.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';
import 'package:fornea/features/auth/data/secure_session_storage.dart';
import 'package:fornea/features/profile/data/account_source.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  // Necesario antes de usar plugins (almacenamiento seguro) sin haber llamado aún a runApp.
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  final supabase = await _initSupabase();

  // ProviderScope guarda el estado de todos los providers de Riverpod; envuelve toda la app.
  runApp(
    ProviderScope(
      retry: apiRetryPolicy,
      overrides: [
        supabaseClientProvider.overrideWithValue(supabase),
        // SOLO DESARROLLO y hasta la tarea 5.4: Perfil y Pedidos muestran DATOS DE EJEMPLO.
        // `kDebugMode` es constante: en la versión publicada esta línea desaparece.
        if (kDebugMode)
          accountSourceProvider.overrideWithValue(const SampleAccountSource()),
      ],
      child: const ForneaApp(),
    ),
  );
}

/// Conecta con Supabase Auth (el mismo proyecto que la web) y recupera la sesión guardada.
/// Sin configuración (solo posible en desarrollo) la app funciona sin cuentas.
Future<SupabaseClient?> _initSupabase() async {
  final config = AppConfig.supabase;
  if (config == null) return null;

  const storage = FlutterSecureStorage();
  await Supabase.initialize(
    url: config.url,
    publishableKey: config.publishableKey,
    authOptions: const FlutterAuthClientOptions(
      localStorage: SecureSessionStorage(storage),
      pkceAsyncStorage: SecurePkceStorage(storage),
      // Los enlaces de vuelta a la app (Google, correos) llegan en la tarea 5.6.
      detectSessionInUri: false,
    ),
  );
  return Supabase.instance.client;
}
