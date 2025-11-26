import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  final SupabaseClient client = Supabase.instance.client;

  String? get currentUserId => client.auth.currentUser?.id;

  Future<List<Map<String, dynamic>>> fetchSubjects() async {
    final userId = currentUserId;
    if (userId == null) return [];

    final data = await client
        .from('subjects')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  Future<Map<String, dynamic>> addSubject(String name, String desc) async {
    final userId = currentUserId;
    if (userId == null) throw Exception("User not logged in");

    try {
      final data = await client.from('subjects').insert({
        'name': name,
        'description': desc,
        'user_id': userId,
      }).select();

      return Map<String, dynamic>.from(data.first);
    } catch (e) {
      throw Exception("Failed to add subject: $e");
    }
  }

  Future<void> addNote(
    String title,
    String content, {
    bool isAI = false,
  }) async {
    final userId = currentUserId;
    if (userId == null) throw Exception("User not logged in");

    try {
      await client.from('notes').insert({
        'title': title,
        'content': content,
        'user_id': userId,
      });
    } catch (e) {
      throw Exception("Failed to add note: $e");
    }
  }

  Future<List<Map<String, dynamic>>> fetchNotes() async {
    final userId = currentUserId;
    if (userId == null) return [];

    final data = await client
        .from('notes')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(data);
  }

  Future<void> addFlashcard({
    required String subjectId,
    required String front,
    required String back,
    bool isAI = false,
  }) async {
    final userId = currentUserId;
    if (userId == null) throw Exception("User not logged in");

    try {
      await client.from('flashcards').insert({
        'subject_id': subjectId,
        'user_id': userId,
        'front': front,
        'back': back,
        'is_ai_generated': isAI,
      });
    } catch (e) {
      throw Exception("Failed to add flashcard: $e");
    }
  }

  Future<List<Map<String, dynamic>>> fetchFlashcards({
    String? subjectId,
  }) async {
    final userId = currentUserId;
    if (userId == null) return [];

    var query = client.from('flashcards').select().eq('user_id', userId);

    if (subjectId != null) {
      query = query.eq('subject_id', subjectId);
    }

    final data = await query.order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  Future<void> updateFlashcard(String id, String front, String back) async {
    try {
      await client
          .from('flashcards')
          .update({'front': front, 'back': back})
          .eq('id', id);
    } catch (e) {
      throw Exception("Failed to update flashcard: $e");
    }
  }

  Future<void> deleteFlashcard(String id) async {
    try {
      await client.from('flashcards').delete().eq('id', id);
    } catch (e) {
      throw Exception("Failed to delete flashcard: $e");
    }
  }

  Future<void> updateNote(String id, String title, String content) async {
    final userId = currentUserId;
    if (userId == null) throw Exception("User not logged in");

    try {
      print("Attempting to update note - ID: $id, User ID: $userId");
      final response = await client
          .from('notes')
          .update({'title': title, 'content': content})
          .eq('id', id)
          .eq('user_id', userId)
          .select();

      print("Update note response: $response");

      if (response.isEmpty) {
        throw Exception(
          "Note not found or you don't have permission to update it",
        );
      }

      print("Successfully updated note");
    } catch (e) {
      print("Update note error: $e");
      throw Exception("Failed to update note: $e");
    }
  }

  Future<void> deleteNote(String id) async {
    final userId = currentUserId;
    if (userId == null) throw Exception("User not logged in");

    try {
      print("Attempting to delete note - ID: $id, User ID: $userId");

      // Use .select() after delete to get the deleted rows
      final response = await client
          .from('notes')
          .delete()
          .eq('id', id)
          .eq('user_id', userId)
          .select();

      print("Delete note response: $response");
      print("Response type: ${response.runtimeType}");
      print("Response length: ${response.length}");

      // Check if anything was actually deleted
      if (response.isEmpty) {
        throw Exception(
          "Note not found or you don't have permission to delete it",
        );
      }

      print("Successfully deleted note");
    } catch (e) {
      print("Delete note error: $e");
      throw Exception("Failed to delete note: $e");
    }
  }
}
