import 'package:borascan/models/filter_settings.dart';
import 'package:borascan/utils/constants.dart';
import 'package:borascan/widgets/enhance_adjustment_slider.dart';
import 'package:flutter/material.dart';

const List<AdjustmentType> kEnhanceAdjustments = [
  AdjustmentType.contrast,
  AdjustmentType.brightness,
  AdjustmentType.details,
  AdjustmentType.whiten,
  AdjustmentType.textDark,
  AdjustmentType.shadow,
  AdjustmentType.sharpness,
  AdjustmentType.noise,
  AdjustmentType.saturation,
  AdjustmentType.threshold,
];

class EnhanceFilterBar extends StatelessWidget {
  const EnhanceFilterBar({
    required this.selectedPreset,
    required this.activeAdjustment,
    required this.settings,
    required this.onPresetSelected,
    required this.onAdjustmentSelected,
    required this.onSliderChanged,
    required this.onCancel,
    required this.onApply,
    this.onCompareToggle,
    this.comparing = false,
    this.isProcessing = false,
    super.key,
  });

  final EnhancePreset selectedPreset;
  final AdjustmentType activeAdjustment;
  final FilterSettings settings;
  final ValueChanged<EnhancePreset> onPresetSelected;
  final ValueChanged<AdjustmentType> onAdjustmentSelected;
  final ValueChanged<double> onSliderChanged;
  final VoidCallback onCancel;
  final VoidCallback onApply;
  final VoidCallback? onCompareToggle;
  final bool comparing;
  final bool isProcessing;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 12,
      shadowColor: AppColors.primary.withValues(alpha: 0.15),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Presets',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: enhanceEditorPresets.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final preset = enhanceEditorPresets[index];
                    final selected = preset == selectedPreset;
                    return _PresetChip(
                      label: presetLabel(preset),
                      selected: selected,
                      onTap: isProcessing
                          ? null
                          : () => onPresetSelected(preset),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Adjustments',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: kEnhanceAdjustments.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final type = kEnhanceAdjustments[index];
                    final selected = type == activeAdjustment;
                    return _ToolChip(
                      label: adjustmentLabel(type),
                      selected: selected,
                      onTap: () => onAdjustmentSelected(type),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              EnhanceAdjustmentSlider(
                activeAdjustment: activeAdjustment,
                settings: settings,
                enabled: !isProcessing,
                onChanged: onSliderChanged,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton(
                    onPressed: isProcessing ? null : onCancel,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.grey.shade700,
                      side: BorderSide(color: Colors.grey.shade400),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                  if (onCompareToggle != null) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: comparing ? 'Show enhanced' : 'Compare original',
                      onPressed: isProcessing ? null : onCompareToggle,
                      icon: Icon(
                        comparing
                            ? Icons.visibility_outlined
                            : Icons.compare_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: isProcessing ? null : onApply,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 12,
                      ),
                    ),
                    icon: isProcessing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 20),
                    label: Text(isProcessing ? 'Applying...' : 'Apply'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : const Color(0xFFE8F6F8),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolChip extends StatelessWidget {
  const _ToolChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.primary.withValues(alpha: 0.15)
          : const Color(0xFFF5FAFC),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.primary : Colors.grey.shade300,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? AppColors.primary : Colors.grey.shade800,
            ),
          ),
        ),
      ),
    );
  }
}
