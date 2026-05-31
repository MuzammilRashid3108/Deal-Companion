import 'package:flutter/material.dart';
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
  final _urlController = TextEditingController();
  final _descController = TextEditingController();
  final _brands = ['Honda', 'Toyota', 'Suzuki', 'Hyundai', 'KIA', 'MG', 'Changan', 'Prince'];

  @override
  void dispose() {
    _urlController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _analyzeUrl() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please paste a listing URL'), backgroundColor: AppColors.bg3),
      );
      return;
    }

    final apiKey = ref.read(apiKeyProvider);
    if (apiKey == null || apiKey.isEmpty) {
      _showApiKeyPrompt();
      return;
    }

    Navigator.pushNamed(context, '/processing');
    await ref.read(analysisProvider.notifier).startAnalysis(url);
  }

  Future<void> _analyzeManual() async {
    if (_activeBrandIndex < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a brand first'), backgroundColor: AppColors.bg3),
      );
      return;
    }

    final apiKey = ref.read(apiKeyProvider);
    if (apiKey == null || apiKey.isEmpty) {
      _showApiKeyPrompt();
      return;
    }

    Navigator.pushNamed(context, '/processing');
    await ref.read(analysisProvider.notifier).startManualAnalysis(
          brand: _brands[_activeBrandIndex],
          description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
        );
  }

  void _showApiKeyPrompt() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bg3,
        title: Text('API Key Required', style: titleSm),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Get your key at console.anthropic.com', style: captionText),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              obscureText: true,
              style: GoogleFonts.dmMono(fontSize: 13, color: AppColors.white),
              decoration: const InputDecoration(hintText: 'sk-ant-...'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: bodyText)),
          TextButton(
            onPressed: () {
              ref.read(apiKeyProvider.notifier).set(ctrl.text);
              Navigator.pop(ctx);
            },
            child: Text('Save', style: GoogleFonts.dmSans(color: AppColors.white, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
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
              Text('Paste a listing URL or describe the car manually', style: bodyText),
              const SizedBox(height: 24),

              // URL input
              Text('Listing URL',
                  style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.white60)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _urlController,
                      style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.white),
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      decoration: const InputDecoration(hintText: 'pakwheels.com/used-cars/...'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _analyzeUrl,
                    child: Container(
                      width: 44,
                      height: 48,
                      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.arrow_forward_rounded, color: Colors.black, size: 20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Supports PakWheels, OLX.com.pk, and Facebook Marketplace',
                  style: captionText),
              const SizedBox(height: 20),

              // Divider
              Row(
                children: [
                  const Expanded(child: AppDivider(margin: EdgeInsets.zero)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('or enter manually', style: captionText),
                  ),
                  const Expanded(child: AppDivider(margin: EdgeInsets.zero)),
                ],
              ),
              const SizedBox(height: 20),

              // Brand chips
              Text('Select brand',
                  style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.white60)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(_brands.length, (i) {
                  return AppChip(
                    label: _brands[i],
                    isActive: _activeBrandIndex == i,
                    onTap: () => setState(() => _activeBrandIndex = i),
                  );
                }),
              ),
              const SizedBox(height: 16),

              // Description field
              if (_activeBrandIndex >= 0) ...[
                Text('Additional details (optional)',
                    style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.white60)),
                const SizedBox(height: 8),
                TextField(
                  controller: _descController,
                  style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.white),
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'E.g. Honda City 2021 Aspire, 38,000 km, asking 52.5 lakh, Lahore',
                    alignLabelWithHint: true,
                    contentPadding: const EdgeInsets.all(14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.white12, width: 0.5),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.white12, width: 0.5),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.white30, width: 0.5),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(label: 'Analyze manually', onTap: _analyzeManual),
              ],
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}
