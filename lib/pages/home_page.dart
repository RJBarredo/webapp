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
import '../pages/settings_page.dart';
import '../pages/login.dart';
import '../constants/app_colors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final HomeController controller = HomeController();
  final _supabase = Supabase.instance.client;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  List<Map<String, dynamic>> subjects = [];
  List<Map<String, dynamic>> filteredSubjects = [];
  List<Map<String, dynamic>> recentNotes = [];
  List<Map<String, dynamic>> flashcardSets = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    await Future.wait([
      _loadSubjects(),
      _loadRecentNotes(),
      _loadFlashcardSets(),
    ]);
    setState(() => loading = false);
  }

  Future<void> _loadSubjects() async {
    final data = await controller.loadSubjects();
    setState(() {
      subjects = data;
      filteredSubjects = data;
    });
  }

  Future<void> _loadRecentNotes() async {
    final userId = currentUserId;
    if (userId == null) return;

    try {
      final data = await _supabase
          .from('notes')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(10);

      setState(() {
        recentNotes = List<Map<String, dynamic>>.from(data);
      });
    } catch (e) {
      print("Error loading notes: $e");
    }
  }

  Future<void> _loadFlashcardSets() async {
    final userId = currentUserId;
    if (userId == null) return;

    try {
      final data = await _supabase
          .from('flashcards')
          .select('title, created_at')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final uniqueSets = <String, Map<String, dynamic>>{};
      for (var item in data) {
        final title = item['title'] as String?;
        if (title != null && !uniqueSets.containsKey(title)) {
          uniqueSets[title] = item;
        }
      }

      setState(() {
        flashcardSets = uniqueSets.values.toList();
      });
    } catch (e) {
      print("Error loading flashcard sets: $e");
    }
  }

  void _searchSubjects(String query) {
    setState(() {
      filteredSubjects = controller.filterSubjects(subjects, query);
    });
  }

  String? get currentUserId => _supabase.auth.currentUser?.id;
  String? get userEmail => _supabase.auth.currentUser?.email;

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _supabase.auth.signOut();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
              (route) => false,
        );
      }
    }
  }

  void _showUserMenu() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.person),
              ),
              title: Text(userEmail ?? 'User'),
              subtitle: const Text('Account'),
            ),
            const Divider(),
            // ✅ UPDATED: Settings now navigates to SettingsPage
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Settings'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SettingsPage(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _handleLogout();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width > 900;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Colors.black),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text(
          'tuon.',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 28,
            color: Colors.black,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline, color: Colors.black),
            onPressed: _showUserMenu,
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                color: Color(0xFF32576b),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Text(
                    'tuon.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    userEmail ?? 'User',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Home'),
              onTap: () => Navigator.pop(context),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.edit_note),
              title: const Text('Create Note'),
              onTap: () {
                Navigator.pop(context);
                if (currentUserId == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please log in first')),
                  );
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => NotesCreatorPage(userId: currentUserId!),
                  ),
                ).then((_) => _loadRecentNotes());
              },
            ),
            ListTile(
              leading: const Icon(Icons.style),
              title: const Text('Create Flashcards'),
              onTap: () {
                Navigator.pop(context);
                if (currentUserId == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please log in first')),
                  );
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => FlashcardCreatorPage(userId: currentUserId!),
                  ),
                ).then((_) => _loadFlashcardSets());
              },
            ),
            ListTile(
              leading: const Icon(Icons.calendar_month),
              title: const Text('Planner'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const PlannerPage()),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.note),
              title: const Text('View All Notes'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SavedNotesPage()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.collections_bookmark),
              title: const Text('View All Flashcards'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SavedFlashcardsPage(),
                  ),
                );
              },
            ),
          ],
        ),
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
            TextField(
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
            const SizedBox(height: 36),

            if (recentNotes.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SectionTitle('Your Notes'),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SavedNotesPage(),
                        ),
                      );
                    },
                    child: const Text('View All'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ResponsiveGrid(
                children: recentNotes.take(6).map((note) {
                  return StudyCard(
                    note['title'] ?? 'Untitled',
                    note['content']?.toString().substring(
                      0,
                      note['content'].toString().length > 50
                          ? 50
                          : note['content'].toString().length,
                    ) ??
                        '',
                    icon: Icons.note,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SavedNotesPage(),
                        ),
                      );
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 36),
            ],

            if (flashcardSets.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SectionTitle('Your Flashcard Sets'),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                          const SavedFlashcardsPage(),
                        ),
                      );
                    },
                    child: const Text('View All'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ResponsiveGrid(
                children: flashcardSets.take(6).map((set) {
                  return StudyCard(
                    set['title'] ?? 'Untitled Set',
                    'Tap to view flashcards',
                    icon: Icons.style,
                    // ✅ UPDATED: Now opens the specific flashcard set directly
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              SavedFlashcardsPage(selectedTitle: set['title']),
                        ),
                      );
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 36),
            ],

            const SectionTitle('Start Being a Model Student'),
            const SizedBox(height: 12),
            ResponsiveGrid(children: [
              StudyCard(
                'Create notes',
                'Manually',
                icon: Icons.edit_note,
                onTap: () {
                  if (currentUserId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please log in first')),
                    );
                    return;
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => NotesCreatorPage(
                        userId: currentUserId!,
                      ),
                    ),
                  ).then((_) => _loadRecentNotes());
                },
              ),
              StudyCard(
                'Create flashcards',
                'Manually',
                icon: Icons.style,
                onTap: () {
                  if (currentUserId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please log in first')),
                    );
                    return;
                  }

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FlashcardCreatorPage(
                        userId: currentUserId!,
                      ),
                    ),
                  ).then((_) => _loadFlashcardSets());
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

            if (filteredSubjects.isNotEmpty) ...[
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
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text('Viewing ${s['name']}')),
                      );
                    },
                  ),
                )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}