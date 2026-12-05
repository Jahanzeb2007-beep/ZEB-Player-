import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:zeb_player/features/cast/v2/cast_v2_panel.dart';

void main() {
  testWidgets('empty state renders', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: CastV2Panel(devices: [])),
      ),
    );
    expect(find.text('No compatible TV found'), findsOneWidget);
  });
}
