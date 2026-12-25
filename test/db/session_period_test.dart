import 'package:catedra/core/db/database.dart';
import 'package:catedra/domain/attendance/attendance.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late CatedraDatabase db;
  setUp(() => db = CatedraDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  Future<int> subject() => db.subjectsDao.createSubject(nombre: 'Física', colorIndex: 1, limiteFaltas: 4);

  test('una materia creada con el semestre ya vencido tiene clases', () async {
    await db.into(db.semesters).insert(SemestersCompanion.insert(
          nombre: 'Viejo',
          fechaInicio: today.subtract(const Duration(days: 200)),
          fechaFin: today.subtract(const Duration(days: 60)),
          activo: const Value(true),
        ));
    await db.subjectsDao.saveSession(subjectId: await subject(), diaSemana: 1, horaInicio: 420, horaFin: 540);
    final rows = await db.select(db.sessionInstances).get();
    expect(rows.length, greaterThanOrEqualTo(16));
    expect(rows.any((r) => r.fecha.isBefore(today)), isFalse);
  });

  test('mover una clase conserva el pasado y no inventa pendientes', () async {
    final id = await db.subjectsDao
        .saveSession(subjectId: await subject(), diaSemana: today.weekday, horaInicio: 420, horaFin: 540);
    final past = today.subtract(const Duration(days: 7));
    await db.into(db.sessionInstances).insert(SessionInstancesCompanion.insert(sessionId: id, fecha: past));

    final other = today.weekday % 7 + 1;
    await db.subjectsDao.saveSession(
      id: id,
      subjectId: 1,
      diaSemana: other,
      horaInicio: 420,
      horaFin: 540,
    );
    final rows = await db.select(db.sessionInstances).get();
    expect(rows.where((r) => r.fecha.isBefore(today)).map((r) => r.fecha), [past]);
    expect(rows.where((r) => !r.fecha.isBefore(today)).every((r) => r.fecha.weekday == other), isTrue);
    expect(rows.every((r) => r.estado == SessionStatus.pendiente), isTrue);
  });
}
