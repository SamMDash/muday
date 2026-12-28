import 'package:flutter/material.dart';
import 'package:zemen/core/design/muday_glass_surface.dart';
import 'package:go_router/go_router.dart';
import '../../services/product_draft_service.dart';
import 'package:intl/intl.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/core/design/app_design_system.dart';

/// Screen to view and manage product drafts
class DraftsScreen extends StatefulWidget {
  const DraftsScreen({super.key});

  @override
  State<DraftsScreen> createState() => _DraftsScreenState();
}

class _DraftsScreenState extends State<DraftsScreen> {
  final ProductDraftService _draftService = ProductDraftService();
  List<ProductDraft> _drafts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDrafts();
  }

  Future<void> _loadDrafts() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });

    final drafts = await _draftService.getAllDrafts();

    if (!mounted) return;
    setState(() {
      _drafts = drafts;
      _isLoading = false;
    });
  }

  Future<void> _deleteDraft(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Delete Draft'),
            content: const Text('Are you sure you want to delete this draft?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Delete'),
              ),
            ],
          ),
    );

    if (confirmed == true && mounted) {
      await _draftService.deleteDraft(id);
      _loadDrafts();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Draft deleted'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _clearAllDrafts() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Clear All Drafts'),
            content: const Text(
              'Are you sure you want to delete all drafts? This action cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Delete All'),
              ),
            ],
          ),
    );

    if (confirmed == true && mounted) {
      await _draftService.clearAllDrafts();
      _loadDrafts();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All drafts cleared'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        flexibleSpace: MudayGlassSurface(borderRadius: 0, blur: 18, tintOpacity: 0.42, borderOpacity: 0.22, shadow: false, child: const SizedBox.expand()),
        backgroundColor: AppDesignSystem.surface,
        foregroundColor: AppDesignSystem.heading,
        elevation: 0,
        title: const Text('Product Drafts'),
        actions: [
          if (_drafts.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              onPressed: _clearAllDrafts,
              tooltip: 'Clear all drafts',
            ),
        ],
      ),
      body: WebLayout.constrain(
        _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _drafts.isEmpty
            ? _buildEmptyState()
            : _buildDraftsList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.drafts_outlined, size: 80, color: AppDesignSystem.onSurfaceVariant),
          const SizedBox(height: 16),
          Text(
            'No Drafts',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppDesignSystem.heading,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your saved product drafts will appear here',
            style: TextStyle(fontSize: 14, color: AppDesignSystem.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildDraftsList() {
    return RefreshIndicator(
      onRefresh: _loadDrafts,
      child: ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 12),
        itemCount: _drafts.length,
        itemBuilder: (context, index) {
          final draft = _drafts[index];
          return _buildDraftCard(draft);
        },
      ),
    );
  }

  Widget _buildDraftCard(ProductDraft draft) {
    final formattedDate = DateFormat(
      'MMM dd, yyyy • HH:mm',
    ).format(draft.updatedAt);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: AppDesignSystem.surface.withValues(alpha: 0.68),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppDesignSystem.outlineVariant.withValues(alpha: 0.55)),
      ),
      child: InkWell(
        onTap: () {
          // Navigate back with the draft ID to load it
          context.pop(draft.id);
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          draft.name.isNotEmpty
                              ? draft.name
                              : 'Untitled Product',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formattedDate,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline, color: AppDesignSystem.error),
                    onPressed: () => _deleteDraft(draft.id),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Description preview
              if (draft.description.isNotEmpty) ...[
                Text(
                  draft.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: AppDesignSystem.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
              ],

              // Progress bar
              Row(
                children: [
                  Expanded(
                    child: LinearProgressIndicator(
                      value: draft.completionPercentage / 100,
                      backgroundColor: AppDesignSystem.surfaceContainer,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        draft.completionPercentage >= 80
                            ? AppDesignSystem.success
                            : draft.completionPercentage >= 50
                            ? AppDesignSystem.warning
                            : AppDesignSystem.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${draft.completionPercentage.toInt()}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Info chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (draft.brand != null && draft.brand!.isNotEmpty)
                    _buildInfoChip(icon: Icons.business, label: draft.brand!),
                  if (draft.price != null && draft.price!.isNotEmpty)
                    _buildInfoChip(
                      icon: Icons.attach_money,
                      label: draft.price!,
                    ),
                  if (draft.variants.isNotEmpty)
                    _buildInfoChip(
                      icon: Icons.style,
                      label:
                          '${draft.variants.length} Variant${draft.variants.length > 1 ? 's' : ''}',
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppDesignSystem.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppDesignSystem.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[700],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
