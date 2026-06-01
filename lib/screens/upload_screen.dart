import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/providers.dart';

class UploadScreen extends ConsumerStatefulWidget {
  const UploadScreen({super.key});

  @override
  ConsumerState<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends ConsumerState<UploadScreen> {
  int _activeBrandIndex = -1;
  int _activeTab = 0;

  // URL tab fields
  final _urlController          = TextEditingController();
  final _urlPriceController     = TextEditingController();
  final _urlMileageController   = TextEditingController();
  final _urlYearController      = TextEditingController();
  final _urlCityController      = TextEditingController();
  final _urlConditionController = TextEditingController();

  // Manual tab fields
  final _manualModelController     = TextEditingController();
  final _manualPriceController     = TextEditingController();
  final _manualMileageController   = TextEditingController();
  final _manualYearController      = TextEditingController();
  final _manualCityController      = TextEditingController();
  final _manualConditionController = TextEditingController();

  final _brands = ['Honda','Toyota','Suzuki','Hyundai','KIA','MG','Changan','Prince','DFSK','Kia'];

  @override
  void dispose() {
    _urlController.dispose();
    _urlPriceController.dispose();
    _urlMileageController.dispose();
    _urlYearController.dispose();
    _urlCityController.dispose();
    _urlConditionController.dispose();
    _manualModelController.dispose();
    _manualPriceController.dispose();
    _manualMileageController.dispose();
    _manualYearController.dispose();
    _manualCityController.dispose();
    _manualConditionController.dispose();
    super.dispose();
  }

  // Build a structured description from the form fields so AI gets exact data
  String _buildDetails({
    required String? model,
    required String price,
    required String mileage,
    required String year,
    required String city,
    required String condition,
    required String? url,
  }) {
    final buf = StringBuffer();
    if (url != null && url.isNotEmpty) buf.writeln('Listing URL: $url');
    if (model != null && model.isNotEmpty) buf.writeln('Car: $model');
    if (price.isNotEmpty)     buf.writeln('Asking price: $price lakh PKR');
    if (mileage.isNotEmpty)   buf.writeln('Mileage: $mileage km');
    if (year.isNotEmpty)      buf.writeln('Year: $year');
    if (city.isNotEmpty)      buf.writeln('City: $city');
    if (condition.isNotEmpty) buf.writeln('Seller notes: $condition');
    return buf.toString().trim();
  }

  Future<void> _analyzeUrl() async {
    final url   = _urlController.text.trim();
    final price = _urlPriceController.text.trim();

    if (url.isEmpty) { _showSnack('Please paste a listing URL'); return; }
    if (!url.startsWith('http')) { _showSnack('URL must start with https://'); return; }
    if (price.isEmpty) { _showSnack('Asking price is required for accurate analysis'); return; }

    final details = _buildDetails(
      model:     null,
      price:     price,
      mileage:   _urlMileageController.text.trim(),
      year:      _urlYearController.text.trim(),
      city:      _urlCityController.text.trim(),
      condition: _urlConditionController.text.trim(),
      url:       url,
    );

    Navigator.pushNamed(context, '/processing');
    await ref.read(analysisProvider.notifier).startAnalysisFromUrl(
      url: url,
      extraDetails: details,
    );
  }

  Future<void> _analyzeManual() async {
    final model = _manualModelController.text.trim();
    final price = _manualPriceController.text.trim();

    if (_activeBrandIndex < 0) { _showSnack('Select a brand first'); return; }
    if (model.isEmpty) { _showSnack('Enter the car model and variant'); return; }
    if (price.isEmpty) { _showSnack('Asking price is required for accurate analysis'); return; }

    final brand  = _brands[_activeBrandIndex];
    final details = _buildDetails(
      model:     '$brand $model',
      price:     price,
      mileage:   _manualMileageController.text.trim(),
      year:      _manualYearController.text.trim(),
      city:      _manualCityController.text.trim(),
      condition: _manualConditionController.text.trim(),
      url:       null,
    );

    Navigator.pushNamed(context, '/processing');
    await ref.read(analysisProvider.notifier).startManualAnalysis(
      brand:       brand,
      description: details,
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.bg3),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              const AppBackButton(),
              const SizedBox(height: 20),
              Text('New analysis', style: titleLg),
              const SizedBox(height: 6),
              Text('Enter the car details for an accurate analysis', style: bodyText),
              const SizedBox(height: 20),

              // Tab switcher
              Container(
                decoration: BoxDecoration(
                  color: AppColors.bg3,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.white12, width: 0.5),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(children: [
                  _Tab(label: 'Paste URL', active: _activeTab == 0,
                      onTap: () => setState(() => _activeTab = 0)),
                  _Tab(label: 'Manual entry', active: _activeTab == 1,
                      onTap: () => setState(() => _activeTab = 1)),
                ]),
              ),
              const SizedBox(height: 20),

              if (_activeTab == 0) ...[

                // URL field
                _FieldLabel('Listing URL'),
                const SizedBox(height: 8),
                TextField(
                  controller: _urlController,
                  style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.white),
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: const InputDecoration(hintText: 'https://www.pakwheels.com/used-cars/...'),
                ),
                const SizedBox(height: 4),
                Text('PakWheels · OLX · Facebook Marketplace', style: captionText),
                const SizedBox(height: 16),

                // Price — required, highlighted
                _RequiredFieldLabel('Asking price (in lakhs)'),
                const SizedBox(height: 8),
                _PriceField(controller: _urlPriceController, hint: 'e.g. 110 for 1.10 crore'),
                const SizedBox(height: 4),
                Text('Enter exactly what the seller is asking. This is the most important field.',
                    style: captionText.copyWith(color: AppColors.amber)),
                const SizedBox(height: 16),

                Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _FieldLabel('Mileage (km)'),
                    const SizedBox(height: 8),
                    _NumberField(controller: _urlMileageController, hint: 'e.g. 85000'),
                  ])),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _FieldLabel('Year'),
                    const SizedBox(height: 8),
                    _NumberField(controller: _urlYearController, hint: 'e.g. 2021'),
                  ])),
                ]),
                const SizedBox(height: 16),

                _FieldLabel('City'),
                const SizedBox(height: 8),
                TextField(
                  controller: _urlCityController,
                  style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.white),
                  decoration: const InputDecoration(hintText: 'e.g. Lahore'),
                ),
                const SizedBox(height: 16),

                _FieldLabel('Seller notes / condition (optional)'),
                const SizedBox(height: 8),
                TextField(
                  controller: _urlConditionController,
                  style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.white),
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'e.g. Single owner, full Toyota service history, no accident',
                    contentPadding: const EdgeInsets.all(14),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.white12, width: 0.5)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.white12, width: 0.5)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.white30, width: 0.5)),
                  ),
                ),
                const SizedBox(height: 24),
                PrimaryButton(label: 'Analyze deal', onTap: _analyzeUrl),

              ] else ...[

                // Brand chips
                _FieldLabel('Brand'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: List.generate(_brands.length, (i) => AppChip(
                    label: _brands[i],
                    isActive: _activeBrandIndex == i,
                    onTap: () => setState(() => _activeBrandIndex = i),
                  )),
                ),
                const SizedBox(height: 16),

                _FieldLabel('Model & variant'),
                const SizedBox(height: 8),
                TextField(
                  controller: _manualModelController,
                  style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.white),
                  decoration: const InputDecoration(hintText: 'e.g. Fortuner Legender 2.8 4x4'),
                ),
                const SizedBox(height: 16),

                // Price — required
                _RequiredFieldLabel('Asking price (in lakhs)'),
                const SizedBox(height: 8),
                _PriceField(controller: _manualPriceController, hint: 'e.g. 110 for 1.10 crore'),
                const SizedBox(height: 4),
                Text('Enter exactly what the seller is asking. This is the most important field.',
                    style: captionText.copyWith(color: AppColors.amber)),
                const SizedBox(height: 16),

                Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _FieldLabel('Mileage (km)'),
                    const SizedBox(height: 8),
                    _NumberField(controller: _manualMileageController, hint: 'e.g. 45000'),
                  ])),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _FieldLabel('Year'),
                    const SizedBox(height: 8),
                    _NumberField(controller: _manualYearController, hint: 'e.g. 2022'),
                  ])),
                ]),
                const SizedBox(height: 16),

                _FieldLabel('City'),
                const SizedBox(height: 8),
                TextField(
                  controller: _manualCityController,
                  style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.white),
                  decoration: const InputDecoration(hintText: 'e.g. Karachi'),
                ),
                const SizedBox(height: 16),

                _FieldLabel('Condition / seller notes (optional)'),
                const SizedBox(height: 8),
                TextField(
                  controller: _manualConditionController,
                  style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.white),
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'e.g. Single owner, full service history, sunroof, no accident',
                    contentPadding: const EdgeInsets.all(14),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.white12, width: 0.5)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.white12, width: 0.5)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.white30, width: 0.5)),
                  ),
                ),
                const SizedBox(height: 24),
                PrimaryButton(label: 'Analyze deal', onTap: _analyzeManual),
              ],

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Small widgets ─────────────────────────────────────────────

class _Tab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _Tab({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? AppColors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(label,
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              fontSize: 13, fontWeight: FontWeight.w500,
              color: active ? Colors.black : AppColors.white60,
            )),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(text,
    style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.white60));
}

class _RequiredFieldLabel extends StatelessWidget {
  final String text;
  const _RequiredFieldLabel(this.text);

  @override
  Widget build(BuildContext context) => Row(children: [
    Text(text,
      style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.white)),
    const SizedBox(width: 6),
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.amberBg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text('Required',
        style: GoogleFonts.dmSans(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.amber)),
    ),
  ]);
}

class _PriceField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  const _PriceField({required this.controller, required this.hint});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
      style: GoogleFonts.dmMono(fontSize: 16, color: AppColors.white),
      decoration: InputDecoration(
        hintText: hint,
        prefixText: 'PKR  ',
        prefixStyle: GoogleFonts.dmSans(fontSize: 13, color: AppColors.white60),
        suffixText: 'lakh',
        suffixStyle: GoogleFonts.dmSans(fontSize: 13, color: AppColors.white60),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  const _NumberField({required this.controller, required this.hint});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.white),
      decoration: InputDecoration(hintText: hint),
    );
  }
}
