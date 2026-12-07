import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/geo.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models.dart';
import '../../services/auth_service.dart';
import '../../services/data_service.dart';
import '../auth/login_screen.dart';
import '../shared/notifications.dart';
import 'listing_detail_screen.dart';
import 'listing_feedback.dart';

/// Search + filter state shared by the Explore and Map tabs.
class ListingFilter extends ChangeNotifier {
  String query = '';
  String? roomType, gender;
  double maxRent = 10000;

  void update(void Function() fn) {
    fn();
    notifyListeners();
  }

  bool matches(Listing l) {
    if (query.isNotEmpty &&
        !('${l.name} ${l.address}').toLowerCase().contains(
          query.toLowerCase(),
        )) {
      return false;
    }
    if (roomType != null && !l.roomTypes.contains(roomType)) return false;
    if (gender != null && l.gender != gender && l.gender != 'both') {
      return false;
    }
    if (l.monthlyRent > maxRent) return false;
    return true;
  }
}

void openListing(BuildContext context, Listing l, AppUser? user) =>
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ListingDetailScreen(listing: l, user: user),
      ),
    );

class ExploreScreen extends StatelessWidget {
  final AppUser? user;
  const ExploreScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final f = context.watch<ListingFilter>();
    return StreamBuilder<List<Listing>>(
      stream: DataService.approvedListings(),
      builder: (context, s) {
        final all = s.data ?? [];
        final list = all.where(f.matches).toList();
        final open = all.where((l) => l.availableRooms > 0).length;
        return StreamBuilder<Set<String>>(
          stream: DataService.favoriteIds(user?.uid),
          builder: (context, favoriteSnapshot) {
            final favorites = favoriteSnapshot.data ?? <String>{};
            return StreamBuilder<Set<String>>(
              stream: DataService.viewedIds(user?.uid),
              builder: (context, v) {
                final viewed = v.data ?? <String>{};
                return CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: _Hero(user: user, total: all.length, open: open),
                    ),
                    const SliverToBoxAdapter(child: _FilterBar()),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Boarding houses near CatSU',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${list.length} found',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.purple,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (s.connectionState == ConnectionState.waiting &&
                        all.isEmpty)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (list.isEmpty)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text(
                              'No boarding houses match your filters yet.',
                            ),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        sliver: SliverGrid.builder(
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 520,
                                mainAxisExtent: 340,
                                crossAxisSpacing: 18,
                                mainAxisSpacing: 22,
                              ),
                          itemCount: list.length,
                          itemBuilder: (_, i) => FadeSlide(
                            index: i,
                            child: ListingCard(
                              l: list[i],
                              user: user,
                              viewed: viewed.contains(list[i].id),
                              isFavorite: favorites.contains(list[i].id),
                              onTap: () => openListing(context, list[i], user),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _Hero extends StatelessWidget {
  final AppUser? user;
  final int total, open;
  const _Hero({required this.user, required this.total, required this.open});

  Widget _stat(IconData i, String t) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white.withAlpha(46),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withAlpha(90)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(i, size: 15, color: Colors.white),
        const SizedBox(width: 6),
        Text(
          t,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final f = context.read<ListingFilter>();
    return SizedBox(
      height: 340,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(38)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            StreamBuilder<String?>(
              stream: DataService.heroUrl(),
              builder: (_, s) => NetImage(s.data ?? defaultHeroUrl),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(gradient: AppGradients.heroOverlay),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: const BoxDecoration(
                            gradient: AppGradients.matcha,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.home_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'CatStay',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 19,
                          ),
                        ),
                        const Spacer(),
                        if (user == null)
                          FilledButton.tonal(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LoginScreen(),
                              ),
                            ),
                            child: const Text('Log in'),
                          )
                        else ...[
                          NotificationBell(user: user!, color: Colors.white),
                          IconButton(
                            tooltip: 'Sign out',
                            color: Colors.white,
                            onPressed: AuthService.signOut,
                            icon: const Icon(Icons.logout),
                          ),
                        ],
                      ],
                    ),
                    const Spacer(),
                    Text(
                      'We find places, reliable and the safest',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(color: Colors.white, height: 1.15),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _stat(
                          Icons.home_work_outlined,
                          '$total boarding houses',
                        ),
                        _stat(
                          Icons.meeting_room_outlined,
                          '$open with rooms open',
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x40000000),
                              blurRadius: 16,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: TextField(
                          onChanged: (v) => f.update(() => f.query = v),
                          decoration: const InputDecoration(
                            hintText: 'Search by name or place',
                            prefixIcon: Icon(Icons.search),
                            contentPadding: EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar();

  Widget _chip(String label, bool sel, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: sel,
      showCheckmark: false,
      selectedColor: AppColors.purple,
      backgroundColor: Colors.white,
      elevation: sel ? 4 : 1,
      shadowColor: AppColors.purple.withAlpha(90),
      labelStyle: TextStyle(
        color: sel ? Colors.white : AppColors.deep,
        fontWeight: FontWeight.w700,
      ),
      onSelected: (_) => onTap(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final f = context.watch<ListingFilter>();
    return SizedBox(
      height: 66,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              avatar: const Icon(Icons.tune, size: 18, color: AppColors.purple),
              label: const Text(
                'Price & gender',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              backgroundColor: AppColors.sky.withAlpha(120),
              onPressed: () => showModalBottomSheet(
                context: context,
                showDragHandle: true,
                builder: (_) => ChangeNotifierProvider.value(
                  value: f,
                  child: const _FilterSheet(),
                ),
              ),
            ),
          ),
          _chip(
            'All rooms',
            f.roomType == null,
            () => f.update(() => f.roomType = null),
          ),
          for (final t in roomTypeOptions)
            _chip(t, f.roomType == t, () => f.update(() => f.roomType = t)),
        ],
      ),
    );
  }
}

class _FilterSheet extends StatelessWidget {
  const _FilterSheet();
  @override
  Widget build(BuildContext context) {
    final f = context.watch<ListingFilter>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Max monthly rent: ₱${f.maxRent.round()}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Slider(
            value: f.maxRent,
            min: 500,
            max: 10000,
            divisions: 19,
            onChanged: (v) => f.update(() => f.maxRent = v),
          ),
          const SizedBox(height: 8),
          Text('Who can stay', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Any'),
                selected: f.gender == null,
                onSelected: (_) => f.update(() => f.gender = null),
              ),
              ChoiceChip(
                label: const Text('Female'),
                selected: f.gender == 'female',
                onSelected: (_) => f.update(() => f.gender = 'female'),
              ),
              ChoiceChip(
                label: const Text('Male'),
                selected: f.gender == 'male',
                onSelected: (_) => f.update(() => f.gender = 'male'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Photo on top, info below. Card colour: light matcha = not viewed, gray = already viewed.
class ListingCard extends StatelessWidget {
  final Listing l;
  final AppUser? user;
  final bool viewed;
  final bool isFavorite;
  final VoidCallback onTap;
  const ListingCard({
    super.key,
    required this.l,
    required this.user,
    required this.viewed,
    required this.isFavorite,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = travelFor(l.lat, l.lng);
    return DepthCard(
      onTap: onTap,
      color: viewed ? AppColors.viewedTint : AppColors.unviewedTint,
      child: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                NetImage(l.cover, seed: l.id),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.center,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0x802B2250)],
                    ),
                  ),
                ),
                Positioned(top: 12, left: 12, child: AvailBadge(l)),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Row(
                    children: [
                      FavoriteAction(
                        user: user,
                        listing: l,
                        isFavorite: isFavorite,
                      ),
                      if (usesSamplePhoto(l)) const SampleTag(),
                      if (viewed)
                        const Padding(
                          padding: EdgeInsets.only(left: 6),
                          child: CircleAvatar(
                            radius: 14,
                            backgroundColor: Colors.white,
                            child: Icon(
                              Icons.visibility,
                              size: 16,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Positioned(
                  left: 12,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      gradient: AppGradients.primary,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x552B2250),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      '₱${l.monthlyRent.toStringAsFixed(0)} / month',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.directions_walk,
                      size: 16,
                      color: AppColors.purple,
                    ),
                    Text(
                      ' ${t.minutes['walk']} min · ${t.straightKm.toStringAsFixed(1)} km to CatSU',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${l.roomTypes.join(', ')}  •  ${genderLabels[l.gender]}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  'Owner: ${l.ownerName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.deep,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
