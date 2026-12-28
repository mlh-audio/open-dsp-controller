import 'package:material_ui/material_ui.dart';

/// Slider track that keeps [inset] free at both ends inside the slider.
///
/// `SliderThemeData.padding` would look the same, but it lies outside the
/// area that takes touches: the outer half of the thumb could then not be
/// grabbed at the end stops. Use it with `padding: EdgeInsets.zero`.
class InsetSliderTrack extends RoundedRectSliderTrackShape {
  const InsetSliderTrack(this.inset);

  final double inset;

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final r = super.getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    return Rect.fromLTRB(r.left + inset, r.top, r.right - inset, r.bottom);
  }
}
