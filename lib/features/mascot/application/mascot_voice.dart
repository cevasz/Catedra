import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/daos/schedule_dao.dart';
import '../../../domain/attendance/attendance.dart';
import '../../../l10n/strings.g.dart';
import '../../../theme/tokens.g.dart';
import '../mascot_view.dart';
import 'mascot_tips.dart';

/// Qué acaba de pasar en la app, para que Erizógenes lo comente.
///
/// Solo hechos: algo que ya se guardó. Las que llevan un dato ([streak],
/// [gradeHigh], [arrived]) lo reciben en [MascotCornerController.react] y lo
/// dicen tal cual; nunca lo adornan.
enum MascotReaction {
  attended,

  /// Asististe y con esta van [kAttendanceStreakStep] (o un múltiplo) clases
  /// seguidas de la misma materia. Dato: `n`.
  streak,
  absence,
  cancelled,
  grade,

  /// Nota de [kHighGrade] o más. Dato: `nota`, ya formateada.
  gradeHigh,

  /// Nota por debajo de [kLowGrade]. Sin cifra y sin burla: una nota baja
  /// no es una materia perdida, pero tampoco es para chistes.
  gradeLow,

  /// La primera nota del semestre: ninguna otra evaluación tenía nota.
  firstGrade,
  taskAdded,
  taskDone,

  /// Tachaste la última tarea abierta: la lista quedó vacía.
  allTasksDone,
  saved,
  alarms,

  /// «Llegué» guardó un trayecto creíble. Dato: `dur`, ya formateada.
  arrived,

  /// Se guardó la copia de seguridad.
  backup;

  /// Las variantes, con los datos puestos. Los que no usa la frase se
  /// ignoran.
  List<String> linesWith({Object n = '', Object nota = '', Object dur = ''}) => switch (this) {
        attended => SMascotVoice.reactAttended,
        streak => SMascotVoice.reactStreak(n: n),
        absence => SMascotVoice.reactAbsence,
        cancelled => SMascotVoice.reactCancelled,
        grade => SMascotVoice.reactGrade,
        gradeHigh => SMascotVoice.reactGradeHigh(nota: nota),
        gradeLow => SMascotVoice.reactGradeLow,
        firstGrade => SMascotVoice.reactFirstGrade,
        taskAdded => SMascotVoice.reactTaskAdded,
        taskDone => SMascotVoice.reactTaskDone,
        allTasksDone => SMascotVoice.reactAllTasksDone,
        saved => SMascotVoice.reactSaved,
        alarms => SMascotVoice.reactAlarms,
        arrived => SMascotVoice.reactArrived(dur: dur),
        backup => SMascotVoice.reactBackup,
      };

  List<String> get lines => linesWith();

  MascotPose get pose => switch (this) {
        absence => MascotPose.examinando,
        cancelled => MascotPose.dormido,
        gradeLow => MascotPose.reposo,
        _ => MascotPose.satisfecho,
      };

  /// Con qué gesto lo acompaña. Contenido a propósito: solo terminar una
  /// tarea (y vaciar la lista, que es terminar la última) merece el saltito
  /// de «se da cuenta y celebra»; una falta es un suspiro, no un drama; una
  /// cancelación ni se comenta con el cuerpo, y una nota baja tampoco: un
  /// suspiro ahí se leería como decepción.
  MascotBeat? get beat => switch (this) {
        taskDone || allTasksDone => MascotBeat.celebrate,
        absence => MascotBeat.sigh,
        cancelled || gradeLow => null,
        grade || taskAdded || firstGrade => MascotBeat.notice,
        attended || streak || gradeHigh || saved || alarms || arrived || backup => MascotBeat.hop,
      };
}

/// Cada cuántas clases seguidas se comenta la racha. Comentarla en cada
/// asistencia la volvería ruido.
const int kAttendanceStreakStep = 5;

/// Desde qué nota se comenta como alta (escala de 0,0 a 5,0).
const double kHighGrade = 4.5;

/// Por debajo de qué nota se comenta como baja: la que no alcanza para pasar.
const double kLowGrade = 3.0;

/// Qué comenta el erizo cuando marcas una clase. Justificada y «posible
/// falta» no merecen comentario: la primera es burocracia, la segunda aún no
/// es un hecho. [streak] son las clases seguidas que llevas en esa materia,
/// contando esta; en cada múltiplo de [kAttendanceStreakStep] se comenta.
MascotReaction? reactionForStatus(SessionStatus status, {int streak = 0}) => switch (status) {
      SessionStatus.asistio when streak >= kAttendanceStreakStep && streak % kAttendanceStreakStep == 0 =>
        MascotReaction.streak,
      SessionStatus.asistio => MascotReaction.attended,
      SessionStatus.falto => MascotReaction.absence,
      SessionStatus.canceladaProfe => MascotReaction.cancelled,
      _ => null,
    };

/// Qué comenta al guardar una evaluación. Sin nota solo se guardó; una nota
/// baja manda sobre todo lo demás (no se festeja una primera nota que no
/// alcanza); luego la primera del semestre y después la alta.
MascotReaction reactionForGrade(double? nota, {required bool first}) {
  if (nota == null) return MascotReaction.saved;
  if (nota < kLowGrade) return MascotReaction.gradeLow;
  if (first) return MascotReaction.firstGrade;
  if (nota >= kHighGrade) return MascotReaction.gradeHigh;
  return MascotReaction.grade;
}

/// Marca hecha: comenta la asistencia y, si toca, la racha. Se llama después
/// de guardar el estado, porque la racha se cuenta con él.
Future<void> reactToStatus({
  required MascotCornerController corner,
  required ScheduleDao dao,
  required int instanceId,
  required SessionStatus status,
}) async {
  final streak = status == SessionStatus.asistio ? await dao.attendanceStreak(instanceId) : 0;
  if (!corner.mounted) return;
  corner.react(reactionForStatus(status, streak: streak), n: streak);
}

/// Una frase que Erizógenes está diciendo ahora mismo en la esquina.
class MascotLine {
  const MascotLine(this.text, this.pose, this.serial, {this.beat, this.antic});

  final String text;
  final MascotPose pose;

  /// El gesto que acompaña a la frase, si lo hay.
  final MascotBeat? beat;

  /// La ocurrencia que acompaña a la frase, si la hay.
  final MascotAntic? antic;

  /// Sube con cada frase: dos frases iguales seguidas también se animan.
  final int serial;
}

/// Escoge variantes sin repetir la última que salió de la misma lista.
///
/// Diógenes no se repetía; su erizo tampoco. Con una sola variante devuelve
/// esa, y con una lista vacía, cadena vacía.
class VariantPicker {
  VariantPicker([math.Random? random]) : _random = random ?? math.Random();

  final math.Random _random;
  final Map<int, int> _last = {};

  String pick(List<String> options) {
    if (options.isEmpty) return '';
    if (options.length == 1) return options.single;
    final key = Object.hashAll(options);
    var i = _random.nextInt(options.length);
    if (i == _last[key]) i = (i + 1) % options.length;
    _last[key] = i;
    return options[i];
  }
}

/// Cuánto se queda una frase en la esquina antes de que el erizo se esconda.
/// Dura más que una ocurrencia (`mascotAntic`): el erizo no se esconde a
/// mitad de la suya.
const Duration kMascotLineDuration = MotionDurations.mascotLine;

/// La esquina de Erizógenes: lo que dice ahora, o nada.
///
/// Cualquier pantalla puede pedirle que reaccione con [MascotCornerController.react];
/// la frase se va sola a los pocos segundos.
final mascotCornerProvider = StateNotifierProvider<MascotCornerController, MascotLine?>(
  (ref) => MascotCornerController(anticSource: () => ref.read(mascotAnticProvider)),
);

class MascotCornerController extends StateNotifier<MascotLine?> {
  /// [anticSource] elige la ocurrencia según el contexto. Sin ella (en los
  /// tests, por ejemplo) no hay ocurrencias por silencio.
  MascotCornerController({VariantPicker? picker, MascotAntic Function()? anticSource})
      : _picker = picker ?? VariantPicker(),
        _anticSource = anticSource,
        super(null) {
    _armIdle();
  }

  final VariantPicker _picker;
  final MascotAntic Function()? _anticSource;
  Timer? _hide;
  Timer? _idle;
  int _serial = 0;
  int _muses = 0;

  /// Tras [MotionDurations.mascotAnticIdle] sin decir nada, hace una
  /// ocurrencia por su cuenta. Cualquier frase reinicia la cuenta: nunca se
  /// junta con otra.
  void _armIdle() {
    _idle?.cancel();
    final source = _anticSource;
    if (source == null) return;
    _idle = Timer(MotionDurations.mascotAnticIdle, () {
      if (state == null) perform(source());
    });
  }

  /// Una ocurrencia con su frase. Descansa en reposo: la ocurrencia ya pone
  /// la cara.
  void perform(MascotAntic antic) =>
      say(_picker.pick(antic.lines), MascotPose.reposo, antic: antic);

  /// Comenta lo que pasó. [n], [nota] y [dur] son los datos de las
  /// reacciones que los llevan; las demás los ignoran.
  void react(MascotReaction? reaction, {Object n = '', Object nota = '', Object dur = ''}) {
    if (reaction == null) return;
    say(_picker.pick(reaction.linesWith(n: n, nota: nota, dur: dur)), reaction.pose, beat: reaction.beat);
  }

  /// Una frase suelta, sin dato detrás: una sentencia o una queja por el
  /// toque. Una de cada [MascotTokens.anticEveryTaps] es una ocurrencia.
  void muse() {
    _muses++;
    final source = _anticSource;
    if (source != null && _muses % MascotTokens.anticEveryTaps == 0) {
      perform(source());
      return;
    }
    say(_picker.pick([...SMascotVoice.aphorisms, ...SMascotVoice.petLines]), MascotPose.reposo);
  }

  void say(String text, MascotPose pose, {MascotBeat? beat, MascotAntic? antic}) {
    if (text.isEmpty) return;
    _hide?.cancel();
    _armIdle();
    state = MascotLine(text, pose, ++_serial, beat: beat, antic: antic);
    _hide = Timer(kMascotLineDuration, dismiss);
  }

  void dismiss() {
    _hide?.cancel();
    state = null;
  }

  @override
  void dispose() {
    _hide?.cancel();
    _idle?.cancel();
    super.dispose();
  }
}
