# Simhastha Nashik Guide

A mobile application to assist pilgrims attending the **Simhastha Kumbh Mela** in Nashik, Maharashtra. The app provides essential pilgrim services — route planning, place discovery, emergency SOS, lost & found, event listings, and announcements — all in eight regional languages.

---

## Features

- **Plan My Visit** — Step-by-step itinerary builder based on origin, duration, traveller type, transport, and budget
- **Explore** — Browse sacred ghats, temples, and points of interest with photos and descriptions
- **Interactive Map** — Offline-capable map of the Kumbh grounds
- **SOS Emergency** — One-tap SOS alert with authority dispatch and real-time status tracking
- **Lost & Found** — Report and browse lost/found items with photo uploads
- **Events & Announcements** — Live event listings and official announcements from organisers
- **AI Voice Assistant** — Multilingual voice-based guidance (English, Hindi, Marathi, and more)
- **8-language UI** — Full interface localisation in English, Hindi, Marathi, Gujarati, Kannada, Bengali, Malayalam, and Telugu; language preference persists across app restarts

---

## Tech Stack

| Layer | Technology |
|---|---|
| Mobile app | Flutter (Android) |
| State management | Riverpod |
| Local database | SQLite (via Drift) |
| Backend API | Node.js / Express |
| Database (backend) | PostgreSQL |
| Maps | flutter_map / OpenStreetMap |
| Voice assistant | flutter_tts + speech_to_text |

---

## Project Structure

```
kumbh001_app/
├── kumbh_app/          # Flutter application
│   ├── lib/
│   │   ├── app/        # Routing and providers
│   │   ├── bootstrap/  # App startup logic
│   │   ├── core/       # Network, storage, permissions
│   │   ├── features/   # Feature modules (home, explore, SOS, etc.)
│   │   └── l10n/       # Localisation ARB files and generated code
│   ├── assets/         # Images, fonts, SVGs
│   └── android/        # Android platform configuration
└── backend/            # Node.js REST API
    ├── src/
    │   ├── routes/     # API route handlers
    │   ├── services/   # Business logic
    │   └── middleware/ # Auth, rate limiting, error handling
    └── migrations/     # PostgreSQL schema migrations
```

---

## Getting Started

### Prerequisites

- Flutter SDK ≥ 3.22
- Node.js ≥ 18
- PostgreSQL ≥ 14
- Android SDK (API 24+)

### Flutter App

```bash
cd kumbh_app
flutter pub get
flutter gen-l10n       # Regenerate localisation code after editing ARB files
flutter run            # Debug build on connected device
flutter build apk --release
```

### Backend

```bash
cd backend
cp .env.example .env   # Fill in DB credentials and secrets
npm install
npm start
```

---

## Localisation

ARB files are located in `kumbh_app/lib/l10n/`. After editing any `.arb` file, run:

```bash
flutter gen-l10n
```

Supported locales: `en`, `hi`, `mr`, `gu`, `kn`, `bn`, `ml`, `te`.

---

## Security

- Android keystore credentials are **not** committed. Use `kumbh_app/android/key.properties.example` as a template.
- Backend secrets (DB password, JWT secret, API keys) are sourced from environment variables via `.env`. See `backend/.env.example`.

---

## License

MIT
