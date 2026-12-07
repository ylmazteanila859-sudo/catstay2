import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/nav3d.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models.dart';
import '../../services/auth_service.dart';
import '../../services/data_service.dart';

/// Admin interface: dashboard, users, listing approval, announcements.
/// Every action is written to the auditLogs collection.
class AdminShell extends StatefulWidget {
  final AppUser user;
  const AdminShell({super.key, required this.user});
  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int idx = 0;
  @override
  Widget build(BuildContext context) {
    final a = widget.user;
    final pages = [
      _Dashboard(admin: a),
      _Users(admin: a),
      _Listings(admin: a),
      _Announcements(admin: a),
    ];
    return Scaffold(
      appBar: AppBar(
          title: const Text('CatStay Admin'),
          backgroundColor: Colors.transparent,
          actions: const [
            IconButton(
                onPressed: AuthService.signOut, icon: Icon(Icons.logout))
          ]),
      extendBodyBehindAppBar: false,
      body: GradientBg(child: pages[idx]),
      bottomNavigationBar: Nav3D(
        index: idx,
        onTap: (i) => setState(() => idx = i),
        items: const [
          NavItem(Icons.dashboard_outlined, Icons.dashboard, 'Dashboard'),
          NavItem(Icons.people_outline, Icons.people, 'Users'),
          NavItem(Icons.home_work_outlined, Icons.home_work, 'Listings'),
          NavItem(Icons.campaign_outlined, Icons.campaign, 'Announce'),
        ],
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  final AppUser admin;
  const _Dashboard({required this.admin});
  @override
  Widget build(BuildContext context) {
    Widget stat(String label, Future<int> f, IconData icon) =>
        FutureBuilder<int>(
          future: f,
          builder: (_, s) => DepthCard(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: AppColors.purple),
                    const SizedBox(height: 6),
                    Text('${s.data ?? '…'}',
                        style: Theme.of(context).textTheme.headlineMedium),
                    Text(label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12)),
                  ]),
            ),
          ),
        );
    return ListView(padding: const EdgeInsets.all(16), children: [
      GridView.extent(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        maxCrossAxisExtent: 170,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        children: [
          stat(
              'Students',
              DataService.count('users', field: 'role', equals: 'student'),
              Icons.school),
          stat(
              'Owners',
              DataService.count('users', field: 'role', equals: 'owner'),
              Icons.home),
          stat(
              'Live listings',
              DataService.count('listings',
                  field: 'status', equals: 'approved'),
              Icons.check_circle),
          stat(
              'Waiting approval',
              DataService.count('listings', field: 'status', equals: 'pending'),
              Icons.hourglass_top),
          stat('Reservations', DataService.count('reservations'),
              Icons.event_available),
        ],
      ),
      const SizedBox(height: 20),
      _BannerSetting(admin: admin),
    ]);
  }
}

/// Lets the admin change the big photo at the top of the home screen (paste an image link).
class _BannerSetting extends StatefulWidget {
  final AppUser admin;
  const _BannerSetting({required this.admin});
  @override
  State<_BannerSetting> createState() => _BannerSettingState();
}

class _BannerSettingState extends State<_BannerSetting> {
  final ctrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    return DepthCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Home banner photo',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          const Text(
              'Paste a link to a large photo (https://…). Leave empty to use the default.',
              style: TextStyle(fontSize: 12)),
          const SizedBox(height: 10),
          TextField(
              controller: ctrl,
              decoration: const InputDecoration(
                  labelText: 'Image link', hintText: 'https://')),
          const SizedBox(height: 10),
          FilledButton(
              onPressed: () async {
                await DataService.setHeroUrl(widget.admin.uid, ctrl.text);
                if (mounted) {
                  messenger.showSnackBar(
                      const SnackBar(content: Text('Banner updated.')));
                }
              },
              child: const Text('Save banner')),
        ]),
      ),
    );
  }
}

class _Users extends StatelessWidget {
  final AppUser admin;
  const _Users({required this.admin});
  @override
  Widget build(BuildContext context) => StreamBuilder<List<AppUser>>(
        stream: DataService.allUsers(),
        builder: (context, s) {
          final list = (s.data ?? []).where((u) => u.role != 'admin').toList();
          if (list.isEmpty) return const Center(child: Text('No users yet.'));
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final u = list[i];
              return ListTile(
                title: Text(u.name),
                subtitle: Text(
                    '${u.email} · ${u.role}${u.role == 'owner' ? (u.approved ? ' · approved' : ' · NOT approved') : ''} · ${u.status}'),
                trailing: PopupMenuButton<String>(
                  onSelected: (a) {
                    switch (a) {
                      case 'approve':
                        DataService.updateUser(admin.uid, u.uid,
                            {'approved': true}, 'approve_owner');
                      case 'revoke':
                        DataService.updateUser(admin.uid, u.uid,
                            {'approved': false}, 'revoke_owner');
                      case 'suspend':
                        DataService.updateUser(
                            admin.uid,
                            u.uid,
                            {
                              'status': 'suspended',
                              'suspendedUntil': Timestamp.fromDate(
                                  DateTime.now().add(const Duration(days: 7)))
                            },
                            'suspend_7d');
                      case 'ban':
                        DataService.updateUser(
                            admin.uid, u.uid, {'status': 'banned'}, 'ban');
                      case 'restore':
                        DataService.updateUser(
                            admin.uid,
                            u.uid,
                            {'status': 'active', 'suspendedUntil': null},
                            'restore');
                    }
                  },
                  itemBuilder: (_) => [
                    if (u.role == 'owner' && !u.approved)
                      const PopupMenuItem(
                          value: 'approve', child: Text('Approve owner')),
                    if (u.role == 'owner' && u.approved)
                      const PopupMenuItem(
                          value: 'revoke', child: Text('Revoke approval')),
                    const PopupMenuItem(
                        value: 'suspend', child: Text('Suspend 7 days')),
                    const PopupMenuItem(value: 'ban', child: Text('Ban')),
                    const PopupMenuItem(
                        value: 'restore', child: Text('Restore')),
                  ],
                ),
              );
            },
          );
        },
      );
}

class _Listings extends StatelessWidget {
  final AppUser admin;
  const _Listings({required this.admin});
  @override
  Widget build(BuildContext context) => StreamBuilder<List<Listing>>(
        stream: DataService.allListings(),
        builder: (context, s) {
          final list = s.data ?? [];
          if (list.isEmpty) {
            return const Center(child: Text('No listings yet.'));
          }
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final l = list[i];
              return ListTile(
                leading: SizedBox(
                    width: 56,
                    height: 56,
                    child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: NetImage(l.cover, seed: l.id))),
                title: Text(l.name),
                subtitle: Text(
                    '${l.ownerName} · ₱${l.monthlyRent.toStringAsFixed(0)}'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  StatusChip(l.status),
                  PopupMenuButton<String>(
                    onSelected: (a) async {
                      if (a == 'remove') {
                        await DataService.deleteListing(l.id);
                        await DataService.audit(
                            admin.uid, 'listing_removed', 'listing:${l.id}');
                      } else {
                        await DataService.setListingStatus(admin.uid, l, a);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'approved', child: Text('Approve')),
                      PopupMenuItem(value: 'hidden', child: Text('Hide')),
                      PopupMenuItem(value: 'remove', child: Text('Remove')),
                    ],
                  ),
                ]),
              );
            },
          );
        },
      );
}

class _Announcements extends StatefulWidget {
  final AppUser admin;
  const _Announcements({required this.admin});
  @override
  State<_Announcements> createState() => _AnnouncementsState();
}

class _AnnouncementsState extends State<_Announcements> {
  final title = TextEditingController(), body = TextEditingController();
  String audience = 'all';

  @override
  Widget build(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    return ListView(padding: const EdgeInsets.all(16), children: [
      DepthCard(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('New announcement',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Title')),
            const SizedBox(height: 12),
            TextField(
                controller: body,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Message')),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final a in const ['all', 'students', 'owners'])
                ChoiceChip(
                    label: Text(a == 'all'
                        ? 'Everyone'
                        : a[0].toUpperCase() + a.substring(1)),
                    selected: audience == a,
                    onSelected: (_) => setState(() => audience = a)),
            ]),
            const SizedBox(height: 12),
            FilledButton(
                onPressed: () async {
                  if (title.text.trim().isEmpty || body.text.trim().isEmpty) {
                    return;
                  }
                  await DataService.postAnnouncement(widget.admin.uid,
                      title.text.trim(), body.text.trim(), audience);
                  title.clear();
                  body.clear();
                  if (mounted) {
                    messenger.showSnackBar(
                        const SnackBar(content: Text('Announcement posted.')));
                  }
                },
                child: const Text('Post announcement')),
          ]),
        ),
      ),
      const SizedBox(height: 16),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: DataService.announcements(),
        builder: (context, s) => Column(children: [
          for (final d in s.data?.docs ?? [])
            ListTile(
                title: Text(d['title'] ?? ''),
                subtitle: Text('${d['body'] ?? ''}\nTo: ${d['audience']}'),
                isThreeLine: true),
        ]),
      ),
    ]);
  }
}
