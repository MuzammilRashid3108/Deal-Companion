import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/providers.dart';
import '../models/models.dart';
import '../services/storage_service.dart';

class ReportScreen extends ConsumerWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(analysisProvider).result;

    if (result == null) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('No analysis loaded', style: titleSm),
              const SizedBox(height: 12),
              PrimaryButton(label: 'Analyze a listing', onTap: () => Navigator.pop(context), expanded: false),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppBackButton(),
                  const Spacer(),
                  StatusTag(label: result.verdictLabel, type: _tagType(result.verdict)),
                ],
              ),
              const SizedBox(height: 16),
              Text(result.listing.title, style: titleMd, maxLines: 2),
              const SizedBox(height: 4),
              Text(
                [
                  if (result.listing.year != null && result.listing.year != 'Unknown') result.listing.year,
                  if (result.listing.mileage != null && result.listing.mileage != 'Unknown') '${result.listing.mileage} km',
                  if (result.listing.city != null && result.listing.city != 'Unknown') result.listing.city,
                ].join(' · '),
                style: bodyText.copyWith(fontSize: 13),
              ),

              // Score ring
              Center(child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: ScoreRing(score: result.score),
              )),

              // Price analysis
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Price analysis', style: titleSm.copyWith(fontSize: 14)),
                        Text(_formatLakhs(result.listedPrice),
                            style: GoogleFonts.dmMono(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.white)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _PriceBar(markerPosition: result.priceBarPosition),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_formatLakhs(result.marketLow), style: captionText),
                        Text('Market: ${_formatLakhs(result.marketLow)}–${_formatLakhs(result.marketHigh)}',
                            style: captionText.copyWith(color: AppColors.white60)),
                        Text(_formatLakhs(result.marketHigh), style: captionText),
                      ],
                    ),
                  ],
                ),
              ),

              // Pros / Cons
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(right: 5, bottom: 12),
                      decoration: BoxDecoration(
                        color: AppColors.greenBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.greenBorder, width: 0.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pros', style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.green)),
                          const SizedBox(height: 10),
                          ...result.pros.map((p) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(p, style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.white, height: 1.5)),
                          )),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(left: 5, bottom: 12),
                      decoration: BoxDecoration(
                        color: AppColors.redBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.redBorder, width: 0.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Cons', style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.red)),
                          const SizedBox(height: 10),
                          ...result.cons.map((c) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(c, style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.white, height: 1.5)),
                          )),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // AI recommendation
              AppCard(
                background: const Color(0x0AFFFFFF),
                border: Border.all(color: AppColors.white12, width: 0.5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.auto_awesome_rounded, color: AppColors.white, size: 16),
                        const SizedBox(width: 8),
                        Text('AI recommendation',
                            style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.white)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(result.recommendation, style: bodyText.copyWith(fontSize: 13)),
                  ],
                ),
              ),

              // Negotiation
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Negotiation strategy', style: titleSm.copyWith(fontSize: 15)),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _NegotiationPrice(label: 'Open at', price: _formatLakhs(result.negotiation.openingPrice)),
                        Container(width: 0.5, height: 48, color: AppColors.white12),
                        _NegotiationPrice(label: 'Target', price: _formatLakhs(result.negotiation.targetPrice), color: AppColors.green),
                        Container(width: 0.5, height: 48, color: AppColors.white12),
                        _NegotiationPrice(label: 'Walk away', price: _formatLakhs(result.negotiation.walkAwayPrice), color: AppColors.red),
                      ],
                    ),
                    const SizedBox(height: 14),
                    GestureDetector(
                      onLongPress: () {
                        Clipboard.setData(ClipboardData(text: result.negotiation.script));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Script copied'), backgroundColor: AppColors.bg3),
                        );
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.bg2,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.white12, width: 0.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(result.negotiation.script,
                                style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.white60, height: 1.7, fontStyle: FontStyle.italic)),
                            const SizedBox(height: 6),
                            Text('Hold to copy', style: captionText),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Ownership cost
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Annual ownership cost', style: titleSm.copyWith(fontSize: 15)),
                    const SizedBox(height: 14),
                    _CostRow(label: 'Insurance', value: _formatPkrShort(result.ownershipCost.insurance) + ' / yr'),
                    _CostRow(label: 'Servicing', value: _formatPkrShort(result.ownershipCost.servicing) + ' / yr'),
                    _CostRow(label: 'Fuel', value: _formatPkrShort(result.ownershipCost.fuel) + ' / yr'),
                    const AppDivider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total estimate',
                            style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.white)),
                        Text(_formatPkrShort(result.ownershipCost.total) + ' / yr',
                            style: GoogleFonts.dmMono(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.white)),
                      ],
                    ),
                  ],
                ),
              ),

              // Risks
              Text('Risk indicators', style: titleSm.copyWith(fontSize: 15)),
              const SizedBox(height: 10),
              AppCard(
                child: Column(
                  children: result.risks.asMap().entries.map((e) {
                    final isLast = e.key == result.risks.length - 1;
                    return _RiskRow(risk: e.value, isLast: isLast);
                  }).toList(),
                ),
              ),

              // Actions
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: 'Ask AI',
                      onTap: () {
                        ref.read(chatProvider.notifier).setContext(result);
                        Navigator.pushNamed(context, '/chat');
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Save report',
                      onTap: () async {
                        await ref.read(storageServiceProvider).saveAnalysis(result);
                        ref.invalidate(savedAnalysesProvider);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Report saved'), backgroundColor: AppColors.bg3),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }

  TagType _tagType(DealVerdict v) {
    switch (v) {
      case DealVerdict.fairDeal: return TagType.green;
      case DealVerdict.negotiate: return TagType.amber;
      case DealVerdict.overpriced: return TagType.amber;
      case DealVerdict.avoid: return TagType.red;
    }
  }

  String _formatLakhs(int pkr) {
    if (pkr >= 10000000) {
      return '${(pkr / 10000000).toStringAsFixed(2)} cr';
    }
    return '${(pkr / 100000).toStringAsFixed(1)}L';
  }

  String _formatPkrShort(int pkr) {
    if (pkr >= 100000) return '${(pkr / 100000).toStringAsFixed(1)}L';
    if (pkr >= 1000) return '${(pkr / 1000).round()}k';
    return '$pkr';
  }
}

class _PriceBar extends StatelessWidget {
  final double markerPosition;
  const _PriceBar({required this.markerPosition});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      return SizedBox(
        height: 30,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: 12, left: 0, right: 0,
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  gradient: const LinearGradient(
                      colors: [AppColors.red, AppColors.amber, AppColors.green]),
                ),
              ),
            ),
            Positioned(
              top: 6,
              left: (width * markerPosition - 9).clamp(0.0, width - 18),
              child: Container(
                width: 18, height: 18,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.black, width: 2),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _NegotiationPrice extends StatelessWidget {
  final String label;
  final String price;
  final Color color;

  const _NegotiationPrice({required this.label, required this.price, this.color = AppColors.white});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(label, style: captionText),
          const SizedBox(height: 4),
          Text(price, style: GoogleFonts.dmMono(fontSize: 16, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

class _CostRow extends StatelessWidget {
  final String label;
  final String value;
  const _CostRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: bodyText.copyWith(fontSize: 13)),
          Text(value, style: GoogleFonts.dmMono(fontSize: 13, color: AppColors.white)),
        ],
      ),
    );
  }
}

class _RiskRow extends StatelessWidget {
  final RiskItem risk;
  final bool isLast;
  const _RiskRow({required this.risk, this.isLast = false});

  Color get _color {
    switch (risk.level) {
      case RiskLevel.high: return AppColors.red;
      case RiskLevel.medium: return AppColors.amber;
      case RiskLevel.low: return AppColors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: isLast ? null : const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.white06, width: 0.5))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4, right: 10),
            child: Container(width: 8, height: 8, decoration: BoxDecoration(color: _color, shape: BoxShape.circle)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(risk.title,
                    style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.white)),
                const SizedBox(height: 2),
                Text(
                  risk.estimatedCost != null
                      ? '${risk.detail} · Est. ${risk.estimatedCost}'
                      : risk.detail,
                  style: captionText,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
