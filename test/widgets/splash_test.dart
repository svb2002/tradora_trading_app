import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/app/splash_screen.dart';

void main() {
  testWidgets('splash plays, then reveals the app and removes itself', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashGate(child: Text('HOME'))));

    expect(find.text('Tradora'), findsOneWidget);
    expect(find.text('HOME'), findsNothing, reason: 'the app is not built during the intro');

    await tester.pump(const Duration(milliseconds: 2500)); // intro completes
    await tester.pump(const Duration(milliseconds: 300)); // short hold
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('HOME'), findsOneWidget, reason: 'revealed under the fading splash');

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Tradora'), findsNothing);
    expect(find.text('HOME'), findsOneWidget);
  });
}
