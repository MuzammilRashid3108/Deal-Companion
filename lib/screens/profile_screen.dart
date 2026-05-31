import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/providers.dart';
import '../models/models.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _editingPrefs = false;
  late TextEditingController _cityCtrl;
  late TextEditingController _budgetCtrl;
  late TextEditingController _apiKeyCtrl;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(userPrefsProvider);
    _cityCtrl = TextEditingController(text: prefs.city);
    _budgetCtrl = TextEditingController(text: '${prefs.budgetLakhs}');
    _apiKeyCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _cityCtrl.dispose();
    _budgetCtrl.dispose();
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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

              // Avatar
              Row(
                children: [
                  Container(
                    width: 60, height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.bg3,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.white12, width: 0.5),
                    ),
                    child: const Icon(Icons.person_outline_rounded, color: AppColors.white60, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Deal Companion', style: titleSm.copyWith(fontSize: 17)),
                      Text('${prefs.city} · Budget ${prefs.budgetLakhs}L', style: captionText),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Pro card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(20),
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
                              Text('Deal Companion Pro',
                                  style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black)),
                              const SizedBox(height: 2),
                              Text('Unlimited analyses · Export reports · Priority AI',
                                  style: GoogleFonts.dmSans(fontSize: 12, color: Colors.black54)),
                            ],
                          ),
                        ),
                        const Icon(Icons.auto_awesome_rounded, color: Colors.black, size: 20),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextButton(
                      onPressed: () {},
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: Text('Upgrade · Rs 499/mo',
                          style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                    ),
                  ],
                ),
              ),

              // Stats
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Analyses',
                      value: countAsync.when(data: (c) => '$c', loading: () => '—', error: (_, __) => '0'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      label: 'PKR saved',
                      value: savingsAsync.when(
                        data: (s) => s == 0 ? '—' : '${(s / 100000).toStringAsFixed(1)}L',
                        loading: () => '—',
                        error: (_, __) => '—',
                      ),
                      valueColor: AppColors.green,
                    ),
                  ),
                ],
              ),

              // API Key section
              const SectionHeader(title: 'API Configuration'),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.key_outlined, color: AppColors.white60, size: 16),
                        const SizedBox(width: 8),
                        Text('Anthropic API Key', style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.white60)),
                        const Spacer(),
                        if (apiKey != null && apiKey.isNotEmpty)
                          const StatusTag(label: 'Active', type: TagType.green)
                        else
                          const StatusTag(label: 'Not set', type: TagType.amber),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (apiKey != null && apiKey.isNotEmpty)
                      Text(
                        '${apiKey.substring(0, 8)}••••••••',
                        style: GoogleFonts.dmMono(fontSize: 13, color: AppColors.white60),
                      ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _apiKeyCtrl,
                      obscureText: true,
                      style: GoogleFonts.dmMono(fontSize: 13, color: AppColors.white),
                      decoration: const InputDecoration(hintText: 'New API key (sk-ant-...)'),
                    ),
                    const SizedBox(height: 10),
                    SecondaryButton(
                      label: 'Save API key',
                      onTap: () {
                        if (_apiKeyCtrl.text.trim().isNotEmpty) {
                          ref.read(apiKeyProvider.notifier).set(_apiKeyCtrl.text.trim());
                          _apiKeyCtrl.clear();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('API key saved'), backgroundColor: AppColors.bg3),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 4),
                    Text('Get your key at console.anthropic.com', style: captionText),
                  ],
                ),
              ),

              // Saved analyses
              SectionHeader(title: 'Saved analyses',
                  trailing: savedAsync.when(data: (l) => '${l.length} total', loading: () => '', error: (_, __) => '')),
              savedAsync.when(
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.white, strokeWidth: 1.5)),
                error: (e, _) => Text('Error loading', style: captionText),
                data: (analyses) {
                  if (analyses.isEmpty) {
                    return AppCard(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text('No saved analyses', style: captionText),
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: analyses.map((a) {
                      final tagType = a.verdict == DealVerdict.fairDeal ? TagType.green
                          : a.verdict == DealVerdict.avoid ? TagType.red : TagType.amber;
                      return AppCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(a.title,
                                      style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.white),
                                      maxLines: 1, overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 3),
                                  Row(children: [
                                    Text('Score ${a.score}', style: captionText),
                                    const SizedBox(width: 6),
                                    StatusTag(label: a.verdictLabel, type: tagType),
                                  ]),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () async {
                                await ref.read(storageServiceProvider).deleteAnalysis(a.id);
                                ref.invalidate(savedAnalysesProvider);
                                ref.invalidate(analysisCountProvider);
                              },
                              child: const Padding(
                                padding: EdgeInsets.all(8),
                                child: Icon(Icons.delete_outline_rounded, color: AppColors.white30, size: 18),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              ),

              // Preferences
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Preferences', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.white)),
                  TextButton(
                    onPressed: () => setState(() => _editingPrefs = !_editingPrefs),
                    child: Text(_editingPrefs ? 'Done' : 'Edit',
                        style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.white60)),
                  ),
                ],
              ),
              AppCard(
                child: Column(
                  children: [
                    if (_editingPrefs) ...[
                      _EditPrefRow(label: 'City', controller: _cityCtrl),
                      const AppDivider(margin: EdgeInsets.symmetric(vertical: 8)),
                      _EditPrefRow(label: 'Budget (lakhs)', controller: _budgetCtrl, isNumber: true),
                      const SizedBox(height: 12),
                      PrimaryButton(
                        label: 'Save preferences',
                        onTap: () {
                          ref.read(userPrefsProvider.notifier).update(
                              city: _cityCtrl.text.trim(),
                              budgetLakhs: int.tryParse(_budgetCtrl.text) ?? prefs.budgetLakhs);
                          setState(() => _editingPrefs = false);
                        },
                      ),
                    ] else ...[
                      _PrefRow(label: 'City', value: prefs.city),
                      const AppDivider(margin: EdgeInsets.symmetric(vertical: 8)),
                      _PrefRow(label: 'Budget', value: '${prefs.budgetLakhs}L'),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _StatCard({required this.label, required this.value, this.valueColor = AppColors.white});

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
          Text(value, style: GoogleFonts.dmMono(fontSize: 22, fontWeight: FontWeight.w600, color: valueColor)),
          const SizedBox(height: 2),
          Text(label, style: captionText),
        ],
      ),
    );
  }
}

class _PrefRow extends StatelessWidget {
  final String label;
  final String value;
  const _PrefRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.white60)),
        Text(value, style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.white)),
      ],
    );
  }
}

class _EditPrefRow extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool isNumber;
  const _EditPrefRow({required this.label, required this.controller, this.isNumber = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 80, child: Text(label, style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.white60))),
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: isNumber ? TextInputType.number : TextInputType.text,
            style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.white),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.white12, width: 0.5)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.white12, width: 0.5)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.white30, width: 0.5)),
            ),
          ),
        ),
      ],
    );
  }
}
