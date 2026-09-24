import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:catedra/domain/attendance/attendance.dart';
import 'package:catedra/features/mascot/application/mascot_voice.dart';
import 'package:catedra/features/mascot/mascot_view.dart';
import 'package:catedra/l10n/strings.g.dart';
import 'package:catedra/theme/tokens.g.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VariantPicker', () {
    test('nunca repite la misma frase dos veces seguidas', () {
      final picker = VariantPicker(math.Random(7));
      const lines = SMascotVoice.aphorisms;
      var previous = picker.pick(lines);
      for (var i = 0; i < 200; i++) {
        final next = picker.pick(lines);
        expect(next, isNot(previous));
        previous = next;
      }
    });

    test('con una sola variante la devuelve siempre, y con ninguna, vacío', () {
      final picker = VariantPicker();
      expect(picker.pick(['una']), 'una');
      expect(picker.pick(['una']), 'una');
      expect(picker.pick(const []), isEmpty);
    });
  });

  test('las variantes con huecos salen llenas, sin llaves sueltas', () {
    final lines = SMascotVoice.nextClassVariants(clase: 'Física', hora: '8:00', salon: '302E', salida: '7:35');
    expect(lines, hasLength(greaterThan(1)));
    for (final l in lines) {
      expect(l, contains('Física'));
      expect(l, isNot(contains('{')));
    }
  });

  test('una de cada anticEveryTaps sentencias es una ocurrencia, con su frase', () {
    fakeAsync((async) {
      final c = MascotCornerController(anticSource: () => MascotAntic.chicken);
      for (var i = 1; i < MascotTokens.anticEveryTaps; i++) {
        c.muse();
        expect(c.state?.antic, isNull);
      }
      c.muse();
      expect(c.state?.antic, MascotAntic.chicken);
      expect(SMascotVoice.anticChicken, contains(c.state?.text));
      c.dispose();
    });
  });

  test('tras mascotAnticIdle en silencio hace una por su cuenta; hablar reinicia la cuenta', () {
    fakeAsync((async) {
      final c = MascotCornerController(anticSource: () => MascotAntic.jar);
      async.elapse(MotionDurations.mascotAnticIdle - MotionDurations.mascotLine);
      c.react(MascotReaction.saved);
      async.elapse(MotionDurations.mascotLine * 2);
      expect(c.state, isNull, reason: 'la frase ya se fue y la cuenta volvió a empezar');
      // La cuenta empezó al hablar: salta al cumplirse desde ahí, no desde el
      // principio.
      async.elapse(MotionDurations.mascotAnticIdle - MotionDurations.mascotLine * 2 + MotionDurations.fast);
      expect(c.state?.antic, MascotAntic.jar);
      c.dispose();
    });
  });

  test('sin fuente de contexto no hay ocurrencias por silencio', () {
    fakeAsync((async) {
      final c = MascotCornerController();
      async.elapse(MotionDurations.mascotAnticIdle * 2);
      expect(c.state, isNull);
      c.dispose();
    });
  });

  test('cada reacción lleva su gesto, y la esquina lo transporta', () {
    // Solo terminar una tarea se celebra; una falta suspira; cancelada, nada.
    expect(MascotReaction.taskDone.beat, MascotBeat.celebrate);
    expect(MascotReaction.absence.beat, MascotBeat.sigh);
    expect(MascotReaction.cancelled.beat, isNull);
    expect(MascotReaction.gradeLow.beat, isNull, reason: 'un suspiro ahí se leería como decepción');
    expect(
      MascotReaction.values.where((r) => r.beat == MascotBeat.celebrate),
      [MascotReaction.taskDone, MascotReaction.allTasksDone],
      reason: 'celebrar es escaso a propósito: solo terminar tareas',
    );

    fakeAsync((async) {
      final c = MascotCornerController(picker: VariantPicker(math.Random(1)));
      c.react(MascotReaction.taskDone);
      expect(c.state?.beat, MascotBeat.celebrate);
      c.muse();
      expect(c.state?.beat, isNull, reason: 'una sentencia suelta no lleva gesto');
      c.dispose();
    });
  });

  test('marcar una clase se comenta; justificada y posible falta, no', () {
    expect(reactionForStatus(SessionStatus.asistio), MascotReaction.attended);
    expect(reactionForStatus(SessionStatus.falto), MascotReaction.absence);
    expect(reactionForStatus(SessionStatus.canceladaProfe), MascotReaction.cancelled);
    expect(reactionForStatus(SessionStatus.justificada), isNull);
    expect(reactionForStatus(SessionStatus.posibleFalta), isNull);
  });

  test('la esquina dice la frase y se calla sola', () {
    fakeAsync((async) {
      final c = MascotCornerController(picker: VariantPicker(math.Random(1)));
      c.react(MascotReaction.taskDone);
      expect(SMascotVoice.reactTaskDone, contains(c.state!.text));
      expect(c.state!.pose, MascotPose.satisfecho);

      async.elapse(kMascotLineDuration - const Duration(milliseconds: 1));
      expect(c.state, isNotNull);
      async.elapse(const Duration(milliseconds: 2));
      expect(c.state, isNull);
      c.dispose();
    });
  });

  test('una frase nueva reinicia el tiempo y sube el número de serie', () {
    fakeAsync((async) {
      final c = MascotCornerController();
      c.react(MascotReaction.grade);
      final first = c.state!.serial;
      async.elapse(kMascotLineDuration ~/ 2);
      c.muse();
      expect(c.state!.serial, first + 1);
      async.elapse(kMascotLineDuration ~/ 2 + const Duration(milliseconds: 10));
      expect(c.state, isNotNull, reason: 'la segunda frase tiene su propio tiempo');
      c.dispose();
    });
  });

  group('el repertorio', () {
    // Todas las listas de la voz, con datos de ejemplo en las que llevan
    // huecos. Si se añade una lista al contrato, va aquí también.
    final groups = <String, List<String>>{
      'nextClassVariants': SMascotVoice.nextClassVariants(clase: 'Física', hora: '8:00', salon: '302E', salida: '7:35'),
      'nextClassNoRoomVariants': SMascotVoice.nextClassNoRoomVariants(clase: 'Física', hora: '8:00', salida: '7:35'),
      'leaveSoonVariants': SMascotVoice.leaveSoonVariants(n: 12, clase: 'Física'),
      'riskVariants': SMascotVoice.riskVariants(clase: 'Física', n: 2),
      'riskOneVariants': SMascotVoice.riskOneVariants(clase: 'Física'),
      'evalSoonVariants': SMascotVoice.evalSoonVariants(eval: 'Parcial 2', clase: 'Física', dia: 'jue 24'),
      'evalTodayVariants': SMascotVoice.evalTodayVariants(eval: 'Parcial 2', clase: 'Física'),
      'gapVariants': SMascotVoice.gapVariants(dur: '1 h 30 min'),
      'deadlineSoonVariants': SMascotVoice.deadlineSoonVariants(n: 3, clase: 'Física'),
      'allDoneVariants': SMascotVoice.allDoneVariants,
      'noRiskVariants': SMascotVoice.noRiskVariants,
      'weekendVariants': SMascotVoice.weekendVariants,
      'dayOffVariants': SMascotVoice.dayOffVariants,
      'mondayVariants': SMascotVoice.mondayVariants(clase: 'Física', hora: '8:00', salida: '7:35'),
      'fridayLastVariants': SMascotVoice.fridayLastVariants(clase: 'Física', hora: '8:00', salida: '7:35'),
      'fridayDoneVariants': SMascotVoice.fridayDoneVariants,
      'lateNightVariants': SMascotVoice.lateNightVariants(hora: '2:14', clase: 'Física', primera: '7:00'),
      'lateNightFreeVariants': SMascotVoice.lateNightFreeVariants(hora: '2:14'),
      'taskDueTodayVariants': SMascotVoice.taskDueTodayVariants(tarea: 'Taller 3', clase: 'Física'),
      'taskDueTomorrowVariants': SMascotVoice.taskDueTomorrowVariants(tarea: 'Taller 3', clase: 'Física'),
      'aphorisms': SMascotVoice.aphorisms,
      'petLines': SMascotVoice.petLines,
      'loadingLines': SMascotVoice.loadingLines,
      'loadingLongLines': SMascotVoice.loadingLongLines,
      'parsingVariants': SMascotVoice.parsingVariants,
      'loadError.titleVariants': SLoadError.titleVariants,
      for (final a in MascotAntic.values) 'antic ${a.name}': a.lines,
      for (final r in MascotReaction.values)
        'react ${r.name}': r.linesWith(n: 5, nota: '4,6', dur: '35 min'),
      'widgetNormal': SMascotVoice.widgetNormal,
      'widgetUrgent': SMascotVoice.widgetUrgent,
      'widgetLater': SMascotVoice.widgetLater,
      'widgetPendingEmpty': SMascotVoice.widgetPendingEmpty,
    };

    test('ninguna lista que se ve a menudo tiene menos de 6 variantes', () {
      for (final e in groups.entries) {
        expect(e.value.length, greaterThanOrEqualTo(6), reason: e.key);
      }
    });

    test('ninguna variante se repite dentro de su lista', () {
      for (final e in groups.entries) {
        expect(e.value.toSet(), hasLength(e.value.length), reason: e.key);
      }
    });

    test('sin admiraciones y con los huecos llenos', () {
      for (final e in groups.entries) {
        for (final line in e.value) {
          expect(line, isNot(contains('¡')), reason: '${e.key}: $line');
          expect(line, isNot(contains('!')), reason: '${e.key}: $line');
          expect(line, isNot(matches(RegExp(r'[{}]'))), reason: '${e.key}: $line');
          expect(line.trim(), isNotEmpty, reason: e.key);
        }
      }
    });

    test('las variantes con datos los dicen todos: ninguna se salta el dato', () {
      bool all(List<String> lines, List<String> facts) => lines.every((l) => facts.every(l.contains));
      expect(all(groups['nextClassVariants']!, ['Física', '8:00', '302E', '7:35']), isFalse,
          reason: 'alguna puede omitir la hora de clase si da la de salida');
      for (final l in groups['nextClassVariants']!) {
        expect(l, allOf(contains('Física'), contains('7:35')));
      }
      for (final l in groups['nextClassNoRoomVariants']!) {
        expect(l, allOf(contains('Física'), contains('7:35')), reason: l);
      }
      for (final key in ['mondayVariants', 'fridayLastVariants']) {
        for (final l in groups[key]!) {
          expect(l, allOf(contains('Física'), contains('8:00'), contains('7:35')), reason: '$key: $l');
        }
      }
      for (final l in groups['lateNightVariants']!) {
        expect(l, allOf(contains('2:14'), contains('Física'), contains('7:00')), reason: l);
      }
      expect(all(groups['riskVariants']!, ['Física', '2']), isTrue);
      expect(all(groups['evalSoonVariants']!, ['Parcial 2', 'Física', 'jue 24']), isTrue);
      expect(all(groups['evalTodayVariants']!, ['Parcial 2', 'Física']), isTrue);
      expect(all(groups['deadlineSoonVariants']!, ['Física', '3']), isTrue);
      expect(all(groups['leaveSoonVariants']!, ['Física', '12']), isTrue);
      expect(all(groups['taskDueTodayVariants']!, ['Taller 3', 'Física']), isTrue);
      expect(all(groups['taskDueTomorrowVariants']!, ['Taller 3', 'Física']), isTrue);
      expect(all(groups['react streak']!, ['5']), isTrue);
      expect(all(groups['react gradeHigh']!, ['4,6']), isTrue);
      expect(all(groups['react arrived']!, ['35 min']), isTrue);
    });

    test('ninguna lista repite la misma variante dos veces seguidas en la esquina', () {
      final picker = VariantPicker(math.Random(3));
      for (final e in groups.entries) {
        var previous = picker.pick(e.value);
        for (var i = 0; i < 50; i++) {
          final next = picker.pick(e.value);
          expect(next, isNot(previous), reason: e.key);
          previous = next;
        }
      }
    });

    test('cada lista de la voz está declarada en \$gapFill, y al revés', () {
      final tokens = jsonDecode(File('design/tokens.json').readAsStringSync()) as Map<String, dynamic>;
      final voice = (tokens['copy'] as Map<String, dynamic>)['mascotVoice'] as Map<String, dynamic>;
      final declared = (voice[r'$gapFill'] as List).cast<String>().toSet();
      // Las frases sueltas del prototipo (emptyDay, urgent…) no son listas
      // ni gap-fill; las listas sí lo son todas.
      final keys = voice.entries.where((e) => !e.key.startsWith(r'$') && e.value is List).map((e) => e.key).toSet();
      expect(declared.difference(voice.keys.toSet()), isEmpty, reason: 'declaradas sin texto');
      expect(keys.difference(declared), isEmpty, reason: 'listas sin declarar');
    });
  });

  group('reacciones con dato', () {
    test('la racha se comenta en cada múltiplo de kAttendanceStreakStep, no antes ni entre medias', () {
      expect(reactionForStatus(SessionStatus.asistio, streak: kAttendanceStreakStep - 1), MascotReaction.attended);
      expect(reactionForStatus(SessionStatus.asistio, streak: kAttendanceStreakStep), MascotReaction.streak);
      expect(reactionForStatus(SessionStatus.asistio, streak: kAttendanceStreakStep + 1), MascotReaction.attended);
      expect(reactionForStatus(SessionStatus.asistio, streak: kAttendanceStreakStep * 2), MascotReaction.streak);
      expect(reactionForStatus(SessionStatus.falto, streak: kAttendanceStreakStep), MascotReaction.absence);
    });

    test('la nota decide la reacción; la baja manda sobre la primera', () {
      expect(reactionForGrade(null, first: true), MascotReaction.saved);
      expect(reactionForGrade(2.4, first: true), MascotReaction.gradeLow);
      expect(reactionForGrade(3.8, first: true), MascotReaction.firstGrade);
      expect(reactionForGrade(kHighGrade, first: false), MascotReaction.gradeHigh);
      expect(reactionForGrade(3.8, first: false), MascotReaction.grade);
    });

    test('la esquina dice el dato de la reacción', () {
      fakeAsync((async) {
        final c = MascotCornerController(picker: VariantPicker(math.Random(2)));
        c.react(MascotReaction.gradeHigh, nota: '4,8');
        expect(c.state!.text, contains('4,8'));
        expect(c.state!.beat, MascotBeat.hop);
        c.react(MascotReaction.streak, n: 10);
        expect(c.state!.text, contains('10'));
        c.react(MascotReaction.arrived, dur: '42 min');
        expect(c.state!.text, contains('42 min'));
        c.dispose();
      });
    });
  });
}
