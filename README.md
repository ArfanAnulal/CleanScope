# CleanScope

**CleanScope** is a full-stack waste management and community reporting platform. Citizens can report geo-tagged waste incidents with photos from a Flutter mobile app, earn EcoPoints, and track cleanup progress in real time, while administrators monitor and resolve reports from a Flutter web dashboard.

---

## Features

### Mobile App (`flutter_mobile`)
- **Authentication:** User registration and login backed by JWT tokens stored in `flutter_secure_storage`.
- **Geo-Tagged Waste Reporting:** Capture or pick a photo and attach live GPS coordinates (`geolocator`, `image_picker`).
- **Live Clean Map:** View waste reports on Google Maps (`google_maps_flutter`) with real-time updates via Socket.IO.
- **EcoPoints & Rewards:** Earn **10 EcoPoints** per submitted report, compete on the top-50 community leaderboard, and redeem points for rewards.

### Web Admin Dashboard (`flutter_web_admin`)
- **Admin Portal:** Dedicated admin authentication and navigation rail layout.
- **Map & Dashboard Views:** Inspect incoming waste reports with photos and coordinates on an interactive Google Map or in the dashboard list.
- **Status Management:** Update report statuses (`Reported` → `In Progress` → `Resolved`) with timestamps and live Socket.IO broadcasts to all connected clients.

### Backend Server (`server.js`)
- **REST API & WebSockets:** Express 5 server paired with Socket.IO for instant `new_report` and `report_updated` events.
- **SQLite Persistence:** Lightweight `better-sqlite3` database with automatic schema initialization (`users`, `waste_reports`, `admins`) and a seeded default admin account.
- **Media Uploads:** Multer image upload handling (5 MB max, image MIME filter) served statically at `/uploads`.
- **Security:** `helmet`, `cors`, `bcryptjs` password hashing, separate user/admin JWT secrets, and rate limiting on `/auth` (100 requests per 15 minutes).

---

## Project Structure

```text
CleanScope/
├── server.js                  # Express + Socket.IO + SQLite backend
├── package.json               # Node.js dependencies and scripts
├── public/
│   └── uploads/               # Uploaded report images
├── flutter_mobile/            # Flutter mobile app (citizens)
│   ├── lib/
│   │   ├── models/            # User, WasteReport, Reward models
│   │   ├── providers/         # Auth, Reports, Leaderboard state providers
│   │   ├── screens/           # Auth, Home, Map, Report Waste, Leaderboard, Rewards
│   │   ├── services/          # ApiService (Dio) & SocketService
│   │   └── utils/             # App theme
│   └── pubspec.yaml
└── flutter_web_admin/         # Flutter web dashboard (admins)
    ├── lib/
    │   ├── models/            # WasteReport model
    │   ├── providers/         # AdminAuth & AdminReports providers
    │   ├── screens/           # Admin Login, Dashboard, Home, Map
    │   ├── services/          # AdminApiService (Dio) & SocketService
    │   └── utils/             # App theme
    ├── web/
    │   └── index.html         # Google Maps JS API script configuration
    └── pubspec.yaml
```

---

## Tech Stack

| Layer | Technologies |
| :--- | :--- |
| **Backend** | Node.js, Express 5, Socket.IO, `better-sqlite3`, `bcryptjs`, `jsonwebtoken`, `multer`, `helmet`, `express-rate-limit` |
| **Mobile App** | Flutter (Dart `>=3.0.0`), `provider`, `go_router`, `dio`, `socket_io_client`, `google_maps_flutter`, `geolocator`, `image_picker`, `flutter_secure_storage` |
| **Admin Web** | Flutter Web, `provider`, `go_router`, `dio`, `socket_io_client`, `google_maps_flutter`, `flutter_secure_storage` |

---

## Getting Started

### Prerequisites
- [Node.js](https://nodejs.org/) (v18+ recommended)
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart `>=3.0.0 <4.0.0`)
- A Google Maps API key (for Android/iOS/Web maps)

### 1. Backend Setup

1. Install dependencies from the repository root:
   ```bash
   npm install
   ```

2. Create a `.env` file in the root directory (optional; defaults are provided for local development):
   ```env
   PORT=3000
   DATABASE_PATH=cleanscope.db
   UPLOADS_DIR=public/uploads
   JWT_SECRET=your_user_jwt_secret
   ADMIN_JWT_SECRET=your_admin_jwt_secret
   ```

3. Start the server:
   ```bash
   npm start
   ```
   For development with auto-reload (requires `nodemon`):
   ```bash
   npm run dev
   ```

> **Default Admin Credentials:** On first startup, `server.js` seeds a default admin account if it does not exist:
> - **Email:** `admin@cleanscope.com`
> - **Password:** `admin123`

### 2. Mobile App Setup (`flutter_mobile`)

1. Navigate to the mobile directory and install packages:
   ```bash
   cd flutter_mobile
   flutter pub get
   ```

2. Verify the API base URL in `flutter_mobile/lib/services/api_service.dart`:
   - Android emulator: `http://10.0.2.2:3000` (default)
   - Physical device: replace with your machine's local network IP (e.g., `http://192.168.x.x:3000`)

3. Run the app:
   ```bash
   flutter run
   ```

### 3. Admin Web Dashboard Setup (`flutter_web_admin`)

1. Navigate to the admin directory and install packages:
   ```bash
   cd flutter_web_admin
   flutter pub get
   ```

2. Check the API base URL in `flutter_web_admin/lib/services/admin_api_service.dart` (defaults to `http://localhost:3000`) and ensure your Google Maps API key is configured in `flutter_web_admin/web/index.html`.

3. Launch the web dashboard:
   ```bash
   flutter run -d chrome
   ```

---

## API Reference

### Authentication & Users

| Method | Endpoint | Auth | Description |
| :--- | :--- | :--- | :--- |
| `POST` | `/auth/register` | Public | Register a new user (`displayName`, `email`, `password` min 6 chars) |
| `POST` | `/auth/login` | Public | Log in and receive a user JWT (`expiresIn: 7d`) |
| `GET` | `/users/me` | User JWT | Get current user profile, `ecoPoints`, and `reportCount` |
| `GET` | `/users/leaderboard` | Public | Get top 50 users ordered by `ecoPoints` |
| `POST` | `/users/claim-reward` | User JWT | Redeem a reward (`pointsCost`, `rewardTitle`) |

### Waste Reports & Admin

| Method | Endpoint | Auth | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/reports` | Public | List all waste reports ordered by `reportedAt` descending |
| `POST` | `/reports` | User JWT | Submit a report (`multipart/form-data`: `image`, `longitude`, `latitude`); awards +10 EcoPoints |
| `POST` | `/admin/login` | Public | Log in as admin and receive an admin JWT (`expiresIn: 7d`) |
| `PUT` | `/admin/reports/:reportId` | Admin JWT | Update report `status` (`Reported`, `In Progress`, `Resolved`) |
| `GET` | `/health` | Public | Server health check |

### Socket.IO Events

- `new_report` — Emitted to all connected clients when a new waste report is created.
- `report_updated` — Emitted to all connected clients when an admin updates a report's status.

---

## License

This project is licensed under the **ISC** license.
