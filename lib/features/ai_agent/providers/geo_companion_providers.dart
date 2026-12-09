import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/geo_actions.dart';
import '../domain/geo_motion_spec.dart';

/// Posisi terakhir Geo yang melayang, disimpan agar tidak berpindah sendiri.
class GeoDockPlacement {
  const GeoDockPlacement({
    this.dockRight = true,
    this.yFraction = 0.62,
    this.tucked = false,
  });

  final bool dockRight;

  /// Posisi vertikal sebagai bagian tinggi area aman (0 atas, 1 bawah).
  final double yFraction;
  final bool tucked;

  GeoDockPlacement copyWith({bool? dockRight, double? yFraction, bool? tucked}) {
    return GeoDockPlacement(
      dockRight: dockRight ?? this.dockRight,
      yFraction: (yFraction ?? this.yFraction).clamp(0.0, 1.0),
      tucked: tucked ?? this.tucked,
    );
  }
}

abstract interface class GeoDockStorage {
  GeoDockPlacement read();

  Future<void> write(GeoDockPlacement placement);
}

class InMemoryGeoDockStorage implements GeoDockStorage {
  GeoDockPlacement _placement = const GeoDockPlacement();

  @override
  GeoDockPlacement read() => _placement;

  @override
  Future<void> write(GeoDockPlacement placement) async {
    _placement = placement;
  }
}

const String geoDockRightKey = 'terra.geo_dock_right';
const String geoDockYKey = 'terra.geo_dock_y';
const String geoDockTuckedKey = 'terra.geo_dock_tucked';

class SharedPreferencesGeoDockStorage implements GeoDockStorage {
  SharedPreferencesGeoDockStorage(this._preferences);

  final SharedPreferences _preferences;

  @override
  GeoDockPlacement read() {
    return GeoDockPlacement(
      dockRight: _preferences.getBool(geoDockRightKey) ?? true,
      yFraction: (_preferences.getDouble(geoDockYKey) ?? 0.62).clamp(0.0, 1.0),
      tucked: _preferences.getBool(geoDockTuckedKey) ?? false,
    );
  }

  @override
  Future<void> write(GeoDockPlacement placement) async {
    await _preferences.setBool(geoDockRightKey, placement.dockRight);
    await _preferences.setDouble(geoDockYKey, placement.yFraction);
    await _preferences.setBool(geoDockTuckedKey, placement.tucked);
  }
}

final geoDockStorageProvider = Provider<GeoDockStorage>((ref) {
  return InMemoryGeoDockStorage();
});

/// Kunci layar untuk elemen yang bisa ditunjuk Geo. Dibuat per
/// `ProviderScope`, bukan statis, supaya aman dipakai berulang di test.
final geoSpotlightRegistryProvider = Provider<Map<GeoTargetId, GlobalKey>>((
  ref,
) {
  return <GeoTargetId, GlobalKey>{
    for (final id in GeoTargetId.values)
      id: GlobalKey(debugLabel: 'geo-target-${id.wireName}'),
  };
});

/// Sesi pemanduan: satu aksi tunggal atau tur beberapa langkah.
class GeoGuideSession {
  const GeoGuideSession({required this.steps, this.index = 0});

  final List<GeoAction> steps;
  final int index;

  GeoAction get current => steps[index];
  bool get isTour => steps.length > 1;
  bool get isLast => index >= steps.length - 1;

  GeoGuideSession advance() => GeoGuideSession(steps: steps, index: index + 1);
}

class GeoCompanionState {
  const GeoCompanionState({
    this.placement = const GeoDockPlacement(),
    this.mood = GeoCompanionMood.idle,
    this.isChatOpen = false,
    this.isMenuOpen = false,
    this.guide,
    this.whisperText,
  });

  final GeoDockPlacement placement;
  final GeoCompanionMood mood;
  final bool isChatOpen;
  final bool isMenuOpen;
  final GeoGuideSession? guide;
  final String? whisperText;

  GeoCompanionState copyWith({
    GeoDockPlacement? placement,
    GeoCompanionMood? mood,
    bool? isChatOpen,
    bool? isMenuOpen,
    GeoGuideSession? guide,
    bool clearGuide = false,
    String? whisperText,
    bool clearWhisper = false,
  }) {
    return GeoCompanionState(
      placement: placement ?? this.placement,
      mood: mood ?? this.mood,
      isChatOpen: isChatOpen ?? this.isChatOpen,
      isMenuOpen: isMenuOpen ?? this.isMenuOpen,
      guide: clearGuide ? null : (guide ?? this.guide),
      whisperText: clearWhisper ? null : (whisperText ?? this.whisperText),
    );
  }
}

final geoCompanionControllerProvider =
    NotifierProvider<GeoCompanionController, GeoCompanionState>(
      GeoCompanionController.new,
    );

class GeoCompanionController extends Notifier<GeoCompanionState> {
  Timer? _whisperTimer;
  bool _disposed = false;

  @override
  GeoCompanionState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _whisperTimer?.cancel();
    });
    return GeoCompanionState(placement: ref.read(geoDockStorageProvider).read());
  }

  void _persist() {
    unawaited(ref.read(geoDockStorageProvider).write(state.placement));
  }

  void moveDock({required bool dockRight, required double yFraction}) {
    state = state.copyWith(
      placement: state.placement.copyWith(
        dockRight: dockRight,
        yFraction: yFraction,
        tucked: false,
      ),
    );
    _persist();
  }

  void setTucked(bool tucked) {
    if (state.placement.tucked == tucked) {
      return;
    }
    state = state.copyWith(placement: state.placement.copyWith(tucked: tucked));
    _persist();
  }

  void setMood(GeoCompanionMood mood) {
    if (state.mood != mood) {
      state = state.copyWith(mood: mood);
    }
  }

  void setChatOpen(bool open) {
    if (state.isChatOpen == open) {
      return;
    }
    state = state.copyWith(isChatOpen: open, isMenuOpen: false);
  }

  void setMenuOpen(bool open) {
    if (state.isMenuOpen != open) {
      state = state.copyWith(isMenuOpen: open);
    }
  }

  void startGuide(List<GeoAction> steps) {
    if (steps.isEmpty) {
      return;
    }
    state = state.copyWith(
      guide: GeoGuideSession(steps: List.unmodifiable(steps)),
      mood: GeoCompanionMood.guiding,
      isMenuOpen: false,
      isChatOpen: false,
      clearWhisper: true,
    );
  }

  void nextGuideStep() {
    final guide = state.guide;
    if (guide == null) {
      return;
    }
    if (guide.isLast) {
      dismissGuide();
      return;
    }
    state = state.copyWith(guide: guide.advance());
  }

  void dismissGuide() {
    if (state.guide == null) {
      return;
    }
    state = state.copyWith(clearGuide: true, mood: GeoCompanionMood.idle);
  }

  /// Bisikan singkat di samping Geo yang hilang sendiri.
  void whisper(String text, {Duration? duration}) {
    _whisperTimer?.cancel();
    state = state.copyWith(whisperText: text);
    _whisperTimer = Timer(duration ?? GeoMotionSpec.whisperDuration, () {
      if (!_disposed) {
        clearWhisper();
      }
    });
  }

  void clearWhisper() {
    _whisperTimer?.cancel();
    if (state.whisperText != null) {
      state = state.copyWith(clearWhisper: true);
    }
  }

  /// Dipakai saat alarm darurat: semua yang menutupi layar dibersihkan.
  void dismissAllForEmergency() {
    _whisperTimer?.cancel();
    state = state.copyWith(
      clearGuide: true,
      clearWhisper: true,
      isMenuOpen: false,
    );
  }
}
