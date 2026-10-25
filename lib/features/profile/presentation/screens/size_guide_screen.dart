import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/utils/app_snackbar.dart';
import 'package:zemen/shared/utils/share_helper.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

enum GenderSelection { female, male }

enum MeasurementUnit { cm, inches }

class SizeGuideScreen extends ConsumerStatefulWidget {
  const SizeGuideScreen({super.key});

  @override
  ConsumerState<SizeGuideScreen> createState() => _SizeGuideScreenState();
}

class _SizeGuideScreenState extends ConsumerState<SizeGuideScreen> {
  GenderSelection _selectedGender = GenderSelection.female;
  MeasurementUnit _unit = MeasurementUnit.cm;

  // Male Controllers
  final TextEditingController _maleChestController = TextEditingController();
  final TextEditingController _maleWaistController = TextEditingController();
  final TextEditingController _maleHipController = TextEditingController();
  final TextEditingController _maleShoulderController = TextEditingController();
  final TextEditingController _maleSleeveController = TextEditingController();
  final TextEditingController _malePantsLengthController = TextEditingController();
  final TextEditingController _maleNeckController = TextEditingController();
  final TextEditingController _maleHeightController = TextEditingController();

  // Female Controllers
  final TextEditingController _femaleBustController = TextEditingController();
  final TextEditingController _femaleWaistController = TextEditingController();
  final TextEditingController _femaleHipController = TextEditingController();
  final TextEditingController _femaleShoulderController = TextEditingController();
  final TextEditingController _femaleSleeveController = TextEditingController();
  final TextEditingController _femaleDressLengthController = TextEditingController();
  final TextEditingController _femaleUnderbustController = TextEditingController();
  final TextEditingController _femaleHeightController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSavedMeasurements();
  }

  @override
  void dispose() {
    _maleChestController.dispose();
    _maleWaistController.dispose();
    _maleHipController.dispose();
    _maleShoulderController.dispose();
    _maleSleeveController.dispose();
    _malePantsLengthController.dispose();
    _maleNeckController.dispose();
    _maleHeightController.dispose();

    _femaleBustController.dispose();
    _femaleWaistController.dispose();
    _femaleHipController.dispose();
    _femaleShoulderController.dispose();
    _femaleSleeveController.dispose();
    _femaleDressLengthController.dispose();
    _femaleUnderbustController.dispose();
    _femaleHeightController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedMeasurements() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedGender = prefs.getString('size_guide_gender');
      final savedUnit = prefs.getString('size_guide_unit');

      if (savedGender != null) {
        _selectedGender = savedGender == 'male' ? GenderSelection.male : GenderSelection.female;
      }
      if (savedUnit != null) {
        _unit = savedUnit == 'in' ? MeasurementUnit.inches : MeasurementUnit.cm;
      }

      // Load male
      _maleChestController.text = prefs.getString('sg_m_chest') ?? '';
      _maleWaistController.text = prefs.getString('sg_m_waist') ?? '';
      _maleHipController.text = prefs.getString('sg_m_hip') ?? '';
      _maleShoulderController.text = prefs.getString('sg_m_shoulder') ?? '';
      _maleSleeveController.text = prefs.getString('sg_m_sleeve') ?? '';
      _malePantsLengthController.text = prefs.getString('sg_m_pants') ?? '';
      _maleNeckController.text = prefs.getString('sg_m_neck') ?? '';
      _maleHeightController.text = prefs.getString('sg_m_height') ?? '';

      // Load female
      _femaleBustController.text = prefs.getString('sg_f_bust') ?? '';
      _femaleWaistController.text = prefs.getString('sg_f_waist') ?? '';
      _femaleHipController.text = prefs.getString('sg_f_hip') ?? '';
      _femaleShoulderController.text = prefs.getString('sg_f_shoulder') ?? '';
      _femaleSleeveController.text = prefs.getString('sg_f_sleeve') ?? '';
      _femaleDressLengthController.text = prefs.getString('sg_f_dress') ?? '';
      _femaleUnderbustController.text = prefs.getString('sg_f_underbust') ?? '';
      _femaleHeightController.text = prefs.getString('sg_f_height') ?? '';

      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _saveMeasurements() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('size_guide_gender', _selectedGender == GenderSelection.male ? 'male' : 'female');
      await prefs.setString('size_guide_unit', _unit == MeasurementUnit.inches ? 'in' : 'cm');

      if (_selectedGender == GenderSelection.male) {
        await prefs.setString('sg_m_chest', _maleChestController.text);
        await prefs.setString('sg_m_waist', _maleWaistController.text);
        await prefs.setString('sg_m_hip', _maleHipController.text);
        await prefs.setString('sg_m_shoulder', _maleShoulderController.text);
        await prefs.setString('sg_m_sleeve', _maleSleeveController.text);
        await prefs.setString('sg_m_pants', _malePantsLengthController.text);
        await prefs.setString('sg_m_neck', _maleNeckController.text);
        await prefs.setString('sg_m_height', _maleHeightController.text);
      } else {
        await prefs.setString('sg_f_bust', _femaleBustController.text);
        await prefs.setString('sg_f_waist', _femaleWaistController.text);
        await prefs.setString('sg_f_hip', _femaleHipController.text);
        await prefs.setString('sg_f_shoulder', _femaleShoulderController.text);
        await prefs.setString('sg_f_sleeve', _femaleSleeveController.text);
        await prefs.setString('sg_f_dress', _femaleDressLengthController.text);
        await prefs.setString('sg_f_underbust', _femaleUnderbustController.text);
        await prefs.setString('sg_f_height', _femaleHeightController.text);
      }
    } catch (_) {}
  }

  Future<void> _shareSize() async {
    await _saveMeasurements();

    final isMale = _selectedGender == GenderSelection.male;
    final unitLabel = _unit == MeasurementUnit.cm ? 'cm' : 'in';
    final genderLabel = isMale ? "Men's Collection" : "Women's Collection";

    final Map<String, String> activeMeasurements = isMale
        ? {
            'Chest': _maleChestController.text,
            'Waist': _maleWaistController.text,
            'Hip': _maleHipController.text,
            'Shoulder Width': _maleShoulderController.text,
            'Sleeve Length': _maleSleeveController.text,
            'Pants / Trouser Length': _malePantsLengthController.text,
            'Neck / Collar': _maleNeckController.text,
            'Height': _maleHeightController.text,
          }
        : {
            'Bust': _femaleBustController.text,
            'Waist': _femaleWaistController.text,
            'Hip': _femaleHipController.text,
            'Shoulder Width': _femaleShoulderController.text,
            'Sleeve Length': _femaleSleeveController.text,
            'Dress / Kemis Length': _femaleDressLengthController.text,
            'Underbust': _femaleUnderbustController.text,
            'Height': _femaleHeightController.text,
          };

    final filledLines = <String>[];
    for (final entry in activeMeasurements.entries) {
      if (entry.value.trim().isNotEmpty) {
        filledLines.add('• ${entry.key}: ${entry.value.trim()} $unitLabel');
      }
    }

    final StringBuffer buffer = StringBuffer();
    buffer.writeln('📏 CUSTOM MEASUREMENTS ($genderLabel)');
    buffer.writeln('Unit: $unitLabel\n');

    if (filledLines.isNotEmpty) {
      buffer.writeln('Measurement Details:');
      for (final line in filledLines) {
        buffer.writeln(line);
      }
      buffer.writeln('\nHi! I would like to confirm my size before ordering. Please let me know which standard size or tailored fit is best.');
    } else {
      buffer.writeln('Hi! I would like to confirm sizing for the $genderLabel before ordering. Please help me choose the best fit.');
    }

    if (!mounted) return;

    await ShareHelper.shareText(
      context: context,
      text: buffer.toString(),
      subject: 'My Size Measurements ($genderLabel)',
      title: 'Share Measurements',
      copiedMessage: 'Measurements copied to clipboard!',
      failureMessage: 'Unable to share measurements right now. Please try again.',
    );
  }

  void _clearCurrentMeasurements() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Measurements?'),
        content: Text(
          'Are you sure you want to clear the entered ${_selectedGender == GenderSelection.male ? "men's" : "women's"} measurements?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                if (_selectedGender == GenderSelection.male) {
                  _maleChestController.clear();
                  _maleWaistController.clear();
                  _maleHipController.clear();
                  _maleShoulderController.clear();
                  _maleSleeveController.clear();
                  _malePantsLengthController.clear();
                  _maleNeckController.clear();
                  _maleHeightController.clear();
                } else {
                  _femaleBustController.clear();
                  _femaleWaistController.clear();
                  _femaleHipController.clear();
                  _femaleShoulderController.clear();
                  _femaleSleeveController.clear();
                  _femaleDressLengthController.clear();
                  _femaleUnderbustController.clear();
                  _femaleHeightController.clear();
                }
              });
              _saveMeasurements();
              AppSnackBar.show(context, message: 'Measurements cleared');
            },
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _openImageZoomModal(String imagePath, String title) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.black),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      height: MediaQuery.of(context).size.height * 0.65,
                      child: InteractiveViewer(
                        minScale: 0.8,
                        maxScale: 4.0,
                        child: Image.asset(
                          imagePath,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Pinch or double tap to zoom chart',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMale = _selectedGender == GenderSelection.male;
    final imagePath = isMale
        ? 'assets/images/male_size_guide.jpg'
        : 'assets/images/female_size_guide.jpg';
    final chartTitle = isMale ? "Men's Size Guide Chart" : "Women's Size Guide Chart";

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppDesignSystem.warmCream.withValues(alpha: 0.95),
              AppDesignSystem.warmCream.withValues(alpha: 0.99),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(context),
              Expanded(
                child: WebLayout.isDesktopWeb(context)
                    ? ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          WebLayout.constrain(
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 1080),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildIntroHeader(),
                                      const SizedBox(height: 20),
                                      _buildGenderSelector(),
                                      const SizedBox(height: 24),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            flex: 5,
                                            child: Column(
                                              children: [
                                                _buildSizeGuideImageCard(imagePath, chartTitle),
                                                const SizedBox(height: 24),
                                                _buildHowToMeasureCard(isMale),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 24),
                                          Expanded(
                                            flex: 4,
                                            child: Column(
                                              children: [
                                                _buildMeasurementInputCard(isMale),
                                                const SizedBox(height: 24),
                                                _buildBottomActions(),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const WebFooter(),
                        ],
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                        children: [
                          _buildIntroHeader(),
                          const SizedBox(height: 16),

                          // 1. Gender / Sex Selection
                          _buildGenderSelector(),
                          const SizedBox(height: 16),

                          // 2. Size Guide Diagram & Chart Image
                          _buildSizeGuideImageCard(imagePath, chartTitle),
                          const SizedBox(height: 20),

                          // 3. Measurement Input Fields for the Selected Sex
                          _buildMeasurementInputCard(isMale),
                          const SizedBox(height: 20),

                          // 4. How To Measure Guidance
                          _buildHowToMeasureCard(isMale),
                          const SizedBox(height: 24),

                          // 5. Share Action Button
                          _buildBottomActions(),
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
      actions: [
        IconButton(
          icon: const Icon(Icons.delete_outline_rounded, color: AppDesignSystem.warmBrown),
          tooltip: 'Clear entered values',
          onPressed: _clearCurrentMeasurements,
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildIntroHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Personalized Size Guide',
          style: AppDesignSystem.headlineLarge.copyWith(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppDesignSystem.warmBrown,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Select your profile below, check the guide chart, and record your exact body measurements for tailored fitting.',
          style: AppDesignSystem.bodyMedium.copyWith(
            color: AppDesignSystem.warmBrown.withValues(alpha: 0.75),
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildGenderSelector() {
    final isMale = _selectedGender == GenderSelection.male;

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildGenderButton(
              title: "Women's Fit",
              icon: Icons.female_rounded,
              isSelected: !isMale,
              onTap: () {
                if (_selectedGender != GenderSelection.female) {
                  setState(() => _selectedGender = GenderSelection.female);
                  _saveMeasurements();
                }
              },
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _buildGenderButton(
              title: "Men's Fit",
              icon: Icons.male_rounded,
              isSelected: isMale,
              onTap: () {
                if (_selectedGender != GenderSelection.male) {
                  setState(() => _selectedGender = GenderSelection.male);
                  _saveMeasurements();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenderButton({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isSelected ? AppDesignSystem.warmBrown : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected ? Colors.white : AppDesignSystem.warmBrown,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: isSelected ? Colors.white : AppDesignSystem.warmBrown,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSizeGuideImageCard(String imagePath, String title) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                const Icon(Icons.straighten_rounded, size: 18, color: AppDesignSystem.warmBrown),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: AppDesignSystem.titleMedium.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppDesignSystem.warmBrown,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => _openImageZoomModal(imagePath, title),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.zoom_in_rounded, size: 14, color: AppDesignSystem.warmBrown),
                        SizedBox(width: 4),
                        Text(
                          'Enlarge',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppDesignSystem.warmBrown,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ClipRRect(
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
            child: InkWell(
              onTap: () => _openImageZoomModal(imagePath, title),
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  Image.asset(
                    imagePath,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 200,
                      color: Colors.grey[100],
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.image_not_supported_outlined, size: 40, color: Colors.grey[400]),
                          const SizedBox(height: 8),
                          Text('Size guide image', style: TextStyle(color: Colors.grey[600])),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.all(12),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.touch_app_rounded, size: 14, color: Colors.white),
                        SizedBox(width: 4),
                        Text(
                          'Tap to view full chart',
                          style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMeasurementInputCard(bool isMale) {
    final title = isMale ? "Men's Measurement Values" : "Women's Measurement Values";
    final subtitle = isMale
        ? 'Enter your body dimensions for traditional Habesha men\'s shirts, suits, and trousers.'
        : 'Enter your body dimensions for Habesha Kemis, dresses, and traditional attire.';
    final unitLabel = _unit == MeasurementUnit.cm ? 'cm' : 'in';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.12)),
      ),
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
                      title,
                      style: AppDesignSystem.titleLarge.copyWith(
                        color: AppDesignSystem.warmBrown,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppDesignSystem.bodyMedium.copyWith(
                        color: AppDesignSystem.warmBrown.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildUnitToggle(),
            ],
          ),
          const SizedBox(height: 18),

          if (isMale) ...[
            Row(
              children: [
                Expanded(child: _buildField(label: 'Chest', controller: _maleChestController, unit: unitLabel)),
                const SizedBox(width: 12),
                Expanded(child: _buildField(label: 'Waist', controller: _maleWaistController, unit: unitLabel)),
              ],
            ),
            Row(
              children: [
                Expanded(child: _buildField(label: 'Hip', controller: _maleHipController, unit: unitLabel)),
                const SizedBox(width: 12),
                Expanded(child: _buildField(label: 'Shoulder Width', controller: _maleShoulderController, unit: unitLabel)),
              ],
            ),
            Row(
              children: [
                Expanded(child: _buildField(label: 'Sleeve Length', controller: _maleSleeveController, unit: unitLabel)),
                const SizedBox(width: 12),
                Expanded(child: _buildField(label: 'Pants / Trouser Length', controller: _malePantsLengthController, unit: unitLabel)),
              ],
            ),
            Row(
              children: [
                Expanded(child: _buildField(label: 'Neck / Collar (opt)', controller: _maleNeckController, unit: unitLabel)),
                const SizedBox(width: 12),
                Expanded(child: _buildField(label: 'Full Height (opt)', controller: _maleHeightController, unit: unitLabel)),
              ],
            ),
          ] else ...[
            Row(
              children: [
                Expanded(child: _buildField(label: 'Bust', controller: _femaleBustController, unit: unitLabel)),
                const SizedBox(width: 12),
                Expanded(child: _buildField(label: 'Waist', controller: _femaleWaistController, unit: unitLabel)),
              ],
            ),
            Row(
              children: [
                Expanded(child: _buildField(label: 'Hip', controller: _femaleHipController, unit: unitLabel)),
                const SizedBox(width: 12),
                Expanded(child: _buildField(label: 'Shoulder Width', controller: _femaleShoulderController, unit: unitLabel)),
              ],
            ),
            Row(
              children: [
                Expanded(child: _buildField(label: 'Sleeve Length', controller: _femaleSleeveController, unit: unitLabel)),
                const SizedBox(width: 12),
                Expanded(child: _buildField(label: 'Dress / Kemis Length', controller: _femaleDressLengthController, unit: unitLabel)),
              ],
            ),
            Row(
              children: [
                Expanded(child: _buildField(label: 'Underbust (opt)', controller: _femaleUnderbustController, unit: unitLabel)),
                const SizedBox(width: 12),
                Expanded(child: _buildField(label: 'Full Height (opt)', controller: _femaleHeightController, unit: unitLabel)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUnitToggle() {
    final isCm = _unit == MeasurementUnit.cm;
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () {
              if (!isCm) {
                setState(() => _unit = MeasurementUnit.cm);
                _saveMeasurements();
              }
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isCm ? AppDesignSystem.warmBrown : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'cm',
                style: TextStyle(
                  color: isCm ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          InkWell(
            onTap: () {
              if (isCm) {
                setState(() => _unit = MeasurementUnit.inches);
                _saveMeasurements();
              }
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: !isCm ? AppDesignSystem.warmBrown : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'in',
                style: TextStyle(
                  color: !isCm ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required String unit,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        onChanged: (_) => _saveMeasurements(),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(fontSize: 12, color: Colors.grey[700]),
          suffixText: unit,
          suffixStyle: const TextStyle(fontWeight: FontWeight.w600, color: AppDesignSystem.warmBrown),
          filled: true,
          fillColor: Colors.grey[50],
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppDesignSystem.warmBrown, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildHowToMeasureCard(bool isMale) {
    final instructions = isMale
        ? [
            'Chest — Wrap tape around the fullest part of your chest, keeping tape horizontal under arms.',
            'Waist — Measure around your natural waistline where your trousers normally rest.',
            'Hip — Measure around the fullest part of your hips with feet together.',
            'Shoulder Width — Measure straight across the back from the edge of one shoulder bone to the other.',
            'Sleeve Length — Measure from the tip of your shoulder down to your wrist with arm relaxed.',
            'Pants / Trouser Length — Measure from your waistline down the outside of your leg to the top of your shoes.',
          ]
        : [
            'Bust — Wrap tape around the fullest part of your bust, keeping the tape level across the back.',
            'Waist — Measure around your natural waistline, typically the narrowest point above your navel.',
            'Hip — Stand with feet together and measure around the widest part of your hips/buttocks.',
            'Shoulder Width — Measure straight across your upper back from shoulder seam to shoulder seam.',
            'Sleeve Length — From the top outer shoulder seam down to your wrist bone.',
            'Dress / Kemis Length — Stand straight and measure from the top of your shoulder down to the floor (or desired hemline).',
          ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.help_outline_rounded, color: AppDesignSystem.warmBrown, size: 18),
              const SizedBox(width: 8),
              Text(
                'MEASUREMENT INSTRUCTIONS',
                style: AppDesignSystem.titleMedium.copyWith(
                  color: AppDesignSystem.warmBrown,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...List.generate(instructions.length, (index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    margin: const EdgeInsets.only(top: 2, right: 10),
                    decoration: const BoxDecoration(
                      color: AppDesignSystem.warmGold,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: AppDesignSystem.warmBrown,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      instructions[index],
                      style: AppDesignSystem.bodyMedium.copyWith(
                        color: AppDesignSystem.warmBrown.withValues(alpha: 0.85),
                        height: 1.4,
                        fontSize: 12,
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

  Widget _buildBottomActions() {
    final isMale = _selectedGender == GenderSelection.male;
    final buttonLabel = isMale ? 'Share Men\'s Size With Seller' : 'Share Women\'s Size With Seller';

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _shareSize,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppDesignSystem.warmBrown,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        icon: const Icon(Icons.share_rounded, size: 20),
        label: Text(
          buttonLabel,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
      ),
    );
  }
}
