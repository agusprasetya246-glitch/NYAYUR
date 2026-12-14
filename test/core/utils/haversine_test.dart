import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/utils/haversine.dart';

void main() {
  test('titik yang sama berjarak 0', () {
    expect(haversineKm(-8.11, 115.09, -8.11, 115.09), 0);
  });

  test('1 derajat lintang sekitar 111,19 km', () {
    expect(haversineKm(0, 0, 1, 0), closeTo(111.19, 0.01));
  });

  test('jaraknya sama dari kedua arah', () {
    expect(
      haversineKm(-8.11, 115.09, -8.65, 115.22),
      closeTo(haversineKm(-8.65, 115.22, -8.11, 115.09), 1e-9),
    );
  });

  test('titik berseberangan tidak menghasilkan NaN', () {
    expect(haversineKm(0, 0, 0, 180), closeTo(pi * 6371, 0.01));
  });
}
