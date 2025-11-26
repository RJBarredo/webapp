import '../services/supabase_service.dart';

class NotesController {
  final SupabaseService supabase = SupabaseService();

  Future<List<Map<String, dynamic>>> loadNotes() async {
    return await supabase.fetchNotes();
  }

  Future<void> updateNote(String id, String title, String content) async {
    return await supabase.updateNote(id, title, content);
  }

  Future<void> deleteNote(String id) async {
    return await supabase.deleteNote(id);
  }
}
