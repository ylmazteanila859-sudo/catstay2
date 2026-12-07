import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import 'package:catstay/core/config.dart';
import 'package:catstay/core/geo.dart';
import 'package:catstay/data/prototype_listings.dart';

void main() {
  testWidgets('bundles every sample listing photo', (tester) async {
    for (final photo in samplePhotos) {
      await rootBundle.load(photo);
    }
  });

  test('provides 61 uniquely located boarding house listings near CatSU', () {
    final listings = buildPrototypeListings();

    expect(listings, hasLength(61));
    expect(listings.map((listing) => listing.id).toSet(), hasLength(61));
    expect(
      listings.map((listing) => (listing.lat, listing.lng)).toSet(),
      hasLength(61),
    );
    expect(samplePhotos, hasLength(25));

    for (final listing in listings) {
      expect(
        const Distance().distance(
              catsuLatLng,
              LatLng(listing.lat, listing.lng),
            ) /
            1000,
        lessThan(1.5),
      );
      expect(listing.address, contains('Virac, Catanduanes'));
      expect(listing.allImages, hasLength(3));
      expect(
        listing.allImages.every((photo) => photo.startsWith('assets/')),
        isTrue,
      );
    }
  });
}
