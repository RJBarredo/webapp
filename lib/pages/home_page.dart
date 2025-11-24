import 'package:flutter/material.dart';
import '../controllers/home_controller.dart';
import '../widgets/study_card.dart';
import '../widgets/responsive_grid.dart';
import '../widgets/section_title.dart';
import '../pages/saved_notes_page.dart';
import '../pages/create_note_page.dart';
import '../pages/create_flashcard_page.dart';
import '../pages/planner_page.dart';
import '../pages/saved_flashcards_page.dart';


class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final HomeController controller = HomeController();

  List<Map<String, dynamic>> subjects = [];
  List<Map<String, dynamic>> filteredSubjects = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  Future<void> _loadSubjects() async {
    final data = await controller.loadSubjects();
    setState(() {
      subjects = data;
      filteredSubjects = data;
      loading = false;
    });
  }

  void _searchSubjects(String query) {
    setState(() {
      filteredSubjects = controller.filterSubjects(subjects, query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width > 900;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'tuon.',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 28,
            color: Colors.black,
          ),
        ),
        actions: const [
          Icon(Icons.person_outline, color: Colors.black),
          SizedBox(width: 12),
          Icon(Icons.menu, color: Colors.black),
          SizedBox(width: 16),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isWide ? 100 : 24,
          vertical: 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: _searchSubjects,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search, size: 26),
                      hintText: 'Find study materials or subjects...',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(40),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _circleButton(
                  icon: Icons.note,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SavedNotesPage(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _circleButton(
                  icon: Icons.style,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SavedFlashcardsPage(),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 36),
            const SectionTitle('Start Being a Model Student'),
            const SizedBox(height: 12),

            ResponsiveGrid(children: [
              StudyCard(
                'Create notes',
                'Manually or with AI',
                icon: Icons.edit_note,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const NotesCreatorPage(),
                    ),
                  );
                },
              ),
              StudyCard(
                'Create flashcards',
                'Manually or with AI',
                icon: Icons.style,
                onTap: () {
                  if (subjects.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please add a subject first.'),
                      ),
                    );
                    return;
                  }

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FlashcardCreatorPage(
                        subjectId: subjects.first['id'],
                      ),
                    ),
                  );
                },
              ),
              StudyCard(
                'Plan your days ahead',
                'Schedule study time',
                icon: Icons.calendar_month,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const PlannerPage(),
                    ),
                  );
                },
              ),
            ]),

            const SizedBox(height: 36),
            const SectionTitle('Subjects'),
            const SizedBox(height: 12),

            ResponsiveGrid(
              children: filteredSubjects.isEmpty
                  ? [const Text("No subjects found.")]
                  : filteredSubjects
                  .map(
                    (s) => StudyCard(
                  s['name'],
                  s['description'] ?? '',
                  icon: Icons.book,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            FlashcardCreatorPage(
                              subjectId: s['id'],
                            ),
                      ),
                    );
                  },
                ),
              )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleButton({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(40),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 24),
      ),
    );
  }
}
