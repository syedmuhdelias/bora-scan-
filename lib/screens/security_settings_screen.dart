import 'package:borascan/services/security_service.dart';
import 'package:borascan/services/temp_file_service.dart';
import 'package:borascan/utils/constants.dart';
import 'package:flutter/material.dart';

class SecuritySettingsScreen extends StatefulWidget {
  const SecuritySettingsScreen({super.key});

  @override
  State<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
  final SecurityService _security = SecurityService.instance;
  bool _loading = true;
  bool _appLock = false;
  bool _requireAuth = true;
  bool _encryptDocs = false;
  bool _encryptSigs = false;
  bool _blockScreenshots = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _appLock = _security.isAppLockEnabled;
      _requireAuth = _security.requireAuthOnOpen;
      _encryptDocs = _security.encryptDocuments;
      _encryptSigs = _security.encryptSignatures;
      _blockScreenshots = _security.blockScreenshots;
      _loading = false;
    });
  }

  Future<void> _clearTempFiles() async {
    await TempFileService.instance.cleanupOnStartup();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Temporary files cleared.')),
    );
  }

  Widget _statusCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Security Status',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            _StatusRow(
              label: 'App Lock',
              enabled: _appLock && _requireAuth,
            ),
            _StatusRow(
              label: 'Document Encryption',
              enabled: _encryptDocs,
            ),
            _StatusRow(
              label: 'Signature Encryption',
              enabled: _encryptSigs,
            ),
            _StatusRow(
              label: 'Screenshot Protection',
              enabled: _blockScreenshots,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Security')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _statusCard(),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Enable App Lock'),
                  subtitle: const Text(
                    'Require device authentication to open BoraScan',
                  ),
                  value: _appLock,
                  onChanged: (value) async {
                    if (value) {
                      final result = await _security.authenticate(
                        reason: 'Confirm app lock setup',
                      );
                      if (!result.success) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              result.message ??
                                  'Authentication required to enable app lock.',
                            ),
                          ),
                        );
                        return;
                      }
                    }
                    await _security.setAppLockEnabled(value);
                    if (value && !_requireAuth) {
                      await _security.setRequireAuthOnOpen(true);
                      _requireAuth = true;
                    }
                    setState(() => _appLock = value);
                  },
                ),
                SwitchListTile(
                  title: const Text('Require Authentication on App Open'),
                  subtitle: const Text(
                    'Lock when the app starts or returns from background',
                  ),
                  value: _requireAuth,
                  onChanged: _appLock
                      ? (value) async {
                          await _security.setRequireAuthOnOpen(value);
                          setState(() => _requireAuth = value);
                        }
                      : null,
                ),
                const Divider(height: 24),
                SwitchListTile(
                  title: const Text('Encrypt Saved Documents'),
                  subtitle: const Text(
                    'Save PDFs as encrypted .borascan files',
                  ),
                  value: _encryptDocs,
                  onChanged: (value) async {
                    await _security.setEncryptDocuments(value);
                    setState(() => _encryptDocs = value);
                  },
                ),
                SwitchListTile(
                  title: const Text('Encrypt Saved Signatures'),
                  subtitle: const Text(
                    'Save signatures as encrypted .borasign files',
                  ),
                  value: _encryptSigs,
                  onChanged: (value) async {
                    await _security.setEncryptSignatures(value);
                    setState(() => _encryptSigs = value);
                  },
                ),
                SwitchListTile(
                  title: const Text('Block Screenshots on Sensitive Screens'),
                  value: _blockScreenshots,
                  onChanged: (value) async {
                    await _security.setBlockScreenshots(value);
                    setState(() => _blockScreenshots = value);
                  },
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _clearTempFiles,
                  icon: const Icon(Icons.cleaning_services_outlined),
                  label: const Text('Clear Temporary Files'),
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.privacy_tip_outlined,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'BoraScan stores your scanned documents locally on your device. Your files are not uploaded to any server.',
                            style: TextStyle(
                              color: Colors.grey.shade800,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.label, required this.enabled});

  final String label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            enabled ? Icons.check_circle : Icons.cancel_outlined,
            size: 20,
            color: enabled ? Colors.green : Colors.grey,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(label)),
          Text(
            enabled ? 'Enabled' : 'Disabled',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: enabled ? AppColors.primary : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}
