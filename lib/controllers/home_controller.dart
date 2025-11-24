import '../services/supabase_service.dart';

class HomeController {
  final SupabaseService supabase = SupabaseService();

  Future<List<Map<String, dynamic>>> loadSubjects() async {
    return await supabase.fetchSubjects();
  }

  List<Map<String, dynamic>> filterSubjects(
      List<Map<String, dynamic>> subjects,
      String query) {

    final lower = query.toLowerCase();

    return subjects.where((subject) {
      final name = subject["name"].toString().toLowerCase();
      final desc = (subject["description"] ?? "").toString().toLowerCase();

      return name.contains(lower) || desc.contains(lower);
    }).toList();
  }
}
