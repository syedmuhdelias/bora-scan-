enum EnhancePreset {

  original,

  auto,

  scanner,

  clear,

  blackWhite,

  grayscale,

  sketch,

  receipt,

  softClean,

}



enum AdjustmentType {

  contrast,

  brightness,

  details,

  whiten,

  textDark,

  shadow,

  sharpness,

  noise,

  saturation,

  threshold,

}



/// Presets shown in the enhance editor (excludes [EnhancePreset.original]).

const List<EnhancePreset> enhanceEditorPresets = [

  EnhancePreset.auto,

  EnhancePreset.scanner,

  EnhancePreset.clear,

  EnhancePreset.blackWhite,

  EnhancePreset.grayscale,

  EnhancePreset.sketch,

  EnhancePreset.receipt,

  EnhancePreset.softClean,

];



class FilterSettings {

  const FilterSettings({

    this.contrast = 20,

    this.brightness = 0,

    this.details = 40,

    this.whiten = 45,

    this.textDark = 35,

    this.shadow = 25,

    this.sharpness = 35,

    this.noise = 20,

    this.saturation = 0,

    this.threshold = 128,

  });



  final double contrast;

  final double brightness;

  final double details;

  final double whiten;

  final double textDark;

  final double shadow;

  final double sharpness;

  final double noise;

  final double saturation;

  final double threshold;



  FilterSettings copyWith({

    double? contrast,

    double? brightness,

    double? details,

    double? whiten,

    double? textDark,

    double? shadow,

    double? sharpness,

    double? noise,

    double? saturation,

    double? threshold,

  }) {

    return FilterSettings(

      contrast: contrast ?? this.contrast,

      brightness: brightness ?? this.brightness,

      details: details ?? this.details,

      whiten: whiten ?? this.whiten,

      textDark: textDark ?? this.textDark,

      shadow: shadow ?? this.shadow,

      sharpness: sharpness ?? this.sharpness,

      noise: noise ?? this.noise,

      saturation: saturation ?? this.saturation,

      threshold: threshold ?? this.threshold,

    );

  }



  static const FilterSettings defaults = FilterSettings();



  static FilterSettings forPreset(EnhancePreset preset) {

    switch (preset) {

      case EnhancePreset.original:

        return const FilterSettings(

          contrast: 0,

          brightness: 0,

          details: 0,

          whiten: 0,

          textDark: 0,

          shadow: 0,

          sharpness: 0,

          noise: 0,

          saturation: 0,

        );

      case EnhancePreset.auto:

        return const FilterSettings(

          brightness: 5,

          contrast: 22,

          details: 42,

          whiten: 45,

          textDark: 36,

          shadow: 28,

          sharpness: 32,

          noise: 18,

        );

      case EnhancePreset.scanner:

        return const FilterSettings(

          brightness: 8,

          contrast: 28,

          details: 45,

          whiten: 50,

          textDark: 42,

          shadow: 30,

          sharpness: 38,

          noise: 15,

          saturation: -5,

        );

      case EnhancePreset.clear:

        return const FilterSettings(

          brightness: 10,

          contrast: 18,

          details: 38,

          whiten: 38,

          textDark: 30,

          shadow: 20,

          sharpness: 28,

          noise: 12,

          saturation: 5,

        );

      case EnhancePreset.blackWhite:

        return const FilterSettings(

          brightness: 0,

          contrast: 35,

          details: 48,

          whiten: 55,

          textDark: 50,

          shadow: 35,

          sharpness: 40,

          noise: 25,

          saturation: -100,

        );

      case EnhancePreset.grayscale:

        return const FilterSettings(

          brightness: 5,

          contrast: 20,

          details: 35,

          whiten: 32,

          textDark: 28,

          shadow: 22,

          sharpness: 30,

          noise: 18,

          saturation: -100,

        );

      case EnhancePreset.sketch:

        return const FilterSettings(

          brightness: 5,

          contrast: 15,

          details: 55,

          whiten: 38,

          textDark: 25,

          shadow: 15,

          sharpness: 25,

          noise: 10,

          saturation: -30,

          threshold: 140,

        );

      case EnhancePreset.receipt:

        return const FilterSettings(

          brightness: 12,

          contrast: 30,

          details: 50,

          whiten: 52,

          textDark: 45,

          shadow: 32,

          sharpness: 42,

          noise: 22,

          saturation: -20,

          threshold: 135,

        );

      case EnhancePreset.softClean:

        return const FilterSettings(

          brightness: 6,

          contrast: 14,

          details: 32,

          whiten: 40,

          textDark: 28,

          shadow: 22,

          sharpness: 26,

          noise: 24,

          saturation: -8,

        );

    }

  }

}



String presetLabel(EnhancePreset preset) {

  switch (preset) {

    case EnhancePreset.original:

      return 'Original';

    case EnhancePreset.auto:

      return 'Auto';

    case EnhancePreset.scanner:

      return 'Scanner';

    case EnhancePreset.clear:

      return 'Clear';

    case EnhancePreset.blackWhite:

      return 'B&W';

    case EnhancePreset.grayscale:

      return 'Grayscale';

    case EnhancePreset.sketch:

      return 'Sketch';

    case EnhancePreset.receipt:

      return 'Receipt';

    case EnhancePreset.softClean:

      return 'Soft Clean';

  }

}



String adjustmentLabel(AdjustmentType type) {

  switch (type) {

    case AdjustmentType.contrast:

      return 'Contrast';

    case AdjustmentType.brightness:

      return 'Brightness';

    case AdjustmentType.details:

      return 'Details';

    case AdjustmentType.whiten:

      return 'Whiten';

    case AdjustmentType.textDark:

      return 'Text Dark';

    case AdjustmentType.shadow:

      return 'Shadow';

    case AdjustmentType.sharpness:

      return 'Sharpness';

    case AdjustmentType.noise:

      return 'Noise';

    case AdjustmentType.saturation:

      return 'Saturation';

    case AdjustmentType.threshold:

      return 'Threshold';

  }

}



AdjustmentSliderRange sliderRangeFor(AdjustmentType type) {

  switch (type) {

    case AdjustmentType.brightness:

    case AdjustmentType.contrast:

    case AdjustmentType.saturation:

      return const AdjustmentSliderRange(min: -100, max: 100, divisions: 40);

    case AdjustmentType.threshold:

      return const AdjustmentSliderRange(min: 0, max: 255, divisions: 51);

    default:

      return const AdjustmentSliderRange(min: 0, max: 100, divisions: 40);

  }

}



class AdjustmentSliderRange {

  const AdjustmentSliderRange({

    required this.min,

    required this.max,

    required this.divisions,

  });



  final double min;

  final double max;

  final int divisions;

}



double adjustmentValue(FilterSettings settings, AdjustmentType type) {

  switch (type) {

    case AdjustmentType.contrast:

      return settings.contrast;

    case AdjustmentType.brightness:

      return settings.brightness;

    case AdjustmentType.details:

      return settings.details;

    case AdjustmentType.whiten:

      return settings.whiten;

    case AdjustmentType.textDark:

      return settings.textDark;

    case AdjustmentType.shadow:

      return settings.shadow;

    case AdjustmentType.sharpness:

      return settings.sharpness;

    case AdjustmentType.noise:

      return settings.noise;

    case AdjustmentType.saturation:

      return settings.saturation;

    case AdjustmentType.threshold:

      return settings.threshold;

  }

}



FilterSettings updateAdjustment(

  FilterSettings settings,

  AdjustmentType type,

  double value,

) {

  switch (type) {

    case AdjustmentType.contrast:

      return settings.copyWith(contrast: value);

    case AdjustmentType.brightness:

      return settings.copyWith(brightness: value);

    case AdjustmentType.details:

      return settings.copyWith(details: value);

    case AdjustmentType.whiten:

      return settings.copyWith(whiten: value);

    case AdjustmentType.textDark:

      return settings.copyWith(textDark: value);

    case AdjustmentType.shadow:

      return settings.copyWith(shadow: value);

    case AdjustmentType.sharpness:

      return settings.copyWith(sharpness: value);

    case AdjustmentType.noise:

      return settings.copyWith(noise: value);

    case AdjustmentType.saturation:

      return settings.copyWith(saturation: value);

    case AdjustmentType.threshold:

      return settings.copyWith(threshold: value);

  }

}

