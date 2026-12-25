// ─────────────────────────────────────────────────────────────────────────────
// EL ÁNFORA VIVA · el dibujo (§54)
//
// Parte de `mascot_view.dart` para poder usar el mismo pintor de Erizógenes
// con la paleta `figure`: la figura del ánfora es él, en cerámica de figuras
// negras (silueta negra, líneas «incisas» que dejan ver el barro).
//
// Lienzo de 120×160. La geometría de cada sketch es la ilustración (exenta
// del guardia): posiciones, arcos y fracciones del tiempo del propio sketch.
// Lo que dura cada uno, las opacidades y la probabilidad están en el contrato.
//
// Todos los sketches empiezan y terminan con la figura en su sitio y en la
// pose de reposo del ánfora: al acabar vuelve a ser pintura, sin salto.
// ─────────────────────────────────────────────────────────────────────────────

part of '../mascot_view.dart';

/// Proporción del ánfora (ancho / alto).
const double vaseAspect = _VaseGeometry.width / _VaseGeometry.height;

abstract final class _VaseGeometry {
  static const double width = 120;
  static const double height = 160;

  /// El suelo del panel, donde apoya los pies.
  static const double ground = 113.4;

  /// Dónde está quieto y a qué escala del lienzo de 100×100.
  static const Offset home = Offset(60, ground);
  static const double scale = 0.56;

  /// Lo alto del asa izquierda, donde hace equilibrio.
  static const Offset handleTop = Offset(38.5, 17.6);

  static final Path shape = Path()
    ..moveTo(40, 6)
    ..lineTo(80, 6)
    ..lineTo(78, 12)
    ..lineTo(70, 16)
    ..lineTo(68, 34)
    ..quadraticBezierTo(96, 44, 98, 72)
    ..cubicTo(100, 104, 78, 132, 66, 142)
    ..lineTo(64, 148)
    ..lineTo(74, 156)
    ..lineTo(46, 156)
    ..lineTo(56, 148)
    ..lineTo(54, 142)
    ..cubicTo(42, 132, 20, 104, 22, 72)
    ..quadraticBezierTo(24, 44, 52, 34)
    ..lineTo(50, 16)
    ..lineTo(42, 12)
    ..close();
}

/// Cuánto se ve la cinta de la frase en el instante [t] del sketch: 0 nada,
/// 1 entera. Sale en el remate de cada sketch, no al principio.
double vaseRibbonAlpha(VaseSketch sketch, double t) {
  final (a, b) = switch (sketch) {
    VaseSketch.lamp => (0.46, 0.94),
    VaseSketch.alexander => (0.44, 0.9),
    VaseSketch.plato => (0.46, 0.9),
    VaseSketch.nap => (0.32, 0.84),
    VaseSketch.peek => (0.34, 0.9),
    VaseSketch.dog => (0.6, 0.95),
    VaseSketch.lentil => (0.6, 0.95),
    VaseSketch.playDead => (0.38, 0.84),
    VaseSketch.statue => (0.4, 0.9),
    _ => (2.0, 2.0),
  };
  if (t < a || t > b) return 0;
  const fade = 0.05;
  return math.min(1, math.min((t - a) / fade, (b - t) / fade));
}

/// El ánfora entera: vasija, decoración y la figura del panel, quieta o en
/// mitad de un sketch.
class VaseScenePainter extends CustomPainter {
  VaseScenePainter({
    required this.rest,
    this.sketch,
    this.progress,
    this.variant = 0,
  }) : super(repaint: progress);

  /// La pose de la figura cuando es solo pintura.
  final MascotPose rest;

  /// El sketch en curso; null, quieta.
  final VaseSketch? sketch;

  /// 0..1 del sketch. Es también el aviso de repintado: sin sketch no hay
  /// animación y el ánfora no se vuelve a pintar.
  final Animation<double>? progress;

  /// Para los sketches con dos finales (asomarse: aprueba o desaprueba).
  final int variant;

  static final Paint _clay = Paint()..color = ColorTokens.mascotVaseClay;
  static final Paint _black = Paint()..color = ColorTokens.mascotVaseBlack;
  static final Paint _line = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  static Paint _ink(double width, {Color color = ColorTokens.mascotVaseBlack, double alpha = 1}) => _line
    ..color = color.withValues(alpha: alpha)
    ..strokeWidth = width;

  /// Relleno negro con opacidad, para lo que aparece y desaparece.
  static Paint _blackA(double alpha) => Paint()..color = ColorTokens.mascotVaseBlack.withValues(alpha: alpha);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _VaseGeometry.width);
    _paintVase(canvas);

    final s = sketch;
    final t = (progress?.value ?? 0).clamp(0.0, 1.0);
    if (s == null) {
      _hog(canvas, spec: _poses[rest]!);
    } else {
      // Los que se van «por detrás» del ánfora se recortan a su silueta;
      // los que se salen (el asa, asomarse) no.
      final clip = switch (s) {
        VaseSketch.alexander || VaseSketch.plato || VaseSketch.dog => true,
        _ => false,
      };
      if (clip) {
        canvas.save();
        canvas.clipPath(_VaseGeometry.shape);
      }
      _Sketch(this, canvas, t).play(s);
      if (clip) canvas.restore();
    }
    canvas.restore();
  }

  /// La vasija: asas, cuerpo de barro, cuello negro con hojas, meandro,
  /// franja de rayos sobre el pie, la línea de suelo del panel y el brillo.
  void _paintVase(Canvas canvas) {
    const w = _VaseGeometry.width;
    for (final handle in [
      Path()
        ..moveTo(51, 20)
        ..cubicTo(30, 16, 20, 34, 30, 52),
      Path()
        ..moveTo(69, 20)
        ..cubicTo(90, 16, 100, 34, 90, 52),
    ]) {
      canvas.drawPath(handle, _ink(4.2));
    }
    canvas.drawPath(_VaseGeometry.shape, _clay);

    canvas.save();
    canvas.clipPath(_VaseGeometry.shape);
    canvas.drawRect(const Rect.fromLTWH(0, 0, w, 33), _black);
    final leaf = Paint()..color = ColorTokens.mascotVaseClay.withValues(alpha: 0.8);
    for (var i = 0; i < 5; i++) {
      final x = 50.0 + i * 5;
      canvas.drawPath(
        Path()
          ..moveTo(x, 30)
          ..quadraticBezierTo(x + 2.5, 20, x + 5, 30)
          ..close(),
        leaf,
      );
    }
    const y = 47.0;
    canvas.drawRect(const Rect.fromLTWH(0, y - 5.2, w, 1.2), _black);
    canvas.drawRect(const Rect.fromLTWH(0, y + 2.2, w, 1.2), _black);
    final key = Path();
    for (var i = 0; i < 22; i++) {
      final x = 4 + i * 5.2;
      key
        ..moveTo(x, y + 2)
        ..lineTo(x, y - 3)
        ..lineTo(x + 3.4, y - 3)
        ..lineTo(x + 3.4, y)
        ..lineTo(x + 1.7, y);
    }
    canvas.drawPath(key, _ink(0.9));
    canvas.drawRect(const Rect.fromLTWH(0, 122, w, 40), _black);
    canvas.drawRect(const Rect.fromLTWH(0, 118, w, 1.2), _black);
    final ray = Paint()..color = ColorTokens.mascotVaseClay.withValues(alpha: 0.85);
    for (var i = 0; i < 9; i++) {
      final x = 38 + i * 5.4;
      canvas.drawPath(
        Path()
          ..moveTo(x, 146)
          ..lineTo(x + 2.7, 126)
          ..lineTo(x + 5.4, 146)
          ..close(),
        ray,
      );
    }
    canvas.restore();

    canvas.drawLine(const Offset(30, 114), const Offset(90, 114), _ink(1.2));
    // El brillo del barro cocido.
    canvas.drawPath(
      Path()
        ..moveTo(30, 70)
        ..quadraticBezierTo(30, 96, 42, 116),
      _ink(2, color: ColorTokens.mascotVaseHighlight, alpha: 0.35),
    );
  }

  /// Erizógenes en figura negra. [at] es dónde caen los pies (o, con
  /// [pivot], dónde cae ese punto del lienzo de 100×100); [rot] en grados
  /// alrededor de ese mismo punto.
  void _hog(
    Canvas canvas, {
    required _PoseSpec spec,
    Offset at = _VaseGeometry.home,
    double scale = _VaseGeometry.scale,
    double rot = 0,
    bool flip = false,
    Offset? pivot,
    double lamp = 1,
    double phase = 0,
    double blink = 0,
    double sx = 1,
    double sy = 1,
    List<(double, double, double)> hands = const [],
    MascotAntic? antic,
    double anticT = 0,
  }) {
    final feet = Offset(50, _footY(spec));
    final origin = pivot ?? feet;
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(_rad(rot));
    canvas.scale(flip ? -scale * sx : scale * sx, scale * sy);
    canvas.translate(-origin.dx, -origin.dy);
    _ErizogenesPainter(
      pose: MascotPose.reposo,
      dark: false,
      idle: phase,
      aux: 0,
      blink: blink,
      figure: true,
      breathe: false,
      spec: spec,
      lampStow: lamp,
      hands: hands,
      antic: antic,
      anticT: anticT,
    ).paint(canvas, const Size(100, 100));
    canvas.restore();
  }

  /// La planta de los pies en el lienzo de 100×100.
  static double _footY(_PoseSpec p) => p.cy + p.ryBottom + 5.4;

  /// El centro del cuerpo, en el lienzo del ánfora, cuando está de pie en [x].
  static Offset _standingCenter(_PoseSpec p, double x) =>
      Offset(x, _VaseGeometry.ground - (_footY(p) - p.cy) * _VaseGeometry.scale);

  @override
  bool shouldRepaint(VaseScenePainter old) =>
      old.rest != rest || old.sketch != sketch || old.progress != progress || old.variant != variant;
}

// ─────────────────────────────────────────────────────────────────────────────
// Los sketches
// ─────────────────────────────────────────────────────────────────────────────

/// Un fotograma de un sketch. Cada caso de [play] es un guion: fotogramas
/// clave para la cara ([_keys]) y para cada número ([_kv]), con la curva de
/// los vaivenes entre uno y otro.
class _Sketch {
  _Sketch(this.v, this.canvas, this.t);

  final VaseScenePainter v;
  final Canvas canvas;
  final double t;

  static const double g = _VaseGeometry.ground;
  static const Offset home = _VaseGeometry.home;

  _PoseSpec get r => _poses[MascotPose.reposo]!;
  _PoseSpec get rest => _poses[v.rest]!;

  /// La cara del sketch, fundida con la de reposo del ánfora en los bordes
  /// para que empezar y terminar no den un salto (p. ej. si reposa dormido).
  _PoseSpec face(_PoseSpec s) {
    final edge = _seg(t, 0, 0.06) * (1 - _seg(t, 0.94, 1));
    return _PoseSpec.lerp(rest, s, edge);
  }

  /// Avance lineal de 0 a 1 entre [a] y [b].
  double lin(double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

  /// Caras en fotogramas clave: (instante, cara).
  _PoseSpec _keys(List<(double, _PoseSpec)> keys) {
    if (t <= keys.first.$1) return keys.first.$2;
    for (var i = 1; i < keys.length; i++) {
      final (b, sb) = keys[i];
      if (t <= b) {
        final (a, sa) = keys[i - 1];
        return _PoseSpec.lerp(sa, sb, _seg(t, a, b));
      }
    }
    return keys.last.$2;
  }

  /// Un número en fotogramas clave: (instante, valor).
  double _kv(List<(double, double)> keys) {
    if (t <= keys.first.$1) return keys.first.$2;
    for (var i = 1; i < keys.length; i++) {
      final (b, vb) = keys[i];
      if (t <= b) {
        final (a, va) = keys[i - 1];
        return va + (vb - va) * _seg(t, a, b);
      }
    }
    return keys.last.$2;
  }

  /// Fase de la zancada: [cycles] pasos por unidad de tiempo del sketch.
  double stride(double cycles) => (t * cycles) % 1.0;

  void play(VaseSketch s) {
    switch (s) {
      case VaseSketch.lamp:
        _lamp();
      case VaseSketch.alexander:
        _alexander();
      case VaseSketch.roll:
        _roll();
      case VaseSketch.plato:
        _plato();
      case VaseSketch.nap:
        _nap();
      case VaseSketch.peek:
        _peek();
      case VaseSketch.balance:
        _balance();
      case VaseSketch.quills:
        _quills();
      case VaseSketch.yawn:
        _yawn();
      case VaseSketch.beard:
        _beard();
      case VaseSketch.dog:
        _dogChase();
      case VaseSketch.lentil:
        _lentil();
      case VaseSketch.playDead:
        _playDead();
      case VaseSketch.clap:
        _clap(fast: false);
      case VaseSketch.applaud:
        _clap(fast: true);
      case VaseSketch.facepalm:
        _facepalm();
      case VaseSketch.shrug:
        _shrug();
      case VaseSketch.lampUp:
        _lampUp();
      case VaseSketch.statue:
        _statue();
      case VaseSketch.nod:
        _nod();
      case VaseSketch.found:
        _found();
    }
  }

  // ── Caras que se repiten ──────────────────────────────────────────────

  /// Busca con la lámpara en alto.
  _PoseSpec get searching => _poses[MascotPose.examinando]!.copyWith(
        gaze: const Offset(2.2, 0.4),
        lidLeft: 0.5,
        lidRight: 0.1,
        // Bien lejos del cuerpo: en figura negra, dentro de la silueta no se ve.
        lamp: const _Lamp(Offset(96, -20), rotation: -6),
      );

  /// El golpe: ojos como platos, púas de punta, la lámpara torcida.
  _PoseSpec get bonked => r.copyWith(
        lidLeft: 0,
        lidRight: 0,
        browLeft: const Offset(-7, -14),
        browRight: const Offset(-6, 14),
        mouth: _Mouth.o,
        irregular: 1,
        bristle: 0.3,
        smallPupils: true,
        tilt: -12,
        lamp: const _Lamp(Offset(78, 2), rotation: 40, flame: 0.4, lean: 3),
      );

  /// Mareado: pupilas chicas, púas cada una por su lado.
  _PoseSpec get dizzy => r.copyWith(
        lidLeft: 0.1,
        lidRight: 0.3,
        browLeft: const Offset(-5, -10),
        browRight: const Offset(2, 10),
        mouth: _Mouth.o,
        irregular: 1,
        smallPupils: true,
      );

  _PoseSpec get smug => _poses[MascotPose.satisfecho]!;

  // ── Busca un hombre honesto ───────────────────────────────────────────

  void _lamp() {
    final walk = (t > 0.1 && t < 0.38) || (t > 0.66 && t < 0.9);
    final x = _kv([(0.1, 60), (0.38, 75), (0.4, 76), (0.46, 73), (0.66, 73), (0.9, 60)]);
    final impact = _bump(lin(0.38, 0.46));
    final spec = _keys([
      (0, r),
      (0.1, searching),
      (0.38, searching),
      (0.41, bonked),
      (0.62, bonked),
      (0.68, searching.copyWith(gaze: const Offset(-2.2, 0.4))),
      (0.9, searching.copyWith(gaze: const Offset(-2.2, 0.4))),
      (1, r),
    ]).copyWith(runs: walk, sweep: 0);
    v._hog(
      canvas,
      spec: face(spec),
      at: Offset(x, g),
      phase: walk ? stride(9) : 0,
      sx: 1 - 0.14 * impact,
      sy: 1 + 0.08 * impact,
      flip: t > 0.66 && t < 0.9,
    );
    // Estrellitas del golpe, girando sobre la cabeza.
    final daze = _seg(t, 0.4, 0.44) * (1 - _seg(t, 0.6, 0.66));
    if (daze > 0) _stars(Offset(x - 2, g - 38), daze, spin: t * 18);
  }

  // ── Apártate, que me tapas el sol ─────────────────────────────────────

  void _alexander() {
    // El sol, en lo alto del panel a la derecha.
    final sunAlpha = _seg(t, 0, 0.08) * (1 - _seg(t, 0.92, 1));
    const sun = Offset(84, 64);
    _sun(sun, 3.4, sunAlpha);

    final basking = r.copyWith(
      lidLeft: 1,
      lidRight: 1,
      mouth: _Mouth.smile,
      tilt: -8,
      droop: 10,
      gaze: const Offset(1.5, -1.5),
    );
    final annoyed = basking.copyWith(
      lidLeft: 0.92,
      lidRight: 0.3,
      browLeft: const Offset(4, 10),
      browRight: const Offset(5, -12),
      mouth: _Mouth.hmm,
      tilt: -4,
      droop: 0,
      bristle: 0.2,
    );
    final spec = _keys([
      (0, r),
      (0.1, basking),
      (0.34, basking),
      (0.4, annoyed),
      (0.74, annoyed),
      (0.84, basking),
      (0.92, basking),
      (1, r),
    ]);
    // Espanta a Alejandro con la mano: un abanico de izquierda a derecha.
    final shoo = _seg(t, 0.44, 0.48) * (1 - _seg(t, 0.7, 0.74));
    final wave = math.sin((t - 0.44) * 2 * math.pi * 7);
    v._hog(
      canvas,
      spec: face(spec),
      hands: shoo > 0 ? [(96 + 5 * wave, 40 - 3 * wave.abs(), 1.9 * shoo)] : const [],
    );

    // Alejandro entra por la derecha, se planta delante del sol y se va.
    final ax = _kv([(0.12, 106), (0.3, 84), (0.74, 84), (0.9, 108)]);
    if (t > 0.12 && t < 0.9) {
      final walking = t < 0.3 || t > 0.74;
      // Su sombra cae sobre el filósofo.
      final shade = _seg(t, 0.26, 0.32) * (1 - _seg(t, 0.72, 0.8));
      if (shade > 0) {
        canvas.drawPath(
          Path()
            ..moveTo(ax - 4, g - 44)
            ..lineTo(ax + 3, g - 40)
            ..lineTo(66, g)
            ..lineTo(44, g)
            ..close(),
          VaseScenePainter._blackA(0.22 * shade),
        );
      }
      _man(
        Offset(ax, g),
        height: 50,
        faceLeft: t < 0.74,
        phase: walking ? stride(8) : 0,
        helmet: true,
        // Al irse, un gesto de «bueno, bueno».
        armUp: _seg(t, 0.66, 0.72) * (1 - _seg(t, 0.8, 0.86)),
      );
    }
  }

  // ── Rueda en su tinaja ────────────────────────────────────────────────

  void _roll() {
    // La tinaja cae encima, rueda de un lado a otro, se asienta y él salta
    // fuera mareado.
    final drop = _seg(t, 0, 0.12);
    final x = _kv([(0.14, 60), (0.34, 75), (0.52, 45), (0.66, 60)]);
    final settle = t > 0.66 && t < 0.76 ? 14 * math.sin((t - 0.66) / 0.1 * 3 * math.pi) * (1 - lin(0.66, 0.76)) : 0.0;
    final spin = (x - 60) * 14 + settle;
    const jarScale = 1.6 * _VaseGeometry.scale;
    final jarCenter = Offset(x, g - 22 * jarScale - (1 - drop) * 70);
    final jarAlpha = 1 - _seg(t, 0.8, 0.88);

    final inJar = t < 0.8;
    final out = _seg(t, 0.78, 0.86);
    final land = _seg(t, 0.86, 0.9);
    // Dentro de la tinaja solo asoman los ojos y las púas.
    const lift = 30 * _VaseGeometry.scale;
    final hogFeet = inJar ? Offset(x, g - lift) : Offset(60, g - lift * (1 - land) - 14 * _bump(out));
    final wobble = t > 0.86 && t < 0.96 ? 10 * math.sin((t - 0.86) * 60) * (1 - lin(0.86, 0.96)) : 0.0;
    final spec = _keys([
      (0, r),
      (0.1, r.copyWith(lidLeft: 0, lidRight: 0, mouth: _Mouth.o, bristle: 0.25)),
      (0.2, dizzy.copyWith(irregular: 0.4)),
      (0.8, dizzy),
      (0.94, dizzy),
      (1, r),
    ]);
    final lamp = 1 - _seg(t, 0.02, 0.1) + _seg(t, 0.9, 1);

    canvas.save();
    if (inJar && drop >= 1) {
      canvas.translate(jarCenter.dx, jarCenter.dy);
      canvas.rotate(_rad(spin));
      canvas.translate(-jarCenter.dx, -jarCenter.dy);
    }
    v._hog(canvas, spec: face(spec), at: hogFeet, rot: inJar ? 0 : wobble, lamp: lamp);
    if (jarAlpha > 0.01) {
      canvas.saveLayer(null, Paint()..color = ColorTokens.mascotVaseBlack.withValues(alpha: jarAlpha));
      canvas.translate(jarCenter.dx, jarCenter.dy);
      canvas.scale(jarScale);
      _figurePainter._paintJar(canvas, _Palette.figure, Offset.zero);
      canvas.restore();
    }
    canvas.restore();
    final daze = _seg(t, 0.86, 0.9) * (1 - _seg(t, 0.96, 1));
    if (daze > 0) _stars(const Offset(60, g - 37), daze, spin: t * 16);
  }

  // ── El hombre de Platón ───────────────────────────────────────────────

  void _plato() {
    // Él le enseña el gallo desplumado con la ocurrencia de siempre, pero
    // vuelto hacia Platón (de ahí el espejo mientras la lámpara está guardada).
    final anticT = lin(0.16, 0.92);
    final flip = anticT > 0.14 && anticT < 0.88;
    v._hog(
      canvas,
      spec: face(r),
      at: Offset(_kv([(0.04, 60), (0.14, 64)]), g),
      flip: flip,
      antic: t > 0.16 && t < 0.92 ? MascotAntic.chicken : null,
      anticT: anticT,
    );

    // Platón entra dando clase, ve el gallo, retrocede y se va.
    final recoil = _seg(t, 0.5, 0.56);
    final px = _kv([(0.02, 8), (0.2, 34), (0.6, 32), (0.64, 31), (0.84, 4)]);
    if (t > 0.02 && t < 0.84) {
      final walking = t < 0.2 || t > 0.62;
      final lecture = t > 0.2 && t < 0.5 ? math.sin((t - 0.2) * 2 * math.pi * 6).abs() : 0.0;
      _man(
        Offset(px, g),
        height: 44,
        faceLeft: t > 0.62,
        phase: walking ? stride(t > 0.62 ? 12 : 8) : 0,
        beard: true,
        robe: true,
        armUp: t < 0.5 ? _seg(t, 0.18, 0.24) * (0.8 + 0.2 * lecture) : 1 - _seg(t, 0.6, 0.64),
        lean: -14 * recoil * (1 - _seg(t, 0.6, 0.64)),
        hands: t > 0.5 && t < 0.64,
      );
    }
  }

  // ── Siesta ────────────────────────────────────────────────────────────

  void _nap() {
    final sleep = _poses[MascotPose.dormido]!;
    final yawn = r.copyWith(
      mouth: _Mouth.o,
      lidLeft: 0.9,
      lidRight: 0.9,
      browLeft: const Offset(-4, 4),
      browRight: const Offset(-4, -4),
    );
    final spec = _keys([(0, r), (0.1, yawn), (0.16, yawn), (0.26, sleep), (0.84, sleep), (0.94, r), (1, r)]);
    // Se sienta a dormir en el suelo del panel: se hunde, cabecea y deja la
    // lámpara a un lado. Tumbado de lado, a este tamaño, era una mancha.
    final slump = _seg(t, 0.16, 0.28) * (1 - _seg(t, 0.84, 0.94));
    final breath = t > 0.3 && t < 0.84 ? 0.025 * math.sin((t - 0.3) * 2 * math.pi * 3) : 0.0;
    final bob = t > 0.3 && t < 0.84 ? 3 * math.sin((t - 0.3) * 2 * math.pi * 1.5) : 0.0;
    v._hog(
      canvas,
      spec: face(spec),
      rot: -6 * slump + bob,
      sx: 1 + 0.06 * slump,
      sy: 1 - 0.1 * slump + breath + (t < 0.14 ? 0.06 * _bump(lin(0, 0.14)) : 0),
    );
    // Los ronquidos, en ζ que suben desde la cabeza.
    if (t > 0.3 && t < 0.86) {
      for (var i = 0; i < 3; i++) {
        final u = ((t - 0.3) / 0.2 - i * 0.33) % 1.0;
        if (t - 0.3 < i * 0.066) continue;
        final alpha = (u < 0.2 ? u / 0.2 : 1 - (u - 0.2) / 0.8) * (1 - _seg(t, 0.8, 0.86));
        final at = Offset(70 + 10 * u, g - 30 - 22 * u);
        _glyph('ζ', at, 6 + 4 * u, alpha);
      }
    }
  }

  // ── Se asoma a juzgar a la mascota de la esquina ─────────────────────

  void _peek() {
    final approve = v.variant.isEven;
    final walk = (t > 0.02 && t < 0.2) || (t > 0.84 && t < 0.98);
    final x = _kv([(0.02, 60), (0.2, 40), (0.84, 40), (0.98, 60)]);
    final lean = _seg(t, 0.2, 0.32) * (1 - _seg(t, 0.72, 0.84));
    final judge = _seg(t, 0.36, 0.42) * (1 - _seg(t, 0.68, 0.74));
    final looking = r.copyWith(
      gaze: const Offset(-2.4, 2),
      lidLeft: 0.1,
      lidRight: 0.2,
      browLeft: const Offset(-5, 10),
      browRight: const Offset(-2, -6),
      mouth: _Mouth.hmm,
    );
    final verdict = approve
        ? smug.copyWith(gaze: const Offset(-2, 1.8))
        : r.copyWith(
            gaze: const Offset(-2.2, 1.6),
            lidLeft: 0.5,
            lidRight: 0.45,
            browLeft: const Offset(5, 16),
            browRight: const Offset(5, -16),
            mouth: _Mouth.hmm,
          );
    final spec = _keys([(0, r), (0.2, r), (0.3, looking), (0.36, looking), (0.42, verdict), (0.7, verdict), (0.8, r)])
        .copyWith(runs: walk, sweep: 0);
    // Aprueba asintiendo; desaprueba negando con la cabeza.
    final nod =
        judge * (approve ? 4 * math.sin((t - 0.42) * 2 * math.pi * 4) : 7 * math.sin((t - 0.42) * 2 * math.pi * 6));
    final hand = approve
        ? [(6.0, 36.0 - 4 * math.sin((t - 0.42) * 2 * math.pi * 4).abs(), 2.0 * judge)]
        : [(6.0 + 6 * math.sin((t - 0.42) * 2 * math.pi * 5), 38.0, 2.0 * judge)];
    v._hog(
      canvas,
      spec: face(spec),
      at: Offset(x - 4 * lean, g),
      rot: -36 * lean + nod,
      phase: walk ? stride(9) : 0,
      hands: judge > 0 ? hand : const [],
    );
  }

  // ── Equilibrio en el asa ──────────────────────────────────────────────

  void _balance() {
    const top = _VaseGeometry.handleTop;
    final up = _seg(t, 0.1, 0.28);
    final down = _seg(t, 0.74, 0.92);
    Offset at;
    if (t < 0.28) {
      at = Offset.lerp(home, top, up)!.translate(0, -16 * _bump(up));
    } else if (t < 0.74) {
      at = top;
    } else {
      at = Offset.lerp(top, home, down)!.translate(0, -12 * _bump(down));
    }
    final crouch = _bump(lin(0, 0.12)) + _bump(lin(0.27, 0.36)) + _bump(lin(0.9, 1));
    final onHandle = t > 0.28 && t < 0.76;
    final wobble = onHandle ? 9 * math.sin((t - 0.3) * 2 * math.pi * 3) : 0.0;
    final almost = _bump(lin(0.5, 0.62));
    final air = r.copyWith(lidLeft: 0, lidRight: 0, bristle: 0.3, mouth: _Mouth.puff);
    final focus = r.copyWith(
      lidLeft: 0.5,
      lidRight: 0.35,
      mouth: _Mouth.hmm,
      gaze: const Offset(0, 2.4),
      lamp: const _Lamp(Offset(88, 2), rotation: -6),
    );
    final panic = focus.copyWith(lidLeft: 0, lidRight: 0, mouth: _Mouth.o, bristle: 0.3, smallPupils: true);
    final spec = _keys([
      (0, r),
      (0.12, air),
      (0.3, focus),
      (0.5, focus),
      (0.54, panic),
      (0.62, panic),
      (0.66, focus),
      (0.74, air),
      (0.92, r),
    ]);
    final arms = onHandle ? 1.0 : 0.0;
    v._hog(
      canvas,
      spec: face(spec),
      at: at,
      rot: wobble + 26 * almost,
      sx: 1 + 0.08 * crouch,
      sy: 1 - 0.12 * crouch,
      // Un brazo fuera para equilibrar; el otro lleva la lámpara.
      hands: arms > 0 ? [(10 - 3 * almost, 60 - 8 * almost, 1.9)] : const [],
    );
  }

  // ── Se sacude las púas ────────────────────────────────────────────────

  void _quills() {
    final shake = _seg(t, 0.02, 0.08) * (1 - _seg(t, 0.3, 0.36));
    final shaking = r.copyWith(lidLeft: 1, lidRight: 1, mouth: _Mouth.puff, irregular: 1, bristle: 0.3);
    // La púa perdida: sale disparada, rebota en el borde y en el suelo, y
    // se queda tirada.
    const path = [
      (0.24, Offset(64, 84)),
      (0.36, Offset(92, 80)),
      (0.48, Offset(76, g - 0.8)),
      (0.56, Offset(68, g - 10)),
      (0.64, Offset(62, g - 0.8)),
    ];
    Offset quill = path.first.$2;
    for (var i = 1; i < path.length; i++) {
      final (a, pa) = path[i - 1];
      final (b, pb) = path[i];
      if (t >= a) quill = Offset.lerp(pa, pb, lin(a, b))!;
    }
    final flying = t > 0.24 && t < 0.64;
    // La mirada sigue a la púa.
    final head = VaseScenePainter._standingCenter(r, 60).translate(0, -3);
    final d = quill - head;
    final follow = d.distance == 0 ? Offset.zero : d / d.distance * 2.4;
    final watching = r.copyWith(lidLeft: 0, lidRight: 0.1, gaze: follow, browLeft: const Offset(-4, 4));
    final surprised = r.copyWith(
      lidLeft: 0,
      lidRight: 0,
      browLeft: const Offset(-6, -8),
      browRight: const Offset(-6, 8),
      mouth: _Mouth.o,
      gaze: const Offset(0, 1),
    );
    final spec = _keys([
      (0, r),
      (0.06, shaking),
      (0.3, shaking),
      (0.36, watching),
      (0.66, watching),
      (0.72, surprised),
      (0.84, surprised),
      (0.94, r),
    ]);
    final rot = shake * 10 * math.sin(t * 2 * math.pi * 16);
    final shrug = _seg(t, 0.74, 0.78) * (1 - _seg(t, 0.86, 0.9));
    v._hog(
      canvas,
      spec: face(spec.copyWith(gaze: t > 0.36 && t < 0.66 ? follow : null)),
      rot: rot,
      lamp: 1 - shrug,
      hands: shrug > 0 ? [(16, 60 - 6 * shrug, 1.8 * shrug), (84, 60 - 6 * shrug, 1.8 * shrug)] : const [],
    );
    if (t > 0.24) {
      final angle = flying ? (t - 0.24) * 2400 : 0.0;
      final alpha = 1 - _seg(t, 0.88, 0.96);
      if (alpha > 0) _quill(quill, angle, alpha);
      // Un chasquido en cada choque.
      for (final (hit, at) in [(0.36, const Offset(94, 80)), (0.48, const Offset(76, g))]) {
        final k = _bump(lin(hit - 0.01, hit + 0.06));
        if (k > 0) _burst(at, k);
      }
    }
  }

  // ── Bostezo y ΚΑΛΟΣ ───────────────────────────────────────────────────

  void _yawn() {
    final stretch = _bump(lin(0.02, 0.26));
    final yawning = r.copyWith(
      lidLeft: 1,
      lidRight: 1,
      mouth: _Mouth.o,
      browLeft: const Offset(-5, -2),
      browRight: const Offset(-5, 2),
      tilt: 0,
    );
    final notice = r.copyWith(lidLeft: 0, lidRight: 0, gaze: const Offset(-1, -2.6), browLeft: const Offset(-6, 6));
    final vain = smug.copyWith(lidLeft: 0.6, lidRight: 0.55, bristle: 0.25, gaze: const Offset(-1.6, -1.6));
    final spec = _keys([
      (0, r),
      (0.1, yawning),
      (0.26, yawning),
      (0.52, r),
      (0.58, notice),
      (0.66, notice),
      (0.72, vain),
      (0.88, vain),
      (1, r),
    ]);
    final lamp = 1 - _seg(t, 0, 0.06) + _seg(t, 0.28, 0.34);
    v._hog(
      canvas,
      spec: face(spec),
      sy: 1 + 0.08 * stretch,
      lamp: lamp,
      hands: stretch > 0.05 ? [(22, 40 - 8 * stretch, 1.8 * stretch), (78, 40 - 8 * stretch, 1.8 * stretch)] : const [],
    );
    // La inscripción, letra a letra, como la que el pintor ponía junto a la
    // figura: ΚΑΛΟΣ, «bello».
    const word = 'ΚΑΛΟΣ';
    for (var i = 0; i < word.length; i++) {
      final a = 0.28 + i * 0.05;
      final alpha = _seg(t, a, a + 0.04) * (1 - _seg(t, 0.88, 0.96));
      if (alpha <= 0) continue;
      _glyph(word[i], Offset(37 + i * 7.6, 60 + 1.2 * math.sin(i * 1.3)), 6.6, alpha);
    }
  }

  // ── Se pisa la barba ──────────────────────────────────────────────────

  void _beard() {
    final walk = (t > 0.02 && t < 0.26) || (t > 0.88 && t < 1);
    final x = _kv([(0.02, 60), (0.26, 70), (0.36, 72), (0.88, 72), (1, 60)]);
    final fall = _seg(t, 0.26, 0.36) * (1 - _seg(t, 0.56, 0.7));
    final impact = _bump(lin(0.35, 0.42));
    final proud = r.copyWith(
      gaze: const Offset(1.4, -1.6),
      lidLeft: 0.5,
      lidRight: 0.45,
      mouth: _Mouth.smile,
      tilt: -6,
      runs: true,
      sweep: 0,
    );
    final dignified = r.copyWith(
      lidLeft: 0.55,
      lidRight: 0.5,
      browLeft: const Offset(-4, 6),
      browRight: const Offset(-6, -10),
      mouth: _Mouth.hmm,
      gaze: const Offset(0, 1),
    );
    final spec = _keys([
      (0, r),
      (0.06, proud),
      (0.26, proud),
      (0.3, bonked.copyWith(lamp: r.lamp)),
      (0.62, bonked.copyWith(lamp: r.lamp)),
      (0.72, dignified),
      (0.88, dignified),
      (1, r),
    ]).copyWith(runs: walk, sweep: 0);
    // Se acaricia la barba: la mano baja por ella dos veces.
    final comb = _seg(t, 0.7, 0.74) * (1 - _seg(t, 0.86, 0.9));
    final stroke = ((t - 0.7) / 0.08) % 1.0;
    v._hog(
      canvas,
      spec: face(spec),
      at: Offset(x, g - 6 * fall * (1 - impact * 0.4)),
      rot: 84 * fall,
      phase: walk ? stride(8) : 0,
      sx: 1 + 0.1 * impact,
      hands: comb > 0 ? [(47, 74 + 12 * stroke, 1.6 * comb)] : const [],
    );
    final daze = _seg(t, 0.38, 0.42) * (1 - _seg(t, 0.56, 0.6));
    if (daze > 0) _stars(Offset(x + 12, g - 10), daze, spin: t * 18);
  }

  // ── El perro ──────────────────────────────────────────────────────────

  void _dogChase() {
    // Un perro cruza; él lo persigue y sale por el borde; al rato vuelven
    // por el otro lado, ahora el perro detrás de él.
    final dogX = t < 0.5 ? _kv([(0.04, 18), (0.32, 104)]) : _kv([(0.52, -4), (0.72, 36), (0.82, 36), (0.96, 8)]);
    final dogRunning = (t > 0.04 && t < 0.32) || (t > 0.52 && t < 0.72) || (t > 0.82 && t < 0.96);
    final dogVisible = (t > 0.04 && t < 0.32) || (t > 0.52 && t < 0.96);
    final hogX = t < 0.5 ? _kv([(0.2, 60), (0.44, 108)]) : _kv([(0.5, 12), (0.74, 62), (0.9, 60)]);
    final running = (t > 0.2 && t < 0.44) || (t > 0.5 && t < 0.74);
    final chasing = _poses[MascotPose.rodando]!.copyWith(mouth: _Mouth.smile, gaze: const Offset(2.4, 0));
    final fleeing = _poses[MascotPose.rodando]!.copyWith(
      lidLeft: 0,
      lidRight: 0,
      smallPupils: true,
      mouth: _Mouth.o,
      gaze: const Offset(-2.4, 0),
      bristle: 0.35,
    );
    final eyeing = r.copyWith(gaze: const Offset(-2.4, 1.4), lidLeft: 0.5, lidRight: 0.4, mouth: _Mouth.hmm);
    final spec = _keys([
      (0, r),
      (0.1, r.copyWith(lidLeft: 0, lidRight: 0, bristle: 0.3, gaze: const Offset(-2, 0.6))),
      (0.16, r.copyWith(lidLeft: 0, lidRight: 0, bristle: 0.3, gaze: const Offset(2, 0.6))),
      (0.22, chasing),
      (0.48, chasing),
      (0.5, fleeing),
      (0.72, fleeing),
      (0.78, eyeing),
      (0.9, eyeing),
      (1, r),
    ]);
    if (t < 0.46 || t > 0.5) {
      v._hog(
        canvas,
        spec: face(spec.copyWith(runs: running)),
        at: Offset(hogX, g),
        phase: running ? stride(14) : 0,
      );
    }
    if (dogVisible) {
      final sitting = t > 0.72 && t < 0.82;
      _dog(Offset(dogX, g), faceLeft: t > 0.82, phase: dogRunning ? stride(16) : 0, sit: sitting);
    }
  }

  // ── La lenteja ────────────────────────────────────────────────────────

  void _lentil() {
    final lamp = 1 - _seg(t, 0, 0.12) + _seg(t, 0.88, 1);
    final bowl = _seg(t, 0.12, 0.2) * (1 - _seg(t, 0.84, 0.9));
    // La lenteja, en el lienzo de 100×100 de la figura: del cuenco al ojo y
    // del ojo a la boca.
    final lentil = t < 0.3
        ? const Offset(10, 70)
        : t < 0.42
            ? Offset.lerp(const Offset(10, 70), const Offset(78, 40), _seg(t, 0.3, 0.42))!
            : t < 0.56
                ? const Offset(78, 40)
                : Offset.lerp(const Offset(78, 40), const Offset(50, 71), _seg(t, 0.56, 0.62))!;
    final eaten = t > 0.62;
    final examine = r.copyWith(
      gaze: const Offset(1.8, -1.2),
      lidLeft: 0.72,
      lidRight: 0,
      browRight: const Offset(-8, -12),
      mouth: _Mouth.hmm,
    );
    final chewing = r.copyWith(
      lidLeft: 0.6,
      lidRight: 0.6,
      mouth: ((t - 0.62) / 0.03).floor().isEven ? _Mouth.puff : _Mouth.calm,
    );
    final bliss = smug.copyWith(lidLeft: 0.85, lidRight: 0.85);
    final spec = _keys([
      (0, r),
      (0.3, r.copyWith(gaze: const Offset(-1.6, 2))),
      (0.44, examine),
      (0.56, examine),
      (0.6, r.copyWith(mouth: _Mouth.o, lidLeft: 0.2, lidRight: 0.2)),
      (0.62, chewing),
      (0.76, chewing),
      (0.8, bliss),
      (0.9, bliss),
      (1, r),
    ]);
    final pinch = t > 0.26 && t < 0.62 ? 1.0 : 0.0;
    v._hog(
      canvas,
      spec: face(eaten && t < 0.76 ? chewing : spec),
      lamp: lamp,
      hands: [
        if (bowl > 0) (10, 80, 1.7 * bowl),
        if (pinch > 0) (lentil.dx + 1, lentil.dy + 4.4, 1.5),
      ],
    );
    // El cuenco y la lenteja se dibujan encima, en el mismo lienzo.
    canvas.save();
    final origin = Offset(home.dx - 50 * _VaseGeometry.scale, g - VaseScenePainter._footY(r) * _VaseGeometry.scale);
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(_VaseGeometry.scale);
    if (bowl > 0) {
      // El cuenco en «blanco añadido», con sus lentejas negras.
      final body = Path()
        ..moveTo(-1, 72)
        ..quadraticBezierTo(0, 81, 10, 81)
        ..quadraticBezierTo(20, 81, 21, 72)
        ..close();
      canvas.drawPath(body, Paint()..color = ColorTokens.mascotVaseHighlight.withValues(alpha: bowl));
      canvas.drawPath(body, VaseScenePainter._ink(0.8, alpha: bowl));
      canvas.drawLine(const Offset(1, 75), const Offset(19, 75), VaseScenePainter._ink(0.8, alpha: bowl));
      final paint = VaseScenePainter._blackA(bowl);
      for (final dx in const [3.0, 7.0, 11.0, 15.0, 18.0]) {
        canvas.drawOval(Rect.fromCenter(center: Offset(dx, 71.2), width: 3.4, height: 2.2), paint);
      }
    }
    if (!eaten && t > 0.2) {
      final seed = Rect.fromCenter(center: lentil, width: 5.6, height: 3.8);
      canvas.drawOval(seed, Paint()..color = ColorTokens.mascotVaseHighlight);
      canvas.drawOval(seed, VaseScenePainter._ink(0.7));
    }
    canvas.restore();
  }

  // ── Se hace el muerto ─────────────────────────────────────────────────

  void _playDead() {
    final clutch = r.copyWith(
      lidLeft: 0,
      lidRight: 0,
      browLeft: const Offset(-6, -10),
      browRight: const Offset(-6, 10),
      mouth: _Mouth.o,
    );
    final dead = r.copyWith(lidLeft: 1, lidRight: 1, mouth: _Mouth.o, bristle: -0.1, gaze: Offset.zero);
    final peeking = dead.copyWith(lidRight: 0.25, gaze: const Offset(1.6, -1.8));
    final spec = _keys([
      (0, r),
      (0.08, clutch),
      (0.24, clutch),
      (0.32, dead),
      (0.52, dead),
      (0.55, peeking),
      (0.6, peeking),
      (0.62, dead),
      (0.8, dead),
      (0.9, r),
    ]);
    // Se tambalea, cae de espaldas (patas arriba) y al final se da la vuelta
    // de un salto.
    final stagger = t > 0.08 && t < 0.24 ? 9 * math.sin((t - 0.08) * 2 * math.pi * 5) : 0.0;
    final flip = _seg(t, 0.24, 0.34) + _seg(t, 0.8, 0.9);
    final standing = VaseScenePainter._standingCenter(spec, 60);
    final onBack = Offset(62, g - spec.ryTop * _VaseGeometry.scale * 0.9);
    final down = _seg(t, 0.24, 0.34) * (1 - _seg(t, 0.8, 0.9));
    final center = Offset.lerp(standing, onBack, down)!.translate(0, -10 * _bump(lin(0.8, 0.9)));
    final twitch = t > 0.66 && t < 0.76 ? 2 * math.sin((t - 0.66) * 120) : 0.0;
    v._hog(
      canvas,
      spec: face(spec),
      at: center,
      pivot: Offset(50, spec.cy),
      rot: stagger + 180 * flip + twitch,
      lamp: 1 - _seg(t, 0.2, 0.28) + _seg(t, 0.86, 0.94),
      hands: t < 0.26 ? [(46, 66, 1.8 * _seg(t, 0, 0.06))] : const [],
    );
    // La lámpara, en el suelo, todavía encendida.
    final lampDown = _seg(t, 0.24, 0.3) * (1 - _seg(t, 0.84, 0.9));
    if (lampDown > 0) _lampOnGround(const Offset(84, g - 2), lampDown);
  }

  // ── Aplaude ───────────────────────────────────────────────────────────

  void _clap({required bool fast}) {
    final stowEnd = fast ? 0.1 : 0.12;
    final lamp = 1 - _seg(t, 0, stowEnd) + _seg(t, fast ? 0.86 : 0.88, 1);
    final active = _seg(t, stowEnd, stowEnd + 0.06) * (1 - _seg(t, fast ? 0.8 : 0.72, fast ? 0.86 : 0.78));
    final period = fast ? 0.09 : 0.18;
    final phase = ((t - stowEnd) / period) % 1.0;
    final apart = 13 * (0.15 + 0.85 * math.sin(math.pi * phase).abs());
    final sardonic = r.copyWith(lidLeft: 0.6, lidRight: 0.55, mouth: _Mouth.calm, gaze: const Offset(0, 0.8));
    final pleased = smug.copyWith(gaze: const Offset(0, 0.8));
    final bow = r.copyWith(lidLeft: 0.8, lidRight: 0.8, gaze: const Offset(0, 2.4), mouth: _Mouth.smile);
    final spec = fast
        ? _keys([(0, r), (0.12, pleased), (0.82, pleased), (1, r)])
        : _keys([(0, r), (0.14, sardonic), (0.7, sardonic), (0.76, bow), (0.86, bow), (1, r)]);
    final bowing = fast ? 0.0 : _bump(lin(0.72, 0.9));
    final hop = fast ? _bump(lin(0.4, 0.56)) : 0.0;
    v._hog(
      canvas,
      spec: face(spec),
      at: Offset(60, g - 5 * hop),
      lamp: lamp,
      sy: 1 - 0.1 * bowing,
      // Por encima de la cabeza: delante del cuerpo, negro sobre negro, no se
      // vería aplaudir.
      hands: active > 0 ? [(50 - apart, 12, 2.2 * active), (50 + apart, 12, 2.2 * active)] : const [],
    );
  }

  // ── Se tapa la cara ───────────────────────────────────────────────────

  void _facepalm() {
    final up = _seg(t, 0.04, 0.2) * (1 - _seg(t, 0.8, 0.94));
    final sigh = r.copyWith(
      lidLeft: 1,
      lidRight: 0.7,
      mouth: _Mouth.hmm,
      droop: 12,
      browRight: const Offset(2, -2),
    );
    final spec = _keys([(0, r), (0.2, sigh), (0.8, sigh), (1, r)]);
    final shake = up * 4 * math.sin((t - 0.2) * 2 * math.pi * 3);
    final hand = Offset.lerp(const Offset(12, 84), const Offset(47, 56), up)!;
    v._hog(canvas, spec: face(spec), rot: shake, hands: up > 0.02 ? [(hand.dx, hand.dy, 1.6 + 2 * up)] : const []);
  }

  // ── Se encoge de hombros ──────────────────────────────────────────────

  void _shrug() {
    final lamp = 1 - _seg(t, 0, 0.14) + _seg(t, 0.84, 1);
    final up = _seg(t, 0.14, 0.3) * (1 - _seg(t, 0.72, 0.86));
    final meh = r.copyWith(
      lidLeft: 0.35,
      lidRight: 0.3,
      browLeft: const Offset(-6, -4),
      browRight: const Offset(-6, 4),
      mouth: _Mouth.hmm,
      tilt: -8,
    );
    final spec = _keys([(0, r), (0.26, meh), (0.74, meh), (1, r)]);
    v._hog(
      canvas,
      spec: face(spec),
      lamp: lamp,
      sy: 1 - 0.04 * up,
      hands: up > 0.02 ? [(8 - 4 * up, 58 - 16 * up, 2 * up), (92 + 4 * up, 58 - 16 * up, 2 * up)] : const [],
    );
  }

  // ── Alza la lámpara y lo examina ──────────────────────────────────────

  void _lampUp() {
    final ex = _poses[MascotPose.examinando]!;
    final spec = _keys([
      (0, r),
      (0.2, ex.copyWith(gaze: const Offset(-1.3, 1.9))),
      (0.5, ex.copyWith(gaze: const Offset(1.8, 1.9))),
      (0.7, smug),
      (0.8, smug),
      (1, r),
    ]);
    final hop = _bump(lin(0.66, 0.8));
    v._hog(canvas, spec: face(spec), at: Offset(60, g - 4 * hop));
  }

  // ── Abraza la estatua ─────────────────────────────────────────────────

  void _statue() {
    // Una estatua (un kurós en su pedestal) aparece pintada a la izquierda;
    // él va, la abraza, tirita, le pide limosna con la mano y vuelve.
    final appear = _seg(t, 0, 0.12) * (1 - _seg(t, 0.88, 1));
    final walk = (t > 0.1 && t < 0.24) || (t > 0.8 && t < 0.94);
    final x = _kv([(0.1, 60), (0.24, 50), (0.8, 50), (0.94, 60)]);
    final hug = _seg(t, 0.24, 0.3) * (1 - _seg(t, 0.56, 0.62));
    final beg = _seg(t, 0.6, 0.64) * (1 - _seg(t, 0.76, 0.8));
    final cold = r.copyWith(
      lidLeft: 1,
      lidRight: 1,
      mouth: _Mouth.hmm,
      bristle: 0.3,
      irregular: 0.4,
      browLeft: const Offset(-3, 6),
      browRight: const Offset(-3, -6),
    );
    final asking = r.copyWith(gaze: const Offset(-2.4, -1.6), lidLeft: 0.2, lidRight: 0.2, mouth: _Mouth.calm);
    final spec = _keys([
      (0, r),
      (0.1, r.copyWith(gaze: const Offset(-2.4, 0))),
      (0.26, cold),
      (0.56, cold),
      (0.62, asking),
      (0.76, asking),
      (0.8, r.copyWith(lidLeft: 0.6, lidRight: 0.55, mouth: _Mouth.hmm)),
      (0.94, r),
    ]).copyWith(runs: walk, sweep: 0);
    final shiver = hug * 2.4 * math.sin(t * 2 * math.pi * 30);
    // Pedestal y estatua, rígida, con las manos pegadas al cuerpo.
    if (appear > 0) {
      canvas.saveLayer(null, Paint()..color = ColorTokens.mascotVaseBlack.withValues(alpha: appear));
      canvas.drawRect(const Rect.fromLTWH(30, g - 6, 14, 6), VaseScenePainter._black);
      canvas.drawLine(const Offset(30, g - 4.4), const Offset(44, g - 4.4), _incise);
      _man(const Offset(37, g - 6), height: 38, beard: true);
      canvas.restore();
    }
    v._hog(
      canvas,
      spec: face(spec),
      at: Offset(x + shiver, g),
      phase: walk ? stride(8) : 0,
      lamp: 1 - _seg(t, 0.2, 0.26) + _seg(t, 0.76, 0.84),
      hands: [
        if (hug > 0) (18, 62, 1.9 * hug),
        if (hug > 0) (26, 70, 1.7 * hug),
        if (beg > 0) (20, 64 - 4 * math.sin((t - 0.6) * 2 * math.pi * 3).abs(), 1.9 * beg),
      ],
    );
    // Tirita: tres rayitas a cada lado.
    if (hug > 0.3) {
      for (final side in const [-1.0, 1.0]) {
        _burst(Offset(x + side * 17, g - 16), hug * (0.6 + 0.4 * math.sin(t * 90).abs()));
      }
    }
  }

  // ── Asiente despacio: una nota baja ───────────────────────────────────

  void _nod() {
    final down = r.copyWith(lidLeft: 0.7, lidRight: 0.65, gaze: const Offset(0, 2.6), mouth: _Mouth.calm, droop: 8);
    final spec = _keys([(0, r), (0.2, down), (0.8, down), (1, r)]);
    final nodding = _seg(t, 0.2, 0.26) * (1 - _seg(t, 0.74, 0.8));
    final k = math.sin((t - 0.2) * 2 * math.pi * 2.5).abs();
    v._hog(canvas, spec: face(spec), sy: 1 - 0.05 * nodding * k);
  }

  // ── Por fin encuentra a alguien ───────────────────────────────────────

  void _found() {
    final ex = _poses[MascotPose.examinando]!;
    final wow = smug.copyWith(lidLeft: 0.1, lidRight: 0, browLeft: const Offset(-6, 4), gaze: const Offset(-2.4, 0.6));
    final spec = _keys([
      (0, r),
      (0.16, ex.copyWith(gaze: const Offset(1.8, 1.9))),
      (0.3, ex.copyWith(gaze: const Offset(-2, 1.9))),
      (0.38, wow),
      (0.84, wow),
      (1, r),
    ]);
    final hop = _bump(lin(0.4, 0.56));
    v._hog(canvas, spec: face(spec), at: Offset(62, g - 6 * hop));
    // Alguien honesto, pequeñito, que aparece a la izquierda y saluda.
    final someone = _seg(t, 0.3, 0.38) * (1 - _seg(t, 0.84, 0.94));
    if (someone > 0) {
      canvas.saveLayer(null, Paint()..color = ColorTokens.mascotVaseBlack.withValues(alpha: someone));
      _man(const Offset(36, g), height: 30, armUp: _bump(lin(0.44, 0.8)));
      canvas.restore();
    }
  }

  // ─────────────────────────────────────────────────────────────────────
  // Los demás personajes y objetos, todos en figura negra
  // ─────────────────────────────────────────────────────────────────────

  /// Un pintor de la figura, solo para reutilizar sus piezas (la tinaja).
  static final _ErizogenesPainter _figurePainter =
      _ErizogenesPainter(pose: MascotPose.reposo, dark: false, idle: 0, aux: 0, blink: 0, figure: true);

  Paint get _incise => VaseScenePainter._ink(0.7, color: ColorTokens.mascotVaseClay);

  /// Un hombre de perfil, a la manera de las figuras negras: Alejandro con
  /// casco de cresta, lanza y escudo; Platón con barba y manto. Mira a la
  /// derecha salvo [faceLeft]. [height] en unidades del ánfora.
  void _man(
    Offset feet, {
    required double height,
    bool faceLeft = false,
    double phase = 0,
    bool helmet = false,
    bool beard = false,
    bool robe = false,
    double armUp = 0,
    double lean = 0,
    bool hands = false,
  }) {
    final k = height / 40;
    canvas.save();
    canvas.translate(feet.dx, feet.dy);
    canvas.rotate(_rad(faceLeft ? -lean : lean));
    canvas.scale(faceLeft ? -k : k, k);
    final black = VaseScenePainter._black;
    final step = math.sin(2 * math.pi * phase);
    final bob = -0.8 * step.abs();
    canvas.translate(0, bob);

    // Piernas: dos trazos gruesos que se abren al andar.
    final leg = VaseScenePainter._ink(2.4);
    canvas.drawLine(const Offset(0, -17), Offset(4 * step, -0.6), leg);
    canvas.drawLine(const Offset(0, -17), Offset(-4 * step, -0.6), leg);
    for (final x in [4 * step, -4 * step]) {
      canvas.drawLine(Offset(x, -0.6), Offset(x + 2.4, -0.6), VaseScenePainter._ink(1.6));
    }

    // Túnica corta o manto largo.
    final body = robe
        ? (Path()
          ..moveTo(-4.6, -32)
          ..lineTo(4.4, -32)
          ..lineTo(6.6, -6)
          ..lineTo(-6.4, -5)
          ..close())
        : (Path()
          ..moveTo(-4.4, -32)
          ..lineTo(4.4, -32)
          ..lineTo(6.2, -16)
          ..lineTo(-6.2, -16)
          ..close());
    canvas.drawPath(body, black);
    // Pliegues incisos.
    for (final dx in robe ? const [-2.0, 1.0, 4.0] : const [-2.0, 2.0]) {
      canvas.drawLine(Offset(dx * 0.7, -29), Offset(dx, robe ? -8 : -18), _incise);
    }
    if (robe) {
      canvas.drawLine(const Offset(-4.4, -30), const Offset(5.4, -22), _incise);
    } else {
      canvas.drawLine(const Offset(-5.6, -18.6), const Offset(5.6, -18.6), _incise);
    }

    // Cabeza de perfil, con nariz y un ojo inciso.
    canvas.drawCircle(const Offset(0.6, -35.6), 3.5, black);
    canvas.drawPath(
      Path()
        ..moveTo(3.4, -37)
        ..lineTo(5.4, -35)
        ..lineTo(3.6, -34.2)
        ..close(),
      black,
    );
    canvas.drawCircle(const Offset(2.2, -36.4), 0.55, VaseScenePainter._clay);
    if (beard) {
      canvas.drawPath(
        Path()
          ..moveTo(-0.5, -34)
          ..lineTo(4.2, -33.6)
          ..lineTo(2.8, -28.6)
          ..lineTo(0.2, -30.4)
          ..close(),
        black,
      );
      canvas.drawLine(const Offset(1.6, -32.6), const Offset(2.2, -30), _incise);
    }
    if (helmet) {
      // Casco corintio y su cresta de crin.
      canvas.drawPath(
        Path()
          ..moveTo(-3.8, -34)
          ..quadraticBezierTo(-4.4, -40.6, 0.8, -40.4)
          ..quadraticBezierTo(4.8, -40, 4.4, -35.4)
          ..lineTo(2.4, -35.8)
          ..lineTo(2.4, -33)
          ..close(),
        black,
      );
      final crest = Path()
        ..moveTo(-6.6, -36.8)
        ..quadraticBezierTo(-4.6, -46.6, 3.8, -44.6)
        ..lineTo(1.6, -40.6)
        ..quadraticBezierTo(-2.4, -41.4, -3.6, -37.2)
        ..close();
      canvas.drawPath(crest, black);
      for (var i = 0; i < 4; i++) {
        final u = 0.2 + i * 0.2;
        canvas.drawLine(
          Offset(-5.6 + 8 * u, -40.8 - 3.4 * math.sin(math.pi * u)),
          Offset(-4.6 + 7 * u, -38.8 - 2.2 * math.sin(math.pi * u)),
          _incise,
        );
      }
      // Lanza detrás y escudo redondo delante.
      canvas.drawLine(const Offset(6.2, -48), const Offset(4.2, 1), VaseScenePainter._ink(0.9));
      canvas.drawPath(
        Path()
          ..moveTo(6.2, -48)
          ..lineTo(5.3, -44.6)
          ..lineTo(7, -44.8)
          ..close(),
        black,
      );
      canvas.drawCircle(const Offset(1.8, -24), 6.8, black);
      canvas.drawCircle(const Offset(1.8, -24), 5.4, _incise);
      canvas.drawCircle(const Offset(1.8, -24), 1.4, VaseScenePainter._clay);
    }

    // El brazo: colgando, o en alto con el índice (Platón da clase).
    final hand = Offset.lerp(const Offset(4.6, -20), const Offset(8.4, -41), armUp)!;
    canvas.drawLine(const Offset(2.4, -30.6), hand, VaseScenePainter._ink(1.8));
    if (armUp > 0.5 && !helmet) {
      canvas.drawLine(hand, hand.translate(0.6, -2.6), VaseScenePainter._ink(0.8));
    }
    if (hands) {
      // Retrocede con las dos manos por delante: «aparta eso».
      canvas.drawLine(const Offset(2, -30), const Offset(8.6, -33), VaseScenePainter._ink(1.8));
      canvas.drawLine(const Offset(1, -29), const Offset(8, -28), VaseScenePainter._ink(1.8));
    }
    canvas.restore();
  }

  /// El perro: los cínicos eran «kynikos», los del perro. Cuerpo de lebrel,
  /// orejas de punta y la cola en alto; [sit] sentado mirándolo.
  void _dog(Offset feet, {bool faceLeft = false, double phase = 0, bool sit = false}) {
    canvas.save();
    canvas.translate(feet.dx, feet.dy);
    canvas.scale(faceLeft ? -1 : 1, 1);
    final black = VaseScenePainter._black;
    final step = math.sin(2 * math.pi * phase);
    final bob = -0.9 * step.abs();
    canvas.translate(0, bob);
    final leg = VaseScenePainter._ink(1.4);
    if (sit) {
      canvas.drawOval(Rect.fromCenter(center: const Offset(-2, -6), width: 11, height: 9), black);
      canvas.drawLine(const Offset(3, -8), const Offset(3.4, 0), leg);
      canvas.drawLine(const Offset(5, -8), const Offset(5.4, 0), leg);
      canvas.drawOval(Rect.fromCenter(center: const Offset(4.2, -10.6), width: 6, height: 7), black);
      canvas.translate(-2, -4);
    } else {
      canvas.drawOval(Rect.fromCenter(center: const Offset(0, -8), width: 17, height: 6.4), black);
      for (final (x, s) in [(-5.4, step), (-3.8, -step), (4.4, -step), (5.8, step)]) {
        canvas.drawLine(Offset(x, -6.4), Offset(x + 3 * s, -0.4), leg);
      }
    }
    // Cuello y cabeza con hocico y oreja de punta.
    final head = sit ? const Offset(8, -12) : const Offset(9.6, -12);
    canvas.drawLine(Offset(head.dx - 3.4, head.dy + 3.6), head, VaseScenePainter._ink(3));
    canvas.drawCircle(head, 2.8, black);
    canvas.drawPath(
      Path()
        ..moveTo(head.dx + 1, head.dy - 1.6)
        ..lineTo(head.dx + 5.6, head.dy + 0.2)
        ..lineTo(head.dx + 1.4, head.dy + 1.8)
        ..close(),
      black,
    );
    canvas.drawPath(
      Path()
        ..moveTo(head.dx - 1.6, head.dy - 1.6)
        ..lineTo(head.dx - 0.6, head.dy - 6.4)
        ..lineTo(head.dx + 0.8, head.dy - 2)
        ..close(),
      black,
    );
    canvas.drawCircle(head.translate(0.8, -0.6), 0.5, VaseScenePainter._clay);
    // Collar inciso y la cola en alto, que se menea.
    canvas.drawLine(head.translate(-2.8, 1.6), head.translate(-1.6, 3.4), _incise);
    final wag = sit ? math.sin(t * 2 * math.pi * 10) * 2 : step;
    canvas.drawPath(
      Path()
        ..moveTo(-8, -9)
        ..quadraticBezierTo(-12, -12, -11 + wag, -16),
      VaseScenePainter._ink(1.3),
    );
    canvas.restore();
  }

  /// El sol, negro como todo lo pintado, con rayos y un círculo inciso.
  void _sun(Offset at, double r, double alpha) {
    if (alpha <= 0) return;
    final fill = VaseScenePainter._blackA(alpha);
    canvas.drawCircle(at, r, fill);
    canvas.drawCircle(at, r * 0.6, VaseScenePainter._ink(0.5, color: ColorTokens.mascotVaseClay, alpha: alpha));
    for (var i = 0; i < 10; i++) {
      final a = i * math.pi / 5;
      final d = Offset(math.cos(a), math.sin(a));
      final n = Offset(-d.dy, d.dx);
      canvas.drawPath(
        Path()
          ..moveTo((at + d * (r + 1)).dx + n.dx * 0.8, (at + d * (r + 1)).dy + n.dy * 0.8)
          ..lineTo((at + d * (r + 3.4)).dx, (at + d * (r + 3.4)).dy)
          ..lineTo((at + d * (r + 1)).dx - n.dx * 0.8, (at + d * (r + 1)).dy - n.dy * 0.8)
          ..close(),
        fill,
      );
    }
  }

  /// Estrellitas del golpe girando alrededor de [at].
  void _stars(Offset at, double alpha, {required double spin}) {
    for (var i = 0; i < 3; i++) {
      final a = spin + i * 2 * math.pi / 3;
      final c = at + Offset(7 * math.cos(a), 2.4 * math.sin(a));
      final r = 1.8 + 0.5 * math.sin(a);
      final star = Path();
      for (var j = 0; j < 8; j++) {
        final aa = j * math.pi / 4;
        final rr = j.isEven ? r : r * 0.35;
        final p = c + Offset(rr * math.cos(aa), rr * math.sin(aa));
        j == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
      }
      star.close();
      canvas.drawPath(star, VaseScenePainter._blackA(alpha));
    }
  }

  /// Una púa suelta: una aguja negra.
  void _quill(Offset at, double angle, double alpha) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(_rad(angle));
    canvas.drawPath(
      Path()
        ..moveTo(-7, -1.3)
        ..lineTo(7, 0)
        ..lineTo(-7, 1.3)
        ..close(),
      VaseScenePainter._blackA(alpha),
    );
    canvas.restore();
  }

  /// El chasquido de un choque: cuatro rayitas.
  void _burst(Offset at, double k) {
    final ink = VaseScenePainter._ink(0.7, alpha: k);
    for (var i = 0; i < 4; i++) {
      final a = -math.pi / 2 + (i - 1.5) * 0.6;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(at + d * 2, at + d * (2 + 3 * k), ink);
    }
  }

  /// La lámpara tirada en el suelo, con su llama.
  void _lampOnGround(Offset at, double alpha) {
    final fill = VaseScenePainter._blackA(alpha);
    canvas.drawOval(Rect.fromCenter(center: at, width: 8, height: 3.8), fill);
    canvas.drawPath(
      Path()
        ..moveTo(at.dx + 3, at.dy - 1.2)
        ..lineTo(at.dx + 6.4, at.dy - 1)
        ..lineTo(at.dx + 3, at.dy + 1)
        ..close(),
      fill,
    );
    canvas.drawPath(
      Path()
        ..moveTo(at.dx + 5, at.dy - 1)
        ..quadraticBezierTo(at.dx + 4.6, at.dy - 3, at.dx + 6, at.dy - 5)
        ..quadraticBezierTo(at.dx + 7, at.dy - 3, at.dx + 6.4, at.dy - 1)
        ..close(),
      fill,
    );
  }

  /// Una letra griega pintada a pincel, en trazos: las inscripciones de la
  /// cerámica y los ronquidos. [at] es la esquina de arriba a la izquierda.
  void _glyph(String letter, Offset at, double h, double alpha) {
    if (alpha <= 0) return;
    final w = h * 0.72;
    final ink = VaseScenePainter._ink(h * 0.15, alpha: alpha);
    Offset p(double x, double y) => at + Offset(x * w, y * h);
    final path = Path();
    void poly(List<Offset> pts) {
      path.moveTo(pts.first.dx, pts.first.dy);
      for (final q in pts.skip(1)) {
        path.lineTo(q.dx, q.dy);
      }
    }

    switch (letter) {
      case 'Κ':
        poly([p(0.1, 0), p(0.1, 1)]);
        poly([p(0.9, 0), p(0.1, 0.56)]);
        poly([p(0.34, 0.4), p(0.9, 1)]);
      case 'Α':
        poly([p(0, 1), p(0.5, 0), p(1, 1)]);
        poly([p(0.24, 0.6), p(0.76, 0.6)]);
      case 'Λ':
        poly([p(0, 1), p(0.5, 0), p(1, 1)]);
      case 'Ο':
        path.addOval(Rect.fromLTWH(at.dx, at.dy, w, h));
      case 'Σ':
        poly([p(0.95, 0), p(0.05, 0), p(0.55, 0.5), p(0.05, 1), p(0.95, 1)]);
      case 'ζ':
        path
          ..moveTo(p(0.15, 0).dx, p(0.15, 0).dy)
          ..lineTo(p(0.85, 0).dx, p(0.85, 0).dy)
          ..quadraticBezierTo(p(0, 0.4).dx, p(0, 0.4).dy, p(0.1, 0.72).dx, p(0.1, 0.72).dy)
          ..quadraticBezierTo(p(0.2, 0.9).dx, p(0.2, 0.9).dy, p(0.8, 0.9).dx, p(0.8, 0.9).dy)
          ..quadraticBezierTo(p(0.9, 1.1).dx, p(0.9, 1.1).dy, p(0.55, 1.25).dx, p(0.55, 1.25).dy);
    }
    canvas.drawPath(path, ink);
  }
}

/// La cinta de la frase: una tenia de barro con los extremos en cola de
/// golondrina y bordes negros, como las inscripciones de la cerámica. El
/// texto lo pone el widget encima.
class VaseRibbonPainter extends CustomPainter {
  const VaseRibbonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final tail = h * 0.55;
    final black = Paint()..color = ColorTokens.mascotVaseBlack;
    // Las colas, detrás y un poco más abajo.
    for (final left in [true, false]) {
      final x0 = left ? 0.0 : size.width;
      final dir = left ? 1.0 : -1.0;
      canvas.drawPath(
        Path()
          ..moveTo(x0 + dir * tail, h * 0.22)
          ..lineTo(x0, h * 0.22)
          ..lineTo(x0 + dir * tail * 0.45, h * 0.66)
          ..lineTo(x0, h * 1.1)
          ..lineTo(x0 + dir * tail, h * 1.1)
          ..close(),
        black,
      );
    }
    final band = Rect.fromLTWH(tail * 0.6, 0, size.width - tail * 1.2, h * 0.9);
    canvas.drawRect(band, Paint()..color = ColorTokens.mascotVaseClay);
    final edge = Paint()
      ..color = ColorTokens.mascotVaseBlack
      ..strokeWidth = math.max(1, h * 0.05)
      ..style = PaintingStyle.stroke;
    canvas.drawLine(band.topLeft.translate(0, h * 0.08), band.topRight.translate(0, h * 0.08), edge);
    canvas.drawLine(band.bottomLeft.translate(0, -h * 0.08), band.bottomRight.translate(0, -h * 0.08), edge);
  }

  @override
  bool shouldRepaint(VaseRibbonPainter old) => false;
}
