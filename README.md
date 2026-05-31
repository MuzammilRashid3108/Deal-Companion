# Deal Companion — Functional Flutter App

AI-powered used car deal analyzer for the Pakistani market (PakWheels, OLX, Facebook Marketplace).

## Quick start

```bash
flutter pub get
flutter run
```

Then go to **Profile → API Configuration** and paste your Anthropic API key.
Get one free at [console.anthropic.com](https://console.anthropic.com).

---

## What's functional

| Feature | How it works |
|---|---|
| URL scraping | HTTP fetch + regex extraction from PakWheels, OLX, Facebook |
| AI analysis | Claude `claude-sonnet-4-20250514` via Anthropic API → structured JSON |
| Score + verdict | AI-generated 0–100 score with fairDeal / negotiate / overpriced / avoid |
| Price range | AI estimates market low/high for that exact car in Pakistan |
| Pros & cons | AI-extracted from listing data |
| Risk indicators | Categorised as low / medium / high with repair cost estimates |
| Negotiation script | AI writes a 3-price strategy + Urdu/English mixed script |
| Annual cost model | Insurance + servicing + fuel estimates |
| AI chat | Context-aware Q&A about the analysed listing |
| Saved analyses | Persisted in SharedPreferences, deletable |
| PKR savings tracker | Tracks money saved vs market high across all analyses |
| Preferences | City + budget stored persistently |
| API key management | Stored securely in SharedPreferences |

---

## Project structure

```
lib/
├── main.dart
├── theme/app_theme.dart          # Colors, text styles
├── models/models.dart            # All data models
├── services/
│   ├── scraper_service.dart      # HTML scraping for PakWheels/OLX/FB
│   ├── anthropic_service.dart    # Claude API: analysis + chat
│   └── storage_service.dart      # SharedPreferences persistence
├── providers/providers.dart      # All Riverpod state notifiers
└── screens/
    ├── main_shell.dart
    ├── home_screen.dart
    ├── upload_screen.dart
    ├── processing_screen.dart
    ├── report_screen.dart
    ├── chat_screen.dart
    └── profile_screen.dart
```

---

## Notes

- Facebook Marketplace heavily limits server-side rendering; URL scraping works best on PakWheels and OLX
- Manual entry (select brand + describe the car) works without a URL
- The AI prompt is calibrated to Pakistani market pricing as of 2024–2025
- All PKR formatting uses DM Mono font for a fintech feel
