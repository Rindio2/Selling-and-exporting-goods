import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rindi_app/main.dart';

void main() {
  testWidgets('shows Rindi home screen', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Tạo Bill Mới'), findsOneWidget);
    expect(find.text('Danh Sách Bill'), findsOneWidget);
    expect(find.text('Tạo Bill'), findsOneWidget);
  });

  testWidgets('renders create invoice page on wide web layout', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Tạo Bill Mới'), findsOneWidget);
    expect(find.text('Thanh toán'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
