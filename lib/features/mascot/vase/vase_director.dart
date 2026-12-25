// ─────────────────────────────────────────────────────────────────────────────
// EL DIRECTOR DEL ÁNFORA VIVA (§54)
//
// Dart puro: no importa Flutter ni el contrato. Decide CUÁNDO la figura del
// ánfora hace algo y QUÉ hace; no sabe dibujar ni cuánto dura cada cosa. Es
// genérico sobre el tipo de sketch para que otra app (Kairós) lo reutilice
// con su propio repertorio: solo cambia la lista y el pintor.
//
// Reglas:
//   · el primer sketch llega entre firstMin y firstMax; luego, uno cada
//     gapMin–gapMax;
//   · nunca mientras la persona está haciendo algo: si tocó o desplazó hace
//     menos de `quiet`, espera lo que falte;
//   · nunca justo después de otro (ni de un gesto de reacción): `quiet`;
//   · nunca dos iguales seguidos, y no repite los últimos `memory`;
//   · si nada se ve (otra pestaña, otra ruta), no gasta el sketch: reintenta
//     cada `retry`;
//   · bajo «reducir movimiento», nada.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:math' as math;

/// Los tiempos y probabilidades del director. Quien lo construye los saca del
/// contrato; aquí no hay un solo número.
class VaseTiming {
  const VaseTiming({
    required this.firstMin,
    required this.firstMax,
    required this.gapMin,
    required this.gapMax,
    required this.quiet,
    required this.retry,
    required this.reactionChance,
    required this.memory,
  }) : assert(memory >= 1);

  final Duration firstMin, firstMax, gapMin, gapMax;

  /// Silencio mínimo tras una interacción o tras otro sketch.
  final Duration quiet;

  /// Cada cuánto vuelve a mirar si no se ve ningún ánfora.
  final Duration retry;

  /// 0..1: probabilidad de responder con un gesto a lo que haces.
  final double reactionChance;

  /// Cuántos sketches recientes no se repiten. 1 = solo el último.
  final int memory;
}

/// Lo que el director decide cuando le toca.
sealed class VaseStep<S> {
  const VaseStep();
}

/// Que suene este sketch ya.
final class VasePlay<S> extends VaseStep<S> {
  const VasePlay(this.sketch);
  final S sketch;

  @override
  String toString() => 'VasePlay($sketch)';
}

/// Todavía no: vuelve a preguntar dentro de [wait].
final class VaseWait<S> extends VaseStep<S> {
  const VaseWait(this.wait);
  final Duration wait;

  @override
  String toString() => 'VaseWait($wait)';
}

class VaseDirector<S> {
  VaseDirector({required List<S> repertoire, required this.timing, math.Random? random})
      : assert(repertoire.isNotEmpty),
        repertoire = List.unmodifiable(repertoire),
        _random = random ?? math.Random();

  final List<S> repertoire;
  final VaseTiming timing;
  final math.Random _random;

  /// Lo último que hizo, lo más reciente al final.
  final List<S> _recent = [];
  DateTime? _touched;
  DateTime? _lastEnd;

  List<S> get recent => List.unmodifiable(_recent);

  /// Cuánto esperar antes del primer sketch.
  Duration firstWait() => _between(timing.firstMin, timing.firstMax);

  /// Cuánto esperar entre un sketch y el siguiente.
  Duration nextWait() => _between(timing.gapMin, timing.gapMax);

  /// La persona tocó o desplazó algo. Se llama a menudo: solo guarda la hora.
  void noteInteraction(DateTime at) {
    final t = _touched;
    if (t == null || at.isAfter(t)) _touched = at;
  }

  /// Terminó un sketch o un gesto.
  void noteFinished(DateTime at) => _lastEnd = at;

  /// ¿Qué hacer ahora? [eligible] deja fuera lo que no cabe en este momento
  /// (p. ej. asomarse a mirar a la mascota de la esquina si está apagada).
  VaseStep<S> due(
    DateTime now, {
    required bool visible,
    required bool reduced,
    bool Function(S sketch)? eligible,
  }) {
    // Bajo reduced-motion no hay sketches; se vuelve a mirar mucho más tarde
    // por si el ajuste cambia.
    if (reduced) return VaseWait(timing.gapMax);
    if (!visible) return VaseWait(timing.retry);
    final hush = _hush(now);
    if (hush > Duration.zero) return VaseWait(hush);
    final sketch = pick(eligible);
    if (sketch == null) return VaseWait(timing.gapMin);
    return VasePlay(sketch);
  }

  /// Lo que falta para que haya pasado `quiet` desde la última interacción y
  /// desde el último sketch. Cero: vía libre.
  Duration _hush(DateTime now) {
    var wait = Duration.zero;
    for (final t in [_touched, _lastEnd]) {
      if (t == null) continue;
      final left = timing.quiet - now.difference(t);
      if (left > wait) wait = left;
    }
    return wait;
  }

  /// ¿Responde con un gesto a lo que acabas de hacer? Además del azar, no si
  /// acaba de hacer otra cosa.
  bool rollReaction(DateTime now) {
    final end = _lastEnd;
    if (end != null && now.difference(end) < timing.quiet) return false;
    return _random.nextDouble() < timing.reactionChance;
  }

  /// Escoge sin repetir los últimos [VaseTiming.memory]. Si el repertorio
  /// elegible es más corto que la memoria, al menos no repite el último.
  S? pick([bool Function(S sketch)? eligible]) {
    final pool = eligible == null ? repertoire : repertoire.where(eligible).toList();
    if (pool.isEmpty) return null;
    var fresh = pool.where((s) => !_recent.contains(s)).toList();
    if (fresh.isEmpty) {
      final last = _recent.isEmpty ? null : _recent.last;
      fresh = pool.where((s) => s != last).toList();
      if (fresh.isEmpty) fresh = pool;
    }
    final s = fresh[_random.nextInt(fresh.length)];
    _remember(s);
    return s;
  }

  void _remember(S s) {
    _recent
      ..remove(s)
      ..add(s);
    while (_recent.length > timing.memory) {
      _recent.removeAt(0);
    }
  }

  Duration _between(Duration a, Duration b) {
    final span = b.inMilliseconds - a.inMilliseconds;
    if (span <= 0) return a;
    return a + Duration(milliseconds: _random.nextInt(span + 1));
  }
}
