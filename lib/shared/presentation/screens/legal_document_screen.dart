import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

class LegalDocumentScreen extends StatefulWidget {
  final String assetPath;
  final String title;

  const LegalDocumentScreen({required this.assetPath, required this.title, super.key});

  @override
  State<LegalDocumentScreen> createState() => _LegalDocumentScreenState();
}

class _LegalDocumentScreenState extends State<LegalDocumentScreen> {
  String _content = '';
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadContent();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadContent() async {
    try {
      final text = await rootBundle.loadString(widget.assetPath);
      setState(() => _content = text);
    } catch (e) {
      setState(() => _content = 'Unable to load document.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title, style: AppDesignSystem.titleSmall.copyWith(color: AppDesignSystem.warmBrown)),
        backgroundColor: Colors.white.withValues(alpha: 0.4),
        elevation: 0,
        iconTheme: IconThemeData(color: AppDesignSystem.warmBrown),
        actions: [
          IconButton(
            icon: const Icon(Icons.arrow_upward_rounded),
            onPressed: () => _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut),
            tooltip: 'Scroll to top',
          ),
        ],
      ),
      body: SafeArea(
        child: _content.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                child: SingleChildScrollView(
                  controller: _scrollController,
                  child: MarkdownBody(
                    data: _content,
                    selectable: true,
                    styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                      p: TextStyle(color: AppDesignSystem.warmBrown, height: 1.5),
                      h1: AppDesignSystem.titleLarge.copyWith(color: AppDesignSystem.warmBrown),
                      h2: AppDesignSystem.titleMedium.copyWith(color: AppDesignSystem.warmBrown),
                      a: const TextStyle(color: Colors.blue),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
