import 'package:catedra/features/mascot/mascot_view.dart';
import 'package:catedra/features/mascot/vase/vase_sketches.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Los remates de los sketches del ánfora viva, congelados (§54).
///
/// Cada uno en el fotograma que cuenta el chiste: el golpe con el borde,
/// Alejandro tapando el sol, el gallo de Platón, el ΚΑΛΟΣ, el perro que
/// persigue, el equilibrio en el asa, el que se asoma y el muerto que espía.
/// A opacidad plena para que un cambio del dibujo se vea en el diff. Si es a
/// propósito: `flutter test --update-goldens` y revisar el PNG.
void main() {
  const frames = [
    (VaseSketch.lamp, 0.45),
    (VaseSketch.alexander, 0.55),
    (VaseSketch.plato, 0.62),
    (VaseSketch.yawn, 0.78),
    (VaseSketch.dog, 0.62),
    (VaseSketch.balance, 0.55),
    (VaseSketch.peek, 0.5),
    (VaseSketch.playDead, 0.57),
  ];

  testWidgets('los remates de los sketches', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            child: ColoredBox(
              color: const Color(0xFFF1E8DA),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (sketch, t) in frames)
                    CustomPaint(
                      size: const Size(96, 96 / vaseAspect),
                      painter: VaseScenePainter(
                        rest: MascotPose.reposo,
                        sketch: sketch,
                        progress: AlwaysStoppedAnimation(t),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('goldens/vase_sketches.png'));
  });
}
