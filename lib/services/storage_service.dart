import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

/// Persists analyses and user preferences to SharedPreferences.
class StorageService {
  static const _savedAnalysesKey = 'saved_analyses';
  static const _apiKeyKey = 'anthropic_api_key';
  static const _cityKey = 'user_city';
  static const _budgetKey = 'user_budget';
  static const _totalSavedKey = 'total_saved_pkr';

  // ── API key ─────────────────────────────────────────────────
  Future<void> saveApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiKeyKey, key);
  }

  Future<String?> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_apiKeyKey);
  }

  // ── User preferences ────────────────────────────────────────
  Future<void> savePreferences({String? city, int? budgetLakhs}) async {
    final prefs = await SharedPreferences.getInstance();
    if (city != null) await prefs.setString(_cityKey, city);
    if (budgetLakhs != null) await prefs.setInt(_budgetKey, budgetLakhs);
  }

  Future<Map<String, dynamic>> getPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'city': prefs.getString(_cityKey) ?? 'Lahore',
      'budgetLakhs': prefs.getInt(_budgetKey) ?? 55,
    };
  }

  // ── Saved analyses ──────────────────────────────────────────
  Future<void> saveAnalysis(AnalysisResult result) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = _loadList(prefs);
    existing.removeWhere((e) => e['id'] == result.id);
    existing.insert(0, result.toStorageJson());
    await prefs.setString(_savedAnalysesKey, jsonEncode(existing));
  }

  Future<List<SavedAnalysisSummary>> getSavedAnalyses() async {
    final prefs = await SharedPreferences.getInstance();
    final list = _loadList(prefs);
    return list.map((e) {
      return SavedAnalysisSummary(
        id: e['id'] ?? '',
        title: e['title'] ?? 'Unknown',
        score: (e['score'] as num?)?.toInt() ?? 0,
        verdict: _parseVerdict(e['verdict']),
        analyzedAt: DateTime.tryParse(e['analyzedAt'] ?? '') ?? DateTime.now(),
      );
    }).toList();
  }

  Future<void> deleteAnalysis(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final list = _loadList(prefs);
    list.removeWhere((e) => e['id'] == id);
    await prefs.setString(_savedAnalysesKey, jsonEncode(list));
  }

  Future<int> getAnalysisCount() async {
    final prefs = await SharedPreferences.getInstance();
    return _loadList(prefs).length;
  }

  // ── PKR savings tracker ──────────────────────────────────────
  Future<void> addSavings(int pkrAmount) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_totalSavedKey) ?? 0;
    await prefs.setInt(_totalSavedKey, current + pkrAmount);
  }

  Future<int> getTotalSavings() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_totalSavedKey) ?? 0;
  }

  // ── Helpers ─────────────────────────────────────────────────
  List<Map<String, dynamic>> _loadList(SharedPreferences prefs) {
    final raw = prefs.getString(_savedAnalysesKey);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  DealVerdict _parseVerdict(dynamic v) {
    switch (v?.toString()) {
      case 'fairDeal':
        return DealVerdict.fairDeal;
      case 'negotiate':
        return DealVerdict.negotiate;
      case 'overpriced':
        return DealVerdict.overpriced;
      case 'avoid':
        return DealVerdict.avoid;
      default:
        return DealVerdict.negotiate;
    }
  }
}
