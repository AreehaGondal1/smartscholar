import 'package:supabase_flutter/supabase_flutter.dart';

/// Central Supabase client initializer.
/// Fill in your project's own URL and anon key (from Supabase dashboard ->
/// Project Settings -> API) before running the app.
class SupabaseService {
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: 'https://YOUR-PROJECT-REF.supabase.co',
      anonKey: 'YOUR-ANON-KEY',
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
