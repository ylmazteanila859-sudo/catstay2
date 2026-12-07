import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'core/tiles.dart';
import 'firebase_options.dart';
import 'models.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/erd_screen.dart';
import 'screens/owner/owner_shell.dart';
import 'screens/student/student_shell.dart';
import 'services/auth_service.dart';
import 'services/session_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Offline cache: listings, prices and reservations already loaded stay readable.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
  await initTileCache();
  // Device frames (phones/tablets) only while testing on web or a laptop. Delete to remove.
  final desktopOrWeb =
      kIsWeb ||
      const [
        TargetPlatform.windows,
        TargetPlatform.macOS,
        TargetPlatform.linux,
      ].contains(defaultTargetPlatform);
  final previewEnabled = kDebugMode && desktopOrWeb;

  runApp(
    DevicePreview(enabled: previewEnabled, builder: (_) => const CatStayApp()),
  );
}

class CatStayApp extends StatelessWidget {
  const CatStayApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CatStay',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    themeMode: ThemeMode.system,
    locale: DevicePreview.locale(context),
    builder: DevicePreview.appBuilder,
    routes: {'/erd': (_) => const ErdScreen()},
    home: const AuthGate(),
  );
}

/// Decides which interface to show: guest, student, owner, admin, or blocked.
/// A signed-in person stays signed in (even after closing the app) for 15 days.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: AuthService.authChanges,
    builder: (context, snap) {
      if (snap.connectionState == ConnectionState.waiting) {
        return const _Splash();
      }
      final fbUser = snap.data;
      if (fbUser == null) return const StudentShell(user: null); // guest
      return _SessionGate(
        child: StreamBuilder<AppUser?>(
          stream: AuthService.userStream(fbUser.uid),
          builder: (context, us) {
            if (us.hasError) {
              return _ProfileLoadError(error: us.error.toString());
            }
            if (us.connectionState == ConnectionState.waiting) {
              return const _Splash();
            }
            final u = us.data;
            if (u == null) return _MissingProfileScreen(user: fbUser);
            if (u.isBlocked) return _BlockedScreen(user: u);
            switch (u.role) {
              case 'owner':
                return OwnerShell(user: u);
              case 'admin':
                return AdminShell(user: u);
              default:
                return StudentShell(user: u);
            }
          },
        ),
      );
    },
  );
}

/// Signs the person out when their last login is older than 15 days.
class _SessionGate extends StatefulWidget {
  final Widget child;
  const _SessionGate({required this.child});
  @override
  State<_SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<_SessionGate> {
  late final Future<bool> _ok = _check();

  Future<bool> _check() async {
    try {
      final ok = await SessionService.isValid().timeout(
        SessionService.storageTimeout,
      );
      if (!ok) await AuthService.signOut();
      return ok;
    } on Exception catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'CatStay session gate',
          context: ErrorDescription(
            'while checking the local login timestamp; continuing with the '
            'Firebase session',
          ),
        ),
      );
      return true;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _ok,
    builder: (context, s) => s.data == true ? widget.child : const _Splash(),
  );
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _MissingProfileScreen extends StatefulWidget {
  final User user;
  const _MissingProfileScreen({required this.user});

  @override
  State<_MissingProfileScreen> createState() => _MissingProfileScreenState();
}

class _MissingProfileScreenState extends State<_MissingProfileScreen> {
  String role = 'student';
  bool restoring = false;
  String? error;

  Future<void> _restore() async {
    setState(() {
      restoring = true;
      error = null;
    });
    try {
      await AuthService.restoreMissingProfile(widget.user, role: role);
    } catch (e) {
      if (mounted) {
        setState(() => error = 'Could not restore your profile: $e');
      }
    } finally {
      if (mounted) setState(() => restoring = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Restore account'),
      actions: [
        TextButton(
          onPressed: restoring ? null : AuthService.signOut,
          child: const Text('Sign out'),
        ),
      ],
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Your account profile is missing from the database. '
                'Choose an account type to recreate it.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                children: [
                  ChoiceChip(
                    label: const Text('Student'),
                    selected: role == 'student',
                    onSelected: restoring
                        ? null
                        : (selected) {
                            if (selected) setState(() => role = 'student');
                          },
                  ),
                  ChoiceChip(
                    label: const Text('Property owner'),
                    selected: role == 'owner',
                    onSelected: restoring
                        ? null
                        : (selected) {
                            if (selected) setState(() => role = 'owner');
                          },
                  ),
                ],
              ),
              if (role == 'owner') ...[
                const SizedBox(height: 8),
                const Text(
                  'An admin must approve the restored owner account before '
                  'you can add listings.',
                  textAlign: TextAlign.center,
                ),
              ],
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: restoring ? null : _restore,
                child: Text(restoring ? 'Restoring…' : 'Restore profile'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ProfileLoadError extends StatelessWidget {
  final String error;
  const _ProfileLoadError({required this.error});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Could not load your account profile. Check your connection '
              'and try again.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(error, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: AuthService.signOut,
              child: const Text('Sign out'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _BlockedScreen extends StatelessWidget {
  final AppUser user;
  const _BlockedScreen({required this.user});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.block, size: 64, color: AppColors.full),
            const SizedBox(height: 16),
            Text(
              user.status == 'banned'
                  ? 'This account has been banned.'
                  : 'This account is suspended.',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Contact the CatStay admin if you think this is a mistake.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: AuthService.signOut,
              child: const Text('Sign out'),
            ),
          ],
        ),
      ),
    ),
  );
}
