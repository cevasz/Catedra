import 'dart:io';

import 'package:catedra/features/mascot/mascot_view.dart';
import 'package:catedra/features/mascot/vase/vase_sketches.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _fonts() async {
  final sans = FontLoader('Source Sans 3')
    ..addFont(rootBundle.load('assets/fonts/SourceSans3-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/SourceSans3-SemiBold.ttf'));
  await sans.load();
  final home = Platform.environment['HOME'];
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(
        File('$home/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytesSync())));
  await icons.load();
}

const frames = [0.12, 0.3, 0.45, 0.6, 0.75, 0.9];

void main() {
  setUpAll(_fonts);
  final only = Platform.environment['SKETCH'];
  for (final s in VaseSketch.values) {
    if (only != null && only != s.name) continue;
    testWidgets('preview ${s.name}', (tester) async {
      tester.view.devicePixelRatio = 1.5;
      tester.view.physicalSize = const Size(2070, 680);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          child: ColoredBox(
            color: const Color(0xFFEFE6D8),
            child: Row(children: [
              for (final t in frames)
                SizedBox(
                  width: 230,
                  child: CustomPaint(
                    size: const Size(230, 230 / vaseAspect),
                    painter: VaseScenePainter(
                      rest: MascotPose.reposo,
                      sketch: s,
                      progress: AlwaysStoppedAnimation(t),
                      variant: 0,
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ));
      await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('../build/anfora-preview/sk_${s.name}.png'));
    });
  }
}
