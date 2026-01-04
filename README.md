# ShieldHer – MVP (OpenAI Academy × NxtWave Buildathon)

**Folder layout**
```
ShieldHer_NXTWAVE1/
├─ backend/
│  ├─ package.json
│  ├─ .env.example
│  └─ src/
│     ├─ index.js
│     ├─ routes/api.js
│     ├─ controllers/analysisController.js
│     ├─ models/Incident.js
│     └─ services/
│        ├─ guardianAI.js
│        └─ smsService.js
└─ frontend/
   ├─ pubspec.yaml
   └─ lib/
      ├─ main.dart
      ├─ services/api_service.dart
      └─ screens/home_screen.dart
```

---
## Backend Setup (Node + Express)

1. Install dependencies:
   ```bash
   cd backend
   npm install
   ```
2. Rename `.env.example` → `.env` and fill in:
   - `MONGODB_URI` (local or Atlas)
   - `PERPLEXITY_API_KEY`
   - `TWILIO_*` credentials
3. Run MongoDB locally (`mongod`) or use Atlas.
4. Start dev server (auto-reload):
   ```bash
   npm run dev
   ```
   Server on `http://localhost:5000`.

---
## Frontend Setup (Flutter – Android)

1. Install Flutter SDK (3.13+).
2. Open `frontend` in VS Code.
3. Fetch packages:
   ```bash
   flutter pub get
   ```
4. Android permissions – edit `android/app/src/main/AndroidManifest.xml`:
   ```xml
   <uses-permission android:name="android.permission.RECORD_AUDIO"/>
   <uses-permission android:name="android.permission.INTERNET"/>
   <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
   ```
5. Run on emulator/device:
   ```bash
   flutter run
   ```

---
## End-to-End Flow

1. **Shield Mode** (Flutter):
   - Mic granted → record ≤15 s.
   - On-device Speech-to-Text via `speech_to_text` → `transcript`.
   - Collect location & mock context.
   - POST JSON to `/analyze`.
2. **Backend /analyze**:
   - Validate & forward transcript + context to **Guardian AI (Perplexity Pro)**.
   - Parse strict JSON → `threat_score`, `reason`.
   - If `threat_score>70`:
     - Save incident (MongoDB `Incident` collection).
     - Send SMS alert (Twilio) to provided `phone`.
3. Response sent back; Flutter updates UI to SAFE/DANGER with score.

---
## Key Files Explained (brief)
- `backend/src/index.js` – Express entry, Mongo connect.
- `guardianAI.js` – Axios call to Perplexity Pro.
- `smsService.js` – Twilio SMS helper.
- `analysisController.js` – Main logic for `/analyze` + `/logs`.
- `frontend/lib/screens/home_screen.dart` – UI, mic logic, API call.
- `api_service.dart` – HTTP helper (uses emulator IP `10.0.2.2`).

---
## Environment Variables Example
See `.env.example` for full list; copy & add real secrets.

---
## Common Errors & Fixes
- **CORS**: add `cors` middleware if accessing backend from physical device.
- **SpeechToText not initialized**: ensure Google app installed / emulator with Google Play services.
- **Location permission denied**: check settings; use `geolocator` `Geolocator.requestPermission()` if needed.
- **MongoDB connection refused**: ensure Mongo service running or update `MONGODB_URI`.
- **Twilio 21614** (SMS not delivered): destination phone not verified in trial; add to verified list.
- **AI JSON parse error**: adjust `prompt` in `guardianAI.js` to enforce strict JSON; log full response for debugging.

---
## Running Tests Quickly
Use `curl`:
```bash
curl -X POST http://localhost:5000/analyze \
  -H "Content-Type: application/json" \
  -d '{"transcript":"I am being followed","motion":true,"time":"night","locationType":"isolated","lat":0,"lng":0,"phone":"+11234567890"}'
```

---
Happy hacking – stay safe!
