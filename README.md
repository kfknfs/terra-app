<div align="center">

<a href="https://github.com/UnnamedPeople-Chin/aphelion-iot-hub/releases/tag/terra-v1.7.4">
  <img src="docs/readme/hero-banner.svg" alt="TERRA - Tracking Earth Risk and Real-time Alert v1.7.4 Animated Banner" width="100%" />
</a>

<br />
<br />

<img src="assets/images/terra_logo_badge.png" alt="TERRA App Icon" width="120" />

<h1>TERRA</h1>

<p><strong>Tracking Earth Risk &amp; Real-time Alert: Android Landslide Early Warning Instrument for APHELION Node-01</strong></p>

<p>
  <a href="https://github.com/UnnamedPeople-Chin/aphelion-iot-hub/releases/tag/terra-v1.7.4">
    <img src="https://img.shields.io/badge/Release_APK-v1.7.4_(Build_13)-10B981?style=for-the-badge&logo=android&logoColor=white" alt="Release APK v1.7.4 Build 13" />
  </a>
  <a href="https://unnamedpeople-chin.github.io/aphelion-iot-hub/">
    <img src="https://img.shields.io/badge/Project_Portal-Live_Timeline-2563EB?style=for-the-badge&logo=githubpages&logoColor=white" alt="Live Project Portal" />
  </a>
  <img src="https://img.shields.io/badge/Flutter-3.47.7_(Dart_3.13)-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter 3.47.7" />
  <img src="https://img.shields.io/badge/Firebase-Realtime_DB_%2B_Auth-F59E0B?style=for-the-badge&logo=firebase&logoColor=111827" alt="Firebase Realtime Database and Auth" />
  <img src="https://img.shields.io/badge/Geo_AI-Gemini_3.5_Flash--Lite-38BDF8?style=for-the-badge&logo=googlegemini&logoColor=111827" alt="Geo AI Gemini 3.5 Flash-Lite" />
  <br />
  <img src="https://img.shields.io/badge/Tests-261%2F261_Passed_(32_Suites)-059669?style=for-the-badge&logo=checkmarx&logoColor=white" alt="261 of 261 Tests Passed" />
  <img src="https://img.shields.io/badge/Flutter_Analyze-0_Issues-059669?style=for-the-badge&logo=dart&logoColor=white" alt="Flutter Analyze 0 Issues" />
  <a href="https://www.figma.com/design/KNT6Fqa95sPCVkk8TjrYeI/APHELION-%E2%80%94-Flutter-UI--LEWS-Dashboard-?node-id=0-1&t=OntekiVigaBswWPx-1">
    <img src="https://img.shields.io/badge/UI_System-Figma-A259FF?style=for-the-badge&logo=figma&logoColor=white" alt="Figma UI Design" />
  </a>
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/License-MIT-334155?style=for-the-badge" alt="MIT License" />
  </a>
</p>

<p>
  <a href="#executive-summary">Executive Summary</a> &bull;
  <a href="#visual-previews">Visual Previews</a> &bull;
  <a href="#key-features">Key Features</a> &bull;
  <a href="#system-architecture-and-tech-stack">Architecture &amp; Stack</a> &bull;
  <a href="#project-directory-structure">Directory Structure</a> &bull;
  <a href="#getting-started-build-and-verification">Getting Started</a> &bull;
  <a href="#firebase-data-contract-and-ml-thresholds">Data Contract</a> &bull;
  <a href="#team-credits-and-related-resources">Team &amp; Credits</a>
</p>

<sub>Companion ecosystem repository for project timeline, PRD, and signed OTA APK releases: <a href="https://github.com/UnnamedPeople-Chin/aphelion-iot-hub">UnnamedPeople-Chin/aphelion-iot-hub</a>.</sub>

</div>

---

## Executive Summary

Landslide early warning nodes in steep terrain fail operators when mobile dashboards lag behind sensor updates, display stale readings as safe, or fall silent once the app leaves the foreground. **TERRA** (`com.aphelion.terra`) is the Android mobile instrument built in Flutter for **APHELION Node-01**, an ESP32 geotechnical monitoring unit measuring slope inclination and vibration (`ADXL345`), subsurface soil moisture (`Soil Moisture v1.2` with 1D K-Means zonation), and ambient air conditions (`DHT22`).

The application follows a strict safety-first contract: hazard classification (`AMAN`, `WASPADA`, `BAHAYA`) is computed solely on the ESP32 firmware and passed through `/realtime/status` without client-side recomputation. A 1-second staleness watchdog anchored to Firebase `.info/serverTimeOffset` degrades telemetry older than 10 seconds to `DATA USANG`, a native Android foreground service (`TerraMonitorService`) escalates `WASPADA` and `BAHAYA` states into full-screen lock-screen alerts even after the app is swiped from Recent Apps, and the floating **Geo** AI companion combines live sensor trends, Open-Meteo rain forecasts, and Gemini 3.5 Flash-Lite with interactive hand-drawn screen annotations. Firmware documentation, project timeline, and public OTA APK releases live in the companion hub at [UnnamedPeople-Chin/aphelion-iot-hub](https://github.com/UnnamedPeople-Chin/aphelion-iot-hub).

---

## Visual Previews

Captured from the Flutter widget test harness (`360 dp @2x`, bundled `IBMPlexSans` and `JetBrainsMono` typography) covering Carbon Obsidian Dark and Warm Field Paper Light themes:

<table>
  <tr>
    <td width="33%" align="center" valign="top">
      <b>Dashboard AMAN (Dark)</b><br /><br />
      <img src="docs/readme/screenshots/dashboard-aman-dark.png" alt="Dashboard AMAN Dark Mode with Floating Geo Mascot" width="220" style="border-radius: 12px;" /><br />
      <sub><em>Live cross-section clinometer, 2x2 sensor matrix with DHT22 readout, and floating Geo companion.</em></sub>
    </td>
    <td width="33%" align="center" valign="top">
      <b>Emergency Alarm BAHAYA</b><br /><br />
      <img src="docs/readme/screenshots/emergency-alarm-bahaya.png" alt="Emergency Alarm BAHAYA Pop-Up Dialog" width="220" style="border-radius: 12px;" /><br />
      <sub><em>High-contrast hazard alarm dialog with live tilt, moisture, actuator state, and acknowledgement guard.</em></sub>
    </td>
    <td width="33%" align="center" valign="top">
      <b>Geo AI Assistant</b><br /><br />
      <img src="docs/readme/screenshots/geo-ai-assistant.png" alt="Geo AI Chat Sheet with Forecast and Action Chips" width="220" style="border-radius: 12px;" /><br />
      <sub><em>Pull-up Gemini 3.5 chat console combining 5-minute sensor trends, rain forecast, and guided actions.</em></sub>
    </td>
  </tr>
  <tr>
    <td width="33%" align="center" valign="top">
      <b>Geo Screen Annotation</b><br /><br />
      <img src="docs/readme/screenshots/geo-screen-annotation.png" alt="Geo Hand-Drawn Screen Annotation Overlay" width="220" style="border-radius: 12px;" /><br />
      <sub><em>Interactive hand-drawn callout box and multi-step tour overlay pointing directly to UI instruments.</em></sub>
    </td>
    <td width="33%" align="center" valign="top">
      <b>Riwayat &amp; CSV Export (Light)</b><br /><br />
      <img src="docs/readme/screenshots/history-timeline-light.png" alt="Riwayat Event Timeline and CSV Export in Light Mode" width="220" style="border-radius: 12px;" /><br />
      <sub><em>Warm Field Paper event log with severity filter chips, transition triggers, and one-tap CSV export.</em></sub>
    </td>
    <td width="33%" align="center" valign="top">
      <b>Tentang 3-Tab &amp; OTA (Light)</b><br /><br />
      <img src="docs/readme/screenshots/about-settings-light.png" alt="Tentang 3-Tab Settings and OTA Updater in Light Mode" width="220" style="border-radius: 12px;" /><br />
      <sub><em>Three-tab settings hub for theme switching, OTA update checks, MIUI alarm permissions, and team dossier.</em></sub>
    </td>
  </tr>
</table>

---

## Key Features

### Live Slope Telemetry & Safety-First State Machine
- **Strict Priority Degradation**: `DashboardController` evaluates six explicit states (`koneksiTerputus > menungguData > dataUsang > bahaya / waspada / aman`) so missing, disconnected, or stale telemetry can never render as `AMAN`.
- **Server-Clock Staleness Watchdog**: A 1-second periodic timer computes data age against Firebase `.info/serverTimeOffset`, flagging telemetry older than `ThresholdConfig.dataStaleAfter` (`10 s`) as `DATA USANG` even when the Firebase stream goes silent.
- **Cross-Section Slope Clinometer & Split-Scale Seismograph**: `TerraSlopeClinometer` animates slope inclination, crack lines, and soil saturation levels alongside a 2-column sensor matrix (`DashboardMetricGrid` for Roll, Pitch, Soil Moisture, Vibration, and integrated DHT22 air strip) and a 5-minute `DashboardTrendChart` holding up to `1,200` points at 2 Hz.
- **Fault Isolation**: Hardware sensor faults (`sensor_fault`) surface dedicated diagnostics on the hero card while preventing false green status indicators.

### Native Android Background Monitoring & Full-Screen Alarms
- **Foreground Telemetry Service**: `TerraMonitorService` (Kotlin) maintains a persistent Firebase RTDB listener (`terra_monitor_service_v1`) when TERRA is closed from Recent Apps, backed by `TerraMonitorRestartReceiver` for device boot (`BOOT_COMPLETED`, `LOCKED_BOOT_COMPLETED`) and package update (`MY_PACKAGE_REPLACED`) recovery.
- **Out-of-App Full-Screen Escalation (`WASPADA` & `BAHAYA`)**: `TerraEmergencyActivity` and `TerraEmergencyOverlay` wake the screen over the lock screen and other apps with amber (`WASPADA`) or crimson (`BAHAYA`) hazard panels, single-instance siren playback (`AudioPlayerAlarmSoundGateway`), and continuous vibration.
- **5-Second Alarm Test & MIUI Auto-Check**: `AboutScreen` includes an `AlarmManager`-scheduled 5-second background pop-up test (`ACTION_TEST_EMERGENCY_ALARM`) and automatic detection of Xiaomi/MIUI Autostart, Background Pop-up, and Lock Screen Display permissions with per-permission checkmarks and auto-hide once ready.
- **Cold-Start vs Transition Tracking**: `StatusAlertTracker` suppresses redundant tray notifications on initial connect while immediately raising in-app alarm modals if the node is already in `WASPADA` or `BAHAYA`.

### Floating Geo AI Companion, Weather Forecast & Screen Annotations
- **Gemini 3.5 Flash-Lite with Full Context**: `GeminiTerraAiGateway` connects to `gemini-3.5-flash-lite` via `x-goog-api-key` (or authenticated Bearer token when `TERRA_AI_PROXY_URL` is configured), sending a 10-turn conversation window, `[PENGGUNA AKTIF]` account identity, `TerraProjectInfo` team metadata, and conditional sensor/trend snapshots.
- **Offline Local Advisor & Draft Recovery**: When offline or without an API key, `TerraLocalAdvisor` computes live status diagnostics, 24-hour history summaries, ML threshold explanations, and evacuation guidance locally; `SharedPreferencesAiDraftStorage` preserves unsent chat drafts for 24 hours while filtering out sensitive tokens.
- **Open-Meteo Rain Risk Integration**: `OpenMeteoWeatherGateway` fetches 6-hour and 24-hour precipitation forecasts using coarse device location (`com.aphelion.terra/device_location`) with automatic Semarang fallback coordinates and 30-minute caching.
- **Living WebP Mascot & Multi-Step Screen Annotations**: `GeoFloatingDock` renders a frameless animated WebP mascot (`geo_aman.webp`, `geo_waspada.webp`, `geo_bahaya.webp`, `geo_idle.webp`) with a 4-beat pull-open chat transition (`_GeoPullChatRoute`). Parsed `[ACTION:...]` tags trigger `GeoAnnotationOverlay` to switch tabs/sub-tabs and draw hand-drawn highlights sequentially across 11 UI targets.

### Event History, Dual Themes & Signed OTA Updates
- **Stratigraphic History Log & Native CSV Export**: `HistoryScreen` streams `/history`, filters by `AMAN` / `WASPADA` / `BAHAYA`, and exports filtered records via `HistoryCsvExporter` and `FileProvider` through `com.aphelion.terra/file_share`.
- **WCAG AA Dual Palette & Reduced-Motion Compliance**: Carbon Obsidian Dark (`#0B0D0E`) and Warm Field Paper Light (`#F4F2EC`) palettes are verified at `>= 4.83:1` contrast across 32 color pairs (`DESIGN.md`), using bundled `IBMPlexSans` + `JetBrainsMono` fonts, a single-controller `TerraShimmerScope` skeleton, and full `MediaQuery.disableAnimationsOf` bypass.
- **In-App OTA Updater**: `AndroidAppUpdateGateway` polls Firebase RTDB `/app_update` (`build_number > installedBuild`), enforces HTTPS URLs, verifies ZIP/APK magic bytes (`0x50 0x4B`) and SHA-256 checksums, and launches Android package installer via `com.aphelion.terra/app_updater`.

---

## System Architecture and Tech Stack

```mermaid
flowchart LR
  ESP32["ESP32 Node-01 (ADXL345, Soil v1.2, DHT22)"] -->|"HTTPS REST ~2 Hz (/realtime, /history)"| RTDB["Firebase Realtime Database (asia-southeast1)"]
  RTDB -->|"Stream + .info/serverTimeOffset"| FLUTTER["TERRA Flutter App (Riverpod 3.5)"]
  RTDB -->|"Native Foreground Listener"| BG["TerraMonitorService (Kotlin Android)"]
  BG -->|"WASPADA / BAHAYA"| ALARM["TerraEmergencyActivity & Overlay"]
  FLUTTER -->|"MethodChannels (4)"| NATIVE["MainActivity (Updater, Share, Location, Monitor)"]
  FLUTTER -->|"x-goog-api-key / Proxy Bearer"| GEMINI["Gemini 3.5 Flash-Lite API"]
  FLUTTER -->|"Coarse Location"| METEO["Open-Meteo Weather API"]
  RTDB -->|"/app_update metadata"| OTA["AndroidAppUpdateGateway (SHA-256 + FileProvider)"]
  HUB["aphelion-iot-hub (GitHub Releases APK)"] -->|"HTTPS Download"| OTA
```

| Layer | Technology | Purpose |
| :--- | :--- | :--- |
| **Mobile UI & State** | Flutter `3.47.7` (Dart `^3.13.5`), `flutter_riverpod ^3.5.0` | Cross-section clinometer, split-scale charts, persistent 3-tab shell, floating Geo overlay |
| **Authentication** | `firebase_auth ^7.1.0`, `google_sign_in ^7.2.0` | Google Sign-In gating with mock auth repository for offline tests |
| **Real-Time Telemetry** | `firebase_database ^13.1.0`, `firebase_core ^5.2.0` | `/realtime` stream, `/history` event log, `.info/connected`, `.info/serverTimeOffset`, `/app_update` |
| **Native Android Layer** | Kotlin (JVM 17), `compileSdk 37`, `androidx.core 1.19.0`, Firebase BoM `35.2.0` | Foreground monitor service, lock-screen emergency activity & overlay, MIUI checks, OTA installer, CSV share |
| **Alerts & Audio** | `flutter_local_notifications ^23.0.4`, `audioplayers ^6.8.1`, `shared_preferences ^2.5.6` | High-priority notification channels, looped alert sirens, persisted theme/sound/draft preferences |
| **AI & Weather** | Gemini REST API (`gemini-3.5-flash-lite`), Open-Meteo Forecast API | Contextual slope & team assistant with offline `TerraLocalAdvisor` fallback and 6h/24h rain risk |
| **Typography & Assets** | Bundled `IBMPlexSans`, `JetBrainsMono`, animated transparent WebP | Zero runtime font fetches; tabular numerals for jitter-free sensor readouts |
| **Design & Quality Assurance** | Figma (`DESIGN.md`), GitHub Actions CI, `flutter analyze`, `flutter_test` | **261/261 unit & widget tests passing across 32 suites**, **0 analyzer issues**, automated `360 dp @2x` PR UI previews |

---

## Project Directory Structure

```text
terra-app/
├── .github/
│   ├── pull_request_template.md         # PR checklist and visual QA notes
│   └── workflows/ci.yml                 # Analyze, 261-test suite, UI preview render, Android debug build
├── android/app/src/main/kotlin/com/aphelion/terra/
│   ├── MainActivity.kt                  # 4 MethodChannels (monitor, updater, file share, coarse location)
│   ├── TerraMonitorService.kt           # Persistent foreground RTDB listener & notification channels
│   ├── TerraEmergencyActivity.kt        # Full-screen lock-screen WASPADA/BAHAYA emergency activity
│   ├── TerraEmergencyOverlay.kt         # System overlay alert window above other apps
│   └── TerraMonitorRestartReceiver.kt   # Boot, package-replace, and 5-second AlarmManager test receiver
├── assets/
│   ├── animations/                      # 4 transparent animated WebP states for Geo mascot
│   ├── audio/                           # alert_waspada.wav and alert_bahaya.wav siren loops
│   ├── fonts/                           # Bundled IBMPlexSans & JetBrainsMono weights
│   ├── icons/                           # Google brand mark
│   └── images/                          # TERRA badge/logo and static Geo fallback sprites
├── docs/
│   ├── design/                          # Exported Figma design references (Light & Dark)
│   ├── readme/
│   │   ├── hero-banner.svg              # Pure CSS/SMIL animated SVG hero banner
│   │   └── screenshots/                 # 6 verified 360dp @2x mobile screenshots
│   ├── rtdb_seed.json                   # Firebase Realtime Database schema contract
│   └── tech-spec.md                     # Technical specification and parsing rules
├── lib/
│   ├── app.dart                         # Root MaterialApp, adaptive text scaling, splash gate
│   ├── main.dart                        # Firebase initialization and provider overrides
│   ├── core/
│   │   ├── bootstrap/                   # App bootstrapper and smooth splash transition gate
│   │   ├── config/                      # AppConfig (--dart-define), SensorLabels, ThresholdConfig
│   │   ├── motion/                      # Reduced-motion aware curves and durations
│   │   ├── theme/                       # Carbon Obsidian / Warm Field Paper tokens & ThemeModeProvider
│   │   ├── utils/                       # Indonesian tabular number, angle, duration formatters
│   │   └── widgets/                     # Single-controller TerraShimmerScope, topo painter, user avatar
│   └── features/
│       ├── about/                       # 3-tab Tentang screen, changelog, TerraProjectInfo dossier
│       ├── ai_agent/                    # Gemini 3.5 gateway, local advisor, Open-Meteo, Geo mascot & annotations
│       ├── auth/                        # Google Sign-In, Firebase/Mock auth repositories, Login UI
│       ├── dashboard/                   # Slope clinometer hero, 2x2 sensor grid, 5m seismograph, stale watchdog
│       ├── history/                     # Event history stream, severity filter, CSV exporter
│       ├── notifications/               # Alert tracker, siren audio gateway, readiness & alarm dialogs
│       ├── shell/                       # Persistent 3-tab MainShell hosting Floating Geo & overlays
│       └── updater/                     # Firebase /app_update OTA controller, SHA-256 verification & modal
├── test/                                # 32 unit & widget test suites (261 tests total)
├── tool/ui_preview_test.dart            # Automated 360dp @2x multi-state golden screenshot renderer
├── DESIGN.md                            # Full design token and WCAG AA contrast specification
├── LICENSE                              # MIT License
└── pubspec.yaml                         # Package manifest (v1.7.4+13)
```

---

## Getting Started, Build and Verification

### Prerequisites
- **Flutter SDK**: `3.47.7` (stable) with **Dart SDK** `^3.13.5`
- **Java Development Kit**: JDK 17 (required by Android Gradle Plugin & Kotlin JVM 17 target)
- **Android SDK**: Platform API `37` (`compileSdk = 37`) with an Android device (USB debugging) or Google Play emulator

### Option A: Offline Mock Mode (No Firebase Required)
Runs immediately with simulated telemetry scenarios (`AMAN`, `WASPADA`, `BAHAYA`, `DATA USANG`, `OFFLINE`), mock Google auth, and local Geo advisor:

```bash
git clone https://github.com/kfknfs/terra-app.git
cd terra-app
flutter pub get
flutter run --dart-define=USE_MOCK=true
```

### Option B: Live Firebase & Gemini AI Mode
1. Obtain `google-services.json` for Firebase project `terra-aphelion-iot` (excluded from Git for security) and place it at `android/app/google-services.json`.
2. Register your debug keystore SHA-1 in Firebase Console for Google Sign-In:
   ```bash
   cd android && ./gradlew signingReport
   ```
3. Run against live ESP32 Node-01 telemetry (supply either a direct Gemini API key or an authenticated proxy URL):
   ```bash
   flutter run \
     --dart-define=GEMINI_API_KEY=YOUR_GEMINI_API_KEY \
     --dart-define=GEMINI_MODEL=gemini-3.5-flash-lite
   ```
   *(For deployments that keep API keys off-device, pass `--dart-define=TERRA_AI_PROXY_URL=https://your-proxy.example.com/ai` instead; the app automatically attaches the active Firebase Auth Bearer token.)*

### Verification & Release APK Build
Note: Release builds always disable mock mode (`AppConfig.useMock` forces Firebase when `kReleaseMode` is true).

```bash
# Static analysis (expected: No issues found!)
flutter analyze

# Full unit & widget regression suite (expected: 261/261 passed across 32 suites)
flutter test --reporter expanded

# Production Android Release APK
flutter build apk --release \
  --dart-define=GEMINI_API_KEY=YOUR_GEMINI_API_KEY \
  --dart-define=GEMINI_MODEL=gemini-3.5-flash-lite
```

### Direct Release Download (OTA Verified)

| Release | Build | File Size | SHA-256 Checksum | Download |
| :--- | :---: | :---: | :--- | :--- |
| **TERRA v1.7.4** | `13` | `62.30 MiB` (`65,330,148 B`) | `e6f96c43e23d162a2c6a90b897b56956c8ec0b0b08b016d5fbf61c649816d5a4` | [Download APK](https://github.com/UnnamedPeople-Chin/aphelion-iot-hub/releases/download/terra-v1.7.4/terra-v1.7.4-release.apk) &bull; [Release Notes](https://github.com/UnnamedPeople-Chin/aphelion-iot-hub/releases/tag/terra-v1.7.4) |

---

## Firebase Data Contract and ML Thresholds

### Realtime Database Paths (`terra-aphelion-iot`)

| RTDB Path | Producer / Access | Key Fields & Contract |
| :--- | :--- | :--- |
| `/realtime` | ESP32 Node-01 (`~2 Hz`) | `status` (`AMAN`/`WASPADA`/`BAHAYA`), `roll`, `pitch`, `tilt_3d`, `tilt_med_2s`, `moisture`, `soil_raw_adc`, `soil_zone`, `vibration`, `vibration_delta`, `air_temp`, `air_humidity`, `led_blue`, `led_yellow`, `led_red`, `buzzer_active`, `sensor_fault`, `timestamp` |
| `/history/{pushId}` | ESP32 append-only on status transitions | `status_lama`, `status_baru`, `pemicu`, `roll`, `pitch`, `moisture`, `vibration`, `timestamp` (indexed on `timestamp`) |
| `/app_update` | Release pipeline (read-only for authenticated users) | `latest_version`, `build_number`, `min_supported_build`, `mandatory`, `apk_url`, `sha256`, `file_size_bytes`, `release_notes` |

### Calibrated ESP32 ML Reference Thresholds (`ThresholdConfig`)
These values mirror the production ESP32 firmware calibration (`aphelion_ml_thresholds.h`, 10 aquarium calibration sessions) and are used strictly for visual markers and Geo education, never to override `/realtime/status`:

| Parameter | Visual / Firmware Reference |
| :--- | :--- |
| **Slope Inclination (`tilt_med_2s`, 2 s median)** | `WASPADA >= 3.0°` &bull; `BAHAYA (BASAH) >= 14.0°` &bull; `BAHAYA (LEMBAP/KERING) >= 16.0°` &bull; Hysteresis `1.0°` |
| **Soil Moisture (1D K-Means, 12-bit ADC)** | `BASAH < 1809 ADC` (`>= 69.4%`) &bull; `LEMBAP 1809..3368 ADC` (`22.0%..69.4%`) &bull; `KERING >= 3369 ADC` (`< 22.0%`) |
| **Vibration & Staleness Guards** | Vibration event `> 0.1 g` (scale `0..0.5 g`) &bull; Stale threshold `> 10 s` &bull; Trend window `5 min` (`1,200 pts` max) |
| **Native Android MethodChannels** | `com.aphelion.terra/background_monitor`, `/app_updater`, `/file_share`, `/device_location` |

---

## Team, Credits and Related Resources

Developed by **Kelompok Aphelion**, Class **IK-2B**, D3 Teknik Informatika, Jurusan Teknik Elektro, **Politeknik Negeri Semarang (POLINES)** for the Semester 3 Internet of Things practical course.

### Development Team (Kelompok Aphelion · IK-2B)

| Member | NIM | Role | Profile |
| :--- | :---: | :--- | :--- |
| **Jizdan Yuflikh Rachmat** | `3.34.25.1.12` | Team Lead, ESP32 Firmware & Cloud Backend | [@UnnamedPeople-Chin](https://github.com/UnnamedPeople-Chin) |
| **Kafka Nafisa** | `3.34.25.1.13` | Flutter Mobile App & Liaison | [@kfknfs](https://github.com/kfknfs) |
| **Haqqi Raya Syachputra** | `3.34.25.1.11` | Hardware Specialist & Liaison | Kelompok Aphelion |
| **Anisa Aulia** | `3.34.25.1.04` | Geotechnical Logic & QA | Kelompok Aphelion |
| **Nazriel Farras K.P.S** | `3.34.25.1.20` | Mechanical Enclosure & Media | Kelompok Aphelion |
| **Raffael Deannova I.F** | `3.34.25.1.22` | QoS Testing & Machine Learning | Kelompok Aphelion |

**Course Lecturer**: Liliek Triyono, S.T., M.Kom. (D3 Teknik Informatika, Politeknik Negeri Semarang)

### Primary Scientific Reference
> Amirthavarshini, R., Shamil, A. I. M., Raaj, P. S. A., & Kanimozhi, G. (2026). *Harnessing LoRa for real-time landslide monitoring and early alerts in Kerala's terrain*. **Geoscience Frontiers**, 17, 102242. DOI: `10.1016/j.gsf.2025.102242` (Scopus Q1, Open Access).

### Related Resources
- **Mobile App Repository**: [github.com/kfknfs/terra-app](https://github.com/kfknfs/terra-app)
- **APHELION IoT Hub & OTA Releases**: [github.com/UnnamedPeople-Chin/aphelion-iot-hub](https://github.com/UnnamedPeople-Chin/aphelion-iot-hub)
- **Live Project Timeline Portal**: [unnamedpeople-chin.github.io/aphelion-iot-hub](https://unnamedpeople-chin.github.io/aphelion-iot-hub/)
- **Figma UI Design System**: [APHELION Flutter UI (LEWS Dashboard)](https://www.figma.com/design/KNT6Fqa95sPCVkk8TjrYeI/APHELION-%E2%80%94-Flutter-UI--LEWS-Dashboard-?node-id=0-1&t=OntekiVigaBswWPx-1)
- **Local Specifications**: [`DESIGN.md`](DESIGN.md) &bull; [`docs/tech-spec.md`](docs/tech-spec.md) &bull; [`docs/rtdb_seed.json`](docs/rtdb_seed.json)
- **License**: Released under the [MIT License](LICENSE).
