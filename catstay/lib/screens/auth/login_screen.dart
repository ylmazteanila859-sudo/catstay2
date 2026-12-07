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
            role: role);
      }
      await SessionService.markLogin();
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message ?? 'Something went wrong.');
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent),
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: const BoxDecoration(gradient: AppGradients.login),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: DepthCard(
                tilt: true,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(isLogin ? 'Welcome back' : 'Create your account',
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 4),
                    const Text('CatStay · Boarding houses near CatSU Virac'),
                    const SizedBox(height: 20),
                    if (!isLogin) ...[
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                              value: 'student',
                              label: Text('Student'),
                              icon: Icon(Icons.school_outlined)),
                          ButtonSegment(
                              value: 'owner',
                              label: Text('Owner'),
                              icon: Icon(Icons.home_work_outlined)),
                        ],
                        selected: {role},
                        onSelectionChanged: (s) =>
                            setState(() => role = s.first),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                          controller: name,
                          decoration:
                              const InputDecoration(labelText: 'Full name')),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(labelText: 'Email')),
                    const SizedBox(height: 12),
                    TextField(
                      controller: pass,
                      obscureText: hide,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        suffixIcon: IconButton(
                            icon: Icon(
                                hide ? Icons.visibility : Icons.visibility_off),
                            onPressed: () => setState(() => hide = !hide)),
                      ),
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(error!,
                            style: const TextStyle(color: AppColors.full)),
                      ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                          onPressed: busy ? null : _submit,
                          child: Text(busy
                              ? 'Please wait…'
                              : (isLogin ? 'Log in' : 'Sign up'))),
                    ),
                    if (isLogin)
                      TextButton(
                        onPressed: () async {
                          if (email.text.trim().isEmpty) {
                            setState(() => error = 'Enter your email first.');
                            return;
                          }
                          await AuthService.resetPassword(email.text);
                          if (mounted) {
                            messenger.showSnackBar(const SnackBar(
                                content: Text('Password reset email sent.')));
                          }
                        },
                        child: const Text('Forgot password?'),
                      ),
                    TextButton(
                      onPressed: () => setState(() {
                        isLogin = !isLogin;
                        error = null;
                      }),
                      child: Text(isLogin
                          ? 'No account yet? Sign up'
                          : 'Already have an account? Log in'),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
