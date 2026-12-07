import 'package:flutter/material.dart';

import '../../models.dart';
import '../../services/data_service.dart';
import 'explore_screen.dart';

class FavoritesScreen extends StatelessWidget {
  final AppUser user;

  const FavoritesScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) => StreamBuilder<Set<String>>(
    stream: DataService.favoriteIds(user.uid),
    builder: (context, favoritesSnapshot) => StreamBuilder<List<Listing>>(
      stream: DataService.approvedListings(),
      builder: (context, listingsSnapshot) {
        if (favoritesSnapshot.hasError || listingsSnapshot.hasError) {
          return const Center(
            child: Text(
              'Favorites could not be loaded. Check your connection and try again.',
            ),
          );
        }
        final favoriteIds = favoritesSnapshot.data ?? <String>{};
        final listings = (listingsSnapshot.data ?? [])
            .where((listing) => favoriteIds.contains(listing.id))
            .toList();
        return CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              title: Text('Favorites (${listings.length})'),
            ),
            if (listings.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      favoritesSnapshot.connectionState ==
                                  ConnectionState.waiting ||
                              listingsSnapshot.connectionState ==
                                  ConnectionState.waiting
                          ? 'Loading your favorites…'
                          : 'No saved rooms yet. Tap the heart on a room to save it here.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList.separated(
                  itemCount: listings.length,
                  itemBuilder: (context, index) {
                    final listing = listings[index];
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: SizedBox(
                          height: 340,
                          child: ListingCard(
                            l: listing,
                            user: user,
                            viewed: false,
                            isFavorite: true,
                            onTap: () => openListing(context, listing, user),
                          ),
                        ),
                      ),
                    );
                  },
                  separatorBuilder: (_, _) => const SizedBox(height: 18),
                ),
              ),
          ],
        );
      },
    ),
  );
}
