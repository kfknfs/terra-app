import 'package:flutter/material.dart';

/// Skala tipografi instrumen TERRA memakai IBM Plex Sans (UI) dan
/// JetBrains Mono (`tabular-nums`) untuk seluruh angka telemetri, waktu,
/// latensi, serta ambang kalibrasi.
abstract final class TerraTypography {
  static const String sansFamily = 'IBMPlexSans';
  static const String monoFamily = 'JetBrainsMono';

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextStyle display(Color color, {double size = 26}) => TextStyle(
    fontFamily: sansFamily,
    fontSize: size,
    height: 1.12,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: color,
  );

  static TextStyle title(Color color, {double size = 20}) => TextStyle(
    fontFamily: sansFamily,
    fontSize: size,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.25,
    color: color,
  );

  static TextStyle section(Color color, {double size = 15.5}) => TextStyle(
    fontFamily: sansFamily,
    fontSize: size,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    color: color,
  );

  static TextStyle body(Color color, {double size = 13.5, double height = 1.48}) =>
      TextStyle(
        fontFamily: sansFamily,
        fontSize: size,
        height: height,
        fontWeight: FontWeight.w400,
        color: color,
      );

  static TextStyle bodyStrong(
    Color color, {
    double size = 13.5,
    double height = 1.35,
  }) => TextStyle(
    fontFamily: sansFamily,
    fontSize: size,
    height: height,
    fontWeight: FontWeight.w600,
    color: color,
  );

  static TextStyle caption(Color color, {double size = 12, double height = 1.35}) =>
      TextStyle(
        fontFamily: sansFamily,
        fontSize: size,
        height: height,
        fontWeight: FontWeight.w500,
        color: color,
      );

  static TextStyle eyebrow(Color color, {double size = 11}) => TextStyle(
    fontFamily: monoFamily,
    fontSize: size,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.7,
    color: color,
    fontFeatures: tabular,
  );

  static TextStyle monoHero(Color color, {double size = 28}) => TextStyle(
    fontFamily: monoFamily,
    fontSize: size,
    height: 1.04,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    color: color,
    fontFeatures: tabular,
  );

  static TextStyle monoValue(Color color, {double size = 21}) => TextStyle(
    fontFamily: monoFamily,
    fontSize: size,
    height: 1.1,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: color,
    fontFeatures: tabular,
  );

  static TextStyle monoBody(
    Color color, {
    double size = 12.5,
    FontWeight weight = FontWeight.w500,
  }) => TextStyle(
    fontFamily: monoFamily,
    fontSize: size,
    height: 1.25,
    fontWeight: weight,
    color: color,
    fontFeatures: tabular,
  );

  static TextStyle monoLabel(
    Color color, {
    double size = 11,
    FontWeight weight = FontWeight.w600,
  }) => TextStyle(
    fontFamily: monoFamily,
    fontSize: size,
    height: 1.15,
    fontWeight: weight,
    letterSpacing: 0.35,
    color: color,
    fontFeatures: tabular,
  );
}
