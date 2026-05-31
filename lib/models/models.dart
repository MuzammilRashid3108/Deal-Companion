// ─────────────────────────────────────────────
// Deal Companion — Data Models
// ─────────────────────────────────────────────

enum DealVerdict { fairDeal, negotiate, overpriced, avoid }

enum RiskLevel { low, medium, high }

enum ListingSource { pakwheels, olx, facebook, manual }

// ── Raw listing from URL parse ──────────────────────────────
class RawListing {
  final String title;
  final String? price;
  final String? mileage;
  final String? year;
  final String? city;
  final String? transmission;
  final String? color;
  final String? description;
  final List<String> imageUrls;
  final ListingSource source;
  final String originalUrl;

  const RawListing({
    required this.title,
    this.price,
    this.mileage,
    this.year,
    this.city,
    this.transmission,
    this.color,
    this.description,
    this.imageUrls = const [],
    required this.source,
    required this.originalUrl,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'price': price,
        'mileage': mileage,
        'year': year,
        'city': city,
        'transmission': transmission,
        'color': color,
        'description': description,
        'source': source.name,
        'url': originalUrl,
      };
}

// ── Risk item ────────────────────────────────────────────────
class RiskItem {
  final String title;
  final String detail;
  final RiskLevel level;
  final String? estimatedCost;

  const RiskItem({
    required this.title,
    required this.detail,
    required this.level,
    this.estimatedCost,
  });

  factory RiskItem.fromJson(Map<String, dynamic> j) => RiskItem(
        title: j['title'] ?? '',
        detail: j['detail'] ?? '',
        level: _parseLevel(j['level']),
        estimatedCost: j['estimatedCost'],
      );

  static RiskLevel _parseLevel(dynamic v) {
    switch (v?.toString().toLowerCase()) {
      case 'high':
        return RiskLevel.high;
      case 'medium':
        return RiskLevel.medium;
      default:
        return RiskLevel.low;
    }
  }
}

// ── Negotiation strategy ─────────────────────────────────────
class NegotiationStrategy {
  final int openingPrice;
  final int targetPrice;
  final int walkAwayPrice;
  final String script;

  const NegotiationStrategy({
    required this.openingPrice,
    required this.targetPrice,
    required this.walkAwayPrice,
    required this.script,
  });

  factory NegotiationStrategy.fromJson(Map<String, dynamic> j) =>
      NegotiationStrategy(
        openingPrice: (j['openingPrice'] as num?)?.toInt() ?? 0,
        targetPrice: (j['targetPrice'] as num?)?.toInt() ?? 0,
        walkAwayPrice: (j['walkAwayPrice'] as num?)?.toInt() ?? 0,
        script: j['script'] ?? '',
      );
}

// ── Ownership cost ───────────────────────────────────────────
class OwnershipCost {
  final int insurance;
  final int servicing;
  final int fuel;
  final int total;

  const OwnershipCost({
    required this.insurance,
    required this.servicing,
    required this.fuel,
    required this.total,
  });

  factory OwnershipCost.fromJson(Map<String, dynamic> j) => OwnershipCost(
        insurance: (j['insurance'] as num?)?.toInt() ?? 0,
        servicing: (j['servicing'] as num?)?.toInt() ?? 0,
        fuel: (j['fuel'] as num?)?.toInt() ?? 0,
        total: (j['total'] as num?)?.toInt() ?? 0,
      );
}

// ── Full analysis result ─────────────────────────────────────
class AnalysisResult {
  final String id;
  final RawListing listing;
  final int score;
  final DealVerdict verdict;
  final String recommendation;
  final List<String> pros;
  final List<String> cons;
  final List<RiskItem> risks;
  final int marketLow;
  final int marketHigh;
  final int listedPrice;
  final NegotiationStrategy negotiation;
  final OwnershipCost ownershipCost;
  final DateTime analyzedAt;

  const AnalysisResult({
    required this.id,
    required this.listing,
    required this.score,
    required this.verdict,
    required this.recommendation,
    required this.pros,
    required this.cons,
    required this.risks,
    required this.marketLow,
    required this.marketHigh,
    required this.listedPrice,
    required this.negotiation,
    required this.ownershipCost,
    required this.analyzedAt,
  });

  String get verdictLabel {
    switch (verdict) {
      case DealVerdict.fairDeal:
        return 'Fair deal';
      case DealVerdict.negotiate:
        return 'Negotiate';
      case DealVerdict.overpriced:
        return 'Overpriced';
      case DealVerdict.avoid:
        return 'Avoid';
    }
  }

  // Normalised 0..1 for price bar marker
  double get priceBarPosition {
    final range = marketHigh - marketLow;
    if (range == 0) return 0.5;
    return ((listedPrice - marketLow) / range).clamp(0.0, 1.0);
  }

  Map<String, dynamic> toStorageJson() => {
        'id': id,
        'score': score,
        'verdict': verdict.name,
        'title': listing.title,
        'analyzedAt': analyzedAt.toIso8601String(),
        'recommendation': recommendation,
        'pros': pros,
        'cons': cons,
        'marketLow': marketLow,
        'marketHigh': marketHigh,
        'listedPrice': listedPrice,
      };
}

// ── Chat message ─────────────────────────────────────────────
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  const ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}

// ── Processing stage ─────────────────────────────────────────
class ProcessingStage {
  final String label;
  final double progress; // 0..1
  final bool done;

  const ProcessingStage({
    required this.label,
    required this.progress,
    this.done = false,
  });
}

// ── Saved analysis summary (for list) ───────────────────────
class SavedAnalysisSummary {
  final String id;
  final String title;
  final int score;
  final DealVerdict verdict;
  final DateTime analyzedAt;

  const SavedAnalysisSummary({
    required this.id,
    required this.title,
    required this.score,
    required this.verdict,
    required this.analyzedAt,
  });

  String get verdictLabel {
    switch (verdict) {
      case DealVerdict.fairDeal:
        return 'Fair deal';
      case DealVerdict.negotiate:
        return 'Negotiate';
      case DealVerdict.overpriced:
        return 'Overpriced';
      case DealVerdict.avoid:
        return 'Avoid';
    }
  }
}
