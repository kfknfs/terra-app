import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kunci penyimpanan draf pesan Asisten AI di [SharedPreferences].
const String aiDraftPreferenceKey = 'terra.ai_agent_draft';

/// Masa berlaku maksimum draf lokal sebelum kedaluwarsa otomatis.
const Duration aiDraftTtl = Duration(hours: 24);

/// Pola kata atau token sensitif yang dilarang keras disimpan ke draf lokal.
final List<RegExp> _sensitiveDraftPatterns = [
  RegExp(r'\b(password|passcode|kata\s+sandi|sandi)\b', caseSensitive: false),
  RegExp(r'\b(otp|kode\s*otp|pin)\b', caseSensitive: false),
  RegExp(
    r'\b(bearer|token|secret|api[_\s-]?key)\b\s*[:=]?\s*\S*',
    caseSensitive: false,
  ),
  RegExp(r'AIza[0-9A-Za-z\-_]{12,}'),
  RegExp(r'sk-[0-9A-Za-z\-_]{12,}'),
  RegExp(r'ghp_[0-9A-Za-z]{16,}'),
  RegExp(r'\b\d{16}\b'),
];

/// Mengembalikan `true` bila teks mengandung pola data rahasia atau sensitif.
bool isSensitiveDraftText(String text) {
  final normalized = text.trim();
  if (normalized.isEmpty) {
    return false;
  }
  return _sensitiveDraftPatterns.any((pattern) => pattern.hasMatch(normalized));
}

@immutable
class AiDraft {
  const AiDraft({required this.text, required this.savedAt});

  final String text;
  final DateTime savedAt;
}

/// Kontrak penyimpanan draf pesan Asisten AI non-sensitif dengan TTL 24 jam.
abstract interface class AiDraftStorage {
  AiDraft? readDraft({DateTime? now});

  Future<bool> writeDraft(String text, {DateTime? now});

  Future<void> clearDraft();
}

/// Implementasi in-memory untuk pengujian dan cadangan saat startup.
class InMemoryAiDraftStorage implements AiDraftStorage {
  AiDraft? _draft;

  @override
  AiDraft? readDraft({DateTime? now}) {
    final current = _draft;
    if (current == null) {
      return null;
    }
    final clock = now ?? DateTime.now();
    if (clock.difference(current.savedAt) > aiDraftTtl ||
        isSensitiveDraftText(current.text)) {
      _draft = null;
      return null;
    }
    return current;
  }

  @override
  Future<bool> writeDraft(String text, {DateTime? now}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || isSensitiveDraftText(trimmed)) {
      _draft = null;
      return false;
    }
    _draft = AiDraft(text: trimmed, savedAt: now ?? DateTime.now());
    return true;
  }

  @override
  Future<void> clearDraft() async {
    _draft = null;
  }
}

/// Penyimpanan draf lokal menggunakan [SharedPreferences].
class SharedPreferencesAiDraftStorage implements AiDraftStorage {
  SharedPreferencesAiDraftStorage(this._preferences);

  final SharedPreferences _preferences;

  @override
  AiDraft? readDraft({DateTime? now}) {
    final raw = _preferences.getString(aiDraftPreferenceKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<Object?, Object?>) {
        return null;
      }
      final text = decoded['text']?.toString().trim() ?? '';
      final savedMs = decoded['savedAtMs'];
      if (text.isEmpty || savedMs is! int || isSensitiveDraftText(text)) {
        return null;
      }
      final savedAt = DateTime.fromMillisecondsSinceEpoch(savedMs);
      final clock = now ?? DateTime.now();
      if (clock.difference(savedAt) > aiDraftTtl) {
        return null;
      }
      return AiDraft(text: text, savedAt: savedAt);
    } on Object {
      return null;
    }
  }

  @override
  Future<bool> writeDraft(String text, {DateTime? now}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || isSensitiveDraftText(trimmed)) {
      await clearDraft();
      return false;
    }
    final payload = jsonEncode({
      'text': trimmed,
      'savedAtMs': (now ?? DateTime.now()).millisecondsSinceEpoch,
    });
    return _preferences.setString(aiDraftPreferenceKey, payload);
  }

  @override
  Future<void> clearDraft() {
    return _preferences.remove(aiDraftPreferenceKey);
  }
}
