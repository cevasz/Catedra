import '../../../l10n/strings.g.dart';
import '../../../theme/tokens.g.dart';
import '../application/mascot_voice.dart';

/// El repertorio de la figura del ánfora (§54): lo que hace cuando cobra vida.
///
/// Los primeros son sketches por su cuenta, sobre Diógenes y su mundo; los
/// últimos ([reactions]) son gestos breves con que responde a lo que haces,
/// en complicidad o en contra de la mascota de la esquina. Cómo se mueve cada
/// uno está en el pintor (`vase_art.dart`); aquí solo cuánto dura y qué dice.
enum VaseSketch {
  /// Busca con la lámpara un hombre honesto, se choca con el borde del panel.
  lamp,

  /// Alejandro le tapa el sol; lo espanta con la mano.
  alexander,

  /// Rueda dentro de su tinaja de lado a lado y sale mareado.
  roll,

  /// Platón da su clase; él le enseña el gallo desplumado y Platón se va.
  plato,

  /// Siesta en el suelo del panel; los ronquidos salen en ζ griegas.
  nap,

  /// Se asoma fuera del ánfora a mirar a la mascota de la esquina y la juzga.
  peek,

  /// Salta al asa y hace equilibrio con la lámpara.
  balance,

  /// Se sacude las púas y se le escapa una que rebota por el panel.
  quills,

  /// Bosteza y le sale una inscripción ΚΑΛΟΣ, como en la cerámica.
  yawn,

  /// Se pisa la barba y cae de bruces; se levanta digno.
  beard,

  /// Persigue a un perro alrededor del ánfora y vuelve perseguido.
  dog,

  /// Se come una lenteja, con mucha ceremonia.
  lentil,

  /// Se hace el muerto; abre un ojo para ver si miras.
  playDead,

  /// Aplaude en silencio a nadie y hace una reverencia.
  clap,

  /// Abraza una estatua helada (Diógenes lo hacía en invierno) y tirita.
  statue,

  // ── Reacciones ─────────────────────────────────────────────────────────

  /// Aplaude deprisa: fuiste, terminaste algo.
  applaud,

  /// Se tapa la cara: una falta.
  facepalm,

  /// Se encoge de hombros: una cancelada, otra cosa guardada.
  shrug,

  /// Alza la lámpara y lo examina: una nota, un pendiente nuevo.
  lampUp,

  /// Asiente despacio y baja la mirada: una nota baja. Sin burla.
  nod,

  /// Por fin encuentra a alguien con la lámpara: una racha de asistencia.
  found;

  /// Los sketches que el director reparte por su cuenta.
  static const List<VaseSketch> repertoire = [
    lamp,
    alexander,
    roll,
    plato,
    nap,
    peek,
    balance,
    quills,
    yawn,
    beard,
    dog,
    lentil,
    playDead,
    clap,
    statue,
  ];

  static const List<VaseSketch> reactions = [applaud, facepalm, shrug, lampUp, nod, found];

  bool get isReaction => reactions.contains(this);

  Duration get duration => switch (this) {
        lamp => MotionDurations.vaseLamp,
        alexander => MotionDurations.vaseAlexander,
        roll => MotionDurations.vaseRoll,
        plato => MotionDurations.vasePlato,
        nap => MotionDurations.vaseNap,
        peek => MotionDurations.vasePeek,
        balance => MotionDurations.vaseBalance,
        quills => MotionDurations.vaseQuills,
        yawn => MotionDurations.vaseYawn,
        beard => MotionDurations.vaseBeard,
        dog => MotionDurations.vaseDog,
        lentil => MotionDurations.vaseLentil,
        playDead => MotionDurations.vasePlayDead,
        clap => MotionDurations.vaseClap,
        statue => MotionDurations.vaseStatue,
        found => MotionDurations.vaseFound,
        applaud || facepalm || shrug || lampUp || nod => MotionDurations.vaseReaction,
      };

  /// Variantes de la inscripción de la cinta. Vacía: el sketch se entiende
  /// solo (y el ΚΑΛΟΣ del bostezo ya es una inscripción).
  List<String> get lines => switch (this) {
        lamp => SMascotVase.lamp,
        alexander => SMascotVase.alexander,
        plato => SMascotVase.plato,
        peek => SMascotVase.peek,
        dog => SMascotVase.dog,
        lentil => SMascotVase.lentil,
        nap => SMascotVase.nap,
        playDead => SMascotVase.playDead,
        statue => SMascotVase.statue,
        _ => const <String>[],
      };

  /// Con qué gesto responde la figura a lo que pasó. La esquina ya lo dice
  /// con palabras; el ánfora solo con el cuerpo, a veces a favor y a veces en
  /// contra: aplaude lo que la esquina celebra, se tapa la cara con la falta
  /// que la esquina perdona, se encoge de hombros con la cancelada.
  ///
  /// Va por nombre a propósito: la rama de la voz añade reacciones (racha,
  /// nota alta o baja, primera nota, todo hecho, llegaste, copia) y así este
  /// mapa ya las contempla sin romper la compilación antes ni después de
  /// unirse. Lo que no está aquí se encoge de hombros.
  static VaseSketch forReaction(MascotReaction reaction) => switch (reaction.name) {
        'attended' || 'taskDone' || 'alarms' || 'allTasksDone' || 'arrived' || 'gradeHigh' => applaud,
        'absence' => facepalm,
        'grade' || 'taskAdded' || 'firstGrade' => lampUp,
        'gradeLow' => nod,
        'streak' => found,
        _ => shrug,
      };
}
