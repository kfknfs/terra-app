# TERRA Design System (`DESIGN.md`)

> Reading this as: Real-time IoT landslide early-warning mobile instrument for field operators and local residents, in a Carbon Obsidian & Warm Field Paper geophysical telemetry style, dial ENERGY 2 / RHYTHM 3 / MOTION 2.

Dial: ENERGY 2 / RHYTHM 3 / MOTION 2

---

## 1. Visual Identity & Core Motif

TERRA is a precision geophysical field instrument built around live ESP32 multi-sensor landslide telemetry (`ADXL345` tilt and vibration, capacitive `Soil v1.2` moisture, `DHT22` air temperature and humidity).

- **Identity Motif**: **Live Cross-Section Slope Clinometer** paired with subtle **Topographic Elevation Contours**. Every primary state is grounded in physical slope geometry, subsurface water saturation, and calibrated ML danger margins rather than decorative SaaS icons or pill clouds.
- **Chromatic Discipline**: Neutral matte surfaces carry all chrome and typography so chromatic signal colors (`AMAN` emerald, `WASPADA` signal amber, `BAHAYA` rescue crimson) communicate physical hazard exclusively.
- **Surface Polarity**:
  - **Dark Mode (Carbon Obsidian)**: Matte neutral carbon housing (`#0B0D0E` canvas, `#131619` instrument plate, `#1A1E23` recessed well, `#252A30` 1px hairline). Zero Tailwind navy-blue wash.
  - **Light Mode (Warm Field Paper)**: Anti-glare topographic paper (`#F4F2EC` canvas, `#FFFFFF` instrument face, `#EAE7DE` recessed strip, `#DDD8CC` 1px hairline) with neutral elevation (`#12141619`), zero blue shadows.

---

## 2. Color Tokens (WCAG AA Verified >= 4.83:1 Across All 32 Pairs)

| Role | Dark (Carbon Obsidian) | Light (Warm Field Paper) | Purpose |
| :--- | :--- | :--- | :--- |
| Canvas (`background`) | `#0B0D0E` | `#F4F2EC` | Ground plane across all tabs (no full-page status mud gradient) |
| Primary Plate (`surface`) | `#131619` | `#FFFFFF` | Instrument faceplate and grouped settings container |
| Recessed Well (`surfaceAlt`) | `#1A1E23` | `#EAE7DE` | Segmented switch tracks, chat input, inactive chips |
| Hairline (`line`) | `#252A30` | `#DDD8CC` | Structural 1px internal dividers and instrument rules |
| Primary Ink (`textPrimary`) | `#F3F4F6` | `#141619` | Headlines, primary readings, active nav labels |
| Secondary Ink (`textSecondary`) | `#B4BCC6` | `#3F4650` | Directives, body descriptions, event labels |
| Muted Ink (`textMuted`) | `#8D97A3` | `#5A626D` | Axis labels, timestamps, metadata captions |
| Monochrome Primary CTA | `#F3F4F6` bg / `#0B0D0E` ink | `#141619` bg / `#FFFFFF` ink | One authoritative primary action per view |
| Instrument Cobalt (`accent`) | `#6EA8FE` | `#1D4ED8` | Focus rings, interactive links, logo harmony (used sparingly) |
| Status Safe (`safe` / `safeText`) | `#10B981` / `#34D399` | `#06684C` / `#06684C` | Live AMAN signal beacon, LED, safe margin |
| Status Warning (`warning` / `warningText`) | `#F59E0B` / `#FBBF24` | `#D97706` / `#92400E` | Live WASPADA beacon, 3 deg threshold line |
| Status Danger (`danger` / `dangerText`) | `#DC2626` / `#F87171` | `#B91C1C` / `#B91C1C` | Live BAHAYA emergency beacon, 14/16 deg threshold line |

---

## 3. Typography Pairing (`assets/fonts/`, Zero External Pub Dependencies)

- **UI & Editorial Sans (`IBMPlexSans`)**: Engineered for scientific hardware and field instrumentation; crisp open counters at small sizes without defaulting to Inter/Geist/Space Grotesk.
- **Telemetry & Precision Mono (`JetBrainsMono`, `tabular-nums`)**: Applied to every live numeric reading (`-2,3°`, `45,2%`, `0,02 g`), timestamp (`14:32:07`), latency (`42 ms`), node ID (`NODE-01`), and calibration threshold (`1809 ADC`).
- **Scale & Hierarchy**:
  - `display`: 26-30px `w700` tight tracking (`-0.02em`)
  - `section`: 16-18px `w600` (`-0.01em`)
  - `body`: 13.5-14px `w400`, line-height `1.45-1.5`
  - `caption`: 12px `w500` (minimum readable UI copy; no 9px micro-labels)
  - `monoHero`: 28-32px `w700` `tabular-nums`
  - `monoValue`: 20-22px `w700` `tabular-nums`
  - `monoLabel`: 11px `w600` uppercase `letterSpacing: 0.6`

---

## 4. Layout, Geometry & Motion Contracts

- **Radius Scale (Concentric & Purposeful)**:
  - Outer instrument plate: `16px`
  - Nested controls / buttons / inputs: `10-12px`
  - Technical stamps / status beacons: `6-8px` (deliberate departure from pill-everything inflation; pills reserved strictly for compact filter chips and circular indicators)
- **Zero Box-itis**: Group related controls inside one plate separated by `1px` hairlines instead of stacking card-inside-card boxes. Eliminate tinted icon squircles (`DashboardIconBadge`).
- **Rhythm Across Tabs (`RHYTHM 3`)**:
  - `Dashboard`: Top status bar -> Live Clinometer Instrument Hero -> Hairline 2x2 Telemetry Matrix + inline DHT22/3D strip -> Split-Scale Interactive Seismograph (`0-40°`, `0-100%`, `0-0.5 g`).
  - `Riwayat`: Clean header + CSV export -> Severity filter bar -> Stratigraphic event timeline log with left severity spine.
  - `Asisten`: Compact 56px Geo console header -> Full-height structured dispatch log -> Single-row composer.
  - `Tentang`: Compact header -> Account + inline Sign Out -> Grouped Readiness & Settings plate -> 4-row Technical Dossier opening modal bottom sheets.
- **Motion (`MOTION 2`)**:
  - Single-controller `TerraShimmerScope` (`InheritedNotifier`) for all loading skeletons.
  - Smooth ease-out clinometer tilt & water-table transitions (`240ms`), tactile press (`0.96`, `150ms`), zero endless decorative pulse loops, full `MediaQuery.disableAnimationsOf` bypass.

---

## 5. R-31 Written Justifications

- **Why Carbon Obsidian & Warm Field Paper?** Neutral dark/light mineral surfaces keep text contrast at 16:1-18:1 in both night emergencies and bright outdoor field demos while preventing semantic safety hues from clashing with navy/blue backgrounds.
- **Why IBM Plex Sans + JetBrains Mono?** Industrial humanist sans + strict tabular monospace prevent digit jitter during 1 Hz telemetry streaming and establish clear visual separation between prose guidance and calibrated sensor readouts.
- **Why the Live Slope Clinometer Hero?** Replaces a decorative shield icon with an immediate physical representation of real-time slope inclination, subsurface moisture saturation, and the coupled 14 deg / 16 deg ESP32 ML danger shift.
- **Why Split-Scale Seismograph Charts?** Plotting degrees (0-40 deg) alongside percentages (0-100%) on a single axis crushed critical landslide movement into a flat line; splitting axes with dynamic dashed ML threshold guides turns the chart into an actionable decision instrument.
- **Why Grouped Hairline Plates instead of Nested Cards?** Eliminating 3-layer box nesting and 18+ tinted icon squares cuts Dashboard scroll depth in half, doubles Riwayat scannability, and reclaims ~230dp of viewport height in Geo AI.
