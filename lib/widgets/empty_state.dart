import 'package:flutter/material.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.description_outlined, size: 72),
            SizedBox(height: 16),
            Text(
              'No scanned documents yet. Tap Scan Document above to create your first PDF.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
