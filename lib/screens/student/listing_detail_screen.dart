import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/geo.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models.dart';
import '../../services/data_service.dart';
import '../auth/login_screen.dart';
import '../shared/chat_screens.dart';
import 'listing_feedback.dart';

final _date = DateFormat('MMM d, y');

class ListingDetailScreen extends StatefulWidget {
  final Listing listing;
  final AppUser? user; // null = guest
  const ListingDetailScreen({
    super.key,
    required this.listing,
    required this.user,
  });
  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  String section = 'exterior';

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    if (u != null) {
      DataService.markViewed(u.uid, widget.listing.id); // turns the card gray
    }
  }

  Future<void> _reserve() async {
    final d = await showDatePicker(
      context: context,
      helpText: 'When do you want to move in?',
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: DateTime.now().add(const Duration(days: 7)),
    );
    if (d == null) return;
    await DataService.requestReservation(widget.listing, widget.user!, d);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Request sent. Track it in the Reservations tab.'),
        ),
      );
    }
  }

  Future<void> _directions() async {
    final l = widget.listing;
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&origin=${catsuLatLng.latitude},${catsuLatLng.longitude}'
      '&destination=${l.lat},${l.lng}',
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open Google Maps. Check your internet.'),
        ),
      );
    }
  }

  void _message() {
    final l = widget.listing, u = widget.user!;
    final convo = Convo(
      id: Convo.makeId(l.id, u.uid),
      listingId: l.id,
      listingName: l.name,
      studentId: u.uid,
      studentName: u.name,
      ownerId: l.ownerId,
      ownerName: l.ownerName,
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(convo: convo, myUid: u.uid),
      ),
    );
  }

  void _zoom(String url) => showDialog(
    context: context,
    builder: (_) => Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(child: NetImage(url, fit: BoxFit.contain)),
          ),
          SafeArea(
            child: IconButton(
              color: Colors.white,
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = widget.listing;
    final u = widget.user;
    final t = travelFor(l.lat, l.lng);
    return Scaffold(
      body: GradientBg(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 300,
              actions: [
                StreamBuilder<Set<String>>(
                  stream: DataService.favoriteIds(u?.uid),
                  builder: (context, snapshot) => FavoriteAction(
                    user: u,
                    listing: l,
                    isFavorite: snapshot.data?.contains(l.id) ?? false,
                  ),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  l.name,
                  style: const TextStyle(shadows: [Shadow(blurRadius: 8)]),
                ),
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    NetImage(l.cover, seed: l.id),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.center,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xAA000000)],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            AvailBadge(l),
                            Chip(label: Text(genderLabels[l.gender]!)),
                            for (final r in l.roomTypes) Chip(label: Text(r)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.place_outlined, size: 18),
                            const SizedBox(width: 4),
                            Expanded(child: Text(l.address)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (u == null && !l.isPrototype)
                          DepthCard(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.lock_outline,
                                    size: 40,
                                    color: AppColors.purple,
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Log in to see prices, rooms, photos and to reserve or message the owner.',
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 12),
                                  FilledButton(
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const LoginScreen(),
                                      ),
                                    ),
                                    child: const Text('Log in or sign up'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else ...[
                          _priceCard(l),
                          const SizedBox(height: 16),
                          _travelCard(t),
                          const SizedBox(height: 16),
                          _utilitiesCard(l),
                          const SizedBox(height: 16),
                          if (l.isPrototype) ...[
                            _ownerCard(l),
                            const SizedBox(height: 16),
                          ],
                          if (l.description.isNotEmpty) ...[
                            Text(l.description),
                            const SizedBox(height: 16),
                          ],
                          _photos(l),
                          const SizedBox(height: 16),
                          if (l.houseRules.isNotEmpty || l.curfew.isNotEmpty)
                            DepthCard(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'House rules',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                    if (l.curfew.isNotEmpty)
                                      Text('Curfew: ${l.curfew}'),
                                    if (l.houseRules.isNotEmpty)
                                      Text(l.houseRules),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(height: 16),
                          if (!l.isPrototype && u != null) ...[
                            _history(l),
                            const SizedBox(height: 16),
                            OwnerRatingSection(listing: l, user: u),
                            const SizedBox(height: 16),
                            RoomCommentsSection(listing: l, user: u),
                            const SizedBox(height: 24),
                          ],
                          if (!l.isPrototype)
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: l.availableRooms > 0
                                        ? _reserve
                                        : null,
                                    icon: const Icon(Icons.event_available),
                                    label: Text(
                                      l.availableRooms > 0
                                          ? 'Request reservation'
                                          : 'Full',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                    ),
                                    onPressed: _message,
                                    icon: const Icon(Icons.chat_bubble_outline),
                                    label: const Text('Message owner'),
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 32),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ownerCard(Listing l) => DepthCard(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: AppColors.lavender,
            child: Icon(Icons.person_outline, color: AppColors.deep),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Owner', style: Theme.of(context).textTheme.titleLarge),
                Text(
                  l.ownerName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _priceCard(Listing l) => DepthCard(
    tilt: true,
    gradient: AppGradients.primary,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '₱${l.monthlyRent.toStringAsFixed(0)} / month',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'Deposit ₱${l.deposit.toStringAsFixed(0)}   ·   Other fees ₱${l.otherFees.toStringAsFixed(0)}',
            style: const TextStyle(color: Colors.white),
          ),
          if (l.priceUpdatedAt != null)
            Text(
              'Price last updated ${_date.format(l.priceUpdatedAt!)}',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
        ],
      ),
    ),
  );

  Widget _travelCard(TravelInfo t) {
    Widget item(IconData i, String label, int? min) => Expanded(
      child: Column(
        children: [
          Icon(i, color: AppColors.purple),
          const SizedBox(height: 4),
          Text('$min min', style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
    return DepthCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${t.straightKm.toStringAsFixed(1)} km from CatSU (about ${t.roadKm.toStringAsFixed(1)} km by road)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                item(Icons.directions_walk, 'Walk', t.minutes['walk']),
                item(
                  Icons.electric_rickshaw,
                  'Tricycle',
                  t.minutes['tricycle'],
                ),
                item(Icons.two_wheeler, 'Motorcycle', t.minutes['motorcycle']),
                item(Icons.directions_car, 'Car', t.minutes['car']),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _directions,
              icon: const Icon(Icons.directions),
              label: const Text('Directions in Google Maps'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _utilitiesCard(Listing l) => DepthCard(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Water, electricity & Wi-Fi',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          for (final e in utilityKeys.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Icon(
                    e.key == 'water'
                        ? Icons.water_drop_outlined
                        : e.key == 'wifi'
                        ? Icons.wifi
                        : Icons.bolt,
                    size: 20,
                    color: AppColors.purple,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    e.value,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  Text(l.utilities[e.key]!.label),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  Widget _photos(Listing l) {
    final urls = l.images[section]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Photos', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final e in imageSections.entries)
              ChoiceChip(
                label: Text('${e.value} (${l.images[e.key]!.length})'),
                selected: section == e.key,
                onSelected: (_) => setState(() => section = e.key),
              ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 190,
          child: urls.isEmpty
              ? const Center(child: Text('No photos in this section yet.'))
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: urls.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => SizedBox(
                    width: 280,
                    child: DepthCard(
                      onTap: () => _zoom(urls[i]),
                      child: NetImage(urls[i]),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _history(Listing l) => StreamBuilder<List<PricePoint>>(
    stream: DataService.priceHistory(l.id),
    builder: (context, s) {
      final h = s.data ?? [];
      if (h.length < 2) return const SizedBox.shrink();
      return DepthCard(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Price history',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < h.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Text(h[i].at == null ? '…' : _date.format(h[i].at!)),
                      const Spacer(),
                      Text(
                        '₱${h[i].rent.toStringAsFixed(0)}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (i < h.length - 1 && h[i].rent != h[i + 1].rent)
                        Icon(
                          h[i].rent > h[i + 1].rent
                              ? Icons.arrow_upward
                              : Icons.arrow_downward,
                          size: 16,
                          color: h[i].rent > h[i + 1].rent
                              ? AppColors.full
                              : AppColors.available,
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
