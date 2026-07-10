import 'package:assessment_sync_demo/main.dart';
import 'package:assessment_sync_demo/presentation/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the tablet PIN sign-in experience', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(AssessmentSyncApp(controller: AppController()));

    expect(find.text('Assessments that\nkeep moving.'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byKey(const ValueKey('pin-1')), findsOneWidget);
    expect(find.textContaining('Student 1234'), findsOneWidget);
  });
}
