import 'dart:io';

import 'package:borascan/models/scanned_page.dart';
import 'package:borascan/utils/constants.dart';
import 'package:flutter/material.dart';

class PageThumbnail extends StatelessWidget {
  const PageThumbnail({
    required this.page,
    required this.index,
    required this.onDelete,
    this.onEnhance,
    this.onSignature,
    super.key,
  });

  final ScannedPage page;
  final int index;
  final VoidCallback onDelete;
  final VoidCallback? onEnhance;
  final VoidCallback? onSignature;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(page.effectiveImagePath),
                fit: BoxFit.cover,
              ),
            ),
          ),
          Positioned(
            left: 8,
            top: 8,
            child: CircleAvatar(
              radius: 12,
              backgroundColor: AppColors.primary,
              child: Text(
                '${index + 1}',
                style: const TextStyle(fontSize: 12, color: Colors.white),
              ),
            ),
          ),
          if (page.hasEnhancement)
            const Positioned(
              left: 8,
              bottom: 44,
              child: _Badge(label: 'Enhanced', icon: Icons.tune),
            ),
          if (page.hasSignatures)
            const Positioned(
              left: 8,
              bottom: 8,
              child: _Badge(label: 'Signed', icon: Icons.draw),
            ),
          Positioned(
            right: 4,
            top: 4,
            child: IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black45,
                foregroundColor: Colors.white,
              ),
            ),
          ),
          Positioned(
            right: 4,
            bottom: 4,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onEnhance != null)
                  _ActionChip(
                    icon: Icons.tune_outlined,
                    label: 'Enhance',
                    onTap: onEnhance!,
                  ),
                if (onSignature != null) ...[
                  const SizedBox(width: 4),
                  _ActionChip(
                    icon: Icons.draw_outlined,
                    label: 'Sign',
                    onTap: onSignature!,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: AppColors.primary),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
