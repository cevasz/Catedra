import 'dart:io';

import 'package:catedra/core/db/database.dart';
import 'package:catedra/core/providers.dart';
import 'package:catedra/features/mascot/vase/vase_sketches.dart';
import 'package:catedra/features/mascot/vase/vase_stage.dart';
import 'package:catedra/features/shell/presentation/app_shell.dart';
import 'package:catedra/features/updates/application/update_providers.dart';
import 'package:catedra/theme/app_theme.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> _fonts() async {
  final sans = FontLoader('Source Sans 3')
    ..addFont(rootBundle.load('assets/fonts/SourceSans3-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/SourceSans3-SemiBold.ttf'));
  await sans.load();
  final mono = FontLoader('IBM Plex Mono')
    ..addFont(rootBundle.load('assets/fonts/IBMPlexMono-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/IBMPlexMono-Medium.ttf'));
  await mono.load();
  final home = Platform.environment['HOME'];
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(
        File('$home/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytesSync())));
  await icons.load();
}

Future<void> _seed(CatedraDatabase db, {required bool empty}) async {
  final semester = await db.subjectsDao.ensureActiveSemester();
  final names = ['Cálculo integral', 'Física mecánica', 'Historia del arte'];
  for (var i = 0; i < names.length; i++) {
    final id = await db.into(db.subjects).insert(
        SubjectsCompanion.insert(semesterId: semester.id, nombre: names[i], colorIndex: i));
    if (empty) continue;
    for (final day in [3, 4]) {
      final sid = await db.into(db.classSessions).insert(ClassSessionsCompanion.insert(
            subjectId: id,
            diaSemana: day,
            horaInicio: 17 * 60 + i * 120,
            horaFin: 18 * 60 + 40 + i * 120,
          ));
      await db.scheduleDao.materialize(
        sessionId: sid,
        diaSemana: day,
        from: DateTime(2026, 9, 21),
        to: DateTime(2026, 9, 27),
      );
    }
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es_CO');
    await _fonts();
  });

  for (final dark in [false, true]) {
    for (final (label, sketch, at) in [
      ('quieta', null, 0.0),
      ('lamp', VaseSketch.lamp, 0.62),
      ('alexander', VaseSketch.alexander, 0.56),
      ('plato', VaseSketch.plato, 0.62),
    ]) {
      testWidgets('Hoy ${dark ? 'oscuro' : 'claro'} $label', (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final db = CatedraDatabase.forTesting(NativeDatabase.memory());
        await tester.runAsync(() => _seed(db, empty: false));

        await tester.pumpWidget(ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            updateCheckProvider.overrideWith((ref) async => const UpdateCheck(installed: null, latest: null)),
            clockProvider.overrideWith((ref) => Stream.value(DateTime(2026, 9, 23, 9))),
          ],
          child: MaterialApp(theme: dark ? AppTheme.dark() : AppTheme.light(), home: const AppShell()),
        ));
        for (var i = 0; i < 6; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
          await tester.pump(const Duration(milliseconds: 300));
        }
        if (sketch != null) {
          final container = ProviderScope.containerOf(tester.element(find.byType(AppShell)));
          container.read(vaseStageProvider.notifier).debugPlay(sketch);
          await tester.pump();
          await tester.pump(sketch.duration * at);
        }
        await expectLater(
          find.byType(AppShell),
          matchesGoldenFile('../build/anfora-preview/hoy_${dark ? 'oscuro' : 'claro'}_$label.png'),
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 10));
        await tester.runAsync(db.close);
      });
    }
  }
}
