import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:my_personal_app/widgets/mobile_portrait_frame.dart';

void main() {
  testWidgets('constrains wide viewports to 9:16 portrait frame', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: MobilePortraitFrame(
          child: Scaffold(body: Center(child: Text('Portrait Content'))),
        ),
      ),
    );

    final scaffoldSize = tester.getSize(find.byType(Scaffold));
    expect(scaffoldSize.height, 760.0);
    expect(scaffoldSize.width, closeTo(760.0 * (9 / 16), 0.01));
    expect(scaffoldSize.width / scaffoldSize.height, closeTo(9 / 16, 0.0001));
  });

  testWidgets('uses full screen on portrait mobile viewports', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: MobilePortraitFrame(
          child: Scaffold(body: Center(child: Text('Mobile Content'))),
        ),
      ),
    );

    final scaffoldSize = tester.getSize(find.byType(Scaffold));
    expect(scaffoldSize, const Size(390, 844));
  });
}
