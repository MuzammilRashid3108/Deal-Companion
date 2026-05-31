import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/models.dart';

/// Calls Anthropic claude-sonnet-4-20250514 to:
///   1. Analyse a scraped car listing and return structured JSON
///   2. Answer follow-up chat questions in context of the analysis
class AnthropicService {
  static const _endpoint = 'https://api.anthropic.com/v1/messages';
  static const _model = 'claude-sonnet-4-20250514';
  static const _version = '2023-06-01';

  final String apiKey;
  const AnthropicService({required this.apiKey});

  // ── Core POST helper ────────────────────────────────────────
  Future<String> _call({
    required List<Map<String, dynamic>> messages,
    required String systemPrompt,
    int maxTokens = 2000,
  }) async {
    final response = await http.post(
      Uri.parse(_endpoint),
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': apiKey,
        'anthropic-version': _version,
      },
      body: jsonEncode({
        'model': _model,
        'max_tokens': maxTokens,
        'system': systemPrompt,
        'messages': messages,
      }),
    ).timeout(const Duration(seconds: 60));

    if (response.statusCode != 200) {
      final body = jsonDecode(response.body);
      throw AIException(body['error']?['message'] ?? 'API error ${response.statusCode}');
    }

    final data = jsonDecode(response.body);
    final content = data['content'] as List;
    return (content.first['text'] as String).trim();
  }

  // ── Analysis ────────────────────────────────────────────────
  Future<AnalysisResult> analyzelisting(RawListing listing) async {
    const system = '''
You are an expert used car analyst for the Pakistani market (2024–2025).
You know PakWheels, OLX, and Facebook Marketplace pricing for all popular Pakistani car brands and variants.
Respond ONLY with a valid JSON object — no markdown, no preamble.

The JSON must match this exact schema:
{
  "score": <integer 0-100>,
  "verdict": <"fairDeal"|"negotiate"|"overpriced"|"avoid">,
  "recommendation": <string, 2-3 sentences>,
  "pros": [<string>, ...],
  "cons": [<string>, ...],
  "risks": [
    {"title": <string>, "detail": <string>, "level": <"low"|"medium"|"high">, "estimatedCost": <string|null>},
    ...
  ],
  "marketLow": <integer, price in PKR lakhs * 100000>,
  "marketHigh": <integer, price in PKR lakhs * 100000>,
  "listedPrice": <integer, price in PKR lakhs * 100000>,
  "negotiation": {
    "openingPrice": <integer PKR>,
    "targetPrice": <integer PKR>,
    "walkAwayPrice": <integer PKR>,
    "script": <string, a natural Urdu/English mixed negotiation script the buyer can read aloud>
  },
  "ownershipCost": {
    "insurance": <integer annual PKR>,
    "servicing": <integer annual PKR>,
    "fuel": <integer annual PKR>,
    "total": <integer annual PKR>
  }
}

Scoring guide:
90-100: Exceptional deal, below market
75-89:  Fair deal, within market
50-74:  Negotiate, slightly above or risks present
25-49:  Overpriced or major risks
0-24:   Avoid, serious red flags

Pakistani market context:
- All prices are in PKR (Pakistani Rupees)
- 1 lakh = 100,000 PKR
- Popular brands: Honda, Toyota, Suzuki, Hyundai, KIA, MG, Changan, DFSK, Prince
- Fuel price ~330 PKR/litre (petrol), ~300 PKR/litre (diesel)
- Average mileage Honda City: 13 km/l, Corolla: 12 km/l, Cultus: 15 km/l
''';

    final userMsg =
        'Analyze this used car listing from ${listing.source.name} and return the JSON analysis:\n\n'
        '${jsonEncode(listing.toJson())}';

    final raw = await _call(
      systemPrompt: system,
      messages: [
        {'role': 'user', 'content': userMsg}
      ],
      maxTokens: 2000,
    );

    final Map<String, dynamic> json;
    try {
      // Strip any accidental markdown fences
      final cleaned = raw
          .replaceAll(RegExp(r'^```json\s*', multiLine: true), '')
          .replaceAll(RegExp(r'^```\s*', multiLine: true), '')
          .trim();
      json = jsonDecode(cleaned);
    } catch (e) {
      throw AIException('Could not parse AI response: $e\n\nRaw: $raw');
    }

    final risks = (json['risks'] as List? ?? [])
        .map((r) => RiskItem.fromJson(r as Map<String, dynamic>))
        .toList();

    final negotiation =
        NegotiationStrategy.fromJson(json['negotiation'] as Map<String, dynamic>);

    final ownershipCost =
        OwnershipCost.fromJson(json['ownershipCost'] as Map<String, dynamic>);

    return AnalysisResult(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      listing: listing,
      score: (json['score'] as num).toInt(),
      verdict: _parseVerdict(json['verdict']),
      recommendation: json['recommendation'] as String,
      pros: List<String>.from(json['pros'] ?? []),
      cons: List<String>.from(json['cons'] ?? []),
      risks: risks,
      marketLow: (json['marketLow'] as num).toInt(),
      marketHigh: (json['marketHigh'] as num).toInt(),
      listedPrice: (json['listedPrice'] as num).toInt(),
      negotiation: negotiation,
      ownershipCost: ownershipCost,
      analyzedAt: DateTime.now(),
    );
  }

  // ── Chat ────────────────────────────────────────────────────
  Future<String> chat({
    required AnalysisResult analysis,
    required List<ChatMessage> history,
    required String userMessage,
  }) async {
    final systemPrompt = '''
You are Deal Companion AI, an expert used car advisor for the Pakistani market.
You have already analyzed the following listing and produced this report — use it as context for all answers.

CAR: ${analysis.listing.title}
SCORE: ${analysis.score}/100
VERDICT: ${analysis.verdictLabel}
RECOMMENDATION: ${analysis.recommendation}
LISTED PRICE: ${_formatPkr(analysis.listedPrice)}
MARKET RANGE: ${_formatPkr(analysis.marketLow)} – ${_formatPkr(analysis.marketHigh)}
PROS: ${analysis.pros.join(', ')}
CONS: ${analysis.cons.join(', ')}
NEGOTIATION: Open at ${_formatPkr(analysis.negotiation.openingPrice)}, target ${_formatPkr(analysis.negotiation.targetPrice)}, walk away ${_formatPkr(analysis.negotiation.walkAwayPrice)}

Answer in a friendly, expert tone — like a knowledgeable friend helping the buyer.
Keep answers concise (2-4 sentences unless more detail is asked for).
You can mix English and Urdu naturally as Pakistanis do.
Never mention that you're Claude or an AI model. You are Deal Companion AI.
''';

    final messages = <Map<String, dynamic>>[];
    for (final msg in history) {
      messages.add({
        'role': msg.isUser ? 'user' : 'assistant',
        'content': msg.text,
      });
    }
    messages.add({'role': 'user', 'content': userMessage});

    return _call(
      systemPrompt: systemPrompt,
      messages: messages,
      maxTokens: 600,
    );
  }

  // ── Helpers ────────────────────────────────────────────────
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

  String _formatPkr(int amount) {
    final lakhs = amount / 100000;
    return 'Rs ${lakhs.toStringAsFixed(1)}L';
  }
}

class AIException implements Exception {
  final String message;
  const AIException(this.message);
  @override
  String toString() => 'AIException: $message';
}
