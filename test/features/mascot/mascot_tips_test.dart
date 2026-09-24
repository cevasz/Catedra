import 'package:catedra/core/db/daos/schedule_dao.dart';
import 'package:catedra/core/db/daos/tasks_dao.dart';
import 'package:catedra/core/db/database.dart';
import 'package:catedra/core/providers.dart';
import 'package:catedra/core/time/minutes_of_day.dart';
import 'package:catedra/domain/attendance/attendance.dart';
import 'package:catedra/domain/departure/departure.dart';
import 'package:catedra/features/mascot/application/mascot_tips.dart';
import 'package:catedra/features/mascot/mascot_view.dart';
import 'package:catedra/features/subjects/application/subjects_providers.dart';
import 'package:catedra/features/tasks/application/tasks_providers.dart';
import 'package:catedra/features/today/application/today_providers.dart';
import 'package:catedra/l10n/strings.g.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _subject = Subject(
  id: 1,
  semesterId: 1,
  nombre: 'Cálculo',
  colorIndex: 0,
  limiteFaltas: 6,
  archivada: false,
  cancelada: false,
);

DayClass _clase(DateTime day, {required int id, required int inicio, SessionStatus estado = SessionStatus.pendiente}) =>
    DayClass(
      instance: SessionInstance(id: id, sessionId: id, fecha: day, estado: estado),
      session: ClassSession(id: id, subjectId: 1, diaSemana: day.weekday, horaInicio: inicio, horaFin: inicio + 90),
      subject: _subject,
    );

DeparturePlan _plan(int inicio, {required int until}) => DeparturePlan(
      classStart: MinutesOfDay(inicio),
      leaveAt: MinutesOfDay(inicio - 40),
      travelMinutes: 30,
      bufferMinutes: 10,
      minutesUntilLeave: until,
      urgency: DepartureUrgency.calm,
      mode: TransportMode.bus,
    );

/// Los consejos con un día, una hora y unas clases fijas. Nada toca la BD.
Future<List<MascotTip>> _tips({
  required DateTime now,
  List<DayClass> classes = const [],
  DayClass? next,
  DeparturePlan? plan,
  List<PendingItem> pending = const [],
}) async {
  final day = DateTime(now.year, now.month, now.day);
  final container = ProviderContainer(overrides: [
    todayProvider.overrideWith((ref) => day),
    todayStateProvider.overrideWithValue(AsyncValue.data(TodayState(
      classes: classes,
      next: next,
      plan: plan,
      cancelled: null,
      gapsAfter: const {},
      now: now,
    ))),
    subjectsOverviewProvider.overrideWith((ref) => Stream.value(const <SubjectCard>[])),
    pendingProvider.overrideWith((ref) => Stream.value(pending)),
  ]);
  addTearDown(container.dispose);
  await _settle(container);
  return container.read(mascotTipsProvider);
}

/// Espera a que los streams de materias y pendientes den su primer valor.
Future<void> _settle(ProviderContainer c) async {
  c.listen(subjectsOverviewProvider, (_, __) {});
  c.listen(pendingProvider, (_, __) {});
  await c.read(subjectsOverviewProvider.future);
  await c.read(pendingProvider.future);
}

bool _isIn(String text, List<String> variants) => variants.contains(text);

void main() {
  test('de madrugada dice la hora que es y a qué hora empiezas, con cara de sueño', () async {
    final day = DateTime(2026, 9, 8); // martes
    final c = _clase(day, id: 1, inicio: 7 * 60);
    final tips = await _tips(now: DateTime(2026, 9, 8, 2, 14), classes: [c], next: c);
    expect(tips.first.pose, MascotPose.dormido);
    expect(
      _isIn(tips.first.text, SMascotVoice.lateNightVariants(hora: '2:14', clase: 'Cálculo', primera: '7:00')),
      isTrue,
      reason: tips.first.text,
    );
  });

  test('de madrugada y sin clases, no se inventa ninguna', () async {
    final tips = await _tips(now: DateTime(2026, 9, 8, 3, 5));
    expect(_isIn(tips.first.text, SMascotVoice.lateNightFreeVariants(hora: '3:05')), isTrue);
  });

  test('entre semana sin clases es día libre; en fin de semana, fin de semana', () async {
    final tuesday = await _tips(now: DateTime(2026, 9, 8, 10, 0));
    expect(_isIn(tuesday.first.text, SMascotVoice.dayOffVariants), isTrue);
    final saturday = await _tips(now: DateTime(2026, 9, 12, 10, 0));
    expect(_isIn(saturday.first.text, SMascotVoice.weekendVariants), isTrue);
  });

  test('el lunes, la primera clase abre la semana; después ya no', () async {
    final monday = DateTime(2026, 9, 7);
    final first = _clase(monday, id: 1, inicio: 8 * 60);
    final second = _clase(monday, id: 2, inicio: 14 * 60);
    final tips = await _tips(
      now: DateTime(2026, 9, 7, 6, 0),
      classes: [second, first],
      next: first,
      plan: _plan(8 * 60, until: 80),
    );
    expect(_isIn(tips.first.text, SMascotVoice.mondayVariants(clase: 'Cálculo', hora: '8:00', salida: '7:20')), isTrue);

    final later = await _tips(
      now: DateTime(2026, 9, 7, 11, 0),
      classes: [first, second],
      next: second,
      plan: _plan(14 * 60, until: 140),
    );
    expect(
      _isIn(later.first.text, SMascotVoice.nextClassNoRoomVariants(clase: 'Cálculo', hora: '14:00', salida: '13:20')),
      isTrue,
    );
  });

  test('el viernes, la última clase y el final del día tienen frase propia', () async {
    final friday = DateTime(2026, 9, 11);
    final a = _clase(friday, id: 1, inicio: 8 * 60, estado: SessionStatus.asistio);
    final b = _clase(friday, id: 2, inicio: 14 * 60);
    final last = await _tips(now: DateTime(2026, 9, 11, 12, 0), classes: [a, b], next: b, plan: _plan(14 * 60, until: 80));
    expect(
      _isIn(last.first.text, SMascotVoice.fridayLastVariants(clase: 'Cálculo', hora: '14:00', salida: '13:20')),
      isTrue,
    );

    final done = await _tips(now: DateTime(2026, 9, 11, 18, 0), classes: [a]);
    expect(_isIn(done.first.text, SMascotVoice.fridayDoneVariants), isTrue);
  });

  test('una tarea que vence hoy o mañana se nombra con su materia; sin fecha, no', () async {
    final day = DateTime(2026, 9, 8);
    Task task(int id, String titulo, DateTime? fecha) =>
        Task(id: id, subjectId: 1, titulo: titulo, fecha: fecha, hecha: false, creadaEn: day);
    final tips = await _tips(
      now: DateTime(2026, 9, 8, 10, 0),
      pending: [
        PendingItem(subject: _subject, task: task(1, 'Taller 3', day)),
        PendingItem(subject: _subject, task: task(2, 'Informe', DateTime(2026, 9, 9))),
        PendingItem(subject: _subject, task: task(3, 'Leer capítulo 4', null)),
      ],
    );
    final texts = tips.map((t) => t.text).toList();
    expect(texts.where((t) => _isIn(t, SMascotVoice.taskDueTodayVariants(tarea: 'Taller 3', clase: 'Cálculo'))), hasLength(1));
    expect(texts.where((t) => _isIn(t, SMascotVoice.taskDueTomorrowVariants(tarea: 'Informe', clase: 'Cálculo'))), hasLength(1));
    expect(texts.where((t) => t.contains('Leer capítulo 4')), isEmpty);
  });

  test('de madrugada la ocurrencia es la tinaja; con una tarea para hoy, el rollo', () async {
    final day = DateTime(2026, 9, 8);
    Future<ProviderContainer> container(DateTime now, List<PendingItem> pending) async {
      final c = ProviderContainer(overrides: [
        todayProvider.overrideWith((ref) => day),
        todayStateProvider.overrideWithValue(AsyncValue.data(TodayState(
          classes: [_clase(day, id: 1, inicio: 16 * 60)],
          next: null,
          plan: null,
          cancelled: null,
          gapsAfter: const {},
          now: now,
        ))),
        subjectsOverviewProvider.overrideWith((ref) => Stream.value(const <SubjectCard>[])),
        pendingProvider.overrideWith((ref) => Stream.value(pending)),
      ]);
      addTearDown(c.dispose);
      await _settle(c);
      return c;
    }

    expect((await container(DateTime(2026, 9, 8, 1, 30), const [])).read(mascotAnticProvider), MascotAntic.jar);
    final task = Task(id: 1, subjectId: 1, titulo: 'Taller', fecha: day, hecha: false, creadaEn: day);
    expect(
      (await container(DateTime(2026, 9, 8, 10, 0), [PendingItem(subject: _subject, task: task)])).read(mascotAnticProvider),
      MascotAntic.scroll,
    );
  });
}
