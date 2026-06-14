import 'package:borascan/models/filter_settings.dart';
import 'package:borascan/utils/constants.dart';
import 'package:flutter/material.dart';

class EnhanceAdjustmentSlider extends StatelessWidget {
  const EnhanceAdjustmentSlider({
    required this.activeAdjustment,
    required this.settings,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final AdjustmentType activeAdjustment;
  final FilterSettings settings;
  final ValueChanged<double> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final range = sliderRangeFor(activeAdjustment);
    final value = adjustmentValue(settings, activeAdjustment)
        .clamp(range.min, range.max);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text(
              adjustmentLabel(activeAdjustment),
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppColors.primary,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F6F8),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                value.round().toString(),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.primary.withValues(alpha: 0.2),
            thumbColor: AppColors.primary,
            overlayColor: AppColors.primary.withValues(alpha: 0.12),
          ),
          child: Slider(
            value: value,
            min: range.min,
            max: range.max,
            divisions: range.divisions,
            onChanged: enabled ? onChanged : null,
          ),
        ),
      ],
    );
  }
}
