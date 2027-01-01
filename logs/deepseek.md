# Bitácora de la app nativa de Forja (iOS)

Trabajo en la rama `claude/ios-native-deepseek`, dentro de `apps/ios/`. No se toca la PWA
(`index.html`, `src/`, `sw.js`, `manifest.webmanifest`) ni los workflows de avisos.

Referencias leídas antes de empezar: `index.html` (plan, `EX`, `SESSIONS`, fases, progresión,
`parseHealth` y textos del Coach), `src/extras.js` y `MECHANICS.md`.

## Corrección (31-12-2026 / 01-01-2027)

Aplicada antes de escribir código nativo:

1. **Sin HealthKit**: no se añade HealthKit al proyecto, ni `import HealthKit`, ni claves
   `NSHealth*`, ni entitlements de Salud. Los datos de Salud entran pegando desde el
   portapapeles el texto del atajo de iOS que ya usa la PWA (`FORJA;pasos=...;kcal=...;
   ejercicio=...;fcr=...;peso=...;sueno=...`). El parser replica `parseHealth` de
   `src/extras.js`.
2. **Sin notificaciones push** en la app nativa. Los avisos siguen en la PWA.
3. **Sin cuenta de pago**: no hay entitlements ni capacidades de Apple Developer Program.
   El proyecto está firmado con `CODE_SIGN_STYLE = Automatic` y sin `DEVELOPMENT_TEAM`
   fijado, para usar un Apple ID gratis en Xcode (o Sideloadly/AltStore).
4. **Persistencia**: SwiftData local detrás de un protocolo `ForjaRepository` y una capa
   `ForjaStore`; las vistas no conocen SwiftData. Se incluye una implementación en memoria
   para previews/tests. Más adelante se podrá añadir Supabase sin reescribir la UI.
5. Esta sección se mantiene en la bitácora y el README de `apps/ios/` repite las
   limitaciones (sin HealthKit, sin push, sin entitlements).

## Fase 1: lógica de dominio, catálogo y pruebas unitarias

**Qué haré**: construir modelos puros (`Exercise`, tipos de plan y registros), el catálogo
completo a partir de `EX` y la tabla del video, el armado de mancuernas, la calibración
Epley, la progresión +1,25 kg, las fases/descargas y el parser del texto de Salud. Escribiré
tests XCTest para toda esa lógica.

**Archivos**:
- `apps/ios/Forja/Models.swift`
- `apps/ios/Forja/ExerciseCatalog.swift`
- `apps/ios/Forja/Domain.swift`
- `apps/ios/Forja/HealthTextParser.swift`
- `apps/ios/ForjaTests/DumbbellAssemblyTests.swift`
- `apps/ios/ForjaTests/CalibrationEngineTests.swift`
- `apps/ios/ForjaTests/ProgressionEngineTests.swift`
- `apps/ios/ForjaTests/PhaseTests.swift`
- `apps/ios/ForjaTests/ExerciseCatalogTests.swift`
- `apps/ios/ForjaTests/HealthTextParserTests.swift`

**Criterios de aceptación**:
- Todos los IDs del objeto `EX` de la PWA están en el catálogo, con los ajustes del video
  donde la tabla manda (3 series y rangos indicados; remo con pecho apoyado 10–15).
- Cada ejercicio tiene serie, rango de reps, tempo (o `nil` cuando la PWA no lo fija, que
  la UI muestra como controlado), cue, alerta lumbar y alternativa no vacíos.
- Armado de mancuernas: mango 1,5 kg; discos 4×2,5, 6×2, 6×1,25; máx. 8 discos por mango;
  tope 16,25 kg en par y 19,5 kg con una mancuerna; redondeo al más cercano y empate al menor.
- Calibración Epley `peso × (1 + reps/30)` y carga sugerida redondeada para el rango objetivo.
- Progresión: todas las series planificadas al tope y con técnica buena → +1,25 kg redondeado;
  tope del equipo → no inventa carga y avisa.
- Fases: semanas 1-8 fase 1, semana 9 descarga, semanas 10-17 fase 2, semana 18 descarga;
  variantes de fase 2 y descarga con mitad de series (redondeo hacia arriba).
- Parser de Salud idéntico en comportamiento a `parseHealth` (claves con acentos, coma
  decimal, miles, `FORJA` obligatorio, `nil` si no hay ningún valor).
- No se puede ejecutar Xcode aquí: los tests quedan escritos y marcados como **no
  verificados en Xcode**; se revisará la lógica con casos calculados a mano.

### Cierre de Fase 1 (01-01-2027)

**Hecho**:
- `apps/ios/Forja/Models.swift`: `Exercise`, `SessionType`, `PhaseInfo`, `SetEntry`,
  `WorkoutDayRecord`, `CalibrationRecord`, `HealthMetrics`, `HealthSnapshot`.
- `apps/ios/Forja/ExerciseCatalog.swift`: los 36 ejercicios de `EX` (PWA + variantes de
  fase 2 + versión mínima) con nombre, series, rango, unidad, carga inicial armable, tempo,
  cue, alerta lumbar, alternativa y nota de progresión. Ajustes del video aplicados a:
  `inc_pu`, `press`, `floor`, `csrow` (10–15 de la PWA), `ohp`, `curl`, `skull`, `rear`,
  `lat`, `boxsq`, `rdl`, `calf`; todos con 3 series.
- `apps/ios/Forja/Domain.swift`: `DumbbellAssembly` (inventario real: mango 1,5 kg;
  4×2,5, 6×2, 6×1,25; máx. 8 discos; tope 16,25 en par y 19,5 con una mancuerna; redondeo
  al más cercano con empate a la menor; `nextWeight`), `CalibrationEngine` (Epley y carga
  sugerida al tope del rango redondeada al armado), `ProgressionEngine` (todas las series
  planificadas al tope y con técnica buena → +1,25 kg redondeado; tope → no inventa carga),
  `PlanEngine` (fases, descargas, variantes de fase 2, día de la semana, series de descarga).
- `apps/ios/Forja/HealthTextParser.swift`: réplica de `parseHealth`/`hnum` de
  `src/extras.js` para el texto `FORJA;pasos=...;kcal=...;ejercicio=...;fcr=...;peso=...;sueno=...`.
- Tests XCTest en `apps/ios/ForjaTests/`: `DumbbellAssemblyTests` (inventario completo,
  redondeo, empates, composición, progresión y topes), `CalibrationEngineTests`,
  `ProgressionEngineTests`, `PhaseTests`, `ExerciseCatalogTests`, `HealthTextParserTests`.

**Pruebas**:
- `xcodebuild test` / `swift test`: **NO ejecutadas**. En esta máquina Windows no hay Swift,
  Xcode ni `xcodebuild` (`Get-Command` no encuentra ninguno), así que los 6 archivos de tests
  quedan escritos pero **no verificados en Xcode**. El proyecto Xcode que los incluye se
  añade en la fase de proyecto/pantallas.
- Validación alternativa con Node (no sustituye a XCTest): se calcularon con un script las
  listas de cargas armables (par: 32 valores de 1,5 a 16,25; una mancuerna: 58 valores de
  1,5 a 19,5), los redondeos, los Epley y los siguientes pesos; los valores esperados de los
  tests salen de ahí. Se portó el algoritmo Swift del parser a JS y se comparó con el
  `parseHealth` real de `src/extras.js` en 20.000 cadenas aleatorias más casos fijos:
  **0 diferencias** (salvo enteros mayores que `Int64`, que en Swift devuelven `nil` para no
  desbordar). Sin salida de XCTest que reportar.

**Decisiones**:
- La tabla del video manda sobre la PWA en series/rango de sus ejercicios; el remo con pecho
  apoyado se queda en 10–15 como se pidió. `calf` conserva `u:"bw"` de la PWA (el video no
  menciona lastre) y se renombra a "Elevación de talones en escalón".
- Las cargas iniciales de la PWA se redondean al armado real con la regla general (p. ej.
  `lat` 2 → 1,5 kg; `press` 7 → 6,75 kg; `boxsq` 9 → 9 kg).
- Calibración: la carga sugerida apunta al **tope** del rango (`repHigh`) con la fórmula de
  Epley invertida `1RM / (1 + repHigh/30)`, redondeada al armado; si el ejercicio no es de
  kg (cuerpo/segundos) no sugiere carga.
- Progresión: usa las series planificadas de la fase (en descarga la mitad); la carga nueva
  es `round(peso + 1,25)` y, si eso no supera el peso actual, la siguiente carga armable.
  En el tope devuelve `atCap` con mensaje de tempo/pausa/1½; en ejercicios sin carga usa la
  nota de progresión de la PWA.
- Fases: se replica `phase()` de la PWA: semanas 1–8 fase 1; semana 9 descarga (fase 1);
  semanas 10–17 fase 2; semana 18 descarga (fase 2); después ciclos de 8 + 1 descarga. La
  versión mínima no cambia de variante; en descarga las series pasan a `max(1, ceil(sets/2))`.
- Parser de Salud: misma prioridad `sueno` > `sueño`, mismos separadores `; | \n`, tolerancia
  a `\r` igual que la expresión regular de la PWA, y `nil` si no hay `FORJA` o ningún valor.
  Enteros fuera de rango de `Int64` devuelven `nil` (la PWA devolvería un número enorme).

**Dudas**:
- "Descargas cada 9 y 18 semanas": la PWA sigue con descarga cada 9 semanas después de la
  semana 18 (27, 36…). Se replicó tal cual; avisar si solo deben ser las semanas 9 y 18.
- Si el video pide lastre en la elevación de talones en escalón, cambiar `calf` a kg.

## Fase 2: persistencia local, repositorio y capa de estado

**Qué haré**: definir `ForjaRepository` (protocolo `@MainActor`) con una implementación
SwiftData local y una en memoria para tests/previews; crear `ForjaStore` (`ObservableObject`)
que cargue y guarde perfil, días con series, calibraciones, pesos y salud; añadir la lógica
pura de sugerencias de carga, rachas, récords y objetivos (`TrainingAdvisor`, `TrainingStats`,
`PlanTargets`) y los textos fijos del Coach (`CoachContent`). Nada de HealthKit, push ni
entitlements.

**Archivos**:
- `apps/ios/Forja/Repository.swift` (protocolo, `UserProfile`, `WeightEntry`, `InMemoryRepository`)
- `apps/ios/Forja/SwiftDataRepository.swift` (modelos `@Model` y almacén SwiftData)
- `apps/ios/Forja/ForjaStore.swift` (estado observable y acciones)
- `apps/ios/Forja/TrainingAdvisor.swift` (sugerencia de carga, rachas, récords, objetivos)
- `apps/ios/Forja/CoachContent.swift` (los 8 textos fijos de `TOPICS`)
- `apps/ios/ForjaTests/RepositoryTests.swift`
- `apps/ios/ForjaTests/TrainingAdvisorTests.swift`

**Criterios de aceptación**:
- La UI solo habla con `ForjaStore`; cambiar de SwiftData a Supabase será cambiar la
  implementación de `ForjaRepository`.
- Guardar un día reemplaza sus series del mismo ejercicio/índice sin duplicar; borrar la
  última serie de un día elimina el registro del día.
- Peso válido solo entre 30 y 300 kg (redondeado a 0,1). Salud parsea el texto pegado y,
  si trae peso válido, también lo guarda como peso del día (igual que la PWA).
- Rachas y conteo semanal replican `streak()` y `weekCount()` de la PWA (días de entreno
  lunes, martes, jueves y viernes; hoy sin hacer no rompe la racha).
- Tests XCTest escritos (no ejecutables aquí sin Xcode; se marcan como no verificados).

### Cierre de Fase 2 (01-01-2027)

**Hecho**:
- `Repository.swift`: `UserProfile`, `WeightEntry`, protocolo `@MainActor ForjaRepository`
  e `InMemoryRepository` (tests/previews).
- `SwiftDataRepository.swift`: modelos `@Model` (`SDProfile`, `SDWorkoutDay`, `SDCalibration`,
  `SDWeight`, `SDHealth`) y `SwiftDataRepository`. Las series del día se guardan como JSON
  en `SDWorkoutDay.setsData`; el resto son columnas simples con clave única por día/ejercicio.
  `makeContainer(inMemory:)` sirve para la app y para previews.
- `ForjaStore.swift`: estado observable con perfil, días, calibraciones, pesos y salud;
  acciones `saveSet`, `deleteSet`, `updateNotes`, `saveCalibration`, `saveWeight`,
  `deleteWeight`, `importHealth`, `saveProfile`; consultas de fase, ejercicios planificados,
  sugerencias, progresión de hoy, racha, semana, PRs y objetivos.
- `TrainingAdvisor.swift`: `lastSets`, `suggest` (reutiliza `ProgressionEngine`),
  `TrainingStats` (streak, weekCount, sessionsDone, personalRecords) y `PlanTargets`
  (Mifflin-St Jeor y meta de pasos de la PWA).
- `CoachContent.swift`: los 8 temas fijos de `TOPICS` con el porqué, la proteína y la meta de
  pasos interpolados igual que la PWA.
- Tests nuevos: `RepositoryTests.swift` (store + repositorio en memoria) y
  `TrainingAdvisorTests.swift`, `CoachContentTests.swift`.

**Pruebas**: ningún test ejecutado (sin Swift/Xcode en Windows). Siguen **no verificados en
Xcode**. La lógica de `TrainingStats`, `PlanTargets` y `CoachContent` se contrastó a mano y
con Node contra las funciones equivalentes de la PWA; no hay salida de XCTest.

**Decisiones**:
- El protocolo es `@MainActor` para que SwiftData (`ModelContext`) y la UI compartan actor sin
  saltos; el repositorio remoto futuro (Supabase) tendrá que adaptarse a esa firma.
- `importHealth` guarda el snapshot de hoy y, si el peso parseado está entre 30 y 300 kg,
  también lo registra como peso del día (igual que `applyHealth` de la PWA).
- `latestWeight` ignora pesos con fecha futura; si no hay pesos usa `startWeight`.
- La calibración solo se aplica como sugerencia cuando no hay historial previo del ejercicio;
  si ya hay series registradas manda la última sesión (y la calibración queda visible en
  Progreso). Se puede recalibrar cuando se quiera.
- Las series se guardan con RPE (1–10), dolor lumbar (0–10) y marca de técnica buena; los
  valores fuera de rango se recortan en `saveSet`.
- Se eliminó el "saltar sesión" y los hábitos/proteína de la PWA: no estaban en el encargo
  de 4 pestañas (Hoy, Plan, Progreso, Coach) y la salud entra por texto pegado.

**Dudas**:
- No hay forma de borrar una calibración desde la interfaz (solo recalibrar); se puede añadir
  si hace falta.
- La alerta de "fallaste la sesión anterior" de la PWA no se replica en Hoy; se muestra el
  estado del día y la racha en Progreso.

## Fase 3: pantallas SwiftUI, app y proyecto Xcode

**Qué haré**: crear la app SwiftUI (`ForjaApp`), el contenedor de pestañas Hoy / Plan /
Progreso / Coach, el editor de sesión con registro de series (peso, reps, RPE, dolor lumbar
y técnica), la tarjeta de Salud por portapapeles, la calibración de 1RM, el historial y los
textos fijos del Coach; generar `Forja.xcodeproj` con el target de la app y el de tests,
`Assets.xcassets` y el README de `apps/ios/`.

**Archivos**:
- `apps/ios/Forja/ForjaApp.swift`, `RootView.swift`, `Theme.swift`, `Formatting.swift`
- `apps/ios/Forja/TodayView.swift`, `SessionEditorView.swift`, `HealthImportCard.swift`
- `apps/ios/Forja/PlanView.swift`, `ProgressTabView.swift`, `CoachView.swift`
- `apps/ios/Forja/Assets.xcassets/...`
- `apps/ios/Forja.xcodeproj/project.pbxproj`
- `apps/ios/README.md`

**Criterios de aceptación**:
- La app abre con 4 pestañas: Hoy, Plan, Progreso y Coach; sin pestaña de Nutrición.
- Hoy muestra la sesión del día (o descanso activo), la fase/descarga, los ejercicios con
  su dosis y sugerencia de carga, y accesos para iniciar la sesión o la versión mínima de
  15 minutos; la salud se importa pegando el texto `FORJA;...` del portapapeles (botón de
  pegar del sistema y pegado manual), nunca con HealthKit.
- El editor de sesión permite guardar/borrar series con peso, reps, RPE 1–10, lumbar 0–10 y
  técnica buena; muestra pistas, alerta lumbar, alternativa y el mensaje de progresión.
- Progreso permite guardar/borrar peso, calibrar 1RM y ver récords e historial.
- Coach muestra solo los 8 textos fijos de la PWA; nada de IA ni revisión dinámica.
- El proyecto no tiene entitlements ni capabilities de pago, ni notificaciones push, ni
  HealthKit. Firma automática sin equipo fijado.
- Todo lo Swift queda **no verificado en Xcode** en esta máquina.

### Cierre de Fase 3 (01-01-2027)

**Hecho**:
- App SwiftUI: `ForjaApp.swift` (contenedor SwiftData con respaldo en memoria si falla la
  apertura), `RootView.swift` (4 pestañas: Hoy, Plan, Progreso, Coach), `Theme.swift` y
  `Formatting.swift`.
- `TodayView.swift`: fecha, fase/semana, racha y sesiones de la semana, sesión del día con
  ejercicios planificados, botones de sesión y versión mínima de 15 min, tarjeta de descanso
  activo, números del día y Salud.
- `HealthImportCard.swift`: pega el texto del atajo desde el portapapeles (`UIPasteboard`,
  botón "Pegar de Salud"), pegado manual con `TextEditor`, vista de los 6 valores de hoy y
  aviso de resultado. Sin HealthKit.
- `SessionEditorView.swift`: tarjetas por ejercicio con objetivo, sugerencia de carga, filas
  de serie registrada/por registrar, mensaje de progresión en vivo, desglose de técnica/alerta
  lumbar/alternativa, notas del día, temporizador de descanso (90 s; 45 s en isométricos,
  arranca automático al guardar una serie) y hoja `SetEditorView` con peso (campo decimal),
  reps/segundos, RPE 1–10, dolor lumbar 0–10 con aviso sobre 3, técnica buena, armado de
  discos y borrado de serie.
- `PlanView.swift`: ficha de fase, semana tipo, tarjetas desplegables por sesión con la fase
  aplicada, reglas de progresión y equipo, reglas lumbares, ajustes de perfil editables con
  validación y nota de que los avisos push siguen en la PWA.
- `ProgressTabView.swift`: resumen (racha, semana, sesiones, peso), peso corporal con
  mini-gráfico, validación, lista y borrado, objetivos diarios, calibración de 1RM con
  resultado, desglose y lista de calibraciones, medallas, mejores marcas e historial;
  `HistoryDayView` muestra y borra series de un día.
- `CoachView.swift`: solo los 8 temas fijos de `CoachContent`, desplegables y con aviso de que
  no hay IA en esta fase.
- Recursos: `Assets.xcassets` (AccentColor naranja y AppIcon 1024×1024 generado por script).
- Proyecto Xcode: `apps/ios/Forja.xcodeproj/project.pbxproj` explícito (objectVersion 56,
  targets `Forja` y `ForjaTests`, iOS 17.0, Swift 5.0, `SWIFT_STRICT_CONCURRENCY = minimal`),
  esquema compartido `Forja.xcscheme` y `apps/ios/README.md`.
- Correcciones detectadas al revisar: faltaba `import Combine` en `ForjaStore.swift`; un test
  de `weekCount` esperaba 0 cuando el lunes de esa misma semana sí contaba (corregido a 1 y
  añadido caso); se reescribieron closures sobre tuplas en `TrainingAdvisor.swift` y
  `ForEach` sobre tuplas para no depender de key paths a elementos de tupla.
- La sección **Corrección** se aplica completa: sin HealthKit, sin notificaciones push, sin
  cuenta de pago ni entitlements/capabilities, `CODE_SIGN_STYLE = Automatic` sin
  `DEVELOPMENT_TEAM` y persistencia local SwiftData detrás de `ForjaRepository` + `ForjaStore`.

**Pruebas**:
- Ningún test XCTest ejecutado: esta máquina es Windows y no tiene Swift, Xcode ni
  `xcodebuild`. Todo el código Swift y el proyecto quedan **no verificados en Xcode**.
- Comprobación estática del `project.pbxproj`: llaves y paréntesis balanceados; los 19
  archivos Swift de la app, los 9 de tests y `Assets.xcassets` están referenciados; sin
  `DEVELOPMENT_TEAM`, `CODE_SIGN_ENTITLEMENTS`, `HealthKit`, `NSHealth` ni `UIBackgroundModes`.
- La lógica pura no cambió en esta fase salvo el arreglo de `TrainingAdvisor` (ya validado por
  lectura contra los tests); no hay salida de compilador que reportar.

**Decisiones**:
- `project.pbxproj` explícito en vez de `PBXFileSystemSynchronizedRootGroup` para que abra en
  Xcode 15 y 16; sin `.xcconfig` ni CocoaPods/SPM (no hacen falta dependencias).
- `PRODUCT_BUNDLE_IDENTIFIER = com.juliostito.forja` y `com.juliostito.forja.tests` como
  punto de partida; el README explica cómo cambiarlo si el Apple ID gratuito no firma ese id.
- `TARGETED_DEVICE_FAMILY = 1` (solo iPhone) y orientación vertical; sin iPad ni Mac.
- La app degrada a `InMemoryRepository` si SwiftData no abre el contenedor, para no cerrarse;
  en uso normal siempre usa `SwiftDataRepository`.
- La calibración solo se ofrece para ejercicios de kg con mancuernas; el resto no aplica.
- En `Progreso` el gráfico de peso es una polilínea propia (`WeightSparkline`) para no añadir
  el framework Charts; se muestran los últimos 14 pesos y los últimos 30 días del historial.
- No se copiaron de la PWA: fotos de progreso, compañero, copia de seguridad, tarjeta de
  avisos push, hábitos/proteína ni reseña semanal dinámica en Coach.
- El editor de sesión trabaja sobre el día de hoy y la fase actual; el historial permite
  revisar y borrar series de días pasados.

**Dudas**:
- El `AppIcon.png` y el color de acento son provisionales; se pueden reemplazar por arte
  propio sin tocar código.
- Si Xcode muestra avisos de concurrencia al compilar, poner `SWIFT_VERSION = 6.0` o subir
  `SWIFT_STRICT_CONCURRENCY` requerirá revisar `ForjaApp.init` y los previews.
- Si se quiere editar series de días pasados (no solo borrarlas) o iniciar sesión en día de
  descanso con un tipo distinto a la versión mínima, habrá que ampliar `SessionEditorView`.

## Confirmación final de la corrección

Al cerrar la Fase 3 se confirma que la sección **Corrección** quedó aplicada en el código y el
proyecto:

1. **Sin HealthKit**: no hay `import HealthKit`, ni claves `NSHealth*`, ni entitlements.
   `HealthImportCard.swift` lee el texto del atajo desde el portapapeles o pegado a mano y lo
   pasa por `HealthTextParser` (réplica de `parseHealth`).
2. **Sin notificaciones push**: no hay `UNUserNotificationCenter`, `aps-environment`,
   `UIBackgroundModes` ni entitlements.
3. **Sin cuenta de pago**: `project.pbxproj` usa `CODE_SIGN_STYLE = Automatic`, no define
   `DEVELOPMENT_TEAM` y no tiene `CODE_SIGN_ENTITLEMENTS` ni capabilities. README explica la
   firma con Apple ID gratuito y el bundle id editable.
4. **Persistencia**: `SwiftDataRepository` implementa `ForjaRepository`; `ForjaStore` es la
   capa observable que usan todas las vistas; `InMemoryRepository` cubre tests y previews.
   Ninguna vista importa SwiftData.
5. Tests XCTest y proyecto Xcode quedan **no verificados en Xcode** (máquina Windows sin Swift
   ni Xcode); validación alternativa de la lógica con Node documentada en Fase 1.

---

## Iteración 2 (01-01-2027): CI, ciclo de 12 semanas, tests de fuerza, gráficos, aviso local, copia y hábitos

Nota de entorno: sigo en Windows sin Swift/Xcode. Los archivos sin seguimiento `apps/ios/Forja/Media/`,
`apps/ios/ForjaTests/Media/` y `logs/gemini.md` son de otra sesión (Gemini); no se tocan, no se
incluyen en mis commits y no entran al proyecto Xcode desde aquí.

### Paso 0: CI de tests iOS

**Qué haré**: crear `.github/workflows/ios-tests.yml` (macos-latest, elige un simulador iPhone
disponible y ejecuta `xcodebuild test` del esquema `Forja`, sin firma). Haré push a
`claude/ios-native-deepseek`, esperaré la corrida real en GitHub Actions, anotaré URL y
resultado, y corregiré todo lo que falle antes de seguir.

**Archivos**:
- `.github/workflows/ios-tests.yml`
- `logs/deepseek.md`

**Criterios de aceptación**:
- El workflow corre en push a `claude/ios-native-deepseek` (y `workflow_dispatch`), en
  `macos-latest`, y ejecuta los tests XCTest de `ForjaTests`.
- La bitácora registra la URL de la última corrida y su resultado real; si falla, se corrige y
  se vuelve a correr hasta que pase.
