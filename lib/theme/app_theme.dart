import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// Locyab Design Tokens
// ---------------------------------------------------------------------------
// Semantic color roles, typography scale, spacing, radii, and motion
// durations. Light and dark themes are designed intentionally; the dark
// theme is not a simple inversion.

// --- Color palettes ----------------------------------------------------------

const _lightPrimary = Color(0xFF15395C);
const _lightOnPrimary = Color(0xFFFFFFFF);
const _lightPrimaryContainer = Color(0xFFD6E2EE);
const _lightSecondary = Color(0xFF2E7D6B);
const _lightOnSecondary = Color(0xFFFFFFFF);
const _lightSecondaryContainer = Color(0xFFD7EBE6);
const _lightTertiary = Color(0xFFB8732A);
const _lightOnTertiary = Color(0xFFFFFFFF);
const _lightTertiaryContainer = Color(0xFFF4E4D1);
const _lightError = Color(0xFFC4392B);
const _lightOnError = Color(0xFFFFFFFF);
const _lightErrorContainer = Color(0xFFF9DEDC);
const _lightBackground = Color(0xFFF5F7F9);
const _lightSurface = Color(0xFFFFFFFF);
const _lightSurfaceElevated = Color(0xFFFFFFFF);
const _lightSurfaceVariant = Color(0xFFF0F3F6);
const _lightOutline = Color(0xFFC8CFD8);
const _lightDivider = Color(0xFFE4E9EF);
const _lightTextPrimary = Color(0xFF1A1F26);
const _lightTextSecondary = Color(0xFF5A6573);
const _lightTextTertiary = Color(0xFF8A94A1);
const _lightSurfaceTint = _lightPrimary;

const _darkBackground = Color(0xFF0F1419);
const _darkSurface = Color(0xFF1A232E);
const _darkSurfaceElevated = Color(0xFF24303A);
const _darkSurfaceVariant = Color(0xFF2C3845);
const _darkPrimary = Color(0xFF5BA3D0);
const _darkOnPrimary = Color(0xFF0F1419);
const _darkPrimaryContainer = Color(0xFF1A3650);
const _darkSecondary = Color(0xFF5CB8A0);
const _darkOnSecondary = Color(0xFF0F1419);
const _darkSecondaryContainer = Color(0xFF1A3A34);
const _darkTertiary = Color(0xFFE0A860);
const _darkOnTertiary = Color(0xFF1A1408);
const _darkTertiaryContainer = Color(0xFF3A2E1A);
const _darkError = Color(0xFFF07A6A);
const _darkOnError = Color(0xFF2C1411);
const _darkErrorContainer = Color(0xFF3A1E1A);
const _darkOutline = Color(0xFF3A4655);
const _darkDivider = Color(0xFF2A3542);
const _darkTextPrimary = Color(0xFFE8EDF2);
const _darkTextSecondary = Color(0xFF9AA5B0);
const _darkTextTertiary = Color(0xFF707A85);
const _darkSurfaceTint = _darkPrimary;

// --- Semantic color getters -------------------------------------------------

extension LocyabColors on BuildContext {
  // Background / surface
  Color get background => _darkBackground;
  Color get surface => _darkSurface;
  Color get surfaceElevated => _darkSurfaceElevated;
  Color get surfaceVariant => _darkSurfaceVariant;

  // Brand
  Color get primary => _darkPrimary;
  Color get onPrimary => _darkOnPrimary;
  Color get primaryContainer => _darkPrimaryContainer;
  Color get secondary => _darkSecondary;
  Color get onSecondary => _darkOnSecondary;
  Color get secondaryContainer => _darkSecondaryContainer;
  Color get tertiary => _darkTertiary;
  Color get onTertiary => _darkOnTertiary;
  Color get tertiaryContainer => _darkTertiaryContainer;
  Color get surfaceTint => _darkSurfaceTint;

  // Semantic
  Color get success => secondary;
  Color get successContainer => secondaryContainer;
  Color get warning => tertiary;
  Color get warningContainer => tertiaryContainer;
  Color get error => _darkError;
  Color get onError => _darkOnError;
  Color get errorContainer => _darkErrorContainer;

  // Structural
  Color get outline => _darkOutline;
  Color get divider => _darkDivider;
  Color get scaffoldBackgroundColor => (_darkBackground).withAlpha(230);

  // Text
  Color get textPrimary => _darkTextPrimary;
  Color get textSecondary => _darkTextSecondary;
  Color get textTertiary => _darkTextTertiary;
}

// --- Typography -------------------------------------------------------------

extension LocyabTypography on BuildContext {
  // Display — screen titles (startup wordmark)
  TextStyle get display => const TextStyle(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.4,
      );

  // Headline — section titles
  TextStyle get headline => const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        height: 1.2,
        letterSpacing: -0.2,
      );

  // Title — card titles, row labels
  TextStyle get title => const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        height: 1.25,
      );

  // Body — primary content
  TextStyle get body => const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.45,
      );

  // Body small — secondary content
  TextStyle get bodySmall => const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.4,
      );

  // Label — small labels, status pills, metadata
  TextStyle get label => const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.35,
        letterSpacing: 0.2,
      );

  // Mono — coordinates, numeric values, technical metadata
  TextStyle get mono => const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        height: 1.4,
        fontFamily: 'monospace',
        letterSpacing: 0.15,
      );

  // Mono small — secondary coordinates
  TextStyle get monoSmall => const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.4,
        fontFamily: 'monospace',
        letterSpacing: 0.1,
      );
}

// --- Spacing -----------------------------------------------------------------

const double spacingX1 = 1.0;
const double spacingX2 = 2.0;
const double spacingX4 = 4.0;
const double spacingX6 = 6.0;
const double spacingX8 = 8.0;
const double spacingX10 = 10.0;
const double spacingX12 = 12.0;
const double spacingX14 = 14.0;
const double spacingX16 = 16.0;
const double spacingX20 = 20.0;
const double spacingX24 = 24.0;
const double spacingX32 = 32.0;
const double spacingX40 = 40.0;
const double spacingX48 = 48.0;

// --- Radii -----------------------------------------------------------------

const double radiusX2 = 2.0;
const double radiusX4 = 4.0;
const double radiusX6 = 6.0;
const double radiusX8 = 8.0;
const double radiusX10 = 10.0;
const double radiusX12 = 12.0;
const double radiusX16 = 16.0;
const double radiusX20 = 20.0;
const double radiusX24 = 24.0;
const double radiusX32 = 32.0;
const double radiusXLarge = 100.0;

// --- Elevation --------------------------------------------------------------

const double elevationX1 = 0.5;
const double elevationX2 = 1.5;
const double elevationX3 = 3.0;
const double elevationX4 = 6.0;

// --- Motion ------------------------------------------------------------------

const Duration motionFast = Duration(milliseconds: 140);
const Duration motionNormal = Duration(milliseconds: 220);
const Duration motionSlow = Duration(milliseconds: 320);
const Duration motionEntrance = Duration(milliseconds: 360);
