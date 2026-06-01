import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/models.dart';

class AIService {
  static const _endpoint = 'https://api.groq.com/openai/v1/chat/completions';
  static const _model = 'llama-3.3-70b-versatile';

  final String apiKey;
  const AIService({required this.apiKey});

  // ── Core POST ───────────────────────────────────────────────
  Future<String> _call({
    required String systemPrompt,
    required List<Map<String, dynamic>> messages,
    int maxTokens = 2000,
  }) async {
    final response = await http.post(
      Uri.parse(_endpoint),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $apiKey',
      },
      body: jsonEncode({
        'model': _model,
        'max_tokens': maxTokens,
        'temperature': 0.2,
        'messages': [
          {'role': 'system', 'content': systemPrompt},
          ...messages,
        ],
      }),
    ).timeout(const Duration(seconds: 60));

    if (response.statusCode != 200) {
      final body = jsonDecode(response.body);
      throw AIException(
        body['error']?['message'] ?? 'Groq API error ${response.statusCode}',
      );
    }

    final data = jsonDecode(response.body);
    final content = data['choices']?[0]?['message']?['content'];
    if (content == null) throw AIException('Empty response from Groq.');
    return (content as String).trim();
  }

  // ── Analysis ────────────────────────────────────────────────
  Future<AnalysisResult> analyzeListing(RawListing listing) async {
    // IMPORTANT: If the user provided a price in their details, we must
    // extract it and pass it explicitly so the AI never ignores it.
    final userPrice = _extractPriceFromText(listing.description);

    final system = '''
You are an expert used car analyst for the Pakistani market with up-to-date 2024-2025 pricing knowledge.
Respond ONLY with a valid JSON object. No markdown, no explanation, just raw JSON.

CRITICAL PRICE RULES — you MUST follow these exactly:
1. If the user provides a price anywhere in their input, use THAT as listedPrice. Never override it.
2. All prices are in full PKR integers. 1 crore = 10,000,000. 1 lakh = 100,000.
   Examples: 52 lakh = 5200000, 1.1 crore = 11000000, 85 lakh = 8500000
3. NEVER output prices in lakhs as if they are full PKR. 52 lakh is 5200000, NOT 52.

CURRENT PAKISTAN MARKET PRICES (2024-2025) — use these as your reference:
Toyota Fortuner:
  - Sigma4 2.7 Petrol: 1.05–1.15 crore (105000000–115000000)
  - Legender 2.8 Diesel: 1.25–1.45 crore (125000000–145000000)
  - GR-Sport: 1.55–1.75 crore (155000000–175000000)

Toyota Hilux:
  - Revo G 4x2: 75–85 lakh (7500000–8500000)
  - Revo V 4x4: 90–105 lakh (9000000–10500000)
  - GR-Sport: 1.15–1.30 crore (115000000–130000000)

Toyota Land Cruiser:
  - LC300 GXR: 3.0–3.8 crore (300000000–380000000)
  - Prado TX: 1.20–1.50 crore (120000000–150000000)

Toyota Corolla:
  - Altis X 1.6: 42–48 lakh (4200000–4800000)
  - Altis Grande 1.8: 55–65 lakh (5500000–6500000)
  - X Corolla 1.6: 38–44 lakh (3800000–4400000)

Toyota Yaris:
  - ATIV CVT 1.3: 30–36 lakh (3000000–3600000)
  - 1.5 CVT: 34–40 lakh (3400000–4000000)

Honda Civic:
  - Oriel 1.8: 55–65 lakh (5500000–6500000)
  - RS Turbo 1.5: 70–82 lakh (7000000–8200000)
  - eHEV: 85–98 lakh (8500000–9800000)

Honda City:
  - Aspire 1.5 CVT: 38–46 lakh (3800000–4600000)
  - 1.2 MT: 28–33 lakh (2800000–3300000)

Honda BRV:
  - S CVT: 55–65 lakh (5500000–6500000)
  - i-VTEC CVT: 60–70 lakh (6000000–7000000)

Suzuki Cultus:
  - VXL AGS: 26–31 lakh (2600000–3100000)
  - VXR MT: 22–26 lakh (2200000–2600000)

Suzuki Alto:
  - VXL AGS: 18–22 lakh (1800000–2200000)
  - VXR MT: 15–18 lakh (1500000–1800000)

Suzuki Swift:
  - GLX CVT: 35–42 lakh (3500000–4200000)
  - DLX MT: 28–33 lakh (2800000–3300000)

Suzuki Wagon R:
  - VXL AGS: 22–26 lakh (2200000–2600000)
  - VXR MT: 18–22 lakh (1800000–2200000)

Hyundai Tucson:
  - FWD 2.0: 65–75 lakh (6500000–7500000)
  - AWD 2.0: 80–90 lakh (8000000–9000000)

Hyundai Elantra:
  - GLS 2.0: 55–65 lakh (5500000–6500000)

KIA Sportage:
  - FWD Alpha: 65–75 lakh (6500000–7500000)
  - AWD: 80–92 lakh (8000000–9200000)

KIA Stonic:
  - 1.0 Turbo: 48–58 lakh (4800000–5800000)

MG HS:
  - Essence: 70–82 lakh (7000000–8200000)
  - Luxury: 82–95 lakh (8200000–9500000)

Changan Alsvin:
  - 1.5 CVT: 28–34 lakh (2800000–3400000)

Prince Pearl:
  - 0.8: 14–17 lakh (1400000–1700000)

Year depreciation: subtract roughly 5-8% per year from market prices above.
Mileage above 20,000 km/year is high — deduct accordingly.

JSON schema:
{
  "score": <integer 0-100>,
  "verdict": <"fairDeal"|"negotiate"|"overpriced"|"avoid">,
  "recommendation": <string 2-3 sentences>,
  "pros": [<string>],
  "cons": [<string>],
  "risks": [
    {"title": <string>, "detail": <string>, "level": <"low"|"medium"|"high">, "estimatedCost": <string|null>}
  ],
  "marketLow": <integer full PKR>,
  "marketHigh": <integer full PKR>,
  "listedPrice": <integer full PKR — MUST match user-provided price if given>,
  "negotiation": {
    "openingPrice": <integer full PKR>,
    "targetPrice": <integer full PKR>,
    "walkAwayPrice": <integer full PKR>,
    "script": <string Urdu/English mixed script>
  },
  "ownershipCost": {
    "insurance": <integer annual PKR>,
    "servicing": <integer annual PKR>,
    "fuel": <integer annual PKR>,
    "total": <integer annual PKR>
  }
}
''';

    final ctx = StringBuffer();
    ctx.writeln('Source: ${listing.source.name}');
    ctx.writeln('URL: ${listing.originalUrl}');
    if (listing.title != 'Unknown' && listing.title != 'Car listing') {
      ctx.writeln('Car (from URL): ${listing.title}');
    }
    if (listing.year != null) ctx.writeln('Year: ${listing.year}');
    if (userPrice != null) {
      ctx.writeln('LISTED PRICE (user confirmed): $userPrice PKR — use this as listedPrice exactly');
    } else if (listing.price != null) {
      ctx.writeln('Price from listing: ${listing.price}');
    }
    if (listing.mileage != null) ctx.writeln('Mileage: ${listing.mileage}');
    if (listing.city != null) ctx.writeln('City: ${listing.city}');
    if (listing.description != null) ctx.writeln('Details provided by user:\n${listing.description}');

    final userMsg =
        'Analyze this Pakistani used car and return ONLY the JSON.\n\n'
        'IMPORTANT: If a price is mentioned anywhere below, use it as listedPrice in full PKR integers.\n\n'
        '${ctx.toString()}';

    final raw = await _call(
      systemPrompt: system,
      messages: [{'role': 'user', 'content': userMsg}],
      maxTokens: 2000,
    );

    final Map<String, dynamic> json;
    try {
      final cleaned = raw
          .replaceAll(RegExp(r'^```json\s*', multiLine: true), '')
          .replaceAll(RegExp(r'^```\s*', multiLine: true), '')
          .trim();
      json = jsonDecode(cleaned);
    } catch (e) {
      throw AIException('Could not parse response: $e\n\nRaw: $raw');
    }

    // Sanity-check prices — if they look like lakhs instead of full PKR, multiply
    var marketLow  = (json['marketLow']  as num).toInt();
    var marketHigh = (json['marketHigh'] as num).toInt();
    var listedPrice = (json['listedPrice'] as num).toInt();

    // If all prices are suspiciously small (< 500000 = 5 lakh), AI confused units
    if (marketLow < 500000 && marketLow > 0) marketLow  *= 100000;
    if (marketHigh < 500000 && marketHigh > 0) marketHigh *= 100000;
    if (listedPrice < 500000 && listedPrice > 0) listedPrice *= 100000;

    // If user gave us a price, override whatever the AI returned
    if (userPrice != null) listedPrice = userPrice;

    final risks = (json['risks'] as List? ?? [])
        .map((r) => RiskItem.fromJson(r as Map<String, dynamic>))
        .toList();

    final neg = json['negotiation'] as Map<String, dynamic>;
    var openPrice  = (neg['openingPrice']  as num?)?.toInt() ?? (listedPrice * 0.90).toInt();
    var targetPrice = (neg['targetPrice']  as num?)?.toInt() ?? (listedPrice * 0.95).toInt();
    var walkAway   = (neg['walkAwayPrice'] as num?)?.toInt() ?? listedPrice;

    // Same sanity check for negotiation prices
    if (openPrice  < 500000 && openPrice  > 0) openPrice  *= 100000;
    if (targetPrice < 500000 && targetPrice > 0) targetPrice *= 100000;
    if (walkAway   < 500000 && walkAway   > 0) walkAway   *= 100000;

    final negotiation = NegotiationStrategy(
      openingPrice: openPrice,
      targetPrice: targetPrice,
      walkAwayPrice: walkAway,
      script: neg['script'] as String? ?? '',
    );

    final oc = json['ownershipCost'] as Map<String, dynamic>;
    final ownershipCost = OwnershipCost.fromJson(oc);

    return AnalysisResult(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      listing: listing,
      score: (json['score'] as num).toInt(),
      verdict: _parseVerdict(json['verdict']),
      recommendation: json['recommendation'] as String,
      pros: List<String>.from(json['pros'] ?? []),
      cons: List<String>.from(json['cons'] ?? []),
      risks: risks,
      marketLow: marketLow,
      marketHigh: marketHigh,
      listedPrice: listedPrice,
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
Context for this listing:

CAR: ${analysis.listing.title}
SCORE: ${analysis.score}/100
VERDICT: ${analysis.verdictLabel}
RECOMMENDATION: ${analysis.recommendation}
LISTED PRICE: ${_fmt(analysis.listedPrice)}
MARKET RANGE: ${_fmt(analysis.marketLow)} – ${_fmt(analysis.marketHigh)}
PROS: ${analysis.pros.join(', ')}
CONS: ${analysis.cons.join(', ')}
NEGOTIATION: Open at ${_fmt(analysis.negotiation.openingPrice)}, target ${_fmt(analysis.negotiation.targetPrice)}, walk away ${_fmt(analysis.negotiation.walkAwayPrice)}

Be a knowledgeable Pakistani friend — friendly, concise, direct.
Mix English and Urdu naturally. 2-4 sentences max unless more detail is asked.
Never identify yourself as Llama or any AI model. You are Deal Companion AI.
''';

    final messages = <Map<String, dynamic>>[];
    for (final msg in history) {
      messages.add({'role': msg.isUser ? 'user' : 'assistant', 'content': msg.text});
    }
    messages.add({'role': 'user', 'content': userMessage});

    return _call(systemPrompt: systemPrompt, messages: messages, maxTokens: 500);
  }

  // ── Extract price from free text ─────────────────────────────
  // Handles: "52 lakh", "52.5 lakh", "1.1 crore", "1.1 cr", "5200000", "52,00,000"
  int? _extractPriceFromText(String? text) {
    if (text == null || text.isEmpty) return null;

    // Crore pattern: 1.1 crore / 1.1 cr / 1 crore
    final croreMatch = RegExp(
      r'(\d+(?:\.\d+)?)\s*(?:crore|cr)\b',
      caseSensitive: false,
    ).firstMatch(text);
    if (croreMatch != null) {
      final val = double.tryParse(croreMatch.group(1)!);
      if (val != null) return (val * 10000000).toInt();
    }

    // Lakh pattern: 52 lakh / 52.5 lakh / 52L
    final lakhMatch = RegExp(
      r'(\d+(?:\.\d+)?)\s*(?:lakh|lac|lacs|lakhs|L)\b',
      caseSensitive: false,
    ).firstMatch(text);
    if (lakhMatch != null) {
      final val = double.tryParse(lakhMatch.group(1)!);
      if (val != null) return (val * 100000).toInt();
    }

    // Raw PKR number: 5200000 or 52,00,000 or 5,200,000
    final rawMatch = RegExp(r'\b(\d[\d,]{5,})\b').firstMatch(text);
    if (rawMatch != null) {
      final cleaned = rawMatch.group(1)!.replaceAll(',', '');
      final val = int.tryParse(cleaned);
      if (val != null && val > 500000) return val;
    }

    return null;
  }

  // ── Helpers ──────────────────────────────────────────────────
  DealVerdict _parseVerdict(dynamic v) {
    switch (v?.toString()) {
      case 'fairDeal':   return DealVerdict.fairDeal;
      case 'negotiate':  return DealVerdict.negotiate;
      case 'overpriced': return DealVerdict.overpriced;
      case 'avoid':      return DealVerdict.avoid;
      default:           return DealVerdict.negotiate;
    }
  }

  String _fmt(int pkr) {
    if (pkr >= 10000000) {
      return 'Rs ${(pkr / 10000000).toStringAsFixed(2)} crore';
    }
    return 'Rs ${(pkr / 100000).toStringAsFixed(1)} lakh';
  }
}

class AIException implements Exception {
  final String message;
  const AIException(this.message);
  @override
  String toString() => 'AIException: $message';
}
