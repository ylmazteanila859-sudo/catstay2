import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:latlong2/latlong.dart' as ll;
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/geo.dart';
import '../../core/pins.dart';
import '../../core/theme.dart';
import '../../core/tiles.dart';
import '../../core/widgets.dart';
import '../../models.dart';
import '../../services/data_service.dart';
import 'explore_screen.dart';

/// Map centred on CatSU.
///  - Online on a phone: Google Maps (roads, satellite), zoom, drag, tap pins.
///  - Offline, or "Offline map" switched on: OpenStreetMap with saved tiles.
/// Pins: matcha = rooms available, gray = already viewed, red = full.
class MapScreen extends StatefulWidget {
  final AppUser? user;
  const MapScreen({super.key, required this.user});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  gm.GoogleMapController? _g;
  final _mc = MapController();
  Map<String, gm.BitmapDescriptor>? _icons;
  bool _online = true, _offlineMode = false, _satellite = false, _legendOpen = true;
  Listing? _selected;
  StreamSubscription<List<ConnectivityResult>>? _sub;

  @override
  void initState() {
    super.initState();
    if (googleMapsEnabled && !kIsWeb) _loadIcons();
    Connectivity().checkConnectivity().then(_onNet);
    _sub = Connectivity().onConnectivityChanged.listen(_onNet);
  }

  Future<void> _loadIcons() async {
    try {
      final m = await MarkerIcons.load();
      if (mounted) setState(() => _icons = m);
    } catch (_) {}
  }

  void _onNet(List<ConnectivityResult> r) {
    if (mounted) setState(() => _online = !r.contains(ConnectivityResult.none));
  }

  @override
  void dispose() {
    _sub?.cancel();
    _g?.dispose();
    super.dispose();
  }

  bool _useGoogle() =>
      googleMapsEnabled && !kIsWeb && _online && !_offlineMode && _icons != null;

  Color _pinColor(Listing l, Set<String> viewed) => l.availableRooms == 0
      ? pinFullColor
      : viewed.contains(l.id)
          ? pinViewedColor
          : pinNewColor;

  void _zoom(bool google, double d) {
    if (google) {
      _g?.animateCamera(d > 0 ? gm.CameraUpdate.zoomIn() : gm.CameraUpdate.zoomOut());
    } else {
      _mc.move(_mc.camera.center, (_mc.camera.zoom + d).clamp(12.0, 18.0).toDouble());
    }
  }

  void _center(bool google) {
    if (google) {
      _g?.animateCamera(gm.CameraUpdate.newLatLngZoom(
          gm.LatLng(catsuLatLng.latitude, catsuLatLng.longitude), 15));
    } else {
      _mc.move(ll.LatLng(catsuLatLng.latitude, catsuLatLng.longitude), 15);
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = context.watch<ListingFilter>();
    final google = _useGoogle();
    return StreamBuilder<List<Listing>>(
      stream: DataService.approvedListings(),
      builder: (context, s) => StreamBuilder<Set<String>>(
        stream: DataService.viewedIds(widget.user?.uid),
        builder: (context, v) {
          final viewed = v.data ?? <String>{};
          final list = (s.data ?? []).where(f.matches).toList();
          final sel = _selected == null
              ? null
              : list.where((l) => l.id == _selected!.id).firstOrNull;
          return Stack(children: [
            Positioned.fill(child: google ? _googleMap(list, viewed) : _osmMap(list, viewed)),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _legend(),
                  const Spacer(),
                  _controls(google),
                ]),
              ),
            ),
            if (!google && googleMapsEnabled && !kIsWeb)
              Positioned(
                left: 12,
                bottom: sel == null ? 14 : 124,
                child: _chip(
                    Icons.cloud_off,
                    _online ? 'Offline map mode' : 'No internet · saved map',
                    AppColors.deep),
              ),
            if (sel != null)
              Positioned(left: 12, right: 12, bottom: 14, child: _preview(sel)),
          ]);
        },
      ),
    );
  }

  Widget _googleMap(List<Listing> list, Set<String> viewed) => gm.GoogleMap(
        initialCameraPosition: gm.CameraPosition(
            target: gm.LatLng(catsuLatLng.latitude, catsuLatLng.longitude), zoom: 15),
        mapType: _satellite ? gm.MapType.hybrid : gm.MapType.normal,
        zoomControlsEnabled: false,
        myLocationButtonEnabled: false,
        mapToolbarEnabled: false,
        compassEnabled: true,
        markers: {
          gm.Marker(
              markerId: const gm.MarkerId('catsu'),
              position: gm.LatLng(catsuLatLng.latitude, catsuLatLng.longitude),
              icon: gm.BitmapDescriptor.defaultMarkerWithHue(gm.BitmapDescriptor.hueViolet),
              infoWindow: const gm.InfoWindow(title: 'CatSU Virac')),
          for (final l in list)
            gm.Marker(
              markerId: gm.MarkerId(l.id),
              position: gm.LatLng(l.lat, l.lng),
              icon: _icons![l.availableRooms == 0
                  ? 'full'
                  : viewed.contains(l.id)
                      ? 'viewed'
                      : 'new']!,
              onTap: () => setState(() => _selected = l),
            ),
        },
        onMapCreated: (c) => _g = c,
        onTap: (_) => setState(() => _selected = null),
      );

  Widget _osmMap(List<Listing> list, Set<String> viewed) => FlutterMap(
        mapController: _mc,
        options: MapOptions(
          initialCenter: catsuLatLng,
          initialZoom: 15,
          minZoom: 12,
          maxZoom: 18,
          onTap: (_, __) => setState(() => _selected = null),
        ),
        children: [
          osmTileLayer(),
          MarkerLayer(markers: [
            const Marker(
                point: catsuLatLng,
                width: 44,
                height: 44,
                child: Icon(Icons.school_rounded, color: AppColors.purple, size: 38)),
            for (final l in list)
              Marker(
                point: ll.LatLng(l.lat, l.lng),
                width: 44,
                height: 55,
                alignment: Alignment.topCenter,
                child: GestureDetector(
                  onTap: () => setState(() => _selected = l),
                  child: HousePin(
                      width: 44, color: _pinColor(l, viewed), available: l.availableRooms > 0),
                ),
              ),
          ]),
          const SimpleAttributionWidget(source: Text('© OpenStreetMap contributors')),
        ],
      );

  Widget _chip(IconData i, String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [BoxShadow(color: Color(0x30000000), blurRadius: 8, offset: Offset(0, 3))]),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, size: 15, color: c),
          const SizedBox(width: 6),
          Text(t, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c)),
        ]),
      );

  Widget _legendRow(Widget icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(children: [
          SizedBox(width: 26, child: Center(child: icon)),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
      );

  Widget _legend() => GestureDetector(
        onTap: () => setState(() => _legendOpen = !_legendOpen),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topLeft,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
                color: Colors.white.withAlpha(240),
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 5))
                ]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.info_outline, size: 16, color: AppColors.purple),
                const SizedBox(width: 6),
                const Text('Legend', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                const SizedBox(width: 10),
                Icon(_legendOpen ? Icons.expand_less : Icons.expand_more, size: 18),
              ]),
              if (_legendOpen) ...[
                _legendRow(const HousePin(width: 20, color: pinNewColor, available: true),
                    'Rooms available'),
                _legendRow(const HousePin(width: 20, color: pinViewedColor, available: true),
                    'Already viewed'),
                _legendRow(const HousePin(width: 20, color: pinFullColor, available: false),
                    'Full, no rooms'),
                _legendRow(const Icon(Icons.school_rounded, size: 20, color: AppColors.purple),
                    'CatSU campus'),
              ],
            ]),
          ),
        ),
      );

  Widget _mapBtn(IconData i, String tip, VoidCallback onTap, {bool on = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Tooltip(
          message: tip,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: on
                    ? AppGradients.primary
                    : const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.white, Color(0xFFDCEEF9)]),
                borderRadius: BorderRadius.circular(15),
                boxShadow: const [
                  BoxShadow(color: Color(0xFFAFCFE3), offset: Offset(0, 4)),
                  BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 7)),
                ],
              ),
              child: Icon(i, color: on ? Colors.white : AppColors.purple),
            ),
          ),
        ),
      );

  Widget _controls(bool google) => Column(children: [
        _mapBtn(Icons.add, 'Zoom in', () => _zoom(google, 1)),
        _mapBtn(Icons.remove, 'Zoom out', () => _zoom(google, -1)),
        _mapBtn(Icons.my_location, 'Go to CatSU', () => _center(google)),
        if (google)
          _mapBtn(Icons.layers_outlined, 'Roads / satellite',
              () => setState(() => _satellite = !_satellite),
              on: _satellite),
        if (googleMapsEnabled && !kIsWeb)
          _mapBtn(Icons.cloud_off_outlined, 'Offline map (saves tiles)',
              () => setState(() => _offlineMode = !_offlineMode),
              on: _offlineMode || !_online),
      ]);

  Widget _preview(Listing l) {
    final t = travelFor(l.lat, l.lng);
    return DepthCard(
      onTap: () => openListing(context, l, widget.user),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(width: 88, height: 88, child: NetImage(l.cover, seed: l.id))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text('₱${l.monthlyRent.toStringAsFixed(0)}/mo · ${t.straightKm.toStringAsFixed(1)} km · ${t.minutes['walk']} min walk',
                  style: const TextStyle(fontSize: 12.5)),
              const SizedBox(height: 6),
              AvailBadge(l),
            ]),
          ),
          const Icon(Icons.chevron_right, color: AppColors.purple),
        ]),
      ),
    );
  }
}
