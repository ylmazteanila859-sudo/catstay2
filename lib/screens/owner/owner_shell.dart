import 'package:flutter/material.dart';

import '../../core/nav3d.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models.dart';
import '../../services/auth_service.dart';
import '../../services/data_service.dart';
import '../shared/chat_screens.dart';
import '../shared/notifications.dart';
import '../shared/reservations_screen.dart';
import 'listing_form_screen.dart';

/// Owner interface: own listings, incoming requests, messages.
class OwnerShell extends StatefulWidget {
  final AppUser user;
  const OwnerShell({super.key, required this.user});
  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
  int idx = 0;

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    final pages = [
      _MyListings(user: u),
      ReservationsScreen(user: u, asOwner: true),
      MessagesScreen(user: u),
    ];
    return Scaffold(
      body: GradientBg(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          child: KeyedSubtree(key: ValueKey(idx), child: pages[idx]),
        ),
      ),
      bottomNavigationBar: Nav3D(
        index: idx,
        onTap: (i) => setState(() => idx = i),
        items: const [
          NavItem(Icons.home_work_outlined, Icons.home_work, 'My listings'),
          NavItem(Icons.inbox_outlined, Icons.inbox, 'Requests'),
          NavItem(Icons.chat_bubble_outline, Icons.chat_bubble, 'Messages'),
        ],
      ),
    );
  }
}

class _MyListings extends StatelessWidget {
  final AppUser user;
  const _MyListings({required this.user});

  @override
  Widget build(BuildContext context) {
    void openForm([Listing? l]) => Navigator.push(context,
        MaterialPageRoute(builder: (_) => ListingFormScreen(owner: user, existing: l)));
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('Hi ${user.name.split(' ').first}'),
        backgroundColor: Colors.transparent,
        actions: [
          NotificationBell(user: user),
          if (MediaQuery.of(context).size.width < 900)
            IconButton(
                tooltip: 'Sign out',
                onPressed: AuthService.signOut,
                icon: const Icon(Icons.logout))
        ],
      ),
      floatingActionButton: user.approved
          ? FloatingActionButton.extended(
              onPressed: () => openForm(),
              icon: const Icon(Icons.add),
              label: const Text('Add listing'))
          : null,
      body: Column(children: [
        if (!user.approved)
          Container(
            width: double.infinity,
            color: AppColors.sunrise.withAlpha(60),
            padding: const EdgeInsets.all(14),
            child: const Text(
                'Your owner account is waiting for admin approval. You can post listings once approved.'),
          ),
        Expanded(
          child: StreamBuilder<List<Listing>>(
            stream: DataService.ownerListings(user.uid),
            builder: (context, s) {
              final list = s.data ?? [];
              if (list.isEmpty) {
                return const Center(child: Text('No listings yet. Tap "Add listing" to start.'));
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final l = list[i];
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: DepthCard(
                        margin: const EdgeInsets.only(bottom: 18),
                        child: Column(children: [
                          SizedBox(height: 150, width: double.infinity, child: NetImage(l.cover, seed: l.id)),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Expanded(
                                    child: Text(l.name,
                                        style: Theme.of(context).textTheme.titleLarge)),
                                StatusChip(l.status),
                              ]),
                              Text('₱${l.monthlyRent.toStringAsFixed(0)}/month'),
                              const SizedBox(height: 8),
                              Row(children: [
                                AvailBadge(l),
                                const SizedBox(width: 8),
                                IconButton.outlined(
                                    tooltip: 'Mark a room as taken',
                                    onPressed: l.availableRooms > 0
                                        ? () => DataService.adjustRooms(l, -1)
                                        : null,
                                    icon: const Icon(Icons.remove)),
                                IconButton.outlined(
                                    tooltip: 'Mark a room as available',
                                    onPressed: () => DataService.adjustRooms(l, 1),
                                    icon: const Icon(Icons.add)),
                                const Spacer(),
                                TextButton.icon(
                                    onPressed: () => openForm(l),
                                    icon: const Icon(Icons.edit),
                                    label: const Text('Edit')),
                              ]),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}
