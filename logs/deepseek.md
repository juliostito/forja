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
