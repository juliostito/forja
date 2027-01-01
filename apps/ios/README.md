# Forja para iOS (nativa)

App nativa de Forja en **SwiftUI + SwiftData**, para **iOS 17 o superior** (probada pensando en
iPhone 13 Pro Max). Replica el plan Upper/Lower 4× de la PWA (Upper A, Lower A, Upper B, Lower B
y versión mínima de 15 min), las fases 1 y 2 con descargas, el catálogo de ejercicios, la
calibración de 1RM, el registro diario, la progresión y las cuatro pestañas **Hoy / Plan /
Progreso / Coach**.

La PWA no se toca: es solo la referencia. Esta carpeta es un proyecto Xcode independiente.

## Abrir y ejecutar

1. Abre `apps/ios/Forja.xcodeproj` en Xcode 15 o superior (recomendado 16).
2. En el navegador de proyectos elige el target **Forja** → pestaña **Signing & Capabilities**.
   - `CODE_SIGN_STYLE = Automatic` ya viene puesto y **no** hay `DEVELOPMENT_TEAM` fijado.
   - Elige tu **Personal Team** (Apple ID gratuito) en el desplegable *Team*.
   - No hay entitlements, capabilities de pago, notificaciones push ni HealthKit.
3. Si `com.juliostito.forja` no te deja firmar con tu Apple ID, cambia el
   `PRODUCT_BUNDLE_IDENTIFIER` del target **Forja** por uno único (por ejemplo
   `com.tunombre.forja`) y el del target **ForjaTests** por `com.tunombre.forja.tests`.
4. Elige el simulador o tu iPhone y pulsa **Run**.

### Instalar en el iPhone con Apple ID gratis

- Conecta el iPhone, acepta *Confiar en este ordenador* y activa **Modo de desarrollador**
  (Ajustes → Privacidad y seguridad → Modo de desarrollador, requiere reiniciar).
- Con Xcode: selecciona el iPhone como destino y Run. La primera vez hay que confiar en el
  perfil del desarrollador en Ajustes → General → VPN y gestión de dispositivos.
- Alternativa sin Mac al lado: exporta una compilación sin firma (Product → Archive o
  `xcodebuild build -sdk iphoneos -configuration Release CODE_SIGNING_ALLOWED=NO`) y fírmala
  con **Sideloadly** o **AltStore** usando tu Apple ID gratuito.
- Con cuenta gratuita la app instalada caduca a los **7 días**; hay que volver a firmarla.
- No se necesita Apple Developer Program de pago para nada de lo que incluye esta app.

## Qué incluye

- **Hoy**: sesión del día según el calendario (lunes Upper A, martes Lower A, jueves Upper B,
  viernes Lower B; el resto descanso activo), fase y semana actual, racha y sesiones de la
  semana, aviso de descarga, acceso a la sesión y a la versión mínima de 15 min, tarjeta de
  Salud y tus números del día.
- **Sesión**: lista de ejercicios con dosis, tempo, pista, alerta lumbar, alternativa y
  sugerencia de carga; registro de cada serie con **peso, reps (o segundos), RPE 1–10, dolor
  lumbar 0–10 y buena técnica**; desglose del armado de mancuernas; temporizador de descanso
  (90 s; 45 s en isométricos); notas del día; mensaje de progresión en vivo.
- **Calibración**: una serie al fallo con carga de prueba por ejercicio; 1RM por Epley
  `peso × (1 + reps/30)`; carga sugerida para el tope del rango redondeada al armado real
  (mango 1,5 kg; discos 4×2,5 + 6×2 + 6×1,25; máx. 8 discos por mango).
- **Progresión**: todas las series planificadas al tope del rango con buena técnica →
  `+1,25 kg` redondeado al armado; al llegar al tope de discos no inventa carga y propone tempo
  lento, pausa, reps 1½ o unilateral. En semana de descarga se planifica la mitad de series.
- **Plan**: semana tipo, ejercicios de cada sesión con la fase aplicada, reglas de progresión y
  lumbares, equipo y ajustes de perfil (edad, estatura, peso inicial, sexo, hora, porqué).
- **Progreso**: racha, sesiones, peso corporal con mini gráfico y lista editable, objetivos
  diarios, calibración, medallas, mejores marcas e historial con borrado de series.
- **Coach**: solo los 8 textos fijos del Coach de la PWA (`TOPICS`), con tu porqué, tu meta de
  proteína y tu meta de pasos. **Sin IA** en esta fase.
- **Salud sin HealthKit**: el texto del atajo de iOS (`FORJA;pasos=...;kcal=...;ejercicio=...;
  fcr=...;peso=...;sueno=...`) se pega desde el portapapeles con el botón *Pegar de Salud* o
  pegado a mano. Se parsea igual que `parseHealth` de la PWA; si trae peso válido (30–300 kg)
  también se guarda como peso del día.

## Lo que no hace (a propósito)

- No usa **HealthKit** ni permisos de Salud.
- No envía **notificaciones push**; los avisos siguen en la PWA.
- No tiene cuenta de pago, entitlements ni capabilities que dependan de Apple Developer Program.
- No gasta claves, tokens ni datos personales.
- No incluye funciones de la PWA fuera del encargo: fotos de progreso, compañero, copia de
  seguridad, tarjeta de avisos push, hábitos/proteína, ni reseña semanal dinámica en Coach.
- No hay IA conversacional en Coach.
- La calibración solo se recalibra; no hay botón para borrarla.

## Persistencia y arquitectura

- `Repository.swift`: protocolo `@MainActor ForjaRepository` (perfil, días con series,
  calibraciones, pesos, salud) e `InMemoryRepository` para tests y previews.
- `SwiftDataRepository.swift`: implementación local con SwiftData (`SDProfile`, `SDWorkoutDay`,
  `SDCalibration`, `SDWeight`, `SDHealth`). Solo esta capa conoce SwiftData.
- `ForjaStore.swift`: `ObservableObject` que usan las vistas. Las vistas no tocan SwiftData ni
  el repositorio directamente. Para pasar a Supabase (amigos) más adelante basta con otra
  implementación de `ForjaRepository`.
- `Domain.swift`: `DumbbellAssembly`, `CalibrationEngine`, `ProgressionEngine`, `PlanEngine`.
- `ExerciseCatalog.swift` y `Models.swift`: catálogo de 36 ejercicios y modelos.
- `HealthTextParser.swift`: réplica del parser de Salud de la PWA.
- `TrainingAdvisor.swift` y `CoachContent.swift`: sugerencias, rachas, récords, objetivos y los
  textos fijos del Coach.
- Vistas: `TodayView`, `HealthImportCard`, `SessionEditorView`, `PlanView`, `ProgressTabView`,
  `CoachView`, `RootView`, `ForjaApp`, `Theme`, `Formatting`.

## Pruebas

Los tests están en `apps/ios/ForjaTests/` (XCTest con `@testable import Forja`):

- `DumbbellAssemblyTests`, `CalibrationEngineTests`, `ProgressionEngineTests`, `PhaseTests`,
  `ExerciseCatalogTests`, `HealthTextParserTests` (fase 1).
- `RepositoryTests`, `TrainingAdvisorTests`, `CoachContentTests` (fase 2).

Para ejecutarlas en un Mac:

```
xcodebuild test -project apps/ios/Forja.xcodeproj -scheme Forja \
  -destination 'platform=iOS Simulator,name=iPhone 15'
```

o abre el proyecto y pulsa **⌘U**.

> **Estado de verificación**: el proyecto y todo el código Swift se escribieron en una máquina
> Windows sin Xcode, Swift ni `xcodebuild`, así que **no están compilados ni verificados en
> Xcode**. El `project.pbxproj` se generó por script y conviene revisar que Xcode lo abra sin
> avisos y que todos los targets compilen. La lógica pura se contrastó con Node contra la PWA.

## Notas de diseño

- La tabla del video manda en series/rango de sus ejercicios (3 series; `csrow` 10–15 como en la
  PWA; `calf` queda como peso corporal "Elevación de talones en escalón").
- Las cargas iniciales y las sugerencias se redondean siempre al armado real (par: hasta
  16,25 kg por mancuerna; una mancuerna: hasta 19,5 kg).
- Las descargas siguen el mismo ciclo que la PWA: semana 9, 18 y luego cada 9 semanas.
- El proyecto no tiene `Info.plist` propio: Xcode lo genera (`GENERATE_INFOPLIST_FILE = YES`)
  con orientación vertical en iPhone.
- Icono de app y color de acento son provisionales (generados por script).
