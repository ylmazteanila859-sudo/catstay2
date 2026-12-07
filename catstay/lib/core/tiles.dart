import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:dio_cache_interceptor_file_store/dio_cache_interceptor_file_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:path_provider/path_provider.dart';

CacheStore? _store;

/// Call once at startup. Map tiles you view while online are saved on the device
/// and shown again when there is no internet (only areas you already looked at).
Future<void> initTileCache() async {
  if (kIsWeb) {
    _store = MemCacheStore(); // browsers: cache lasts only while the tab is open
    return;
  }
  final dir = await getApplicationSupportDirectory();
  _store = FileCacheStore('${dir.path}/MapTiles');
}

/// OpenStreetMap tiles with the offline cache. Used by every map in the app.
TileLayer osmTileLayer() => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.catstay.app',
      tileProvider: _store == null
          ? null
          : CachedTileProvider(store: _store!, maxStale: const Duration(days: 60)),
    );
