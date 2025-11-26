import 'package:flutter/material.dart';
import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/app_colors.dart';

class SavedFlashcardsPage extends StatefulWidget {
  final String? selectedTitle;

  const SavedFlashcardsPage({super.key, this.selectedTitle});

  @override
  State<SavedFlashcardsPage> createState() => _SavedFlashcardsPageState();
}

class _SavedFlashcardsPageState extends State<SavedFlashcardsPage> {
  final _supabase = Supabase.instance.client;

  Map<String, List<Map<String, dynamic>>> groupedFlashcards = {};
  bool loading = true;
  String? selectedTitle;
  int currentCardIndex = 0;
  late PageController _pageController;
  String studyMode = 'browse';
  int correctAnswers = 0;
  int totalQuestions = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    selectedTitle = widget.selectedTitle;
    _loadFlashcards();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String? get currentUserId => _supabase.auth.currentUser?.id;

  Future<void> _loadFlashcards() async {
    setState(() => loading = true);

    final userId = currentUserId;
    if (userId == null) {
      setState(() => loading = false);
      return;
    }

    try {
      final data = await _supabase
          .from('flashcards')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final Map<String, List<Map<String, dynamic>>> grouped = {};
      for (var card in data) {
        final title = card['title'] as String? ?? 'Untitled';
        if (!grouped.containsKey(title)) {
          grouped[title] = [];
        }
        card['flipped'] = false;
        grouped[title]!.add(Map<String, dynamic>.from(card));
      }

      setState(() {
        groupedFlashcards = grouped;
        loading = false;
      });
    } catch (e) {
      print("Error loading flashcards: $e");
      setState(() => loading = false);
    }
  }

  Future<void> deleteFlashcard(String id) async {
    try {
      await _supabase.from('flashcards').delete().eq('id', id);
      _loadFlashcards();
    } catch (e) {
      print("Error deleting flashcard: $e");
    }
  }

  Future<void> deleteFlashcardGroup(String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        title: const Text("Delete Flashcard Group"),
        content: Text(
          "Are you sure you want to delete all flashcards in \"$title\"?\n\nThis will permanently delete ${groupedFlashcards[title]?.length ?? 0} flashcard(s).",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final userId = currentUserId;
      if (userId == null) return;

      try {
        print("Attempting to delete flashcard group: $title for user: $userId");

        // Delete all flashcards with this title
        final response = await _supabase
            .from('flashcards')
            .delete()
            .eq('title', title)
            .eq('user_id', userId)
            .select();

        print("Delete response: $response");

        if (response.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  "No flashcards found or you don't have permission to delete them",
                ),
                backgroundColor: AppColors.error,
              ),
            );
          }
          return;
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Deleted ${response.length} flashcard(s) from \"$title\"",
              ),
              backgroundColor: AppColors.success,
            ),
          );
        }

        // If we're currently viewing this group, go back to the list
        if (selectedTitle == title) {
          setState(() {
            selectedTitle = null;
            currentCardIndex = 0;
          });
        }

        await _loadFlashcards();
      } catch (e) {
        print("Error deleting flashcard group: $e");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Error deleting flashcards: $e"),
              backgroundColor: AppColors.error,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    }
  }

  void editFlashcardDialog(Map<String, dynamic> card) {
    final frontCtrl = TextEditingController(text: card['front']);
    final backCtrl = TextEditingController(text: card['back']);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        title: const Text("Edit Flashcard"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: frontCtrl,
              decoration: InputDecoration(
                labelText: "Front",
                labelStyle: const TextStyle(color: AppColors.accent),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: backCtrl,
              decoration: InputDecoration(
                labelText: "Back",
                labelStyle: const TextStyle(color: AppColors.accent),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 2,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _supabase
                    .from('flashcards')
                    .update({
                      'front': frontCtrl.text.trim(),
                      'back': backCtrl.text.trim(),
                    })
                    .eq('id', card['id']);
                Navigator.pop(context);
                _loadFlashcards();
              } catch (e) {
                print("Error updating: $e");
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  Widget buildFlipCard(Map<String, dynamic> card) {
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: card["flipped"] ? 1 : 0),
      duration: const Duration(milliseconds: 300),
      builder: (context, value, child) {
        final isBack = value >= 0.5;

        return GestureDetector(
          onTap: () {
            setState(() {
              card["flipped"] = !card["flipped"];
            });
          },
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.rotationY(pi * value),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: isBack
                  ? Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.rotationY(pi),
                      child: flashcardBack(card),
                    )
                  : flashcardFront(card),
            ),
          ),
        );
      },
    );
  }

  Widget flashcardFront(Map<String, dynamic> card) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Text(
              card['front'],
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, size: 20, color: AppColors.primary),
              onPressed: () => editFlashcardDialog(card),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: AppColors.error, size: 20),
              onPressed: () => deleteFlashcard(card["id"].toString()),
            ),
          ],
        ),
      ],
    );
  }

  Widget flashcardBack(Map<String, dynamic> card) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Text(
              card['back'],
              style: const TextStyle(
                fontSize: 18,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
        const Align(
          alignment: Alignment.bottomRight,
          child: Icon(Icons.flip, color: AppColors.accent, size: 20),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Saved Flashcards"),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (selectedTitle != null && studyMode == 'browse')
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                setState(() {
                  selectedTitle = null;
                  currentCardIndex = 0;
                });
              },
              tooltip: 'Show all sets',
            ),
          if (studyMode != 'browse')
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                setState(() {
                  studyMode = 'browse';
                  currentCardIndex = 0;
                  correctAnswers = 0;
                  totalQuestions = 0;
                });
              },
              tooltip: 'Exit study mode',
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : groupedFlashcards.isEmpty
          ? const Center(child: Text("No flashcards found."))
          : studyMode == 'browse'
          ? _buildBrowseMode()
          : studyMode == 'memorize'
          ? _buildMemorizeMode()
          : _buildPracticeTestMode(),
    );
  }

  Widget _buildBrowseMode() {
    return selectedTitle == null
        ? _buildSetsList()
        : _buildFlashcardsCarousel();
  }

  Widget _buildSetsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: groupedFlashcards.keys.length,
      itemBuilder: (context, index) {
        final title = groupedFlashcards.keys.elementAt(index);
        final count = groupedFlashcards[title]!.length;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          color: AppColors.cardBackground,
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppColors.secondary,
              child: Icon(Icons.style, color: AppColors.primary),
            ),
            title: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: AppColors.textPrimary,
              ),
            ),
            subtitle: Text(
              '$count flashcard${count > 1 ? 's' : ''}',
              style: const TextStyle(color: AppColors.accent),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                  ),
                  onPressed: () => deleteFlashcardGroup(title),
                  tooltip: 'Delete group',
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: AppColors.accent,
                ),
              ],
            ),
            onTap: () {
              setState(() {
                selectedTitle = title;
                currentCardIndex = 0;
              });
            },
          ),
        );
      },
    );
  }

  Widget _buildFlashcardsCarousel() {
    final flashcards = groupedFlashcards[selectedTitle] ?? [];
    final isFirstCard = currentCardIndex == 0;
    final isLastCard = currentCardIndex == flashcards.length - 1;

    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                color: AppColors.secondary.withOpacity(0.2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        selectedTitle!,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    Text(
                      '${currentCardIndex + 1}/${flashcards.length}',
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Row(
                  children: [
                    IconButton(
                      iconSize: 40,
                      icon: Icon(
                        Icons.arrow_circle_left,
                        color: isFirstCard
                            ? AppColors.accent.withOpacity(0.3)
                            : AppColors.primary,
                        size: 40,
                      ),
                      onPressed: isFirstCard
                          ? null
                          : () {
                              _pageController.previousPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              );
                            },
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: PageView.builder(
                          controller: _pageController,
                          onPageChanged: (index) {
                            setState(() {
                              currentCardIndex = index;
                            });
                          },
                          itemCount: flashcards.length,
                          itemBuilder: (context, index) =>
                              buildFlipCard(flashcards[index]),
                        ),
                      ),
                    ),
                    IconButton(
                      iconSize: 40,
                      icon: Icon(
                        Icons.arrow_circle_right,
                        color: isLastCard
                            ? AppColors.accent.withOpacity(0.3)
                            : AppColors.primary,
                        size: 40,
                      ),
                      onPressed: isLastCard
                          ? null
                          : () {
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              );
                            },
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: AppColors.accent.withOpacity(0.2)),
              Expanded(
                flex: 1,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        'All Flashcards',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: flashcards.length,
                        itemBuilder: (context, index) {
                          final card = flashcards[index];
                          final isActive = index == currentCardIndex;

                          return GestureDetector(
                            onTap: () {
                              _pageController.animateToPage(
                                index,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              );
                            },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? AppColors.secondary.withOpacity(0.3)
                                    : AppColors.background,
                                borderRadius: BorderRadius.circular(8),
                                border: isActive
                                    ? Border.all(
                                        color: AppColors.primary,
                                        width: 2,
                                      )
                                    : null,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: isActive
                                          ? AppColors.primary
                                          : AppColors.accent,
                                      borderRadius: BorderRadius.circular(50),
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${index + 1}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          card['front'] ?? 'No front text',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w500,
                                            fontSize: 13,
                                            color: isActive
                                                ? AppColors.primary
                                                : AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          card['back'] ?? 'No back text',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.accent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 200,
          color: AppColors.background,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Study Mode',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      studyMode = 'memorize';
                      currentCardIndex = 0;
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.rocket),
                  label: const Text(
                    'Memorize',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      studyMode = 'practice';
                      currentCardIndex = 0;
                      correctAnswers = 0;
                      totalQuestions =
                          (groupedFlashcards[selectedTitle] ?? []).length;
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.quiz),
                  label: const Text(
                    'Practice Test',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMemorizeMode() {
    final flashcards = groupedFlashcards[selectedTitle] ?? [];
    final isFirstCard = currentCardIndex == 0;
    final isLastCard = currentCardIndex == flashcards.length - 1;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          color: AppColors.primary,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedTitle!,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Memorize Mode - Card ${currentCardIndex + 1}/${flashcards.length}',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Row(
            children: [
              IconButton(
                iconSize: 50,
                icon: Icon(
                  Icons.arrow_circle_left,
                  color: isFirstCard
                      ? AppColors.accent.withOpacity(0.3)
                      : AppColors.primary,
                  size: 50,
                ),
                onPressed: isFirstCard
                    ? null
                    : () {
                        _pageController.previousPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (index) {
                      setState(() {
                        currentCardIndex = index;
                      });
                    },
                    itemCount: flashcards.length,
                    itemBuilder: (context, index) =>
                        buildFlipCard(flashcards[index]),
                  ),
                ),
              ),
              IconButton(
                iconSize: 50,
                icon: Icon(
                  Icons.arrow_circle_right,
                  color: isLastCard
                      ? AppColors.accent.withOpacity(0.3)
                      : AppColors.primary,
                  size: 50,
                ),
                onPressed: isLastCard
                    ? null
                    : () {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPracticeTestMode() {
    final flashcards = groupedFlashcards[selectedTitle] ?? [];
    final currentCard = flashcards[currentCardIndex];
    final options = _generateOptions(currentCard, flashcards);

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          color: AppColors.success,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedTitle!,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Practice Test - Question ${currentCardIndex + 1}/$totalQuestions',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 2,
          child: Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.secondary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary, width: 2),
            ),
            child: SingleChildScrollView(
              child: Text(
                currentCard['front'] ?? 'No question',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: Container(
            margin: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(options.length, (index) {
                final option = options[index];
                final label = String.fromCharCode(65 + index);

                return SizedBox(
                  width: double.infinity,
                  height: 70,
                  child: ElevatedButton(
                    onPressed: () {
                      _handleAnswerSelected(option, currentCard);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: option['isSelected']
                          ? (option['isCorrect']
                                ? AppColors.success
                                : AppColors.error)
                          : AppColors.cardBackground,
                      foregroundColor: option['isSelected']
                          ? Colors.white
                          : AppColors.textPrimary,
                      side: BorderSide(
                        color: option['isSelected']
                            ? (option['isCorrect']
                                  ? AppColors.success
                                  : AppColors.error)
                            : AppColors.accent,
                        width: 2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: Text(
                            option['text'],
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton.icon(
                onPressed: currentCardIndex > 0
                    ? () {
                        setState(() {
                          currentCardIndex--;
                        });
                      }
                    : null,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Previous'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
              ),
              ElevatedButton.icon(
                onPressed: currentCardIndex < flashcards.length - 1
                    ? () {
                        setState(() {
                          currentCardIndex++;
                        });
                      }
                    : null,
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Next'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Map<String, dynamic>> _generateOptions(
    Map<String, dynamic> currentCard,
    List<Map<String, dynamic>> allCards,
  ) {
    final correctAnswer = currentCard['back'];
    final options = <Map<String, dynamic>>[
      {'text': correctAnswer, 'isCorrect': true, 'isSelected': false},
    ];

    final availableCards = allCards
        .where((card) => card['back'] != correctAnswer)
        .toList();

    availableCards.shuffle();
    for (int i = 0; i < 3 && i < availableCards.length; i++) {
      options.add({
        'text': availableCards[i]['back'],
        'isCorrect': false,
        'isSelected': false,
      });
    }

    options.shuffle();
    return options;
  }

  void _handleAnswerSelected(
    Map<String, dynamic> selectedOption,
    Map<String, dynamic> currentCard,
  ) {
    final flashcards = groupedFlashcards[selectedTitle] ?? [];
    final isLastQuestion = currentCardIndex == flashcards.length - 1;

    if (selectedOption['isCorrect']) {
      correctAnswers++;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        title: selectedOption['isCorrect']
            ? const Text('✅ Correct!')
            : const Text('❌ Incorrect!'),
        content: selectedOption['isCorrect']
            ? const Text('Great job!')
            : Text('The correct answer is: ${currentCard['back']}'),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);

              if (isLastQuestion) {
                _showTestResults();
              } else {
                setState(() {
                  currentCardIndex++;
                });
              }
            },
            child: const Text('Next'),
          ),
        ],
      ),
    );
  }

  void _showTestResults() {
    final percentage = ((correctAnswers / totalQuestions) * 100)
        .toStringAsFixed(1);
    final passScore = 70;
    final isPassed = double.parse(percentage) >= passScore;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        title: Column(
          children: [
            Icon(
              isPassed ? Icons.check_circle : Icons.cancel,
              size: 60,
              color: isPassed ? AppColors.success : AppColors.error,
            ),
            const SizedBox(height: 16),
            Text(
              isPassed ? 'Great Job!' : 'Try Again',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isPassed ? AppColors.success : AppColors.error,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Text(
                    'Your Score',
                    style: TextStyle(fontSize: 16, color: AppColors.accent),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$percentage%',
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$correctAnswers/$totalQuestions Correct',
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                studyMode = 'browse';
                currentCardIndex = 0;
                correctAnswers = 0;
                totalQuestions = 0;
              });
            },
            child: const Text('Back'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                currentCardIndex = 0;
                correctAnswers = 0;
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retake Test'),
          ),
        ],
      ),
    );
  }
}
