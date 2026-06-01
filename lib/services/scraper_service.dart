import '../models/models.dart';

/// Parses the URL to detect source and extracts basic info from the URL itself.
/// We no longer attempt HTTP fetching — sites like PakWheels and OLX actively
/// block requests from mobile apps (403, CAPTCHA, JS-only rendering).
///
/// Instead we hand the URL + any user-provided description directly to the AI,
/// which is more reliable and produces better results anyway.
class ScraperService {

  Future<RawListing> scrape(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) throw ScraperException('Invalid URL');

    final source = _detectSource(uri);

    // Extract what we can directly from the URL path — no HTTP request needed
    final titleFromUrl = _titleFromUrl(uri, source);

    return RawListing(
      title: titleFromUrl,
      price: null,
      mileage: null,
      year: _yearFromUrl(uri),
      city: null,
      transmission: null,
      color: null,
      description: null,
      imageUrls: const [],
      source: source,
      originalUrl: url,
    );
  }

  ListingSource _detectSource(Uri uri) {
    final host = uri.host.toLowerCase();
    if (host.contains('pakwheels')) return ListingSource.pakwheels;
    if (host.contains('olx'))       return ListingSource.olx;
    if (host.contains('facebook') || host.contains('fb.com')) {
      return ListingSource.facebook;
    }
    return ListingSource.manual;
  }

  /// Turn a URL slug like "honda-city-aspire-1-5-i-vtec-2021" into readable text
  String _titleFromUrl(Uri uri, ListingSource source) {
    try {
      final segments = uri.pathSegments
          .where((s) => s.isNotEmpty && !RegExp(r'^\d{6,}$').hasMatch(s))
          .toList();

      if (segments.isEmpty) return 'Car listing';

      // PakWheels: /used-cars/honda-city-2021/123456  → take index 1
      // OLX:       /item/honda-city-iid-123            → take index 1
      final slug = segments.length > 1 ? segments[1] : segments[0];
      return slug
          .replaceAll('-', ' ')
          .replaceAll('_', ' ')
          .split(' ')
          .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
          .join(' ')
          .trim();
    } catch (_) {
      return 'Car listing';
    }
  }

  String? _yearFromUrl(Uri uri) {
    final match = RegExp(r'\b(20\d{2}|19\d{2})\b').firstMatch(uri.toString());
    return match?.group(1);
  }
}

class ScraperException implements Exception {
  final String message;
  const ScraperException(this.message);
  @override
  String toString() => 'ScraperException: $message';
}
