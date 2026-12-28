import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

Future<void> copyWithToast(BuildContext context, String text, [String label = 'Copied to clipboard']) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(label),
        duration: const Duration(milliseconds: 1400),
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
    );
}

String formatBytes(int bytes) {
  if (bytes < 0) return '—';
  if (bytes == 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB'];
  var v = bytes.toDouble();
  var i = 0;
  while (v >= 1024 && i < units.length - 1) {
    v /= 1024;
    i++;
  }
  return '${i == 0 || v >= 100 ? v.round() : v.toStringAsFixed(1)} ${units[i]}';
}

// Color math utilities
Color? parseHexColor(String input) {
  var s = input.trim().replaceFirst('#', '');
  if (s.length == 3) {
    s = s.split('').map((c) => '$c$c').join();
  }
  if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(s)) return null;
  return Color(int.parse('FF$s', radix: 16));
}

String colorToHex(Color c) {
  final r = (c.r * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  final g = (c.g * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  final b = (c.b * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  return '#${(r + g + b).toUpperCase()}';
}

double _srgbToLinear(double v) =>
    v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();

double relativeLuminance(Color c) =>
    0.2126 * _srgbToLinear(c.r) + 0.7152 * _srgbToLinear(c.g) + 0.0722 * _srgbToLinear(c.b);

double wcagContrast(Color c1, Color c2) {
  final l1 = relativeLuminance(c1);
  final l2 = relativeLuminance(c2);
  return (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05);
}

Color idealOnColor(Color bg) =>
    relativeLuminance(bg) > 0.32 ? const Color(0xFF14270F) : const Color(0xFFFAF5E6);

List<int> colorToCmyk(Color c) {
  final r = c.r, g = c.g, b = c.b;
  if (r == 0 && g == 0 && b == 0) return [0, 0, 0, 100];
  final k = 1 - max(r, max(g, b));
  final cc = ((1 - r - k) / (1 - k) * 100).round();
  final mm = ((1 - g - k) / (1 - k) * 100).round();
  final yy = ((1 - b - k) / (1 - k) * 100).round();
  return [cc, mm, yy, (k * 100).round()];
}

List<double> colorToOklch(Color c) {
  final lr = _srgbToLinear(c.r);
  final lg = _srgbToLinear(c.g);
  final lb = _srgbToLinear(c.b);
  final l = pow(0.4122214708 * lr + 0.5363325363 * lg + 0.0514459929 * lb, 1 / 3).toDouble();
  final m = pow(0.2119034982 * lr + 0.6806995451 * lg + 0.1073969566 * lb, 1 / 3).toDouble();
  final s = pow(0.0883024619 * lr + 0.2817188376 * lg + 0.6299787005 * lb, 1 / 3).toDouble();
  final L = 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s;
  final A = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s;
  final B = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s;
  final C = sqrt(A * A + B * B);
  var H = atan2(B, A) * (180 / pi);
  if (H < 0) H += 360;
  return [L * 100, C, C < 0.0005 ? 0 : H];
}
