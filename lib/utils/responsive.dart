import 'package:flutter/material.dart';

/// Helper terpusat untuk layout responsive di semua perangkat
/// Mendukung HP Kecil (360x640), HP Sedang (390x844), HP Besar (412x915), dan Tablet (768x1024)
class ResponsiveHelper {
  /// Lebar layar saat ini
  static double width(BuildContext context) => MediaQuery.of(context).size.width;

  /// Tinggi layar saat ini
  static double height(BuildContext context) => MediaQuery.of(context).size.height;

  /// HP Layar Kecil (misal 360x640 atau lebar <= 380px)
  static bool isSmallScreen(BuildContext context) => MediaQuery.of(context).size.width <= 380;

  /// HP Layar Sedang & Besar (lebar 380px sampai < 600px)
  static bool isMediumScreen(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return w > 380 && w < 600;
  }

  /// Tablet atau Layar Lebar (lebar >= 600px)
  static bool isTablet(BuildContext context) => MediaQuery.of(context).size.width >= 600;

  /// Skala ukuran font dinamis: menyesuaikan HP kecil, sedang, dan tablet
  static double fontSize(
    BuildContext context, {
    double? small,
    double? normal,
    double? large,
  }) {
    if (isTablet(context)) return large ?? normal ?? small ?? 16.0;
    if (isSmallScreen(context)) return small ?? normal ?? large ?? 12.0;
    return normal ?? small ?? large ?? 14.0;
  }

  /// Skala padding dinamis: menyesuaikan HP kecil (10-12), normal (16), tablet (24)
  static double padding(
    BuildContext context, {
    double? small,
    double? normal,
    double? large,
  }) {
    if (isTablet(context)) return large ?? 24.0;
    if (isSmallScreen(context)) return small ?? 10.0;
    return normal ?? 16.0;
  }

  /// Jumlah kolom grid: Tablet = 4, HP kecil = 2, HP sedang/normal = 3
  static int gridCount(BuildContext context) {
    if (isTablet(context)) return 4;
    if (isSmallScreen(context)) return 2;
    return 3;
  }

  /// Aspek rasio kartu produk kasir agar tidak overflow
  static double productCardAspectRatio(BuildContext context) {
    if (isTablet(context)) return 0.72;
    if (isSmallScreen(context)) return 0.63;
    return 0.68;
  }
}
