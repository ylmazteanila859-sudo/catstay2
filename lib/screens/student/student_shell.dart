import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/nav3d.dart';
import '../../core/widgets.dart';
import '../../models.dart';
import '../auth/login_screen.dart';
import '../shared/chat_screens.dart';
import '../shared/reservations_screen.dart';
import 'explore_screen.dart';
import 'favorites_screen.dart';
import 'map_screen.dart';

/// Student interface. [user] == null means the person is a guest.
class StudentShell extends StatefulWidget {
  final AppUser? user;
  const StudentShell({super.key, required this.user});
  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int idx = 0;
  final filter = ListingFilter();

  @override
  void dispose() {
    filter.dispose();
    super.dispose();
  }

  void _login() => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const LoginScreen()),
  );

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    final pages = <Widget>[
      ExploreScreen(user: u),
      MapScreen(user: u),
      u == null
          ? LockedView(
              message: 'Log in to save favorite rooms.',
              onLogin: _login,
            )
          : FavoritesScreen(user: u),
      u == null
          ? LockedView(message: 'Log in to reserve a room.', onLogin: _login)
          : ReservationsScreen(user: u, asOwner: false),
      u == null
          ? LockedView(message: 'Log in to message owners.', onLogin: _login)
          : MessagesScreen(user: u),
    ];
    return ChangeNotifierProvider.value(
      value: filter,
      child: Scaffold(
        body: GradientBg(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOut,
            child: KeyedSubtree(key: ValueKey(idx), child: pages[idx]),
          ),
        ),
        bottomNavigationBar: Nav3D(
          index: idx,
          onTap: (i) => setState(() => idx = i),
          items: const [
            NavItem(Icons.explore_outlined, Icons.explore, 'Explore'),
            NavItem(Icons.map_outlined, Icons.map, 'Map'),
            NavItem(Icons.favorite_border, Icons.favorite, 'Saved'),
            NavItem(
              Icons.event_available_outlined,
              Icons.event_available,
              'Reservations',
            ),
            NavItem(Icons.chat_bubble_outline, Icons.chat_bubble, 'Messages'),
          ],
        ),
      ),
    );
  }
}
