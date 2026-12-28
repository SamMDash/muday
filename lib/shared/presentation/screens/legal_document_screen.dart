import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/design/muday_brand_tokens.dart';
import 'package:zemen/core/design/muday_glass_surface.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class LegalDocumentScreen extends StatefulWidget {
  final String assetPath;
  final String title;

  const LegalDocumentScreen({
    required this.assetPath,
    required this.title,
    super.key,
  });

  @override
  State<LegalDocumentScreen> createState() => _LegalDocumentScreenState();
}

class _LegalDocumentScreenState extends State<LegalDocumentScreen> {
  String _content = '';
  bool _loadFailed = false;
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _sectionKeys = {};
  String? _selectedSection;

  bool get _isAbout => widget.assetPath.endsWith('about.md');
  bool get _isPrivacy => widget.assetPath.endsWith('privacy_policy.md');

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
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadFailed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = WebLayout.isDesktopWeb(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: true,
        title: Text(
          widget.title,
          style: AppDesignSystem.titleSmall.copyWith(
            color: AppDesignSystem.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        iconTheme: IconThemeData(color: AppDesignSystem.primary),
        actions: [
          IconButton(
            icon: const Icon(Icons.arrow_upward_rounded),
            onPressed: () {
              if (_scrollController.hasClients) {
                _scrollController.animateTo(
                  0,
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                );
              }
            },
            tooltip: 'Scroll to top',
          ),
        ],
      ),
      body: _content.isEmpty
          ? Center(
              child: _loadFailed
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.description_outlined,
                            size: 42, color: AppDesignSystem.primary),
                        const SizedBox(height: 12),
                        Text('Unable to load document',
                            style: AppDesignSystem.bodyMedium),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () {
                            setState(() => _loadFailed = false);
                            _loadContent();
                          },
                          child: const Text('Try again'),
                        ),
                      ],
                    )
                  : CircularProgressIndicator(color: AppDesignSystem.primary),
            )
          : SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WebLayout.constrain(
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppDesignSystem.getResponsivePadding(context).left,
                        isDesktop ? 28 : 16,
                        AppDesignSystem.getResponsivePadding(context).right,
                        isDesktop ? 36 : 24,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 860),
                          child: _isAbout
                              ? _buildAboutDocument(context, isDesktop, isDark)
                              : _buildLegalDocument(context, isDesktop, isDark),
                        ),
                      ),
                    ),
                  ),
                  if (isDesktop) const WebFooter(),
                ],
              ),
            ),
    );
  }

  List<_LegalSection> _parseLegalSections() {
    final lines = _content.split('\n');
    final sections = <_LegalSection>[];
    final preamble = <String>[];
    String? currentTitle;
    final currentLines = <String>[];

    void flush() {
      if (currentTitle != null) {
        sections.add(_LegalSection(
          title: currentTitle!,
          body: currentLines.join('\n').trim(),
        ));
        currentLines.clear();
      }
    }

    for (final line in lines) {
      if (line.startsWith('## ')) {
        flush();
        currentTitle = line.substring(3).trim();
      } else if (currentTitle == null &&
          !line.startsWith('# ') &&
          !line.startsWith('**Effective Date**:') &&
          !line.startsWith('**Last Updated**:') &&
          line.trim() != '---') {
        preamble.add(line);
      } else {
        currentLines.add(line);
      }
    }
    flush();

    return [
      if (preamble.join('\n').trim().isNotEmpty)
        _LegalSection(title: 'Introduction', body: preamble.join('\n').trim()),
      ...sections,
    ];
  }

  Widget _buildLegalDocument(
    BuildContext context,
    bool isDesktop,
    bool isDark,
  ) {
    final sections = _parseLegalSections();
    final accent = isDark ? MudayBrandTokens.champagne : MudayBrandTokens.bronze;
    for (final section in sections) {
      _sectionKeys.putIfAbsent(section.title, () => GlobalKey());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MudayGlassSurface(
          borderRadius: 22,
          blur: 16,
          tintColor: isDark
              ? MudayBrandTokens.champagne
              : MudayBrandTokens.antiqueGold,
          tintOpacity: isDark ? 0.15 : 0.12,
          borderColor: accent,
          borderOpacity: 0.24,
          shadow: false,
          padding: EdgeInsets.all(isDesktop ? 28 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _isPrivacy
                        ? Icons.shield_outlined
                        : Icons.gavel_rounded,
                    color: AppDesignSystem.primary,
                    size: 25,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _isPrivacy ? 'YOUR INFORMATION' : 'SERVICE AGREEMENT',
                    style: AppDesignSystem.labelSmall.copyWith(
                      color: AppDesignSystem.primary,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                '${widget.title} — MUDAY',
                style: AppDesignSystem.headlineMedium.copyWith(
                  color: AppDesignSystem.heading,
                  fontWeight: FontWeight.w900,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _isPrivacy
                    ? 'Understand how MUDAY handles and protects your information.'
                    : 'Review the terms that apply when you use MUDAY.',
                style: AppDesignSystem.bodyMedium.copyWith(
                  color: AppDesignSystem.heading.withValues(alpha: 0.78),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              _buildDocumentMetadata(context),
            ],
          ),
        ),
        const SizedBox(height: 18),
        MudayGlassSurface(
          borderRadius: 18,
          blur: 12,
          tintColor: isDark
              ? MudayBrandTokens.champagne
              : MudayBrandTokens.antiqueGold,
          tintOpacity: isDark ? 0.11 : 0.09,
          borderColor: accent,
          borderOpacity: 0.18,
          shadow: false,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppDesignSystem.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.format_list_bulleted_rounded,
                      color: AppDesignSystem.primary,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'JUMP TO A SECTION',
                          style: AppDesignSystem.labelSmall.copyWith(
                            color: AppDesignSystem.primary,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Choose a topic to go straight to that part of the document.',
                          style: AppDesignSystem.bodySmall.copyWith(
                            color: AppDesignSystem.heading.withValues(alpha: 0.72),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 13),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.07)
                      : Colors.white.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.30),
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedSection,
                    isExpanded: true,
                    borderRadius: BorderRadius.circular(14),
                    dropdownColor: AppDesignSystem.surface,
                    hint: Text(
                      'Select a section',
                      style: AppDesignSystem.bodyMedium.copyWith(
                        color: AppDesignSystem.heading.withValues(alpha: 0.65),
                      ),
                    ),
                    icon: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppDesignSystem.primary,
                    ),
                    style: AppDesignSystem.bodyMedium.copyWith(
                      color: AppDesignSystem.heading,
                      fontWeight: FontWeight.w600,
                    ),
                    items: [
                      for (final section in sections)
                        DropdownMenuItem<String>(
                          value: section.title,
                          child: Text(
                            section.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _selectedSection = value);
                      _jumpToSection(value);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (var index = 0; index < sections.length; index++) ...[
          _buildLegalSection(
            context,
            sections[index],
            index,
            isDesktop,
            isDark,
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildDocumentMetadata(BuildContext context) {
    final metadataLines = _content
        .split('\n')
        .where((line) =>
            line.startsWith('**Effective Date**:') ||
            line.startsWith('**Last Updated**:'))
        .toList();

    if (metadataLines.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        for (final line in metadataLines)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: AppDesignSystem.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: AppDesignSystem.primary.withValues(alpha: 0.18),
              ),
            ),
            child: Text(
              line.replaceAll('**', ''),
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.heading,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildLegalSection(
    BuildContext context,
    _LegalSection section,
    int index,
    bool isDesktop,
    bool isDark,
  ) {
    final accent = isDark ? MudayBrandTokens.champagne : MudayBrandTokens.bronze;
    final heading = section.title == 'Introduction'
        ? 'Document overview'
        : section.title;

    return Container(
      key: _sectionKeys[section.title],
      padding: EdgeInsets.all(isDesktop ? 24 : 18),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.20 : 0.17),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppDesignSystem.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  section.title == 'Introduction'
                      ? 'i'
                      : _sectionNumber(section.title),
                  style: TextStyle(
                    color: AppDesignSystem.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    heading,
                    style: AppDesignSystem.titleMedium.copyWith(
                      color: AppDesignSystem.heading,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          MarkdownBody(
            data: section.body,
            selectable: true,
            styleSheet: _markdownStyle(context, isDesktop),
          ),
        ],
      ),
    );
  }

  String _sectionNumber(String title) {
    final match = RegExp(r'^(\d+)\.').firstMatch(title);
    return match?.group(1) ?? '•';
  }

  void _jumpToSection(String title) {
    final key = _sectionKeys[title];
    final targetContext = key?.currentContext;
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
      alignment: 0.04,
    );
  }

  Widget _buildAboutDocument(
    BuildContext context,
    bool isDesktop,
    bool isDark,
  ) {
    final blocks = _content
        .split(RegExp(r'\n\s*\n'))
        .map((block) => block.trim())
        .where((block) => block.isNotEmpty)
        .toList();

    final title = blocks.isNotEmpty ? blocks.first : 'About MUDAY';
    final intro = blocks.length > 1 ? blocks[1] : '';
    final missionIndex = blocks.indexOf('Our Mission');
    final visionIndex = blocks.indexOf('Our Vision');
    final valueIndex = blocks.indexOf('Value');
    final sectionStarts = <int>[
      missionIndex,
      visionIndex,
      valueIndex,
    ].where((index) => index >= 0).toList()
      ..sort();

    final introEnd = sectionStarts.isEmpty
        ? blocks.length
        : sectionStarts.first;
    final introBlocks = blocks.length > 1
        ? blocks.sublist(1, introEnd)
        : <String>[];
    final accent = isDark ? MudayBrandTokens.champagne : MudayBrandTokens.bronze;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MudayGlassSurface(
          borderRadius: 24,
          blur: 16,
          tintColor: isDark
              ? MudayBrandTokens.champagne
              : MudayBrandTokens.antiqueGold,
          tintOpacity: isDark ? 0.16 : 0.13,
          borderColor: accent,
          borderOpacity: 0.26,
          shadow: false,
          padding: EdgeInsets.all(isDesktop ? 32 : 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppDesignSystem.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: AppDesignSystem.primary,
                  size: 28,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                style: AppDesignSystem.headlineLarge.copyWith(
                  color: AppDesignSystem.heading,
                  fontWeight: FontWeight.w900,
                  height: 1.12,
                ),
              ),
              const SizedBox(height: 12),
              if (intro.isNotEmpty)
                Text(
                  intro,
                  style: AppDesignSystem.bodyLarge.copyWith(
                    color: AppDesignSystem.heading.withValues(alpha: 0.86),
                    height: 1.7,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (introBlocks.length > 1)
          Container(
            padding: EdgeInsets.all(isDesktop ? 24 : 18),
            decoration: BoxDecoration(
              color: AppDesignSystem.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: accent.withValues(alpha: 0.18)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final paragraph in introBlocks.skip(1)) ...[
                  Text(
                    paragraph,
                    style: AppDesignSystem.bodyMedium.copyWith(
                      color: AppDesignSystem.heading,
                      height: 1.75,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ],
            ),
          ),
        const SizedBox(height: 22),
        for (final sectionIndex in sectionStarts)
          _buildAboutSection(
            context,
            blocks,
            sectionIndex,
            sectionStarts,
            isDesktop,
            accent,
          ),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _buildAboutSection(
    BuildContext context,
    List<String> blocks,
    int sectionIndex,
    List<int> sectionStarts,
    bool isDesktop,
    Color accent,
  ) {
    final endIndex = sectionStarts
        .where((index) => index > sectionIndex)
        .fold(blocks.length, (current, index) =>
            index < current ? index : current);
    final title = blocks[sectionIndex];
    final paragraphs = blocks.sublist(sectionIndex + 1, endIndex);

    IconData icon;
    String eyebrow;
    switch (title) {
      case 'Our Mission':
        icon = Icons.flag_outlined;
        eyebrow = 'WHY WE EXIST';
        break;
      case 'Our Vision':
        icon = Icons.visibility_outlined;
        eyebrow = 'WHERE WE ARE GOING';
        break;
      default:
        icon = Icons.diamond_outlined;
        eyebrow = 'WHAT GUIDES US';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: EdgeInsets.all(isDesktop ? 24 : 19),
        decoration: BoxDecoration(
          color: AppDesignSystem.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accent.withValues(alpha: 0.20)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppDesignSystem.primary, size: 22),
                const SizedBox(width: 10),
                Text(
                  eyebrow,
                  style: AppDesignSystem.labelSmall.copyWith(
                    color: AppDesignSystem.primary,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: AppDesignSystem.headlineSmall.copyWith(
                color: AppDesignSystem.heading,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 12),
            for (final paragraph in paragraphs) ...[
              Text(
                paragraph,
                style: AppDesignSystem.bodyMedium.copyWith(
                  color: AppDesignSystem.heading,
                  height: 1.75,
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }

  MarkdownStyleSheet _markdownStyle(BuildContext context, bool isDesktop) {
    final textColor = AppDesignSystem.heading;
    return MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
      p: AppDesignSystem.bodyMedium.copyWith(
        color: textColor,
        height: 1.75,
        fontSize: isDesktop ? 16 : 15,
      ),
      h1: AppDesignSystem.headlineMedium.copyWith(
        color: textColor,
        fontWeight: FontWeight.w900,
      ),
      h2: AppDesignSystem.titleLarge.copyWith(
        color: textColor,
        fontWeight: FontWeight.w800,
      ),
      h3: AppDesignSystem.titleMedium.copyWith(
        color: textColor,
        fontWeight: FontWeight.w700,
      ),
      strong: TextStyle(
        color: textColor,
        fontWeight: FontWeight.w800,
      ),
      listBullet: TextStyle(
        color: AppDesignSystem.primary,
        fontSize: 15,
      ),
      a: TextStyle(
        color: Theme.of(context).colorScheme.primary,
        decoration: TextDecoration.underline,
        decorationThickness: 1.2,
      ),
      blockSpacing: 14,
      listIndent: 22,
      blockquotePadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 8,
      ),
      blockquoteDecoration: BoxDecoration(
        color: AppDesignSystem.primary.withValues(alpha: 0.06),
        border: Border(
          left: BorderSide(
            color: AppDesignSystem.primary.withValues(alpha: 0.7),
            width: 3,
          ),
        ),
      ),
    );
  }
}

class _LegalSection {
  final String title;
  final String body;

  const _LegalSection({required this.title, required this.body});
}
