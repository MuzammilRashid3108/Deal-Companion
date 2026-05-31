import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/anthropic_service.dart';
import '../services/scraper_service.dart';
import '../services/storage_service.dart';

// ── Singletons ────────────────────────────────────────────────
final storageServiceProvider = Provider<StorageService>((_) => StorageService());

final scraperServiceProvider = Provider<ScraperService>((_) => ScraperService());

final anthropicServiceProvider = Provider<AnthropicService>((ref) {
  final key = ref.watch(apiKeyProvider);
  return AnthropicService(apiKey: key ?? '');
});

// ── API Key ───────────────────────────────────────────────────
final apiKeyProvider = StateNotifierProvider<ApiKeyNotifier, String?>(
    (ref) => ApiKeyNotifier(ref.read(storageServiceProvider)));

class ApiKeyNotifier extends StateNotifier<String?> {
  final StorageService _storage;
  ApiKeyNotifier(this._storage) : super(null) {
    _load();
  }

  Future<void> _load() async {
    state = await _storage.getApiKey();
  }

  Future<void> set(String key) async {
    await _storage.saveApiKey(key.trim());
    state = key.trim();
  }
}

// ── User Preferences ─────────────────────────────────────────
class UserPrefs {
  final String city;
  final int budgetLakhs;
  const UserPrefs({this.city = 'Lahore', this.budgetLakhs = 55});
}

final userPrefsProvider =
    StateNotifierProvider<UserPrefsNotifier, UserPrefs>((ref) =>
        UserPrefsNotifier(ref.read(storageServiceProvider)));

class UserPrefsNotifier extends StateNotifier<UserPrefs> {
  final StorageService _storage;
  UserPrefsNotifier(this._storage) : super(const UserPrefs()) {
    _load();
  }

  Future<void> _load() async {
    final p = await _storage.getPreferences();
    state = UserPrefs(city: p['city'], budgetLakhs: p['budgetLakhs']);
  }

  Future<void> update({String? city, int? budgetLakhs}) async {
    state = UserPrefs(
      city: city ?? state.city,
      budgetLakhs: budgetLakhs ?? state.budgetLakhs,
    );
    await _storage.savePreferences(city: city, budgetLakhs: budgetLakhs);
  }
}

// ── Analysis flow state ───────────────────────────────────────
enum AnalysisStep { idle, scraping, analyzing, done, error }

class AnalysisState {
  final AnalysisStep step;
  final String? urlInput;
  final RawListing? rawListing;
  final AnalysisResult? result;
  final String? error;
  final List<ProcessingStage> stages;

  const AnalysisState({
    this.step = AnalysisStep.idle,
    this.urlInput,
    this.rawListing,
    this.result,
    this.error,
    this.stages = const [],
  });

  AnalysisState copyWith({
    AnalysisStep? step,
    String? urlInput,
    RawListing? rawListing,
    AnalysisResult? result,
    String? error,
    List<ProcessingStage>? stages,
  }) =>
      AnalysisState(
        step: step ?? this.step,
        urlInput: urlInput ?? this.urlInput,
        rawListing: rawListing ?? this.rawListing,
        result: result ?? this.result,
        error: error ?? this.error,
        stages: stages ?? this.stages,
      );
}

final analysisProvider =
    StateNotifierProvider<AnalysisNotifier, AnalysisState>(
        (ref) => AnalysisNotifier(
              ref.read(scraperServiceProvider),
              ref.read(anthropicServiceProvider),
              ref.read(storageServiceProvider),
            ));

class AnalysisNotifier extends StateNotifier<AnalysisState> {
  final ScraperService _scraper;
  final AnthropicService _ai;
  final StorageService _storage;

  AnalysisNotifier(this._scraper, this._ai, this._storage)
      : super(const AnalysisState());

  void setUrl(String url) {
    state = state.copyWith(urlInput: url);
  }

  Future<void> startAnalysis(String url) async {
    state = AnalysisState(
      step: AnalysisStep.scraping,
      urlInput: url,
      stages: _initialStages(),
    );

    try {
      // Stage 1: Scrape
      _setStageProgress(0, 0.5);
      final listing = await _scraper.scrape(url);
      _setStageProgress(0, 1.0, done: true);

      state = state.copyWith(rawListing: listing, step: AnalysisStep.analyzing);

      // Stage 2: Risk detection (simulated progress during AI call)
      _setStageProgress(1, 0.3);

      // Stage 3: Photo analysis
      _setStageProgress(2, 0.2);

      // Stage 4: Ownership cost model
      _setStageProgress(3, 0.1);

      // Run AI analysis
      final result = await _ai.analyzelisting(listing);

      // Mark all stages done
      _setAllDone();

      state = state.copyWith(step: AnalysisStep.done, result: result);

      // Persist
      await _storage.saveAnalysis(result);

      // Track savings if below market
      if (result.listedPrice < result.marketLow) {
        await _storage.addSavings(result.marketLow - result.listedPrice);
      }
    } catch (e) {
      state = state.copyWith(
        step: AnalysisStep.error,
        error: _friendlyError(e),
      );
    }
  }

  Future<void> startManualAnalysis({
    required String brand,
    required String? description,
  }) async {
    final fakeUrl = 'manual://deal-companion/$brand';
    final listing = RawListing(
      title: brand,
      description: description,
      source: ListingSource.manual,
      originalUrl: fakeUrl,
    );

    state = AnalysisState(
      step: AnalysisStep.analyzing,
      urlInput: fakeUrl,
      rawListing: listing,
      stages: _initialStages(),
    );

    try {
      _setStageProgress(0, 1.0, done: true);
      _setStageProgress(1, 0.5);

      final result = await _ai.analyzelisting(listing);
      _setAllDone();

      state = state.copyWith(step: AnalysisStep.done, result: result);
      await _storage.saveAnalysis(result);
    } catch (e) {
      state = state.copyWith(
        step: AnalysisStep.error,
        error: _friendlyError(e),
      );
    }
  }

  void reset() {
    state = const AnalysisState();
  }

  // ── Stages helpers ─────────────────────────────────────────
  List<ProcessingStage> _initialStages() => const [
        ProcessingStage(label: 'Fetching listing data', progress: 0),
        ProcessingStage(label: 'Risk detection', progress: 0),
        ProcessingStage(label: 'Photo analysis', progress: 0),
        ProcessingStage(label: 'Ownership cost model', progress: 0),
        ProcessingStage(label: 'Negotiation strategy', progress: 0),
      ];

  void _setStageProgress(int index, double progress, {bool done = false}) {
    final stages = List<ProcessingStage>.from(state.stages);
    if (index >= stages.length) return;
    stages[index] = ProcessingStage(
        label: stages[index].label, progress: progress, done: done);
    state = state.copyWith(stages: stages);
  }

  void _setAllDone() {
    final stages = state.stages
        .map((s) => ProcessingStage(label: s.label, progress: 1.0, done: true))
        .toList();
    state = state.copyWith(stages: stages);
  }

  String _friendlyError(Object e) {
    final msg = e.toString();
    if (msg.contains('SocketException') || msg.contains('timeout')) {
      return 'Network error. Check your connection and try again.';
    }
    if (msg.contains('401') || msg.contains('api-key')) {
      return 'Invalid API key. Please check your key in Settings.';
    }
    if (msg.contains('ScraperException')) {
      return 'Could not read that listing. Try pasting the URL again or use manual entry.';
    }
    return 'Something went wrong. Please try again.';
  }
}

// ── Saved analyses ────────────────────────────────────────────
final savedAnalysesProvider =
    FutureProvider<List<SavedAnalysisSummary>>((ref) async {
  final storage = ref.read(storageServiceProvider);
  return storage.getSavedAnalyses();
});

final totalSavingsProvider = FutureProvider<int>((ref) async {
  return ref.read(storageServiceProvider).getTotalSavings();
});

final analysisCountProvider = FutureProvider<int>((ref) async {
  return ref.read(storageServiceProvider).getAnalysisCount();
});

// ── Chat state ────────────────────────────────────────────────
class ChatState {
  final List<ChatMessage> messages;
  final bool isLoading;
  final String? error;

  const ChatState({
    this.messages = const [],
    this.isLoading = false,
    this.error,
  });

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isLoading,
    String? error,
  }) =>
      ChatState(
        messages: messages ?? this.messages,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );
}

final chatProvider =
    StateNotifierProvider<ChatNotifier, ChatState>((ref) => ChatNotifier(
          ref.read(anthropicServiceProvider),
        ));

class ChatNotifier extends StateNotifier<ChatState> {
  final AnthropicService _ai;
  AnalysisResult? _context;

  ChatNotifier(this._ai) : super(const ChatState());

  void setContext(AnalysisResult result) {
    _context = result;
    final welcome = ChatMessage(
      text:
          'I have your ${result.listing.title} analysis ready. It scores ${result.score}/100 — ${result.verdictLabel.toLowerCase()}. What would you like to know?',
      isUser: false,
      timestamp: DateTime.now(),
    );
    state = ChatState(messages: [welcome]);
  }

  Future<void> send(String text) async {
    if (text.trim().isEmpty || _context == null) return;

    final userMsg = ChatMessage(
      text: text.trim(),
      isUser: true,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isLoading: true,
      error: null,
    );

    try {
      final reply = await _ai.chat(
        analysis: _context!,
        history: state.messages
            .where((m) => !m.isUser || m != userMsg)
            .toList(),
        userMessage: text.trim(),
      );

      final aiMsg = ChatMessage(
        text: reply,
        isUser: false,
        timestamp: DateTime.now(),
      );

      state = state.copyWith(
        messages: [...state.messages, aiMsg],
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to get response. Try again.',
      );
    }
  }

  void clearChat() {
    state = const ChatState();
    _context = null;
  }
}
