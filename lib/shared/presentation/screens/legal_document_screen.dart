import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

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
      if (!mounted) return;
      setState(() => _content = text);
    } catch (e) {
      if (!mounted) return;
      setState(() => _content = 'Unable to load document.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = WebLayout.isDesktopWeb(context);

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        title: Text(widget.title, style: AppDesignSystem.titleSmall.copyWith(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
        backgroundColor: AppDesignSystem.background,
        elevation: 1,
        iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onSurface),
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
            ? Center(child: CircularProgressIndicator(color: AppDesignSystem.warmGold))
            : SingleChildScrollView(
                controller: _scrollController,
                child: Column(
                  children: [
                    WebLayout.constrain(
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppDesignSystem.getResponsivePadding(context).left,
                          vertical: isDesktop ? 40.0 : 16.0,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 880),
                            child: Container(
                              padding: EdgeInsets.all(isDesktop ? 36.0 : 20.0),
                              decoration: BoxDecoration(
                                color: AppDesignSystem.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    blurRadius: 16,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: MarkdownBody(
                                data: _content,
                                selectable: true,
                                styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                                  p: TextStyle(color: Theme.of(context).colorScheme.onSurface, height: 1.7, fontSize: 15),
                                  h1: AppDesignSystem.titleLarge.copyWith(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w800),
                                  h2: AppDesignSystem.titleMedium.copyWith(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w700),
                                  h3: AppDesignSystem.titleSmall.copyWith(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600),
                                  a: TextStyle(color: Theme.of(context).colorScheme.primary, decoration: TextDecoration.underline),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (isDesktop) const WebFooter(),
                  ],
                ),
              ),
      ),
    );
  }
}
