# Cátedra

App móvil de gestión académica para estudiantes universitarios en Colombia.

Importa el horario desde un PDF, avisa a qué hora salir de casa según la ruta
real al campus, lleva el conteo de faltas contra el límite de cada materia, y
calcula qué nota se necesita en el final para pasar.

Hoy funciona: bienvenida e importación del horario desde PDF (parser local y,
con clave, Claude); Hoy con cuenta atrás, cancelaciones con deshacer y huecos
entre clases; horario semanal navegable; materias con notas, asistencia y
calculadora inversa; ajustes de buffer, transporte, límite de faltas y tema;
tablet con riel y dos paneles; aviso de salida según la ubicación y el tiempo que
de verdad tardas; widgets de pantalla de inicio, copias de seguridad y calendarios
`.ics`. Pendiente: sincronización entre dispositivos (Fase 6).
Detalle en [`ESTADO.md`](ESTADO.md).

Flutter · Riverpod · Drift · offline primero.

## Arrancar

```bash
flutter pub get
dart run tool/gen_tokens.dart      # genera el tema y el microcopy desde el contrato
dart run build_runner build --delete-conflicting-outputs   # Drift
flutter run --flavor dev           # «dev» convive con la versión publicada; «prod» es la real
```

Los tres archivos generados están en `.gitignore` a propósito: se regeneran, no
se versionan.

```bash
flutter test        # incluye la lógica de negocio, sin Flutter de por medio
```

## Dónde está qué

| Ruta | Qué es |
|---|---|
| `design/tokens.json` | El contrato entre diseño e implementación |
| `tool/gen_tokens.dart` | Lo convierte en código tipado |
| `DESIGN_DECISIONS.md` | Cada desviación del prototipo, con su razón |
| `ARCHITECTURE.md` | Cómo está organizado y por qué |
| `lib/domain/` | Lógica de negocio en Dart puro, con tests |

## Clave de API (opcional)

Solo por `--dart-define`. Nunca en el repo.

```bash
flutter run --flavor dev --dart-define=ANTHROPIC_API_KEY=...
```

Sin `ANTHROPIC_API_KEY` la app funciona igual: el importador de PDF usa solo el
parser local y no abre red. Con la clave, el texto extraído (no el archivo) se
manda a `claude-opus-5` como segunda pasada.
