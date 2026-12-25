import 'dart:math' as math;

import 'package:catedra/features/mascot/vase/vase_director.dart';
import 'package:flutter_test/flutter_test.dart';

/// El director del ánfora viva es Dart puro: aquí se prueba sin Flutter que
/// respeta los tiempos, la memoria, la interacción y el reduced-motion.
void main() {
  const timing = VaseTiming(
    firstMin: Duration(seconds: 20),
    firstMax: Duration(seconds: 40),
    gapMin: Duration(seconds: 90),
    gapMax: Duration(seconds: 240),
    quiet: Duration(seconds: 5),
    retry: Duration(seconds: 8),
    reactionChance: 0.34,
    memory: 4,
  );
  final t0 = DateTime(2026, 9, 24, 10);
  const repertoire = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'];

  VaseDirector<String> director([int seed = 1, List<String> list = repertoire]) =>
      VaseDirector(repertoire: list, timing: timing, random: math.Random(seed));

  test('el primer sketch y las pausas caen dentro de su rango', () {
    final d = director();
    for (var i = 0; i < 200; i++) {
      final first = d.firstWait();
      expect(first.inMilliseconds, inInclusiveRange(timing.firstMin.inMilliseconds, timing.firstMax.inMilliseconds));
      final gap = d.nextWait();
      expect(gap.inMilliseconds, inInclusiveRange(timing.gapMin.inMilliseconds, timing.gapMax.inMilliseconds));
    }
  });

  test('nunca dos iguales seguidos ni repite los últimos de la memoria', () {
    for (var seed = 0; seed < 20; seed++) {
      final d = director(seed);
      final history = <String>[];
      for (var i = 0; i < 100; i++) {
        final s = d.pick()!;
        final window = history.length < timing.memory ? history : history.sublist(history.length - timing.memory);
        expect(window, isNot(contains(s)), reason: 'seed $seed, paso $i');
        history.add(s);
      }
    }
  });

  test('con un repertorio más corto que la memoria, al menos no repite el último', () {
    final d = director(3, ['x', 'y']);
    String? last;
    for (var i = 0; i < 50; i++) {
      final s = d.pick()!;
      expect(s, isNot(last));
      last = s;
    }
  });

  test('si nada se ve, no gasta el sketch: reintenta', () {
    final step = director().due(t0, visible: false, reduced: false);
    expect(step, isA<VaseWait<String>>());
    expect((step as VaseWait).wait, timing.retry);
  });

  test('bajo reduced-motion no hay sketches', () {
    final step = director().due(t0, visible: true, reduced: true);
    expect(step, isA<VaseWait<String>>());
  });

  test('si tocaste hace poco, espera lo que falta del silencio', () {
    final d = director()..noteInteraction(t0);
    final step = d.due(t0.add(const Duration(seconds: 2)), visible: true, reduced: false);
    expect(step, isA<VaseWait<String>>());
    expect((step as VaseWait).wait, const Duration(seconds: 3));
    final later = d.due(t0.add(timing.quiet), visible: true, reduced: false);
    expect(later, isA<VasePlay<String>>());
  });

  test('tampoco justo después de otro sketch', () {
    final d = director()..noteFinished(t0);
    expect(d.due(t0.add(const Duration(seconds: 1)), visible: true, reduced: false), isA<VaseWait<String>>());
    expect(d.rollReaction(t0.add(const Duration(seconds: 1))), isFalse);
  });

  test('respeta lo que no cabe en este momento', () {
    final d = director();
    for (var i = 0; i < 30; i++) {
      final step = d.due(t0, visible: true, reduced: false, eligible: (s) => s != 'a');
      expect((step as VasePlay<String>).sketch, isNot('a'));
    }
    final none = d.due(t0, visible: true, reduced: false, eligible: (_) => false);
    expect(none, isA<VaseWait<String>>());
  });

  test('responde a lo que haces más o menos una de cada tres veces', () {
    final d = director(7);
    final later = t0.add(const Duration(minutes: 1));
    final yes = List.generate(3000, (_) => d.rollReaction(later)).where((y) => y).length;
    expect(yes / 3000, closeTo(timing.reactionChance, 0.04));
  });
}
