import 'dart:math' as math;

import 'package:catedra/features/mascot/application/mascot_voice.dart';
import 'package:catedra/features/mascot/mascot_view.dart';
import 'package:catedra/features/mascot/vase/vase_director.dart';
import 'package:catedra/features/mascot/vase/vase_sketches.dart';
import 'package:catedra/features/mascot/vase/vase_stage.dart';
import 'package:catedra/l10n/strings.g.dart';
import 'package:catedra/theme/app_theme.dart';
import 'package:catedra/theme/tokens.g.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t0 = DateTime(2026, 9, 24, 10);

  VaseStage stage(FakeAsync async, {double chance = 0.34}) => VaseStage(
        director: VaseDirector(
          repertoire: VaseSketch.repertoire,
          timing: VaseTiming(
            firstMin: kVaseTiming.firstMin,
            firstMax: kVaseTiming.firstMax,
            gapMin: kVaseTiming.gapMin,
            gapMax: kVaseTiming.gapMax,
            quiet: kVaseTiming.quiet,
            retry: kVaseTiming.retry,
            reactionChance: chance,
            memory: kVaseTiming.memory,
          ),
          random: math.Random(4),
        ),
        now: () => t0.add(async.elapsed),
      );

  group('el escenario', () {
    test('sin ánfora a la vista no hay reloj ni sketch', () {
      fakeAsync((async) {
        final s = stage(async);
        async.elapse(const Duration(minutes: 10));
        expect(s.state, isNull);
        expect(async.pendingTimers, isEmpty);
        s.dispose();
      });
    });

    test('el primer sketch llega dentro de su ventana y luego se va solo', () {
      fakeAsync((async) {
        final s = stage(async);
        final viewer = Object();
        s.show(viewer, reduced: false);
        while (s.state == null && async.elapsed < kVaseTiming.gapMax) {
          async.elapse(const Duration(milliseconds: 250));
        }
        expect(async.elapsed.inMilliseconds,
            inInclusiveRange(kVaseTiming.firstMin.inMilliseconds, kVaseTiming.firstMax.inMilliseconds + 250));
        final cue = s.state;
        expect(cue, isNotNull);
        expect(VaseSketch.repertoire, contains(cue!.sketch));
        if (cue.sketch.lines.isNotEmpty) expect(cue.sketch.lines, contains(cue.line));
        async.elapse(cue.sketch.duration + MotionDurations.vaseLiveFade);
        expect(s.state, isNull);
        // Y el siguiente no llega antes de la pausa mínima.
        async.elapse(kVaseTiming.gapMin - const Duration(seconds: 1));
        expect(s.state, isNull);
        s.hide(viewer);
        s.dispose();
      });
    });

    test('mientras tocas, espera', () {
      fakeAsync((async) {
        final s = stage(async);
        s.show(Object(), reduced: false);
        // Toques cada 2 s durante cinco minutos: nunca actúa.
        for (var i = 0; i < 150; i++) {
          s.noteInteraction();
          async.elapse(const Duration(seconds: 2));
          expect(s.state, isNull);
        }
        async.elapse(kVaseTiming.quiet + const Duration(seconds: 1));
        expect(s.state, isNotNull);
        s.dispose();
      });
    });

    test('bajo reduced-motion no hace nada, ni reacciona', () {
      fakeAsync((async) {
        final s = stage(async, chance: 1);
        s.show(Object(), reduced: true);
        async.elapse(const Duration(minutes: 30));
        s.react(MascotReaction.attended);
        expect(s.state, isNull);
        s.dispose();
      });
    });

    test('esconder el ánfora para el reloj', () {
      fakeAsync((async) {
        final s = stage(async);
        final viewer = Object();
        s.show(viewer, reduced: false);
        s.hide(viewer);
        async.elapse(const Duration(minutes: 10));
        expect(s.state, isNull);
        expect(async.pendingTimers, isEmpty);
        s.dispose();
      });
    });

    test('las reacciones llegan con su gesto y no pisan un sketch', () {
      fakeAsync((async) {
        final s = stage(async, chance: 1);
        s.show(Object(), reduced: false);
        s.react(MascotReaction.absence);
        expect(s.state?.sketch, VaseSketch.facepalm);
        final serial = s.state!.serial;
        s.react(MascotReaction.attended);
        expect(s.state!.serial, serial);
        s.dispose();
      });
    });

    test('sin nadie mirando, no reacciona', () {
      fakeAsync((async) {
        final s = stage(async, chance: 1);
        s.react(MascotReaction.taskDone);
        expect(s.state, isNull);
        s.dispose();
      });
    });
  });

  group('el repertorio', () {
    test('al menos doce sketches, de 2 a 6 s', () {
      expect(VaseSketch.repertoire.length, greaterThanOrEqualTo(12));
      for (final s in VaseSketch.values) {
        expect(s.duration.inMilliseconds, inInclusiveRange(1000, 6000), reason: '$s');
      }
      for (final s in VaseSketch.repertoire) {
        expect(s.duration, greaterThanOrEqualTo(const Duration(seconds: 2)), reason: '$s');
      }
    });

    test('cada frase tiene tres variantes, corta y sin admiraciones', () {
      for (final s in VaseSketch.values) {
        final lines = s.lines;
        if (lines.isEmpty) continue;
        expect(lines.length, greaterThanOrEqualTo(3), reason: '$s');
        for (final l in lines) {
          expect(l, isNot(contains('!')), reason: l);
          expect(l, isNot(contains('¡')), reason: l);
          expect(l.length, lessThanOrEqualTo(60), reason: l);
        }
      }
      expect(SMascotVase.lamp, isNotEmpty);
    });

    test('toda reacción tiene gesto', () {
      for (final r in MascotReaction.values) {
        expect(VaseSketch.forReaction(r).isReaction, isTrue, reason: '$r');
      }
    });
  });

  group('el ánfora', () {
    Widget app({bool reduced = false, required ProviderContainer container}) => UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
                child: const VaseBackdrop(host: VaseHost.today, child: SizedBox.expand()),
              ),
            ),
          ),
        );

    testWidgets('quieta no pide fotogramas; un sketch anima y vuelve a quedarse quieta', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(app(container: container));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);

      container.read(vaseStageProvider.notifier).debugPlay(VaseSketch.lamp);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.binding.hasScheduledFrame, isTrue);
      await tester.pump(VaseSketch.lamp.duration);
      // Termina el sketch y el ánfora baja a su opacidad de fondo.
      await tester.pump(MotionDurations.vaseLiveFade);
      await tester.pump(MotionDurations.vaseLiveFade);
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('bajo reduced-motion no actúa', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(app(container: container, reduced: true));
      container.read(vaseStageProvider.notifier).debugPlay(VaseSketch.dog);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pump(VaseSketch.dog.duration + MotionDurations.vaseLiveFade);
    });

    testWidgets('no se toca ni se lee: es fondo', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(app(container: container));
      expect(find.descendant(of: find.byType(MascotVase), matching: find.byType(IgnorePointer)), findsWidgets);
      expect(find.descendant(of: find.byType(MascotVase), matching: find.byType(ExcludeSemantics)), findsWidgets);
      semantics.dispose();
    });

    testWidgets('todos los sketches se pintan de principio a fin sin errores', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(app(container: container));
      for (final s in VaseSketch.values) {
        container.read(vaseStageProvider.notifier).debugPlay(s);
        await tester.pump();
        for (var i = 0; i <= 10; i++) {
          await tester.pump(s.duration ~/ 10);
        }
        await tester.pump(MotionDurations.vaseLiveFade * 2);
        expect(tester.takeException(), isNull, reason: '$s');
      }
    });
  });
}
