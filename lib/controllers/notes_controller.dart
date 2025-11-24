import '../services/supabase_service.dart';

class NotesController {
  final SupabaseService supabase = SupabaseService();

  Future<List<Map<String, dynamic>>> loadNotes() async {
    return await supabase.fetchNotes();
  }
}
