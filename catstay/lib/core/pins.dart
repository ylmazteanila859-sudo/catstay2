import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;

import 'theme.dart';

const pinNewColor = AppColors.matchaDeep; // not viewed yet, rooms available
const pinViewedColor = Color(0xFF9A9AA8); // already viewed
const pinFullColor = AppColors.full; // no rooms

/// Boarding-house pin: a house in a map pin, plus a badge (check = rooms open, X = full).
/// One painter is used for the OpenStreetMap markers, the legend and the Google Maps icons.
class PinPainter extends CustomPainter {
  final Color color;
  final bool available;
  const PinPainter({required this.color, required this.available});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 64, size.height / 80);
    final body = Path.combine(
        PathOperation.union,
        Path()..addOval(Rect.fromCircle(center: const Offset(32, 30), radius: 26)),
        Path()
          ..moveTo(14, 44)
          ..lineTo(32, 78)
          ..lineTo(50, 44)
          ..close());
    canvas.drawShadow(body, Colors.black, 4, true);
    canvas.drawPath(body, Paint()..color = color);
    canvas.drawPath(
        body,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Colors.white);
    final white = Paint()..color = Colors.white;
    canvas.drawPath(
        Path()
          ..moveTo(32, 13)
          ..lineTo(14, 30)
          ..lineTo(50, 30)
          ..close(),
        white);
    canvas.drawRect(const Rect.fromLTWH(19, 30, 26, 17), white);
    canvas.drawRect(const Rect.fromLTWH(28, 37, 8, 10), Paint()..color = color);
    // availability badge
    const bc = Offset(52, 12);
    canvas.drawCircle(bc, 12, white);
    canvas.drawCircle(bc, 9, Paint()..color = available ? AppColors.available : AppColors.full);
    final line = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    if (available) {
      canvas.drawPath(
          Path()
            ..moveTo(47.5, 12)
            ..lineTo(51, 15.5)
            ..lineTo(57, 8.5),
          line);
    } else {
      canvas.drawLine(const Offset(48.5, 8.5), const Offset(55.5, 15.5), line);
      canvas.drawLine(const Offset(55.5, 8.5), const Offset(48.5, 15.5), line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PinPainter old) => old.color != color || old.available != available;
}

class HousePin extends StatelessWidget {
  final double width;
  final Color color;
  final bool available;
  const HousePin({super.key, this.width = 44, required this.color, required this.available});
  @override
  Widget build(BuildContext context) => SizedBox(
      width: width,
      height: width * 1.25,
      child: CustomPaint(painter: PinPainter(color: color, available: available)));
}

/// Pin icons for Google Maps markers (drawn once, then reused).
class MarkerIcons {
  static Map<String, gm.BitmapDescriptor>? _cache;

  static Future<Map<String, gm.BitmapDescriptor>> load() async {
    if (_cache != null) return _cache!;
    _cache = {
      'new': await _make(pinNewColor, true),
      'viewed': await _make(pinViewedColor, true),
      'full': await _make(pinFullColor, false),
    };
    return _cache!;
  }

  static Future<gm.BitmapDescriptor> _make(Color c, bool available) async {
    const ratio = 3.0;
    const size = Size(48, 60);
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    canvas.scale(ratio);
    PinPainter(color: c, available: available).paint(canvas, size);
    final img = await rec
        .endRecording()
        .toImage((size.width * ratio).round(), (size.height * ratio).round());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return gm.BitmapDescriptor.bytes(data!.buffer.asUint8List(), imagePixelRatio: ratio);
  }
}
