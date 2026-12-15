import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/widgets/skeleton_detail.dart';

import 'test_app.dart';

void main() {
  testWidgets('berlabel Memuat, muat di potret, lanskap, dan saat keyboard '
      'terbuka', (tester) async {
    await pumpInEverySize(tester, const SkeletonDetail());

    expect(find.bySemanticsLabel('Memuat'), findsOneWidget);
  });
}
