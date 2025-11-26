import 'package:supabase_flutter/supabase_flutter.dart';

class OpenAIService {
  final _supabase = Supabase.instance.client;

  // Existing method for note generation (keeping for backward compatibility)
  Future<String> generateNoteContent(String prompt) async {
    try {
      final response = await _supabase.functions.invoke(
        'generate-summary',
        body: {'documentText': prompt, 'fileName': 'Note'},
      );

      if (response.data != null && response.data['summary'] != null) {
        return response.data['summary'];
      } else {
        throw Exception('Failed to generate content: ${response.data}');
      }
    } catch (e) {
      throw Exception('Error calling function: $e');
    }
  }

  // Summarize document text via Supabase Edge Function
  Future<String> summarizeDocument(String documentText, String fileName) async {
    try {
      final response = await _supabase.functions.invoke(
        'generate-summary',
        body: {'documentText': documentText, 'fileName': fileName},
      );

      if (response.data != null && response.data['summary'] != null) {
        return response.data['summary'];
      } else {
        throw Exception('Failed to generate summary: ${response.data}');
      }
    } catch (e) {
      throw Exception('Error summarizing document: $e');
    }
  }

  // Generate flashcards from document via Supabase Edge Function
  Future<List<Map<String, String>>> generateFlashcards(
    String documentText, {
    int count = 10,
  }) async {
    try {
      final response = await _supabase.functions.invoke(
        'generate-flashcards',
        body: {'documentText': documentText, 'count': count},
      );

      if (response.data != null && response.data['flashcards'] != null) {
        final List<dynamic> flashcardsJson = response.data['flashcards'];
        return flashcardsJson
            .map(
              (item) => {
                'front': item['front'].toString(),
                'back': item['back'].toString(),
              },
            )
            .toList();
      } else {
        throw Exception('Failed to generate flashcards: ${response.data}');
      }
    } catch (e) {
      throw Exception('Error generating flashcards: $e');
    }
  }

  // Generate practice test questions via Supabase Edge Function
  Future<List<Map<String, dynamic>>> generatePracticeTest(
    String documentText, {
    int count = 5,
  }) async {
    try {
      final response = await _supabase.functions.invoke(
        'generate-practice-test',
        body: {'documentText': documentText, 'count': count},
      );

      if (response.data != null && response.data['questions'] != null) {
        final List<dynamic> questionsJson = response.data['questions'];
        return questionsJson
            .map(
              (item) => {
                'question': item['question'].toString(),
                'options': List<String>.from(item['options']),
                'correct': item['correct'].toString(),
              },
            )
            .toList();
      } else {
        throw Exception('Failed to generate practice test: ${response.data}');
      }
    } catch (e) {
      throw Exception('Error generating practice test: $e');
    }
  }
}
