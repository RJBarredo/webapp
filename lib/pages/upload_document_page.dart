import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:typed_data';
import 'dart:convert';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:archive/archive.dart';
import '../constants/app_colors.dart';
import '../services/openai_service.dart';

class UploadDocumentPage extends StatefulWidget {
  final String userId;

  const UploadDocumentPage({super.key, required this.userId});

  @override
  State<UploadDocumentPage> createState() => _UploadDocumentPageState();
}

class _UploadDocumentPageState extends State<UploadDocumentPage> {
  final _supabase = Supabase.instance.client;
  final _openAI = OpenAIService();
  final _summaryController = TextEditingController();

  String? _fileName;
  String? _fileType;
  Uint8List? _fileBytes;

  String? _extractedText;
  String? _summary;

  bool _isProcessing = false;
  bool _isGeneratingSummary = false;
  bool _isGeneratingFlashcards = false;
  bool _isGeneratingTest = false;

  String _processingStatus = '';

  @override
  void dispose() {
    _summaryController.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------
  // FILE PICKER + TEXT EXTRACTION
  // ------------------------------------------------------------
  Future<void> _pickAndProcessDocument() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'docx', 'txt'],
      );

      if (result == null) return;

      final picked = result.files.single;

      setState(() {
        _isProcessing = true;
        _processingStatus = 'Reading file...';
        _fileName = picked.name;
        _fileType = picked.extension?.toLowerCase();
        _fileBytes = picked.bytes; // Works on Web
      });

      if (_fileBytes == null) {
        throw Exception("Could not read file bytes.");
      }

      String extracted = '';

      if (_fileType == 'txt') {
        extracted = utf8.decode(_fileBytes!);
      } else if (_fileType == 'pdf') {
        extracted = await _extractPdfText(_fileBytes!);
      } else if (_fileType == 'docx') {
        extracted = await _extractDocxText(_fileBytes!);
      }

      if (extracted.isEmpty) {
        throw Exception("Could not extract text from file.");
      }

      setState(() {
        _extractedText = extracted;
        _isProcessing = false;
        _processingStatus = "File loaded successfully!";
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("File uploaded successfully!"),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _processingStatus = "Error: $e";
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e"), backgroundColor: AppColors.error),
      );
    }
  }

  // ------------------------------------------------------------
  // PDF TEXT EXTRACTION
  // ------------------------------------------------------------
  Future<String> _extractPdfText(Uint8List bytes) async {
    try {
      final PdfDocument document = PdfDocument(inputBytes: bytes);
      String text = PdfTextExtractor(document).extractText();
      document.dispose();
      return text;
    } catch (e) {
      throw Exception("Failed to extract PDF text: $e");
    }
  }

  // ------------------------------------------------------------
  // DOCX TEXT EXTRACTION
  // ------------------------------------------------------------
  Future<String> _extractDocxText(Uint8List bytes) async {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      final xmlFile = archive.files.firstWhere(
        (f) => f.name == "word/document.xml",
      );

      final xmlString = utf8.decode(xmlFile.content);
      final text = xmlString
          .replaceAll(RegExp(r'<[^>]+>'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();

      return text;
    } catch (e) {
      throw Exception("Failed to extract DOCX text: $e");
    }
  }

  // ------------------------------------------------------------
  // GENERATE SUMMARY
  // ------------------------------------------------------------
  Future<void> _generateSummary() async {
    if (_extractedText == null) return;

    setState(() => _isGeneratingSummary = true);

    try {
      final summary = await _openAI.summarizeDocument(
        _extractedText!,
        _fileName ?? "Document",
      );

      setState(() {
        _summary = summary;
        _summaryController.text = summary;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Summary generated!"),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error generating summary: $e"),
          backgroundColor: AppColors.error,
        ),
      );
    }

    setState(() => _isGeneratingSummary = false);
  }

  // ------------------------------------------------------------
  // SAVE SUMMARY
  // ------------------------------------------------------------
  Future<void> _saveSummary() async {
    if (_summary == null) return;

    try {
      await _supabase.from('document_summaries').insert({
        'user_id': widget.userId,
        'title': _fileName!.replaceAll(RegExp(r'\.[^.]+$'), ''),
        'original_filename': _fileName,
        'file_type': _fileType,
        'summary': _summaryController.text.trim(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Summary saved!"),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error saving: $e"),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  // ------------------------------------------------------------
  // FLASHCARDS
  // ------------------------------------------------------------
  Future<void> _generateAndSaveFlashcards() async {
    if (_extractedText == null) return;

    setState(() => _isGeneratingFlashcards = true);

    try {
      final flashcards = await _openAI.generateFlashcards(
        _extractedText!,
        count: 10,
      );

      final title =
          "${_fileName!.replaceAll(RegExp(r'\.[^.]+$'), '')} - Flashcards";

      await _supabase
          .from('flashcards')
          .insert(
            flashcards.map((card) {
              return {
                'user_id': widget.userId,
                'title': title,
                'front': card['front'],
                'back': card['back'],
              };
            }).toList(),
          );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("${flashcards.length} flashcards created!"),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e"), backgroundColor: AppColors.error),
      );
    }

    setState(() => _isGeneratingFlashcards = false);
  }

  // ------------------------------------------------------------
  // PRACTICE TEST
  // ------------------------------------------------------------
  Future<void> _generateAndSavePracticeTest() async {
    if (_extractedText == null) return;

    setState(() => _isGeneratingTest = true);

    try {
      final questions = await _openAI.generatePracticeTest(
        _extractedText!,
        count: 5,
      );

      final title =
          "${_fileName!.replaceAll(RegExp(r'\.[^.]+$'), '')} - Practice Test";

      await _supabase
          .from('flashcards')
          .insert(
            questions.map((q) {
              return {
                'user_id': widget.userId,
                'title': title,
                'front': q['question'],
                'back':
                    "${q['options'].join('\n')}\n\nCorrect Answer: ${q['correct']}",
              };
            }).toList(),
          );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Practice test created!"),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e"), backgroundColor: AppColors.error),
      );
    }

    setState(() => _isGeneratingTest = false);
  }

  // ------------------------------------------------------------
  // UI
  // ------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Upload Document"),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Upload Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: _cardStyle(),
              child: Column(
                children: [
                  Icon(
                    _fileName == null ? Icons.upload_file : Icons.check_circle,
                    size: 48,
                    color: _fileName == null
                        ? AppColors.accent
                        : AppColors.success,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _fileName ?? "No file selected",
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _fileType != null
                        ? "Type: ${_fileType!.toUpperCase()}"
                        : "",
                  ),
                  const SizedBox(height: 20),

                  ElevatedButton.icon(
                    onPressed: _isProcessing ? null : _pickAndProcessDocument,
                    icon: _isProcessing
                        ? const CircularProgressIndicator(strokeWidth: 2)
                        : const Icon(Icons.upload),
                    label: Text(
                      _isProcessing ? "Processing..." : "Choose Document",
                    ),
                  ),

                  if (_isProcessing) ...[
                    const SizedBox(height: 10),
                    Text(
                      _processingStatus,
                      style: const TextStyle(color: AppColors.accent),
                    ),
                  ],
                ],
              ),
            ),

            // SUMMARY SECTION
            if (_extractedText != null) ...[
              const SizedBox(height: 24),

              Container(
                padding: const EdgeInsets.all(20),
                decoration: _cardStyle(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "AI Summary",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isGeneratingSummary
                            ? null
                            : _generateSummary,
                        icon: _isGeneratingSummary
                            ? const CircularProgressIndicator(strokeWidth: 2)
                            : const Icon(Icons.auto_awesome),
                        label: Text(
                          _isGeneratingSummary
                              ? "Generating..."
                              : "Generate Summary",
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),
                    TextField(
                      controller: _summaryController,
                      maxLines: 12,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        hintText: "AI-generated summary will appear here...",
                      ),
                    ),
                    const SizedBox(height: 16),

                    ElevatedButton.icon(
                      onPressed: _saveSummary,
                      icon: const Icon(Icons.save),
                      label: const Text("Save Summary"),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // STUDY MATERIALS
              Container(
                padding: const EdgeInsets.all(20),
                decoration: _cardStyle(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Generate Study Materials",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    ElevatedButton.icon(
                      onPressed: _isGeneratingFlashcards
                          ? null
                          : _generateAndSaveFlashcards,
                      icon: _isGeneratingFlashcards
                          ? const CircularProgressIndicator(strokeWidth: 2)
                          : const Icon(Icons.style),
                      label: Text(
                        _isGeneratingFlashcards
                            ? "Generating..."
                            : "Generate Flashcards",
                      ),
                    ),
                    const SizedBox(height: 12),

                    ElevatedButton.icon(
                      onPressed: _isGeneratingTest
                          ? null
                          : _generateAndSavePracticeTest,
                      icon: _isGeneratingTest
                          ? const CircularProgressIndicator(strokeWidth: 2)
                          : const Icon(Icons.quiz),
                      label: Text(
                        _isGeneratingTest
                            ? "Generating..."
                            : "Generate Practice Test",
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  BoxDecoration _cardStyle() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 10,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }
}
