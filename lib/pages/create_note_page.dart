import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/openai_service.dart';

class NotesCreatorPage extends StatefulWidget {
  final String userId; // ✅ Added userId parameter

  const NotesCreatorPage({
    super.key,
    required this.userId, // ✅ Required parameter
  });

  @override
  State<NotesCreatorPage> createState() => _NotesCreatorPageState();
}

class _NotesCreatorPageState extends State<NotesCreatorPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  final OpenAIService _openAI = OpenAIService();
  bool loadingAI = false;

  // ✅ Generate content using OpenAI
  Future<void> generateAIContent() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a title first')),
      );
      return;
    }

    setState(() => loadingAI = true);

    try {
      final text = await _openAI.generateNoteContent(
        "Write detailed notes about: $title",
      );
      _contentController.text = text;

      final supabase = Supabase.instance.client;
      await supabase.from('notes').insert({
        'title': title,
        'content': text,
        'user_id': widget.userId,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AI-generated note "$title" saved!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AI generation failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => loadingAI = false);
      }
    }
  }

  Future<void> saveNote() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty || content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in both fields')),
      );
      return;
    }

    try {
      final supabase = Supabase.instance.client;

      await supabase.from('notes').insert({
        'title': title,
        'content': content,
        'user_id': widget.userId,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Note "$title" saved to Supabase!')),
        );

        _titleController.clear();
        _contentController.clear();
      }
    } catch (e) {
      print("Supabase error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving note: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Create Note"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: TextField(
                controller: _contentController,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: const InputDecoration(
                  labelText: 'Content',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Bottom buttons row
            Row(
              children: [
                // Generate with AI button (Left)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: loadingAI ? null : generateAIContent,
                    icon: loadingAI
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Icon(Icons.smart_toy),
                    label: const Text('Generate with AI'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Save button (Right)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: saveNote,
                    icon: const Icon(Icons.save),
                    label: const Text('Save'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}