import Foundation
/// Biblioteca de animaciones para los 36 ejercicios de `ExerciseCatalog.all`.
/// Prioridad inicial: `press`, `boxsq` y `rdl`. Las poses replican el sistema `A_` de `index.html` (PWA).
enum ExerciseAnimationLibrary {
    static let priorityIDs: [String] = ["press", "boxsq", "rdl"]
    static let all: [ExerciseAnimationSpec] = [
        ExerciseAnimationSpec(
            id: "press",
            phaseA: AnimationPose(pelvisX: 120, pelvisY: 135, torso: 0, thigh: 170, shin: 90, upperArm: -90, forearm: -90),
            phaseB: AnimationPose(pelvisX: 120, pelvisY: 135, torso: 0, thigh: 170, shin: 90, upperArm: 160, forearm: -80),
            phaseALabel: "Arriba (brazos extendidos)",
            phaseBLabel: "Abajo (pausa 1 s)",
            tempo: "3-1-1",
            cue: "Baja en 3 s, pausa 1 s abajo, sube. Hombros pegados a la banca.",
            cycleDuration: 3.4,
            props: AnimationProps(bench: .low, hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "boxsq",
            phaseA: AnimationPose(pelvisX: 140, pelvisY: 98, torso: -85, thigh: 90, shin: 90, upperArm: 75, forearm: -105),
            phaseB: AnimationPose(pelvisX: 122, pelvisY: 132, torso: -65, thigh: 20, shin: 115, upperArm: 70, forearm: -100),
            phaseALabel: "De pie (mancuerna al pecho)",
            phaseBLabel: "Roce en la banca",
            tempo: "3-1-1",
            cue: "Mancuerna al pecho, baja en 3 s hasta rozar la banca, pausa y sube.",
            cycleDuration: 3.4,
            props: AnimationProps(bench: BenchProp(x: 85, y: 140, width: 50, height: 40), hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "rdl",
            phaseA: AnimationPose(pelvisX: 150, pelvisY: 98, torso: -90, thigh: 90, shin: 90, upperArm: 90, forearm: 90),
            phaseB: AnimationPose(pelvisX: 138, pelvisY: 100, torso: -15, thigh: 75, shin: 95, upperArm: 90, forearm: 90),
            phaseALabel: "De pie (cadera neutra)",
            phaseBLabel: "Bisagra de cadera",
            tempo: "3-1-1",
            cue: "Empuja la cadera atrás, mancuernas pegadas a los muslos, columna neutra.",
            cycleDuration: 3.2,
            props: AnimationProps(hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "inc_pu",
            phaseA: AnimationPose(pelvisX: 150, pelvisY: 121, torso: -42, thigh: 138, shin: 138, foot: -10, upperArm: 80, forearm: 85),
            phaseB: AnimationPose(pelvisX: 163, pelvisY: 141, torso: -25, thigh: 155, shin: 155, foot: -10, upperArm: 175, forearm: 60),
            phaseALabel: "Brazos extendidos",
            phaseBLabel: "Pecho al borde",
            tempo: "Controlado",
            cue: "Cuerpo recto de talón a cabeza. Baja en 2–3 s y empuja fuerte.",
            cycleDuration: 2.8,
            props: AnimationProps(bench: BenchProp(x: 180, y: 141, width: 80, height: 39))
        ),
        ExerciseAnimationSpec(
            id: "row1",
            phaseA: AnimationPose(pelvisX: 140, pelvisY: 100, torso: -8, thigh: 95, shin: 90, upperArm: 90, forearm: 90, thigh2: 90, shin2: 180, upperArm2: 90, forearm2: 90),
            phaseB: AnimationPose(pelvisX: 140, pelvisY: 100, torso: -8, thigh: 95, shin: 90, upperArm: -150, forearm: 90, thigh2: 90, shin2: 180, upperArm2: 90, forearm2: 90),
            phaseALabel: "Brazo extendido",
            phaseBLabel: "Codo al bolsillo trasero",
            tempo: "Controlado",
            cue: "Espalda plana como mesa; aprieta la escápula 1 s arriba.",
            cycleDuration: 2.6,
            props: AnimationProps(bench: BenchProp(x: 80, y: 140, width: 150, height: 40), hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "lat",
            phaseA: AnimationPose(frontArm: 12),
            phaseB: AnimationPose(frontArm: 85),
            phaseALabel: "Brazos abajo",
            phaseBLabel: "Altura del hombro",
            tempo: "Controlado",
            cue: "Sube hasta la altura del hombro con codos levemente flexionados.",
            cycleDuration: 2.6,
            props: AnimationProps(hasDumbbell: true),
            isFrontView: true
        ),
        ExerciseAnimationSpec(
            id: "curl",
            phaseA: .standing,
            phaseB: AnimationPose(pelvisX: 160, pelvisY: 98, torso: -90, thigh: 90, shin: 90, upperArm: 95, forearm: -70),
            phaseALabel: "Brazos abajo",
            phaseBLabel: "Flexión arriba",
            tempo: "Controlado",
            cue: "Codos quietos al costado, baja en 3 s sin balancear.",
            cycleDuration: 2.8,
            props: AnimationProps(hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "skull",
            phaseA: AnimationPose(pelvisX: 120, pelvisY: 135, torso: 0, thigh: 170, shin: 90, upperArm: -80, forearm: -80),
            phaseB: AnimationPose(pelvisX: 120, pelvisY: 135, torso: 0, thigh: 170, shin: 90, upperArm: -75, forearm: 20),
            phaseALabel: "Brazos al techo",
            phaseBLabel: "Detrás de la cabeza",
            tempo: "Controlado",
            cue: "Codos apuntando al techo, baja controlado detrás de la cabeza.",
            cycleDuration: 2.8,
            props: AnimationProps(bench: .low, hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "deadbug",
            phaseA: AnimationPose(pelvisX: 130, pelvisY: 172, torso: 0, thigh: -90, shin: 180, upperArm: -90, forearm: -90, thigh2: -90, shin2: 180, upperArm2: -90, forearm2: -90),
            phaseB: AnimationPose(pelvisX: 130, pelvisY: 172, torso: 0, thigh: -90, shin: 180, upperArm: -90, forearm: -90, thigh2: 182, shin2: 180, upperArm2: -8, forearm2: -8),
            phaseALabel: "Mesa invertida",
            phaseBLabel: "Extensión contraria",
            tempo: "Controlado",
            cue: "Lumbar pegada al suelo; exhala al extender brazo y pierna contrarios.",
            cycleDuration: 3.4
        ),
        ExerciseAnimationSpec(
            id: "floor",
            phaseA: AnimationPose(pelvisX: 120, pelvisY: 170, torso: 0, thigh: -120, shin: 110, upperArm: -90, forearm: -90),
            phaseB: AnimationPose(pelvisX: 120, pelvisY: 170, torso: 0, thigh: -120, shin: 110, upperArm: 180, forearm: -90),
            phaseALabel: "Brazos arriba",
            phaseBLabel: "Pausa 2 s en el suelo",
            tempo: "2-2-1",
            cue: "Codos tocan el suelo, pausa de 2 s y empuja.",
            cycleDuration: 3.6,
            props: AnimationProps(hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "csrow",
            phaseA: AnimationPose(pelvisX: 110, pelvisY: 125, torso: -5, thigh: 160, shin: 110, upperArm: 90, forearm: 90),
            phaseB: AnimationPose(pelvisX: 110, pelvisY: 125, torso: -5, thigh: 160, shin: 110, upperArm: -160, forearm: 90),
            phaseALabel: "Brazos colgando",
            phaseBLabel: "Pausa 1 s arriba",
            tempo: "Controlado",
            cue: "Pecho apoyado descarga 100% la espalda baja. Aprieta escápulas arriba.",
            cycleDuration: 2.8,
            props: AnimationProps(bench: .high, hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "ohp",
            phaseA: AnimationPose(pelvisX: 125, pelvisY: 135, torso: -90, thigh: 0, shin: 90, upperArm: 80, forearm: -90),
            phaseB: AnimationPose(pelvisX: 125, pelvisY: 135, torso: -90, thigh: 0, shin: 90, upperArm: -90, forearm: -90),
            phaseALabel: "Hombros",
            phaseBLabel: "Arriba sin arquear",
            tempo: "Controlado",
            cue: "Espalda apoyada y costillas abajo; sube sin arquear la lumbar.",
            cycleDuration: 2.8,
            props: AnimationProps(bench: BenchProp(x: 105, y: 140, width: 90, height: 40), wallX: 108, hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "pullover",
            phaseA: AnimationPose(pelvisX: 120, pelvisY: 135, torso: 0, thigh: 170, shin: 90, upperArm: -90, forearm: -90),
            phaseB: AnimationPose(pelvisX: 120, pelvisY: 135, torso: 0, thigh: 170, shin: 90, upperArm: -15, forearm: -10),
            phaseALabel: "Sobre el pecho",
            phaseBLabel: "Detrás de la cabeza",
            tempo: "Controlado",
            cue: "Brazos casi extendidos; abdomen firme para no abrir costillas.",
            cycleDuration: 3.0,
            props: AnimationProps(bench: .low, hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "rear",
            phaseA: AnimationPose(pelvisX: 110, pelvisY: 125, torso: -5, thigh: 160, shin: 110, upperArm: 90, forearm: 90),
            phaseB: AnimationPose(pelvisX: 110, pelvisY: 125, torso: -5, thigh: 160, shin: 110, upperArm: -175, forearm: -175),
            phaseALabel: "Brazos abajo",
            phaseBLabel: "Alas abiertas",
            tempo: "Controlado",
            cue: "Abre los brazos como alas con pausa breve arriba.",
            cycleDuration: 2.6,
            props: AnimationProps(bench: .high, hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "hammer",
            phaseA: .standing,
            phaseB: AnimationPose(pelvisX: 160, pelvisY: 98, torso: -90, thigh: 90, shin: 90, upperArm: 95, forearm: -70),
            phaseALabel: "Brazos abajo",
            phaseBLabel: "Palmas mirándose",
            tempo: "Controlado",
            cue: "Palmas neutras mirándose y codos quietos al costado.",
            cycleDuration: 2.6,
            props: AnimationProps(hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "dpu",
            phaseA: AnimationPose(pelvisX: 150, pelvisY: 121, torso: -42, thigh: 138, shin: 138, foot: -10, upperArm: 80, forearm: 85),
            phaseB: AnimationPose(pelvisX: 163, pelvisY: 141, torso: -25, thigh: 155, shin: 155, foot: -10, upperArm: 175, forearm: 60),
            phaseALabel: "Manos juntas arriba",
            phaseBLabel: "Codos pegados abajo",
            tempo: "Controlado",
            cue: "Manos juntas en la banca, codos pegados al cuerpo.",
            cycleDuration: 2.8,
            props: AnimationProps(bench: BenchProp(x: 180, y: 141, width: 80, height: 39))
        ),
        ExerciseAnimationSpec(
            id: "thrust",
            phaseA: AnimationPose(pelvisX: 110, pelvisY: 165, torso: -30, thigh: -145, shin: 90, upperArm: 150, forearm: 170),
            phaseB: AnimationPose(pelvisX: 103, pelvisY: 135, torso: 6, thigh: 170, shin: 80, upperArm: 175, forearm: 180),
            phaseALabel: "Cadera abajo",
            phaseBLabel: "Aprieta glúteos 2 s",
            tempo: "Controlado",
            cue: "Mentón al pecho y costillas abajo; empuja desde el glúteo.",
            cycleDuration: 3.0,
            props: AnimationProps(bench: BenchProp(x: 140, y: 140, width: 100, height: 40), hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "calf",
            phaseA: AnimationPose(pelvisX: 160, pelvisY: 98, torso: -90, thigh: 90, shin: 90, upperArm: 10, forearm: 0),
            phaseB: AnimationPose(pelvisX: 160, pelvisY: 91, torso: -90, thigh: 90, shin: 90, foot: 55, upperArm: 12, forearm: 0),
            phaseALabel: "Talón abajo",
            phaseBLabel: "Pausa 2 s arriba",
            tempo: "1-2-2",
            cue: "Sube en 1 s, pausa 2 s arriba, baja en 2 s apoyado en la pared.",
            cycleDuration: 3.2,
            props: AnimationProps(wallX: 205)
        ),
        ExerciseAnimationSpec(
            id: "sideplank",
            phaseA: AnimationPose(pelvisX: 125, pelvisY: 172, torso: -22, thigh: 160, shin: -50, upperArm: 90, forearm: 0, upperArm2: 110, forearm2: 10),
            phaseB: AnimationPose(pelvisX: 125, pelvisY: 160, torso: -10, thigh: 160, shin: -50, upperArm: 90, forearm: 0, upperArm2: 110, forearm2: 10),
            phaseALabel: "Preparación",
            phaseBLabel: "Cadera alineada",
            tempo: "Isométrico",
            cue: "Codo bajo el hombro, cadera alta, cuerpo en línea recta.",
            cycleDuration: 3.6
        ),
        ExerciseAnimationSpec(
            id: "split",
            phaseA: AnimationPose(pelvisX: 140, pelvisY: 100, torso: -90, thigh: 55, shin: 70, upperArm: 90, forearm: 90, thigh2: 115, shin2: 128, foot2: 40),
            phaseB: AnimationPose(pelvisX: 140, pelvisY: 128, torso: -90, thigh: 5, shin: 92, upperArm: 90, forearm: 90, thigh2: 100, shin2: 178, foot2: 40),
            phaseALabel: "Arriba",
            phaseBLabel: "Rodilla vertical",
            tempo: "Controlado",
            cue: "Paso largo, baja vertical manteniendo el tronco erguido.",
            cycleDuration: 2.8,
            props: AnimationProps(hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "bridge1",
            phaseA: AnimationPose(pelvisX: 125, pelvisY: 172, torso: 0, thigh: -140, shin: 100, upperArm: 180, forearm: 180, thigh2: -150, shin2: -150),
            phaseB: AnimationPose(pelvisX: 133, pelvisY: 145, torso: 33, thigh: -170, shin: 100, upperArm: 150, forearm: 180, thigh2: 213, shin2: 213),
            phaseALabel: "Espalda en el suelo",
            phaseBLabel: "Pausa 2 s arriba",
            tempo: "Controlado",
            cue: "Empuja con el talón cerca del glúteo; si sientes lumbar, sube menos.",
            cycleDuration: 3.0
        ),
        ExerciseAnimationSpec(
            id: "slrdl",
            phaseA: AnimationPose(pelvisX: 150, pelvisY: 98, torso: -90, thigh: 90, shin: 90, upperArm: 90, forearm: 90, thigh2: 100, shin2: 100, foot2: 40),
            phaseB: AnimationPose(pelvisX: 140, pelvisY: 100, torso: -15, thigh: 80, shin: 95, upperArm: 90, forearm: 90, thigh2: 120, shin2: 110, foot2: 40),
            phaseALabel: "De pie (apoyo atrás)",
            phaseBLabel: "Bisagra unilateral",
            tempo: "Controlado",
            cue: "Pie trasero en punta como apoyo; cadera atrás y columna neutra.",
            cycleDuration: 3.2,
            props: AnimationProps(hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "wallsit",
            phaseA: AnimationPose(pelvisX: 112, pelvisY: 140, torso: -90, thigh: 0, shin: 90, upperArm: 60, forearm: 60),
            phaseB: AnimationPose(pelvisX: 112, pelvisY: 141, torso: -90, thigh: 0, shin: 90, upperArm: 62, forearm: 62),
            phaseALabel: "Sostén isométrico",
            phaseBLabel: "Espalda firme",
            tempo: "Isométrico",
            cue: "Espalda pegada a la pared, muslos casi paralelos al suelo.",
            cycleDuration: 4.0,
            props: AnimationProps(wallX: 100)
        ),
        ExerciseAnimationSpec(
            id: "birddog",
            phaseA: AnimationPose(pelvisX: 110, pelvisY: 138, torso: -14, thigh: 90, shin: 180, upperArm: 90, forearm: 90, thigh2: 90, shin2: 180, upperArm2: 90, forearm2: 90),
            phaseB: AnimationPose(pelvisX: 110, pelvisY: 138, torso: -14, thigh: 90, shin: 180, upperArm: 90, forearm: 90, thigh2: 180, shin2: 180, upperArm2: -5, forearm2: -5),
            phaseALabel: "Cuatro apoyos",
            phaseBLabel: "Pausa 10 s extendido",
            tempo: "Isométrico",
            cue: "Extiende brazo y pierna contrarios sin rotar la cadera.",
            cycleDuration: 4.0
        ),
        ExerciseAnimationSpec(
            id: "mcurl",
            phaseA: AnimationPose(pelvisX: 110, pelvisY: 173, torso: 0, thigh: -130, shin: 110, upperArm: 180, forearm: 0, thigh2: 180, shin2: 180),
            phaseB: AnimationPose(pelvisX: 110, pelvisY: 173, torso: -10, thigh: -130, shin: 110, upperArm: 180, forearm: 0, thigh2: 180, shin2: 180),
            phaseALabel: "Manos bajo lumbar",
            phaseBLabel: "Elevación mínima",
            tempo: "Isométrico",
            cue: "Eleva solo cabeza y hombros sin flexionar la zona lumbar.",
            cycleDuration: 3.6
        ),
        ExerciseAnimationSpec(
            id: "goblet_min",
            phaseA: AnimationPose(pelvisX: 140, pelvisY: 98, torso: -85, thigh: 90, shin: 90, upperArm: 75, forearm: -105),
            phaseB: AnimationPose(pelvisX: 122, pelvisY: 132, torso: -65, thigh: 20, shin: 115, upperArm: 70, forearm: -100),
            phaseALabel: "De pie",
            phaseBLabel: "Roce en la banca",
            tempo: "Controlado",
            cue: "Pecho alto, baja controlado hasta la banca.",
            cycleDuration: 2.8,
            props: AnimationProps(bench: BenchProp(x: 85, y: 140, width: 50, height: 40), hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "pu_min",
            phaseA: AnimationPose(pelvisX: 150, pelvisY: 121, torso: -42, thigh: 138, shin: 138, foot: -10, upperArm: 80, forearm: 85),
            phaseB: AnimationPose(pelvisX: 163, pelvisY: 141, torso: -25, thigh: 155, shin: 155, foot: -10, upperArm: 175, forearm: 60),
            phaseALabel: "Arriba",
            phaseBLabel: "Pecho al borde",
            tempo: "Controlado",
            cue: "Tabla firme y abdomen apretado.",
            cycleDuration: 2.6,
            props: AnimationProps(bench: BenchProp(x: 180, y: 141, width: 80, height: 39))
        ),
        ExerciseAnimationSpec(
            id: "row_min",
            phaseA: AnimationPose(pelvisX: 110, pelvisY: 125, torso: -5, thigh: 160, shin: 110, upperArm: 90, forearm: 90),
            phaseB: AnimationPose(pelvisX: 110, pelvisY: 125, torso: -5, thigh: 160, shin: 110, upperArm: -160, forearm: 90),
            phaseALabel: "Abajo",
            phaseBLabel: "Pausa arriba",
            tempo: "Controlado",
            cue: "Pecho apoyado, pausa breve arriba.",
            cycleDuration: 2.6,
            props: AnimationProps(bench: .high, hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "bridge_min",
            phaseA: AnimationPose(pelvisX: 125, pelvisY: 172, torso: 0, thigh: -140, shin: 100, upperArm: 180, forearm: 180),
            phaseB: AnimationPose(pelvisX: 133, pelvisY: 145, torso: 33, thigh: -170, shin: 100, upperArm: 150, forearm: 180),
            phaseALabel: "Cadera abajo",
            phaseBLabel: "Pausa 2 s arriba",
            tempo: "Controlado",
            cue: "Aprieta el glúteo, sin arquear la lumbar.",
            cycleDuration: 2.8
        ),
        ExerciseAnimationSpec(
            id: "boxsq2",
            phaseA: AnimationPose(pelvisX: 140, pelvisY: 98, torso: -85, thigh: 90, shin: 90, upperArm: 75, forearm: -105),
            phaseB: AnimationPose(pelvisX: 122, pelvisY: 132, torso: -65, thigh: 20, shin: 115, upperArm: 70, forearm: -100),
            phaseALabel: "Arriba",
            phaseBLabel: "1½ en la banca",
            tempo: "3-1-1",
            cue: "Baja, sube a la mitad, vuelve a bajar y recién sube completo.",
            cycleDuration: 3.8,
            props: AnimationProps(bench: BenchProp(x: 85, y: 140, width: 50, height: 40), hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "thrust1",
            phaseA: AnimationPose(pelvisX: 110, pelvisY: 165, torso: -30, thigh: -145, shin: 90, upperArm: 150, forearm: 170, thigh2: -155, shin2: -155),
            phaseB: AnimationPose(pelvisX: 103, pelvisY: 135, torso: 6, thigh: 170, shin: 80, upperArm: 175, forearm: 180, thigh2: 195, shin2: 195),
            phaseALabel: "Cadera abajo",
            phaseBLabel: "Pausa 2 s arriba",
            tempo: "Controlado",
            cue: "Una pierna en el aire, empuja con el talón de apoyo.",
            cycleDuration: 3.2,
            props: AnimationProps(bench: BenchProp(x: 140, y: 140, width: 100, height: 40), hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "press2",
            phaseA: AnimationPose(pelvisX: 120, pelvisY: 135, torso: 0, thigh: 170, shin: 90, upperArm: -90, forearm: -90),
            phaseB: AnimationPose(pelvisX: 120, pelvisY: 135, torso: 0, thigh: 170, shin: 90, upperArm: 160, forearm: -80),
            phaseALabel: "Arriba",
            phaseBLabel: "Pausa 2 s + 1½",
            tempo: "3-2-1",
            cue: "Baja, pausa 2 s, sube a la mitad, baja y sube completo.",
            cycleDuration: 4.0,
            props: AnimationProps(bench: .low, hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "ohp1",
            phaseA: AnimationPose(pelvisX: 125, pelvisY: 135, torso: -90, thigh: 0, shin: 90, upperArm: 80, forearm: -90),
            phaseB: AnimationPose(pelvisX: 125, pelvisY: 135, torso: -90, thigh: 0, shin: 90, upperArm: -90, forearm: -90),
            phaseALabel: "Hombro (un brazo)",
            phaseBLabel: "Arriba sin arquear",
            tempo: "Controlado",
            cue: "Espalda a la pared; mano libre en abdomen para vigilar la postura.",
            cycleDuration: 2.8,
            props: AnimationProps(bench: BenchProp(x: 105, y: 140, width: 90, height: 40), wallX: 108, hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "csrow2",
            phaseA: AnimationPose(pelvisX: 110, pelvisY: 125, torso: -5, thigh: 160, shin: 110, upperArm: 90, forearm: 90),
            phaseB: AnimationPose(pelvisX: 110, pelvisY: 125, torso: -5, thigh: 160, shin: 110, upperArm: -160, forearm: 90),
            phaseALabel: "Abajo",
            phaseBLabel: "Pausa 3 s arriba",
            tempo: "Controlado",
            cue: "Tira y sostén 3 s arriba apretando las escápulas.",
            cycleDuration: 3.6,
            props: AnimationProps(bench: .high, hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "rdl2",
            phaseA: AnimationPose(pelvisX: 150, pelvisY: 98, torso: -90, thigh: 90, shin: 90, upperArm: 90, forearm: 90),
            phaseB: AnimationPose(pelvisX: 138, pelvisY: 100, torso: -15, thigh: 75, shin: 95, upperArm: 90, forearm: 90),
            phaseALabel: "De pie",
            phaseBLabel: "Bajada lenta 4 s",
            tempo: "4-1-1",
            cue: "Baja en 4 s contando; siente el estiramiento atrás del muslo.",
            cycleDuration: 4.0,
            props: AnimationProps(hasDumbbell: true)
        ),
        ExerciseAnimationSpec(
            id: "split2",
            phaseA: AnimationPose(pelvisX: 140, pelvisY: 100, torso: -90, thigh: 55, shin: 70, upperArm: 90, forearm: 90, thigh2: 115, shin2: 128, foot2: 40),
            phaseB: AnimationPose(pelvisX: 140, pelvisY: 128, torso: -90, thigh: 5, shin: 92, upperArm: 90, forearm: 90, thigh2: 100, shin2: 178, foot2: 40),
            phaseALabel: "Arriba (pie en banca)",
            phaseBLabel: "Descenso vertical",
            tempo: "Controlado",
            cue: "Empeine trasero sobre la banca, baja vertical con tronco erguido.",
            cycleDuration: 3.0,
            props: AnimationProps(bench: BenchProp(x: 195, y: 145, width: 45, height: 35), hasDumbbell: true)
        )
    ]
    static let byID: [String: ExerciseAnimationSpec] = Dictionary(
        uniqueKeysWithValues: all.map { ($0.id, $0) }
    )
    static func spec(for exerciseID: String) -> ExerciseAnimationSpec? {
        byID[exerciseID]
    }
}
