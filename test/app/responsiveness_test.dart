import 'responsiveness_sweep.dart';

/// Every screen at five sizes and three text scales, in the test font, which
/// is wider than the real ones: no layout errors.
void main() => responsivenessSweep(checkWords: false);
