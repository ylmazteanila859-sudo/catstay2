import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

const catsuLatLng = LatLng(13.5854701, 124.2115620);

/// Listings farther than this from CatSU are rejected (CatSU Virac area only).
const serviceRadiusKm = 8.0;

const _roadFactor = 1.3; // road distance is longer than a straight line
const speedsKmh = {
  'walk': 5.0,
  'tricycle': 20.0,
  'motorcycle': 30.0,
  'car': 30.0,
};

class TravelInfo {
  final double straightKm, roadKm;
  final Map<String, int> minutes;
  TravelInfo(this.straightKm, this.roadKm, this.minutes);
}

TravelInfo travelFor(double lat, double lng) {
  final straight =
      const Distance().distance(catsuLatLng, LatLng(lat, lng)) / 1000;
  final road = straight * _roadFactor;
  return TravelInfo(straight, road, {
    for (final e in speedsKmh.entries)
      e.key: math.max(1, (road / e.value * 60).ceil()),
  });
}
