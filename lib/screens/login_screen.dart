import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _server = TextEditingController();
  bool _busy = false;
  bool _showServer = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _server.text = context.read<AppState>().api.baseUrl;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _server.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final state = context.read<AppState>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final url = _server.text.trim();
      if (url.isNotEmpty && url != state.api.baseUrl) {
        await state.api.setServerUrl(url);
      }
      await state.login(_email.text.trim(), _password.text);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Could not reach the server');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: FH.navy,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(Icons.savings,
                          color: FH.mintStrong, size: 32),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Personal Finance',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "Your household's fiscal harmony",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: FH.muted),
                  ),
                  const SizedBox(height: 32),
                  FHCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('EMAIL', style: FH.labelCaps),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          decoration:
                              const InputDecoration(hintText: 'you@example.com'),
                        ),
                        const SizedBox(height: 16),
                        Text('PASSWORD', style: FH.labelCaps),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _password,
                          obscureText: true,
                          onSubmitted: (_) => _busy ? null : _submit(),
                          decoration:
                              const InputDecoration(hintText: '••••••••'),
                        ),
                        if (_showServer) ...[
                          const SizedBox(height: 16),
                          Text('SERVER', style: FH.labelCaps),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _server,
                            keyboardType: TextInputType.url,
                            autocorrect: false,
                            decoration: const InputDecoration(
                                hintText: kDefaultServerUrl),
                          ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 14),
                          ErrorBanner(_error!),
                        ],
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: _busy ? null : _submit,
                          child: Text(_busy ? 'Signing in…' : 'Sign In'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => setState(() => _showServer = !_showServer),
                    child: Text(
                      _showServer ? 'Hide server settings' : 'Server settings',
                      style: const TextStyle(fontSize: 13, color: FH.faint),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
