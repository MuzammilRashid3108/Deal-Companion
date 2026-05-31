import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/providers.dart';
import '../models/models.dart';

class ProcessingScreen extends ConsumerStatefulWidget {
  const ProcessingScreen({super.key});

  @override
  ConsumerState<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends ConsumerState<ProcessingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(analysisProvider);

    // Auto-navigate when done or on error
    ref.listen<AnalysisState>(analysisProvider, (prev, next) {
      if (next.step == AnalysisStep.done) {
        Navigator.pushReplacementNamed(context, '/report');
      }
    });

    final isError = state.step == AnalysisStep.error;
    final risksFound = state.result == null
        ? (state.step == AnalysisStep.analyzing ? '...' : '0')
        : '${state.result!.risks.where((r) => r.level != RiskLevel.low).length}';
    final prosFound = state.result == null
        ? (state.step == AnalysisStep.analyzing ? '...' : '0')
        : '${state.result!.pros.length}';
    final estScore = state.result == null
        ? (state.step == AnalysisStep.analyzing ? '...' : '—')
        : '${state.result!.score}';

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              if (isError) const AppBackButton() else const SizedBox(height: 0),
              const SizedBox(height: 28),

              // AI indicator
              Center(
                child: Column(
                  children: [
                    FadeTransition(
                      opacity: Tween<double>(begin: 0.4, end: 1.0).animate(_pulse),
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                            color: isError ? AppColors.bg3 : AppColors.white,
                            borderRadius: BorderRadius.circular(32)),
                        child: Icon(
                          isError ? Icons.error_outline_rounded : Icons.psychology_outlined,
                          color: isError ? AppColors.red : Colors.black,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isError ? 'Analysis failed' : _stepLabel(state.step),
                      style: titleMd,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isError
                          ? (state.error ?? 'Something went wrong')
                          : 'This takes about 15–30 seconds',
                      style: bodyText.copyWith(fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 36),

              if (isError)
                PrimaryButton(
                  label: 'Try again',
                  onTap: () => Navigator.pop(context),
                )
              else ...[
                // Live counters
                Row(
                  children: [
                    _Counter(value: risksFound, label: 'Risks found', color: AppColors.red),
                    const SizedBox(width: 10),
                    _Counter(value: prosFound, label: 'Pros detected', color: AppColors.green),
                    const SizedBox(width: 10),
                    _Counter(value: estScore, label: 'Est. score', color: AppColors.white),
                  ],
                ),
                const SizedBox(height: 28),

                // Stages
                ...state.stages.map((s) => _Stage(stage: s)),

                const SizedBox(height: 28),
                if (state.step == AnalysisStep.done)
                  PrimaryButton(
                    label: 'View report',
                    onTap: () => Navigator.pushReplacementNamed(context, '/report'),
                  ),
              ],
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }

  String _stepLabel(AnalysisStep step) {
    switch (step) {
      case AnalysisStep.scraping: return 'Fetching listing...';
      case AnalysisStep.analyzing: return 'AI analysis running...';
      case AnalysisStep.done: return 'Analysis complete';
      default: return 'Starting...';
    }
  }
}

class _Counter extends StatelessWidget {
  final String value;
  final String label;
  final Color color;

  const _Counter({required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.bg3,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.white12, width: 0.5),
        ),
        child: Column(
          children: [
            Text(value,
                style: GoogleFonts.dmMono(fontSize: 24, fontWeight: FontWeight.w600, color: color)),
            const SizedBox(height: 2),
            Text(label, style: captionText, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _Stage extends StatelessWidget {
  final ProcessingStage stage;
  const _Stage({required this.stage});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(stage.label,
                  style: GoogleFonts.dmSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: stage.progress > 0 ? AppColors.white : AppColors.white30)),
              if (stage.done)
                const StatusTag(label: 'Done', type: TagType.green)
              else if (stage.progress > 0)
                Text('Running...', style: captionText)
              else
                Text('Queued', style: captionText),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: stage.progress,
              backgroundColor: AppColors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(
                  stage.done ? AppColors.green : AppColors.amber),
              minHeight: 4,
            ),
          ),
        ],
      ),
    );
  }
}
