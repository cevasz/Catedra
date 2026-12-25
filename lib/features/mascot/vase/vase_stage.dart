import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../theme/tokens.g.dart';
import '../application/mascot_voice.dart';
import 'vase_director.dart';
import 'vase_sketches.dart';

/// Lo que la figura del ánfora está haciendo ahora mismo.
class VaseCue {
  const VaseCue(this.sketch, this.serial, {this.line});

  final VaseSketch sketch;

  /// Sube con cada sketch: dos iguales seguidos (que no deberían darse)
  /// también se reproducen.
  final int serial;

  /// La inscripción de la cinta, si el sketch lleva frase.
  final String? line;
}

/// Los tiempos del director, sacados del contrato.
final VaseTiming kVaseTiming = VaseTiming(
  firstMin: MotionDurations.vaseFirstMin,
  firstMax: MotionDurations.vaseFirstMax,
  gapMin: MotionDurations.vaseGapMin,
  gapMax: MotionDurations.vaseGapMax,
  quiet: MotionDurations.vaseQuiet,
  retry: MotionDurations.vaseRetry,
  reactionChance: MascotTokens.vaseReactionChance,
  memory: MascotTokens.vaseMemory.toInt(),
);

/// El escenario del ánfora: uno para toda la app, aunque haya un ánfora por
/// pestaña. Así la cuenta del tiempo, la memoria de lo ya hecho y la última
/// interacción son las mismas en todas, y nunca actúan dos a la vez.
final vaseStageProvider = StateNotifierProvider<VaseStage, VaseCue?>((ref) {
  final stage = VaseStage(
    director: VaseDirector(repertoire: VaseSketch.repertoire, timing: kVaseTiming),
    // Asomarse a juzgar a la mascota de la esquina solo si está ahí.
    eligible: (s) => s != VaseSketch.peek || (ref.read(settingsProvider).valueOrNull?.mascotaEsquina ?? false),
  );
  return stage;
});

/// Reloj y temporizadores del ánfora. Las pantallas no hablan con él: el
/// ánfora se apunta al verse ([show]) y se borra al dejar de verse ([hide]);
/// el contenido encima avisa de toques y desplazamientos ([noteInteraction]);
/// la esquina le pasa sus reacciones ([react]).
class VaseStage extends StateNotifier<VaseCue?> {
  VaseStage({
    required VaseDirector<VaseSketch> director,
    DateTime Function()? now,
    bool Function(VaseSketch sketch)? eligible,
    VariantPicker? picker,
  })  : _director = director,
        _now = now ?? DateTime.now,
        _eligible = eligible,
        _picker = picker ?? VariantPicker(),
        super(null);

  final VaseDirector<VaseSketch> _director;
  final DateTime Function() _now;
  final bool Function(VaseSketch)? _eligible;
  final VariantPicker _picker;

  final Set<Object> _viewers = {};
  bool _reduced = false;
  int _serial = 0;
  Timer? _timer;
  Timer? _end;

  /// Cuándo toca el próximo sketch. Null: aún no se ha visto ningún ánfora.
  DateTime? _due;

  VaseDirector<VaseSketch> get director => _director;
  bool get hasViewers => _viewers.isNotEmpty;

  /// Un ánfora se ve. [reduced]: el sistema pide menos movimiento.
  void show(Object viewer, {required bool reduced}) {
    _viewers.add(viewer);
    _reduced = reduced;
    if (reduced) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    if (_timer != null || state != null) return;
    final now = _now();
    _due ??= now.add(_director.firstWait());
    _arm(_due!.difference(now));
  }

  /// Un ánfora deja de verse. Si ya no se ve ninguna, el reloj se para: no
  /// hay temporizadores corriendo por nada.
  void hide(Object viewer) {
    _viewers.remove(viewer);
    if (_viewers.isEmpty) {
      _timer?.cancel();
      _timer = null;
    }
  }

  /// Alguien tocó o desplazó el contenido. Se llama a menudo: barato.
  void noteInteraction() => _director.noteInteraction(_now());

  /// Algo pasó en la app. A veces (1 de cada 3, más o menos) la figura
  /// responde con un gesto; nunca a mitad de otro sketch ni sin nadie mirando.
  void react(MascotReaction reaction) {
    if (_viewers.isEmpty || _reduced || state != null) return;
    if (!_director.rollReaction(_now())) return;
    _play(VaseSketch.forReaction(reaction));
  }

  void _arm(Duration wait) {
    _timer?.cancel();
    _timer = Timer(wait.isNegative ? Duration.zero : wait, _fire);
  }

  void _fire() {
    _timer = null;
    if (!mounted) return;
    final now = _now();
    final step = _director.due(now, visible: _viewers.isNotEmpty, reduced: _reduced, eligible: _eligible);
    switch (step) {
      case VasePlay(:final sketch):
        _play(sketch);
      case VaseWait(:final wait):
        _due = now.add(wait);
        if (_viewers.isNotEmpty && !_reduced) _arm(wait);
    }
  }

  void _play(VaseSketch sketch) {
    _timer?.cancel();
    _timer = null;
    final lines = sketch.lines;
    state = VaseCue(sketch, ++_serial, line: lines.isEmpty ? null : _picker.pick(lines));
    _end?.cancel();
    // Lo que dura el sketch más el fundido de salida: el siguiente no se
    // cuenta hasta que el ánfora ha vuelto a quedarse quieta.
    _end = Timer(sketch.duration + MotionDurations.vaseLiveFade, () {
      if (!mounted) return;
      state = null;
      final now = _now();
      _director.noteFinished(now);
      _due = now.add(_director.nextWait());
      if (_viewers.isNotEmpty && !_reduced) _arm(_due!.difference(now));
    });
  }

  /// Para las pruebas y la verificación visual: hace un sketch ya.
  void debugPlay(VaseSketch sketch) => _play(sketch);

  @override
  void dispose() {
    _timer?.cancel();
    _end?.cancel();
    super.dispose();
  }
}
