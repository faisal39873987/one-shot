import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseBackend {
  SupabaseBackend._();

  static const url = String.fromEnvironment(
    'NEXT_PUBLIC_SUPABASE_URL',
    defaultValue: 'https://ojmjcosxidslaqbqdina.supabase.co',
  );

  static const publishableKey = String.fromEnvironment(
    'NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_v01tnLjvgfTo0Fp61ZSkaw_u8bhSQcj',
  );

  static bool _initialized = false;

  static bool get isConfigured =>
      url.startsWith('https://') &&
      publishableKey.startsWith('sb_publishable_');

  static SupabaseClient? get client =>
      _initialized ? Supabase.instance.client : null;

  static Future<void> initialize() async {
    if (_initialized || !isConfigured) {
      return;
    }

    try {
      await Supabase.initialize(url: url, anonKey: publishableKey);
      _initialized = true;
    } catch (_) {
      _initialized = false;
    }
  }
}
