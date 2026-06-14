import 'package:borascan/models/saved_signature.dart';
import 'package:borascan/services/signature_service.dart';
import 'package:borascan/utils/constants.dart';
import 'package:borascan/widgets/signature_thumbnail.dart';
import 'package:flutter/material.dart';

class SavedSignaturesScreen extends StatefulWidget {
  const SavedSignaturesScreen({super.key});

  @override
  State<SavedSignaturesScreen> createState() => _SavedSignaturesScreenState();
}

class _SavedSignaturesScreenState extends State<SavedSignaturesScreen> {
  final SignatureService _service = SignatureService();
  List<SavedSignature> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await _service.getSavedSignatures();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  Future<void> _delete(SavedSignature item) async {
    await _service.deleteSignature(item.id);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Signature deleted.')),
    );
  }

  void _preview(SavedSignature item) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InteractiveViewer(
                child: SizedBox(
                  width: 280,
                  height: 160,
                  child: SignatureThumbnail(signature: item),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved Signatures')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.draw_outlined,
                      size: 64,
                      color: AppColors.primary,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No saved signatures yet.\nDraw or import a signature first.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.4,
              ),
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.pop(context, item),
                    onLongPress: () => _preview(item),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Container(
                          color: Colors.white,
                          padding: const EdgeInsets.all(12),
                          child: SignatureThumbnail(signature: item),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.black26,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => _delete(item),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
