import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/api/api_endpoints.dart';
import 'dart:math';

/// Login Screen supporting SSO OAuth and Direct Session Credentials
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Launch UniTo SSO OAuth in external browser/custom tabs
  Future<void> _launchOAuth() async {
    try {
      final state = _generateRandomString(40);
      final oauthUrl = Uri.parse(
        '${OAuthConfig.oauthBaseUri}/authorize?'
        'response_type=code&'
        'client_id=${Uri.encodeComponent(OAuthConfig.oauthClientId)}&'
        'redirect_uri=${Uri.encodeComponent(OAuthConfig.redirectUri)}&'
        'scope=${Uri.encodeComponent(OAuthConfig.oauthScope)}&'
        'state=$state',
      );

      if (await canLaunchUrl(oauthUrl)) {
        await launchUrl(
          oauthUrl,
          mode: LaunchMode.externalApplication,
        );
      } else {
        throw 'Could not launch SSO URL';
      }
    } catch (e) {
      ref.read(authProvider.notifier).state = AuthState.error('OAuth Error: $e');
    }
  }

  String _generateRandomString(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rnd = Random();
    return String.fromCharCodes(
      Iterable.generate(
        length,
        (_) => chars.codeUnitAt(rnd.nextInt(chars.length)),
      ),
    );
  }

  /// Direct login with credentials
  Future<void> _handleDirectLogin() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      ref.read(authProvider.notifier).state = AuthState.error('Please enter both username and password');
      return;
    }

    try {
      await ref.read(authProvider.notifier).loginWithDirectCredentials(
            username: username,
            password: password,
          );
    } catch (e) {
      ref.read(authProvider.notifier).state = AuthState.error('Login Failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authProvider);
    final isLoading = authState.isLoading;
    final errorMessage = authState.error;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Logo/Header
                Icon(
                  Icons.school,
                  size: 80,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'UniTo Client',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Unofficial Modern Client for UniTo',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 48),

                if (errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      errorMessage,
                      style: TextStyle(color: theme.colorScheme.onErrorContainer),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Login Tabs
                DefaultTabController(
                  length: 2,
                  child: Column(
                    children: [
                      TabBar(
                        labelColor: theme.colorScheme.primary,
                        unselectedLabelColor: theme.colorScheme.onSurface.withOpacity(0.6),
                        indicatorColor: theme.colorScheme.primary,
                        tabs: const [
                          Tab(text: 'SSO (Recommended)'),
                          Tab(text: 'Direct Login'),
                        ],
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 300,
                        child: TabBarView(
                          children: [
                            // SSO Tab
                            Column(
                              children: [
                                const Text(
                                  'Sign in using the official University of Turin portal.',
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 32),
                                ElevatedButton.icon(
                                  onPressed: isLoading ? null : _launchOAuth,
                                  icon: const Icon(Icons.login),
                                  label: const Text('Login via UniTo SSO'),
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                      horizontal: 32,
                                    ),
                                  ),
                                ),
                                if (isLoading) ...[
                                  const SizedBox(height: 24),
                                  const CircularProgressIndicator(),
                                ],
                              ],
                            ),
                            // Direct Login Tab
                            Column(
                              children: [
                                TextField(
                                  controller: _usernameController,
                                  decoration: const InputDecoration(
                                    labelText: 'Username',
                                    hintText: 'e.g. m.rossi',
                                    border: OutlineInputBorder(),
                                  ),
                                  textInputAction: TextInputAction.next,
                                ),
                                const SizedBox(height: 16),
                                TextField(
                                  controller: _passwordController,
                                  decoration: const InputDecoration(
                                    labelText: 'Password',
                                    border: OutlineInputBorder(),
                                  ),
                                  obscureText: true,
                                  onSubmitted: (_) => _handleDirectLogin(),
                                ),
                                const SizedBox(height: 24),
                                ElevatedButton(
                                  onPressed: isLoading ? null : _handleDirectLogin,
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(56),
                                  ),
                                  child: isLoading
                                      ? const CircularProgressIndicator()
                                      : const Text('Login'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}