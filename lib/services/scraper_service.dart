import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/models.dart';

/// Fetches the HTML of a listing URL and extracts raw car data.
/// Works for PakWheels, OLX.com.pk, and falls back to a generic scrape.
class ScraperService {
  static const _timeout = Duration(seconds: 15);

  static final _headers = {
    'User-Agent':
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1',
    'Accept-Language': 'en-US,en;q=0.9',
  };

  Future<RawListing> scrape(String url) async {
    final uri = Uri.parse(url.trim());
    final source = _detectSource(uri);

    try {
      final response = await http
          .get(uri, headers: _headers)
          .timeout(_timeout);

      if (response.statusCode != 200) {
        throw ScraperException('HTTP ${response.statusCode}');
      }

      final html = response.body;

      switch (source) {
        case ListingSource.pakwheels:
          return _parsePakWheels(html, url);
        case ListingSource.olx:
          return _parseOlx(html, url);
        case ListingSource.facebook:
          return _parseFacebook(html, url);
        case ListingSource.manual:
          return _parseGeneric(html, url);
      }
    } catch (e) {
      if (e is ScraperException) rethrow;
      throw ScraperException('Failed to fetch listing: $e');
    }
  }

  ListingSource _detectSource(Uri uri) {
    final host = uri.host.toLowerCase();
    if (host.contains('pakwheels')) return ListingSource.pakwheels;
    if (host.contains('olx')) return ListingSource.olx;
    if (host.contains('facebook') || host.contains('fb.com')) {
      return ListingSource.facebook;
    }
    return ListingSource.manual;
  }

  // ── PakWheels ───────────────────────────────────────────────
  RawListing _parsePakWheels(String html, String url) {
    return RawListing(
      title: _extract(html, [
        RegExp(r'<h1[^>]*class="[^"]*car-name[^"]*"[^>]*>(.*?)</h1>', dotAll: true),
        RegExp(r'"name"\s*:\s*"([^"]{10,80})"'),
        RegExp(r'<title>(.*?)(?:\s*[-|].*)?</title>'),
      ]),
      price: _extract(html, [
        RegExp(r'PKR\s*([\d,]+)'),
        RegExp(r'"price"\s*:\s*"([^"]+)"'),
        RegExp(r'price[^>]*>\s*Rs\.?\s*([\d,]+)'),
      ]),
      mileage: _extract(html, [
        RegExp(r'(\d[\d,]+)\s*km', caseSensitive: false),
        RegExp(r'Mileage[^>]*>\s*([\d,]+)'),
      ]),
      year: _extract(html, [
        RegExp(r'"modelYear"\s*:\s*"?(\d{4})"?'),
        RegExp(r'\b(20\d{2}|19\d{2})\b'),
      ]),
      city: _extract(html, [
        RegExp(r'"addressLocality"\s*:\s*"([^"]+)"'),
        RegExp(r'City\s*</[^>]+>\s*<[^>]+>\s*([A-Za-z\s]+)<'),
      ]),
      transmission: _extract(html, [
        RegExp(r'Transmission[^>]*>\s*([^<]{3,20})<'),
        RegExp(r'"transmission"\s*:\s*"([^"]+)"'),
      ]),
      color: _extract(html, [
        RegExp(r'Colour?[^>]*>\s*([^<]{3,20})<', caseSensitive: false),
      ]),
      description: _extractLong(html, [
        RegExp(r'<div[^>]*class="[^"]*description[^"]*"[^>]*>(.*?)</div>', dotAll: true),
        RegExp(r'"description"\s*:\s*"([^"]{20,})"'),
      ]),
      imageUrls: _extractImages(html),
      source: ListingSource.pakwheels,
      originalUrl: url,
    );
  }

  // ── OLX ────────────────────────────────────────────────────
  RawListing _parseOlx(String html, String url) {
    return RawListing(
      title: _extract(html, [
        RegExp(r'<h1[^>]*>(.*?)</h1>', dotAll: true),
        RegExp(r'"title"\s*:\s*"([^"]{5,100})"'),
        RegExp(r'<title>(.*?)(?:\s*[-|].*)?</title>'),
      ]),
      price: _extract(html, [
        RegExp(r'Rs\.?\s*([\d,]+)'),
        RegExp(r'"price"\s*:\s*\{[^}]*"value"\s*:\s*"?([\d,]+)"?'),
        RegExp(r'PKR\s*([\d,]+)'),
      ]),
      mileage: _extract(html, [
        RegExp(r'(\d[\d,]+)\s*km', caseSensitive: false),
        RegExp(r'Mileage[^:]*:\s*([\d,]+)'),
      ]),
      year: _extract(html, [
        RegExp(r'\b(20\d{2}|19\d{2})\b'),
        RegExp(r'"year"\s*:\s*"?(\d{4})"?'),
      ]),
      city: _extract(html, [
        RegExp(r'"city"\s*:\s*\{[^}]*"name"\s*:\s*"([^"]+)"'),
        RegExp(r'Location[^:]*:\s*([A-Za-z\s,]+)<'),
      ]),
      transmission: _extract(html, [
        RegExp(r'Transmission[^:]*:\s*([^<\n]{3,20})'),
      ]),
      color: _extract(html, [
        RegExp(r'Colour?[^:]*:\s*([^<\n]{3,20})', caseSensitive: false),
      ]),
      description: _extractLong(html, [
        RegExp(r'"description"\s*:\s*"([^"]{20,})"'),
      ]),
      imageUrls: _extractImages(html),
      source: ListingSource.olx,
      originalUrl: url,
    );
  }

  // ── Facebook Marketplace ────────────────────────────────────
  RawListing _parseFacebook(String html, String url) {
    // FB is heavily JS-rendered; extract what we can from SSR JSON blobs
    return RawListing(
      title: _extract(html, [
        RegExp(r'"name"\s*:\s*"([^"]{5,100})"'),
        RegExp(r'<title>(.*?)(?:\s*[-|].*)?</title>'),
      ]),
      price: _extract(html, [
        RegExp(r'"amount"\s*:\s*"([\d,]+)"'),
        RegExp(r'Rs\.?\s*([\d,]+)'),
        RegExp(r'PKR\s*([\d,]+)'),
      ]),
      mileage: _extract(html, [
        RegExp(r'(\d[\d,]+)\s*km', caseSensitive: false),
      ]),
      year: _extract(html, [RegExp(r'\b(20\d{2}|19\d{2})\b')]),
      city: _extract(html, [
        RegExp(r'"city"\s*:\s*"([^"]+)"'),
        RegExp(r'"location_text"\s*:\s*"([^"]+)"'),
      ]),
      transmission: null,
      color: null,
      description: _extractLong(html, [
        RegExp(r'"description"\s*:\s*"([^"]{20,})"'),
      ]),
      imageUrls: _extractImages(html),
      source: ListingSource.facebook,
      originalUrl: url,
    );
  }

  // ── Generic fallback ────────────────────────────────────────
  RawListing _parseGeneric(String html, String url) {
    return RawListing(
      title: _extract(html, [
        RegExp(r'<h1[^>]*>(.*?)</h1>', dotAll: true),
        RegExp(r'<title>(.*?)</title>'),
      ]),
      price: _extract(html, [
        RegExp(r'(?:Rs\.?|PKR)\s*([\d,]+)'),
        RegExp(r'([\d,]{5,})\s*(?:Rs|PKR|Rupees)', caseSensitive: false),
      ]),
      mileage: _extract(html, [
        RegExp(r'(\d[\d,]+)\s*km', caseSensitive: false),
      ]),
      year: _extract(html, [RegExp(r'\b(20\d{2}|19\d{2})\b')]),
      city: null,
      transmission: null,
      color: null,
      description: null,
      imageUrls: _extractImages(html),
      source: ListingSource.manual,
      originalUrl: url,
    );
  }

  // ── Helpers ────────────────────────────────────────────────
  String _extract(String html, List<RegExp> patterns) {
    for (final re in patterns) {
      final m = re.firstMatch(html);
      if (m != null && m.groupCount >= 1) {
        final raw = m.group(1) ?? '';
        final cleaned = _cleanHtml(raw).trim();
        if (cleaned.length >= 2) return cleaned;
      }
    }
    return 'Unknown';
  }

  String? _extractLong(String html, List<RegExp> patterns) {
    for (final re in patterns) {
      final m = re.firstMatch(html);
      if (m != null && m.groupCount >= 1) {
        final raw = m.group(1) ?? '';
        final cleaned = _cleanHtml(raw).trim();
        if (cleaned.length >= 20) return cleaned.substring(0, cleaned.length.clamp(0, 600));
      }
    }
    return null;
  }

  List<String> _extractImages(String html) {
    final re = RegExp(r'https://[^"<>\s]+\.(?:jpg|jpeg|png|webp)(?:\?[^"<>\s]*)?',
        caseSensitive: false);
    return re
        .allMatches(html)
        .map((m) => m.group(0)!)
        .where((u) => !u.contains('logo') && !u.contains('icon') && u.length < 300)
        .take(8)
        .toList();
  }

  String _cleanHtml(String raw) {
    return raw
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll(RegExp(r'\\n|\\r|\\t'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ')
        .replaceAll(RegExp(r'\\u[0-9a-fA-F]{4}'), '')
        .trim();
  }
}

class ScraperException implements Exception {
  final String message;
  const ScraperException(this.message);
  @override
  String toString() => 'ScraperException: $message';
}
