import 'package:flutter/material.dart';
import '../services/api_service.dart';

class SettingsScreen extends StatefulWidget {
  final LibrairieApiService apiService;
  const SettingsScreen({super.key, required this.apiService});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _urlCtrl = TextEditingController();
  final _tokenCtrl = TextEditingController();
  bool _loading = true;
  String? _status;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final (url, token) = await widget.apiService.loadCredentials();
    _urlCtrl.text = url;
    _tokenCtrl.text = token;
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    await widget.apiService.saveCredentials(
      baseUrl: _urlCtrl.text,
      token: _tokenCtrl.text,
    );
    if (!mounted) return;
    setState(() => _status = 'Paramètres enregistrés.');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('URL et jeton API enregistrés.')),
    );
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _tokenCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Connexion API')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _urlCtrl,
                    decoration: const InputDecoration(
                      labelText: 'URL Django / cloudflared',
                      hintText: 'https://xxxx.trycloudflare.com',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _tokenCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Jeton ApiToken',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save),
                    label: const Text('Enregistrer'),
                  ),
                  if (_status != null) ...[
                    const SizedBox(height: 12),
                    Text(_status!, style: const TextStyle(color: Colors.green)),
                  ],
                ],
              ),
            ),
    );
  }
}