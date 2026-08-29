import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:zemen/shared/utils/share_helper.dart';
import 'package:zemen/core/design/app_design_system.dart';

class SizeGuideScreen extends ConsumerStatefulWidget {
  const SizeGuideScreen({super.key});

  @override
  ConsumerState<SizeGuideScreen> createState() => _SizeGuideScreenState();
}

class _SizeGuideScreenState extends ConsumerState<SizeGuideScreen> {
  final TextEditingController _chestController = TextEditingController();
  final TextEditingController _waistController = TextEditingController();
  final TextEditingController _hipController = TextEditingController();
  final TextEditingController _sleeveController = TextEditingController();
  final TextEditingController _bustController = TextEditingController();
  final TextEditingController _dressLengthController = TextEditingController();

  @override
  void dispose() {
    _chestController.dispose();
    _waistController.dispose();
    _hipController.dispose();
    _sleeveController.dispose();
    _bustController.dispose();
    _dressLengthController.dispose();
    super.dispose();
  }

  Future<void> _shareSize() async {
    final measurementParts = <String>[];

    final measurements = {
      'Chest': _chestController.text,
      'Waist': _waistController.text,
      'Hip': _hipController.text,
      'Sleeve': _sleeveController.text,
      'Bust': _bustController.text,
      'Dress length': _dressLengthController.text,
    };

    for (final entry in measurements.entries) {
      if (entry.value.trim().isNotEmpty) {
        measurementParts.add('${entry.key}: ${entry.value.trim()} cm');
      }
    }

    final shareText = measurementParts.isNotEmpty
        ? 'Hi, I would like to confirm my size before ordering.\n\n${measurementParts.join('\n')}'
        : 'Hi, I would like to confirm my size before ordering. Please help me choose the best fit.';

    await ShareHelper.shareText(
      context: context,
      text: shareText,
      subject: 'My measurement details',
      title: 'Share Measurements',
      copiedMessage: 'Measurements copied to clipboard!',
      failureMessage: 'Unable to share measurements right now. Please try again.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppDesignSystem.warmCream.withValues(alpha: 0.92),
              AppDesignSystem.warmCream.withValues(alpha: 0.98),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(context),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    _buildIntro(),
                    const SizedBox(height: 20),
                    _buildSizeCard(
                      title: "Men's Size Guide",
                      subtitle: 'For our Habesha men\'s shirt and trouser collection.',
                      fields: [
                        _buildField(label: 'Chest', controller: _chestController),
                        _buildField(label: 'Waist', controller: _waistController),
                        _buildField(label: 'Hip', controller: _hipController),
                        _buildField(label: 'Sleeve length', controller: _sleeveController),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildSizeCard(
                      title: "Women's Size Guide",
                      subtitle: 'For our Habesha Kems women\'s collection.',
                      fields: [
                        _buildField(label: 'Bust', controller: _bustController),
                        _buildField(label: 'Waist', controller: _waistController),
                        _buildField(label: 'Dress length', controller: _dressLengthController),
                        _buildField(label: 'Sleeve length', controller: _sleeveController),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildHowToMeasureCard(),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _shareSize,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppDesignSystem.warmBrown,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.share_rounded),
                        label: const Text(
                          'Share My Size With Seller',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.warmBrown),
        onPressed: () => context.pop(),
      ),
      centerTitle: true,
      title: Text(
        'SIZE GUIDE',
        style: AppDesignSystem.titleMedium.copyWith(
          color: AppDesignSystem.warmBrown,
          fontWeight: FontWeight.w900,
          letterSpacing: 2.0,
        ),
      ),
    );
  }

  Widget _buildIntro() {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Measure before you buy',
            style: AppDesignSystem.headlineLarge.copyWith(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppDesignSystem.warmBrown,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Use the guides below to measure your body and share the numbers with a seller before ordering.',
            style: AppDesignSystem.bodyLarge.copyWith(
              color: AppDesignSystem.warmBrown.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSizeCard({
    required String title,
    required String subtitle,
    required List<Widget> fields,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppDesignSystem.titleLarge.copyWith(
              color: AppDesignSystem.warmBrown,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.warmBrown.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 16),
          ...fields,
        ],
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          suffixText: 'cm',
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.7),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppDesignSystem.warmBrown, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildHowToMeasureCard() {
    final instructions = [
      'Shoulder Width — Measure straight across the back from one shoulder point to the other.',
      'Bust — Wrap the tape around the fullest part of your chest.',
      'Waist — Measure around the narrowest part of your waist, just above the belly button.',
      'Sleeve Length — From the top of the shoulder down to the wrist with your arm slightly bent.',
      'Dress Length — From the top of the waist straight down to the floor.',
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'HOW TO MEASURE',
            style: AppDesignSystem.titleMedium.copyWith(
              color: AppDesignSystem.warmBrown,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 16),
          ...List.generate(instructions.length, (index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    margin: const EdgeInsets.only(top: 2, right: 12),
                    decoration: const BoxDecoration(
                      color: AppDesignSystem.warmGold,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: AppDesignSystem.warmBrown,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      instructions[index],
                      style: AppDesignSystem.bodyLarge.copyWith(
                        color: AppDesignSystem.warmBrown,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
