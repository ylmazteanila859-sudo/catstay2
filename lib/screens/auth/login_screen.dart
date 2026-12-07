import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../services/auth_service.dart';
import '../../services/session_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool isLogin = true, busy = false, hide = true;
  String role = 'student';
  String? error;
  final name = TextEditingController(),
      email = TextEditingController(),
      pass = TextEditingController();

  Future<void> _submit() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (isLogin) {
        await AuthService.signIn(email.text, pass.text);
      } else {
        if (name.text.trim().isEmpty) throw 'Please enter your name.';
        await AuthService.signUp(
          email: email.text,
          password: pass.text,
          name: name.text,
          role: role,
        );
      }
      String? sessionWarning;
      try {
        await SessionService.markLogin().timeout(SessionService.storageTimeout);
      } on Exception catch (e, stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: e,
            stack: stackTrace,
            library: 'CatStay session storage',
            context: ErrorDescription('while saving the login timestamp'),
          ),
        );
        sessionWarning =
            'You are signed in, but this device could not save your session. '
            'You may need to sign in again later.';
      }
      if (mounted) {
        final messenger = ScaffoldMessenger.maybeOf(context);
        Navigator.of(context).popUntil((r) => r.isFirst);
        if (sessionWarning != null) {
          messenger?.showSnackBar(SnackBar(content: Text(sessionWarning)));
        }
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => error = _authErrorMessage(e));
    } on FirebaseException catch (e) {
      if (mounted) setState(() => error = _firebaseErrorMessage(e));
    } catch (e) {
      if (mounted) {
        setState(() => error = e is String ? e : e.toString());
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String _authErrorMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-credential':
      case 'user-not-found':
      case 'wrong-password':
        return 'Email or password is incorrect.';
      case 'user-disabled':
        return 'This account has been disabled. Contact support.';
      case 'email-already-in-use':
        return 'An account with this email already exists. Log in instead.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'weak-password':
        return 'Choose a stronger password.';
      case 'operation-not-allowed':
        return 'Email and password authentication is not enabled in Firebase.';
      case 'network-request-failed':
        return 'Could not reach Firebase. Check your internet connection.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a while, then try again.';
      default:
        return error.message ??
            (isLogin
                ? 'Could not log in. Please try again.'
                : 'Could not create your account.');
    }
  }

  String _firebaseErrorMessage(FirebaseException error) {
    if (error.plugin == 'cloud_firestore' &&
        error.code == 'permission-denied') {
      return 'Firebase blocked profile creation. Deploy the latest Firestore '
          'rules, then try signing up again.';
    }
    if (error.code == 'unavailable') {
      return 'Could not save your profile. Check your internet connection and '
          'try again.';
    }
    return error.message ?? 'Could not finish setting up your account.';
  }

  Future<void> _sendPasswordReset(ScaffoldMessengerState messenger) async {
    if (email.text.trim().isEmpty) {
      setState(() => error = 'Enter your email first.');
      return;
    }
    setState(() => error = null);
    try {
      await AuthService.resetPassword(email.text);
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Password reset email sent.')),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => error = _authErrorMessage(e));
    } on FirebaseException catch (e) {
      if (mounted) setState(() => error = _firebaseErrorMessage(e));
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: const BoxDecoration(gradient: AppGradients.login),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 36 / 255),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 46 / 255),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x1A2B2250),
                                  blurRadius: 16,
                                  offset: Offset(0, 8),
                                ),
                              ],
                            ),
                            child: const AppLogo(size: 52, borderRadius: 16),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'CatStay',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              Text(
                                'Boarding houses near CatSU',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Colors.white.withValues(
                                        alpha: 204,
                                      ),
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    DepthCard(
                      tilt: true,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.lilacLight,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                isLogin ? 'Welcome back' : 'Create account',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: AppColors.deep,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              isLogin
                                  ? 'Sign in to continue'
                                  : 'Join the CatStay community',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(color: AppColors.deep),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 22),
                            if (!isLogin) ...[
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: AppColors.lilacLight,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: SegmentedButton<String>(
                                  segments: const [
                                    ButtonSegment(
                                      value: 'student',
                                      label: Text('Student'),
                                      icon: Icon(Icons.school_outlined),
                                    ),
                                    ButtonSegment(
                                      value: 'owner',
                                      label: Text('Owner'),
                                      icon: Icon(Icons.home_work_outlined),
                                    ),
                                  ],
                                  selected: {role},
                                  onSelectionChanged: (s) =>
                                      setState(() => role = s.first),
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextField(
                                controller: name,
                                decoration: const InputDecoration(
                                  labelText: 'Full name',
                                  prefixIcon: Icon(
                                    Icons.person_outline_rounded,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            TextField(
                              controller: email,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Email address',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: pass,
                              obscureText: hide,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    hide
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () => setState(() => hide = !hide),
                                ),
                              ),
                            ),
                            if (error != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 14),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.full.withValues(
                                      alpha: 20 / 255,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    error!,
                                    style: const TextStyle(
                                      color: AppColors.full,
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 18),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: busy ? null : _submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.purple,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 18,
                                  ),
                                ),
                                child: Text(
                                  busy
                                      ? 'Please wait…'
                                      : (isLogin ? 'Log in' : 'Sign up'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            if (isLogin)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: TextButton(
                                  onPressed: busy
                                      ? null
                                      : () => _sendPasswordReset(messenger),
                                  child: const Text('Forgot password?'),
                                ),
                              ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () => setState(() {
                                isLogin = !isLogin;
                                error = null;
                              }),
                              child: Text(
                                isLogin
                                    ? 'No account yet? Sign up'
                                    : 'Already have an account? Log in',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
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
            ),
          ),
        ),
      ),
    );
  }
}
