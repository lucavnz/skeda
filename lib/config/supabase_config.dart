import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const String supabaseUrl = 'https://slurmhrjfajpxdpqjlna.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNsdXJtaHJqZmFqcHhkcHFqbG5hIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Njg3NTQ1ODksImV4cCI6MjA4NDMzMDU4OX0.N_1NXlxX2Ox-LigMeHOnCe93ikR3HXHSg8A4PVFAgAs';

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
