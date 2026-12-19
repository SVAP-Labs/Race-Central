import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;

export 'database/database.dart';
export 'storage/storage.dart';

String _kSupabaseUrl = 'https://rapbhkvgkjmcmlbamwlz.supabase.co';
// Supabase publishable key (replaces the legacy JWT `anon` key, which
// Supabase deprecates at the end of 2026). Public by design.
String _kSupabaseAnonKey = 'sb_publishable_r_iG5DYjJmL5EmsYyx2Uig_qI4x0oUM';

class SupaFlow {
  SupaFlow._();

  static SupaFlow? _instance;
  static SupaFlow get instance => _instance ??= SupaFlow._();

  final _supabase = Supabase.instance.client;
  static SupabaseClient get client => instance._supabase;

  static Future initialize() => Supabase.initialize(
        url: _kSupabaseUrl,
        anonKey: _kSupabaseAnonKey,
        headers: {'X-Client-Info': 'flutterflow'},
        debug: false,
        authOptions:
            FlutterAuthClientOptions(authFlowType: AuthFlowType.implicit),
      );
}
