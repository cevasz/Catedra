import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/app_theme.dart';
import '../../../theme/motion.dart';
import '../../../theme/tokens.g.dart';
import '../mascot_view.dart';
import 'vase_stage.dart';

/// Dónde puede estar el ánfora viva, con su nombre en `mascot.allowedScreens`
/// y cómo va en cada sitio. Fuera de aquí no hay ánfora: ni formularios, ni
/// hojas, ni calculadora, ni junto a una materia perdida.
enum VaseHost {
  /// La bienvenida: arriba y centrada, detrás del erizo de la portada.
  welcome('jarrón de fondo'),

  /// Hoy, siempre: abajo a la derecha, medio fuera de la pantalla.
  today('jarrón en Hoy'),

  /// Semana: más pequeña y más tenue; el horario manda.
  week('jarrón en Semana'),

  /// Materias: igual de discreta, por encima del botón de añadir.
  subjects('jarrón en Materias');

  const VaseHost(this.contractName);

  final String contractName;

  bool get _side => this == week || this == subjects;

  double get width => switch (this) {
        welcome => MascotTokens.sizeVase,
        today => MascotTokens.sizeVaseHome,
        week || subjects => MascotTokens.sizeVaseSide,
      };

  /// Fracción del ancho que queda fuera del borde derecho. La bienvenida va
  /// entera: allí no hay contenido con el que competir.
  double get crop => this == welcome ? 0 : MascotTokens.vaseCrop;

  /// Opacidad quieta y durante un sketch.
  (double, double) opacity(bool dark) => _side
      ? (
          dark ? MascotTokens.vaseSideOpacityDark : MascotTokens.vaseSideOpacityLight,
          dark ? MascotTokens.vaseSideLiveOpacityDark : MascotTokens.vaseSideLiveOpacityLight,
        )
      : (
          dark ? MascotTokens.vaseOpacityDark : MascotTokens.vaseOpacityLight,
          dark ? MascotTokens.vaseLiveOpacityDark : MascotTokens.vaseLiveOpacityLight,
        );

  /// Lo que deja libre abajo: el margen de la pantalla, o el botón de añadir
  /// en Materias.
  double get bottom => switch (this) {
        welcome => 0,
        today => SpaceTokens.l,
        week => SpaceTokens.xxl,
        subjects => SpaceTokens.xxxl * 2,
      };
}

/// Pone el ánfora viva detrás de [child] y le avisa de los toques y los
/// desplazamientos, para que la figura no se ponga a actuar mientras la
/// persona hace algo.
///
/// [enabled] en falso la quita (p. ej. en Materias si hay una perdida) sin
/// cambiar el árbol del contenido.
class VaseBackdrop extends ConsumerWidget {
  const VaseBackdrop({
    required this.host,
    required this.child,
    this.pose = MascotPose.reposo,
    this.enabled = true,
    super.key,
  });

  final VaseHost host;
  final Widget child;

  /// La pose de la figura cuando es solo pintura.
  final MascotPose pose;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = host.width;
    final vase = MascotVase(host: host, pose: pose, width: width);
    void touched() => ref.read(vaseStageProvider.notifier).noteInteraction();

    return Stack(
      fit: StackFit.expand,
      children: [
        if (enabled)
          host == VaseHost.welcome
              ? Positioned(top: 0, left: 0, right: 0, child: Center(child: vase))
              : Positioned(right: -width * host.crop, bottom: host.bottom, child: vase),
        Listener(
          onPointerDown: (_) => touched(),
          onPointerSignal: (_) => touched(),
          child: NotificationListener<ScrollNotification>(
            onNotification: (_) {
              touched();
              return false;
            },
            child: child,
          ),
        ),
      ],
    );
  }
}

/// Erizógenes pintado en un ánfora de figuras negras, como las musas de
/// Hércules. De vez en cuando la figura cobra vida (como el Maui tatuado de
/// Moana): hace un sketch corto, el ánfora sube un poco de opacidad y vuelve
/// a quedarse quieta como pintura. Ver `DESIGN_DECISIONS.md` §54.
///
/// Es fondo, no protagonista: tenue, sin tacto y fuera del lector de
/// pantalla. Quieta no anima nada (no hay respiración): solo se repinta
/// durante un sketch. Bajo «reducir movimiento», nunca actúa.
class MascotVase extends ConsumerStatefulWidget {
  const MascotVase({
    this.host = VaseHost.welcome,
    this.pose = MascotPose.reposo,
    this.width,
    super.key,
  });

  final VaseHost host;
  final MascotPose pose;

  /// El alto sale de la proporción del ánfora (3:4). Por defecto, el del host.
  final double? width;

  @override
  ConsumerState<MascotVase> createState() => _MascotVaseState();
}

class _MascotVaseState extends ConsumerState<MascotVase> with TickerProviderStateMixin {
  late final AnimationController _sketch = AnimationController(vsync: this);
  late final AnimationController _live = AnimationController(vsync: this, duration: MotionDurations.vaseLiveFade);
  late final VaseStage _stage;
  VaseCue? _cue;
  ValueListenable<TickerModeData>? _ticker;
  bool _visible = false;
  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    _stage = ref.read(vaseStageProvider.notifier);
    assert(
      MascotTokens.allowedScreens.contains(widget.host.contractName),
      'MascotVase en una pantalla no permitida: ${widget.host.contractName}.',
    );
    _sketch.addStatusListener((status) {
      if (status != AnimationStatus.completed) return;
      // El último fotograma de un sketch es la pintura quieta: se cambia sin
      // salto y el ánfora vuelve a su opacidad de fondo.
      setState(() => _cue = null);
      _live.reverse();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MotionGuard.of(context).reduced;
    final ticker = TickerMode.getValuesNotifier(context);
    if (!identical(ticker, _ticker)) {
      _ticker?.removeListener(_syncVisibility);
      _ticker = ticker..addListener(_syncVisibility);
    }
    _syncVisibility();
  }

  /// Se ve si su pestaña está activa (TickerMode) y su ruta es la de arriba.
  void _syncVisibility() {
    final visible = (_ticker?.value.enabled ?? true) && (ModalRoute.of(context)?.isCurrent ?? true);
    if (visible) {
      _stage.show(this, reduced: _reduced);
    } else if (_visible) {
      _stage.hide(this);
    }
    _visible = visible;
  }

  void _play(VaseCue cue) {
    if (!_visible || _reduced) return;
    setState(() => _cue = cue);
    _sketch
      ..duration = cue.sketch.duration
      ..forward(from: 0);
    _live.forward();
  }

  @override
  void dispose() {
    _ticker?.removeListener(_syncVisibility);
    _stage.hide(this);
    _sketch.dispose();
    _live.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<VaseCue?>(vaseStageProvider, (_, cue) {
      if (cue != null && cue.serial != _cue?.serial) _play(cue);
    });
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (rest, live) = widget.host.opacity(dark);
    final width = widget.width ?? widget.host.width;
    final height = width / vaseAspect;
    final cue = _cue;

    final art = FadeTransition(
      opacity: _live.drive(CurveTween(curve: MotionCurves.easeInOutSine)).drive(Tween(begin: rest, end: live)),
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size(width, height),
          painter: VaseScenePainter(
            rest: widget.pose,
            sketch: cue?.sketch,
            progress: cue == null ? null : _sketch,
            variant: cue?.serial ?? 0,
          ),
        ),
      ),
    );

    final line = cue?.line;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: art),
              if (line != null)
                _ribbon(
                  line,
                  cue!,
                  width: width,
                  height: height,
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// La cinta con la frase, sobre el hombro del ánfora, como una inscripción
  /// de la propia vasija. No sale de lo que se ve del ánfora: encima de la
  /// línea de tiempo tapaba el texto. Si no cabe en una línea, dos.
  Widget _ribbon(String line, VaseCue cue, {required double width, required double height}) {
    final visible = width * (1 - widget.host.crop);
    final ribbon = AnimatedBuilder(
      animation: _sketch,
      builder: (context, child) => Opacity(
        opacity: vaseRibbonAlpha(cue.sketch, _sketch.value) * MascotTokens.vaseRibbonOpacity,
        child: child,
      ),
      child: _VaseRibbon(line, maxWidth: visible),
    );
    return Positioned(top: height * 0.12, left: 0, width: visible, child: Center(child: ribbon));
  }
}

/// Una frase corta en la cinta de barro.
class _VaseRibbon extends StatelessWidget {
  const _VaseRibbon(this.text, {required this.maxWidth});

  final String text;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: math.max(0, maxWidth)),
      child: CustomPaint(
        painter: const VaseRibbonPainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(SpaceTokens.l, SpaceTokens.xs, SpaceTokens.l, SpaceTokens.xs),
          child: Text(
            text,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.type(TypeTokens.caption, color: ColorTokens.mascotVaseBlack),
          ),
        ),
      ),
    );
  }
}
