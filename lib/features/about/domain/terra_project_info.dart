import 'package:flutter/foundation.dart';

/// Satu anggota Kelompok Aphelion pengembang sistem TERRA.
@immutable
class TerraTeamMember {
  const TerraTeamMember({
    required this.name,
    required this.role,
    required this.aliases,
  });

  final String name;
  final String role;
  final List<String> aliases;
}

/// Informasi proyek dan daftar anggota tim sebagai satu sumber kebenaran
/// untuk halaman Tentang maupun pengetahuan Asisten AI Geo.
abstract final class TerraProjectInfo {
  static const String groupName = 'Kelompok Aphelion';
  static const String className = 'IK-2B';
  static const String programStudy = 'D3 Teknik Informatika';
  static const String institution = 'Politeknik Negeri Semarang (POLINES)';
  static const String course = 'Internet of Things (IoT) Semester 3';
  static const String lecturer = 'Liliek Triyono, S.T., M.Kom.';
  static const String journalCitation =
      'Amirthavarshini, R., Shamil, A. I. M., Raaj, P. S. A., & '
      'Kanimozhi, G. (2026). Harnessing LoRa for real-time landslide '
      'monitoring and early alerts in Kerala\'s terrain. Geoscience '
      'Frontiers, 17, 102242 (DOI 10.1016/j.gsf.2025.102242, Q1).';

  static const List<TerraTeamMember> teamMembers = [
    TerraTeamMember(
      name: 'Jizdan Yuflikh R.',
      role: 'Ketua / Firmware',
      aliases: ['jizdan', 'yuflikh'],
    ),
    TerraTeamMember(
      name: 'Haqqi Raya S.',
      role: 'Hardware / Liaison',
      aliases: ['haqqi', 'raya'],
    ),
    TerraTeamMember(
      name: 'Kafka Nafisa',
      role: 'Flutter Mobile / Liaison',
      aliases: ['kafka', 'nafisa'],
    ),
    TerraTeamMember(
      name: 'Anisa Aulia',
      role: 'Geoteknik / QA',
      aliases: ['anisa', 'aulia'],
    ),
    TerraTeamMember(
      name: 'Nazriel Farras K.P.S',
      role: 'Mekanikal / Media',
      aliases: ['nazriel', 'farras'],
    ),
    TerraTeamMember(
      name: 'Raffael Deannova I.F',
      role: 'QoS / ML',
      aliases: ['raffael', 'deannova'],
    ),
  ];

  /// Mencari anggota tim yang disebut pada [text] (nama akun atau pertanyaan).
  static TerraTeamMember? findMemberInText(String text) {
    final lower = text.trim().toLowerCase();
    if (lower.isEmpty) {
      return null;
    }
    for (final member in teamMembers) {
      if (member.aliases.any(lower.contains)) {
        return member;
      }
    }
    return null;
  }

  /// Ringkasan daftar anggota berformat daftar bernomor.
  static String formattedTeamList() {
    return teamMembers
        .asMap()
        .entries
        .map((e) => '${e.key + 1}. ${e.value.name} (${e.value.role})')
        .join('\n');
  }
}
