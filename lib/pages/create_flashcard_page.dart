import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FlashcardCreatorPage extends StatefulWidget {
  final String userId;

  const FlashcardCreatorPage({
    super.key,
    required this.userId,
  });

  @override
  State<FlashcardCreatorPage> createState() => _FlashcardCreatorPageState();
}

class _FlashcardCreatorPageState extends State<FlashcardCreatorPage> {
  final _supabase = Supabase.instance.client;
  final _titleController = TextEditingController();

  // List to hold multiple flashcard pairs
  List<FlashcardPair> flashcards = [];

  bool loading = false;

  @override
  void initState() {
    super.initState();
    _initializeFlashcards(5); // Start with 5 flashcards
  }

  void _initializeFlashcards(int count) {
    flashcards = List.generate(
      count,
          (index) => FlashcardPair(
        id: DateTime.now().millisecondsSinceEpoch + index,
        frontController: TextEditingController(),
        backController: TextEditingController(),
      ),
    );
  }



  void _addMoreFlashcards() {
    showDialog(
      context: context,
      builder: (context) {
        final controller = TextEditingController(text: '5');
        return AlertDialog(
          title: const Text('Add Flashcards'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Number of flashcards to add',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final count = int.tryParse(controller.text) ?? 5;
                if (count > 0 && count <= 50) {
                  setState(() {
                    for (int i = 0; i < count; i++) {
                      flashcards.add(
                        FlashcardPair(
                          id: DateTime.now().millisecondsSinceEpoch + i,
                          frontController: TextEditingController(),
                          backController: TextEditingController(),
                        ),
                      );
                    }
                  });
                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a number between 1 and 50'),
                    ),
                  );
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  void _deleteFlashcard(int index) {
    setState(() {
      flashcards[index].frontController.dispose();
      flashcards[index].backController.dispose();
      flashcards.removeAt(index);
    });
  }

  Future<void> _saveAllFlashcards() async {
    final title = _titleController.text.trim();

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title for this flashcard set')),
      );
      return;
    }

    // Filter out empty flashcards
    final validFlashcards = flashcards.where((card) {
      return card.frontController.text.trim().isNotEmpty &&
          card.backController.text.trim().isNotEmpty;
    }).toList();

    if (validFlashcards.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in at least one flashcard')),
      );
      return;
    }

    setState(() => loading = true);

    try {
      // Prepare batch insert with title
      final flashcardsToInsert = validFlashcards.map((card) {
        return {
          'user_id': widget.userId,
          'title': title,
          'front': card.frontController.text.trim(),
          'back': card.backController.text.trim(),
        };
      }).toList();

      await _supabase.from('flashcards').insert(flashcardsToInsert);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${validFlashcards.length} flashcard(s) saved under "$title"!'),
          ),
        );

        // Clear title and all controllers
        _titleController.clear();
        for (var card in flashcards) {
          card.frontController.clear();
          card.backController.clear();
        }

        // Reset to 5 flashcards
        setState(() {
          for (var card in flashcards) {
            card.frontController.dispose();
            card.backController.dispose();
          }
          _initializeFlashcards(5);
        });
      }
    } catch (e) {
      print("Supabase error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving flashcards: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    for (var card in flashcards) {
      card.frontController.dispose();
      card.backController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Flashcards'),
        actions: [
          if (loading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveAllFlashcards,
              tooltip: 'Save All',
            ),
        ],
      ),
      body: Column(
        children: [
          // Title Input
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey[100],
            child: TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Flashcard Set Title',
                hintText: 'e.g., Biology Chapter 5, Spanish Vocabulary',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),

          // Flashcard List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: flashcards.length,
              itemBuilder: (context, index) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Flashcard ${index + 1}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteFlashcard(index),
                              tooltip: 'Delete',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: flashcards[index].frontController,
                          decoration: const InputDecoration(
                            labelText: 'Front (Question)',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.quiz),
                          ),
                          maxLines: 3,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: flashcards[index].backController,
                          decoration: const InputDecoration(
                            labelText: 'Back (Answer)',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.lightbulb_outline),
                          ),
                          maxLines: 3,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Bottom Action Bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _addMoreFlashcards,
                    icon: const Icon(Icons.add),
                    label: const Text('Add More Flashcards'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: loading ? null : _saveAllFlashcards,
                    icon: const Icon(Icons.save),
                    label: const Text('Save All'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Helper class to manage flashcard pairs
class FlashcardPair {
  final int id;
  final TextEditingController frontController;
  final TextEditingController backController;

  FlashcardPair({
    required this.id,
    required this.frontController,
    required this.backController,
  });
}