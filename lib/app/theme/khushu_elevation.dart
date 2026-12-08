import 'package:flutter/material.dart';

/// Opt-in shadows: ordinary editorial rows remain flat.
@immutable
class KhushuElevation extends ThemeExtension<KhushuElevation> {
  KhushuElevation({
    required List<BoxShadow> focus,
    required List<BoxShadow> sheet,
    required List<BoxShadow> selectedChip,
  }) : focus = List.unmodifiable(focus),
       sheet = List.unmodifiable(sheet),
       selectedChip = List.unmodifiable(selectedChip);

  final List<BoxShadow> focus;
  final List<BoxShadow> sheet;
  final List<BoxShadow> selectedChip;

  static final earthbound = KhushuElevation(
    focus: [
      BoxShadow(
        color: Color.fromRGBO(28, 52, 42, .17),
        offset: Offset(0, 14),
        blurRadius: 28,
      ),
    ],
    sheet: [
      BoxShadow(
        color: Color.fromRGBO(52, 78, 65, .13),
        offset: Offset(0, 26),
        blurRadius: 70,
      ),
    ],
    selectedChip: [
      BoxShadow(
        color: Color.fromRGBO(29, 67, 56, .10),
        offset: Offset(0, 3),
        blurRadius: 10,
      ),
    ],
  );
  static final night = KhushuElevation(
    focus: [
      BoxShadow(
        color: Color.fromRGBO(28, 52, 42, .17),
        offset: Offset(0, 14),
        blurRadius: 28,
      ),
    ],
    sheet: [
      BoxShadow(
        color: Color.fromRGBO(7, 18, 14, .42),
        offset: Offset(0, 28),
        blurRadius: 80,
      ),
    ],
    selectedChip: [
      BoxShadow(
        color: Color.fromRGBO(29, 67, 56, .10),
        offset: Offset(0, 3),
        blurRadius: 10,
      ),
    ],
  );

  @override
  KhushuElevation copyWith({
    List<BoxShadow>? focus,
    List<BoxShadow>? sheet,
    List<BoxShadow>? selectedChip,
  }) => KhushuElevation(
    focus: focus ?? this.focus,
    sheet: sheet ?? this.sheet,
    selectedChip: selectedChip ?? this.selectedChip,
  );

  @override
  KhushuElevation lerp(covariant KhushuElevation? other, double t) {
    if (other == null) return this;
    return KhushuElevation(
      focus: BoxShadow.lerpList(focus, other.focus, t)!,
      sheet: BoxShadow.lerpList(sheet, other.sheet, t)!,
      selectedChip: BoxShadow.lerpList(selectedChip, other.selectedChip, t)!,
    );
  }
}

extension KhushuElevationContext on BuildContext {
  KhushuElevation get khushuElevation =>
      Theme.of(this).extension<KhushuElevation>()!;
}
