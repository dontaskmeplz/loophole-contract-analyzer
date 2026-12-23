import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  SupabaseConfig._();

  static const projectUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://nzcfvoacskjmxpsmfjnp.supabase.co',
  );
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_03GcP5U2595w6tA0GDtSqA_EmXags38',
  );
  static const authRedirectUrl = 'loophole://auth-callback/';

  static bool _initialized = false;

  static bool get isConfigured {
    final uri = Uri.tryParse(projectUrl);
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty &&
        publishableKey.trim().isNotEmpty;
  }

  static bool get needsPublishableKey => publishableKey.trim().isEmpty;

  static bool get isInitialized => _initialized;

  static Future<void> initialize() async {
    if (_initialized || !isConfigured) return;

    await Supabase.initialize(
      url: projectUrl,
      publishableKey: publishableKey,
      authOptions: const FlutterAuthClientOptions(
        autoRefreshToken: true,
        persistSession: true,
      ),
    );
    _initialized = true;
  }

  static SupabaseClient get client {
    if (!_initialized) {
      throw StateError('Supabase has not been initialized.');
    }
    return Supabase.instance.client;
  }
}
