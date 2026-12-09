import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../domain/alarm_sound_gateway.dart';

/// Implementasi [AlarmSoundGateway] berbasis paket `audioplayers`.
///
/// Dua [AudioPlayer] terpisah dipakai agar suara WASPADA sekali-putar tidak
/// menghentikan loop BAHAYA dan sebaliknya. Semua pemanggilan plugin dibungkus
/// `try/catch`: kegagalan audio hanya dicatat, tidak pernah membuat app crash.
class AudioPlayerAlarmSoundGateway implements AlarmSoundGateway {
  AudioPlayerAlarmSoundGateway({
    AudioPlayer? waspadaPlayer,
    AudioPlayer? bahayaPlayer,
  }) : _waspadaPlayer = waspadaPlayer ?? AudioPlayer(),
       _bahayaPlayer = bahayaPlayer ?? AudioPlayer();

  /// Path relatif terhadap folder `assets/` (audioplayers menambah prefiks
  /// `assets/` secara otomatis).
  static const String waspadaAssetPath = 'audio/alert_waspada.wav';
  static const String bahayaAssetPath = 'audio/alert_bahaya.wav';

  /// WASPADA mengikuti jalur notifikasi/media bawaan perangkat sehingga ikut
  /// volume media serta mode Hening/Getar pengguna.
  static final AudioContext _waspadaContext = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.notification,
      audioFocus: AndroidAudioFocus.gain,
    ),
  );

  /// BAHAYA memakai jalur alarm (`USAGE_ALARM`) agar tetap terdengar walau
  /// perangkat berada dalam mode Silent/Getar.
  static final AudioContext _bahayaContext = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.alarm,
      audioFocus: AndroidAudioFocus.gain,
    ),
  );

  final AudioPlayer _waspadaPlayer;
  final AudioPlayer _bahayaPlayer;

  bool _bahayaLoopActive = false;
  bool _disposed = false;

  @override
  Future<void> playWaspada() async {
    if (_disposed) {
      return;
    }
    try {
      // Hentikan suara yang sedang berjalan lebih dulu agar tidak menumpuk.
      await _stopBahayaInternal();
      await _waspadaPlayer.stop();
      await _waspadaPlayer.setReleaseMode(ReleaseMode.stop);
      await _waspadaPlayer.play(
        AssetSource(waspadaAssetPath),
        ctx: _waspadaContext,
      );
    } on Object catch (error) {
      debugPrint('TERRA: gagal memutar suara WASPADA: $error');
    }
  }

  @override
  Future<void> startBahayaLoop() async {
    // Idempoten: jangan buat pemutar/tumpukan baru bila loop sudah berjalan.
    if (_disposed || _bahayaLoopActive) {
      return;
    }
    try {
      await _waspadaPlayer.stop();
      await _bahayaPlayer.setReleaseMode(ReleaseMode.loop);
      await _bahayaPlayer.play(
        AssetSource(bahayaAssetPath),
        ctx: _bahayaContext,
      );
      _bahayaLoopActive = true;
    } on Object catch (error) {
      debugPrint('TERRA: gagal memutar loop suara BAHAYA: $error');
    }
  }

  @override
  Future<void> stop() async {
    await _stopBahayaInternal();
    await _stopWaspadaInternal();
  }

  Future<void> _stopBahayaInternal() async {
    final wasActive = _bahayaLoopActive;
    _bahayaLoopActive = false;
    if (!wasActive) {
      return;
    }
    try {
      await _bahayaPlayer.stop();
    } on Object catch (error) {
      debugPrint('TERRA: gagal menghentikan suara BAHAYA: $error');
    }
  }

  Future<void> _stopWaspadaInternal() async {
    try {
      await _waspadaPlayer.stop();
    } on Object catch (error) {
      debugPrint('TERRA: gagal menghentikan suara WASPADA: $error');
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _bahayaLoopActive = false;
    try {
      await _waspadaPlayer.dispose();
    } on Object catch (error) {
      debugPrint('TERRA: gagal dispose pemutar suara WASPADA: $error');
    }
    try {
      await _bahayaPlayer.dispose();
    } on Object catch (error) {
      debugPrint('TERRA: gagal dispose pemutar suara BAHAYA: $error');
    }
  }
}
