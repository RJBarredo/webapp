import 'package:flutter/material.dart';
import 'dart:math';
import '../services/supabase_service.dart';

class SavedFlashcardsPage extends StatefulWidget {
  const SavedFlashcardsPage({super.key});

  @override
  State<SavedFlashcardsPage> createState() => _SavedFlashcardsPageState();
}

class _SavedFlashcardsPageState extends State<SavedFlashcardsPage> {
  final SupabaseService _supabase = SupabaseService();

  List<Map<String, dynamic>> flashcards = [];
  List<Map<String, dynamic>> subjects = [];
  bool loading = true;
  int? selectedSubjectId;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    try {
      subjects = await _supabase.fetchSubjects();
      await _loadFlashcards();
    } catch (e) {
      debugPrint("Error loading: $e");
    }
  }

  Future<void> _loadFlashcards() async {
    setState(() => loading = true);

    try {
      final data = await _supabase.fetchFlashcards(subjectId: selectedSubjectId);

      // Add "flipped" state to each card
      for (var c in data) {
        c["flipped"] = false;
      }

      setState(() {
        flashcards = data;
        loading = false;
      });
    } catch (e) {
      debugPrint("Error loading flashcards: $e");
      setState(() => loading = false);
    }
  }

  // =========================================================
  // DELETE FLASHCARD
  // =========================================================
  Future<void> deleteFlashcard(int id) async {
    await _supabase.deleteFlashcard(id);
    _loadFlashcards();
  }

  // =========================================================
  // EDIT FLASHCARD
  // =========================================================
  void editFlashcardDialog(Map<String, dynamic> card) {
    final frontCtrl = TextEditingController(text: card['front']);
    final backCtrl = TextEditingController(text: card['back']);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Flashcard"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: frontCtrl,
              decoration: const InputDecoration(labelText: "Front"),
            ),
            TextField(
              controller: backCtrl,
              decoration: const InputDecoration(labelText: "Back"),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              await _supabase.updateFlashcard(
                card['id'],
                frontCtrl.text.trim(),
                backCtrl.text.trim(),
              );
              Navigator.pop(context);
              _loadFlashcards();
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // FLIPPABLE FLASHCARD UI WITH ANIMATION
  // =========================================================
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
              height: 180,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  )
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

  // FRONT
  Widget flashcardFront(Map<String, dynamic> card) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          card['front'],
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const Spacer(),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => editFlashcardDialog(card),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => deleteFlashcard(card["id"]),
            ),
          ],
        )
      ],
    );
  }

  // BACK
  Widget flashcardBack(Map<String, dynamic> card) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          card['back'],
          style: const TextStyle(fontSize: 20),
        ),
        const Spacer(),
        const Align(
          alignment: Alignment.bottomRight,
          child: Icon(Icons.flip, color: Colors.grey),
        )
      ],
    );
  }

  // =========================================================
  // PAGE UI
  // =========================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Saved Flashcards"),

        actions: [
          DropdownButton<int?>(
            value: selectedSubjectId,
            dropdownColor: Colors.white,
            underline: const SizedBox(),
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text("All Subjects"),
              ),
              ...subjects.map((s) => DropdownMenuItem(
                value: s['id'],
                child: Text(s['name']),
              )),
            ],
            onChanged: (value) {
              setState(() => selectedSubjectId = value);
              _loadFlashcards();
            },
          ),
          const SizedBox(width: 12),
        ],
      ),

      body: loading
          ? const Center(child: CircularProgressIndicator())
          : flashcards.isEmpty
          ? const Center(child: Text("No flashcards found."))
          : ListView.separated(
        padding: const EdgeInsets.all(16),
        itemBuilder: (context, index) =>
            buildFlipCard(flashcards[index]),
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemCount: flashcards.length,
      ),
    );
  }
}
