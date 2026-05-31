import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/providers.dart';
import '../models/models.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(userPrefsProvider);
    final savedAsync = ref.watch(savedAnalysesProvider);
    final savingsAsync = ref.watch(totalSavingsProvider);
    final countAsync = ref.watch(analysisCountProvider);
    final apiKey = ref.watch(apiKeyProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              Text('Good morning', style: captionText),
              const SizedBox(height: 4),
              Text('Deal Companion', style: titleLg),
              const SizedBox(height: 24),

              // API key warning
              if (apiKey == null || apiKey.isEmpty)
                GestureDetector(
                  onTap: () => _showApiKeyDialog(context, ref),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.amberBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.amberBorder, width: 0.5),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.key_outlined, color: AppColors.amber, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Add your Anthropic API key to start analyzing deals',
                            style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.amber),
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: AppColors.amber, size: 18),
                      ],
                    ),
                  ),
                ),

              // Hero CTA
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.bg3,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.white12, width: 0.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Analyze a listing', style: titleSm),
                              const SizedBox(height: 6),
                              Text('Paste a PakWheels, OLX, or Facebook link',
                                  style: bodyText.copyWith(fontSize: 13)),
                            ],
                          ),
                        ),
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.auto_awesome_rounded,
                              color: Colors.black, size: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    PrimaryButton(
                      label: 'Analyze a deal',
                      onTap: () => Navigator.pushNamed(context, '/upload'),
                    ),
                  ],
                ),
              ),

              // Quick tiles
              Row(
                children: [
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'AI Expert',
                      subtitle: 'Ask anything',
                      onTap: () {
                        final result = ref.read(analysisProvider).result;
                        if (result != null) {
                          Navigator.pushNamed(context, '/chat');
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Analyze a listing first'),
                                backgroundColor: AppColors.bg3),
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.photo_camera_outlined,
                      title: 'Photo Check',
                      subtitle: 'Spot issues',
                      onTap: () => Navigator.pushNamed(context, '/upload'),
                    ),
                  ),
                ],
              ),

              // Stats row
              Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      label: 'Analyses',
                      value: countAsync.when(
                          data: (c) => '$c',
                          loading: () => '—',
                          error: (_, __) => '0'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStat(
                      label: 'PKR saved',
                      value: savingsAsync.when(
                        data: (s) {
                          if (s == 0) return '—';
                          final lakhs = s / 100000;
                          return '${lakhs.toStringAsFixed(1)}L';
                        },
                        loading: () => '—',
                        error: (_, __) => '—',
                      ),
                      valueColor: AppColors.green,
                    ),
                  ),
                ],
              ),

              // Recent analyses
              SectionHeader(title: 'Recent analyses', trailing: 'See all'),
              savedAsync.when(
                loading: () => const Center(
                    child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(
                            color: AppColors.white, strokeWidth: 1.5))),
                error: (e, _) => Text('Could not load analyses', style: captionText),
                data: (analyses) {
                  if (analyses.isEmpty) {
                    return AppCard(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Text('No analyses yet. Start by pasting a listing URL.',
                              style: captionText, textAlign: TextAlign.center),
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: analyses.take(5).map((a) {
                      return _RecentAnalysisCard(summary: a, ref: ref, context: context);
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _showApiKeyDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bg3,
        title: Text('Anthropic API Key', style: titleSm),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Get your key at console.anthropic.com',
                style: captionText),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              obscureText: true,
              style: GoogleFonts.dmMono(fontSize: 13, color: AppColors.white),
              decoration: const InputDecoration(hintText: 'sk-ant-...'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: bodyText),
          ),
          TextButton(
            onPressed: () {
              ref.read(apiKeyProvider.notifier).set(controller.text);
              Navigator.pop(ctx);
            },
            child: Text('Save',
                style: GoogleFonts.dmSans(color: AppColors.white, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _QuickTile({required this.icon, required this.title, required this.subtitle, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: AppColors.bg3,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.white12, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.white, size: 22),
            const SizedBox(height: 8),
            Text(title, style: titleSm.copyWith(fontSize: 14)),
            const SizedBox(height: 2),
            Text(subtitle, style: captionText),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _MiniStat({required this.label, required this.value, this.valueColor = AppColors.white});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.bg3,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.white12, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: GoogleFonts.dmMono(fontSize: 22, fontWeight: FontWeight.w600, color: valueColor)),
          const SizedBox(height: 2),
          Text(label, style: captionText),
        ],
      ),
    );
  }
}

class _RecentAnalysisCard extends StatelessWidget {
  final SavedAnalysisSummary summary;
  final WidgetRef ref;
  final BuildContext context;

  const _RecentAnalysisCard({required this.summary, required this.ref, required this.context});

  Color get _scoreColor {
    if (summary.score >= 75) return AppColors.green;
    if (summary.score >= 50) return AppColors.amber;
    return AppColors.red;
  }

  TagType get _tagType {
    switch (summary.verdict) {
      case DealVerdict.fairDeal: return TagType.green;
      case DealVerdict.negotiate: return TagType.amber;
      case DealVerdict.overpriced: return TagType.amber;
      case DealVerdict.avoid: return TagType.red;
    }
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    return 'Just now';
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(summary.title,
                    style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.white),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Text(_timeAgo(summary.analyzedAt), style: captionText),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${summary.score}',
                  style: GoogleFonts.dmMono(fontSize: 22, fontWeight: FontWeight.w600, color: _scoreColor)),
              const SizedBox(height: 4),
              StatusTag(label: summary.verdictLabel, type: _tagType),
            ],
          ),
        ],
      ),
    );
  }
}
