import Foundation
import CoreGraphics
/// Pose articular 2D en un plano de referencia de 320×200 (mismo sistema de coordenadas que `A_` en la PWA).
struct AnimationPose: Equatable, Sendable {
    var pelvisX: Double
    var pelvisY: Double
    var torso: Double
    var neck: Double?
    var thigh: Double
    var shin: Double
    var foot: Double
    var upperArm: Double
    var forearm: Double
    var thigh2: Double?
    var shin2: Double?
    var foot2: Double?
    var upperArm2: Double?
    var forearm2: Double?
    var frontArm: Double?
    init(
        pelvisX: Double = 160,
        pelvisY: Double = 98,
        torso: Double = -90,
        neck: Double? = nil,
        thigh: Double = 90,
        shin: Double = 90,
        foot: Double = 0,
        upperArm: Double = 90,
        forearm: Double = 90,
        thigh2: Double? = nil,
        shin2: Double? = nil,
        foot2: Double? = nil,
        upperArm2: Double? = nil,
        forearm2: Double? = nil,
        frontArm: Double? = nil
    ) {
        self.pelvisX = pelvisX
        self.pelvisY = pelvisY
        self.torso = torso
        self.neck = neck
        self.thigh = thigh
        self.shin = shin
        self.foot = foot
        self.upperArm = upperArm
        self.forearm = forearm
        self.thigh2 = thigh2
        self.shin2 = shin2
        self.foot2 = foot2
        self.upperArm2 = upperArm2
        self.forearm2 = forearm2
        self.frontArm = frontArm
    }
    static let standing = AnimationPose()
    static let quadruped = AnimationPose(
        pelvisX: 110, pelvisY: 138, torso: -14,
        thigh: 90, shin: 180, upperArm: 90, forearm: 90
    )
    static let lyingBench = AnimationPose(
        pelvisX: 120, pelvisY: 135, torso: 0,
        thigh: 170, shin: 90, upperArm: -90, forearm: -90
    )
}
struct BenchProp: Equatable, Sendable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double
    static let low = BenchProp(x: 90, y: 145, width: 140, height: 35)
    static let high = BenchProp(x: 90, y: 135, width: 140, height: 45)
}
struct AnimationProps: Equatable, Sendable {
    var bench: BenchProp?
    var wallX: Double?
    var hasDumbbell: Bool
    init(bench: BenchProp? = nil, wallX: Double? = nil, hasDumbbell: Bool = false) {
        self.bench = bench
        self.wallX = wallX
        self.hasDumbbell = hasDumbbell
    }
    static let none = AnimationProps()
}
/// Especificación declarativa de la animación de un ejercicio.
struct ExerciseAnimationSpec: Identifiable, Equatable, Sendable {
    enum PhaseLabel: String, Sendable {
        case phaseA = "Fase A"
        case phaseB = "Fase B"
    }
    let id: String
    let phaseA: AnimationPose
    let phaseB: AnimationPose
    let phaseALabel: String
    let phaseBLabel: String
    let tempo: String
    let cue: String
    let cycleDuration: Double
    let props: AnimationProps
    let isFrontView: Bool
    init(
        id: String,
        phaseA: AnimationPose,
        phaseB: AnimationPose,
        phaseALabel: String = "Inicio",
        phaseBLabel: String = "Fin",
        tempo: String,
        cue: String,
        cycleDuration: Double = 2.6,
        props: AnimationProps = .none,
        isFrontView: Bool = false
    ) {
        self.id = id
        self.phaseA = phaseA
        self.phaseB = phaseB
        self.phaseALabel = phaseALabel
        self.phaseBLabel = phaseBLabel
        self.tempo = tempo
        self.cue = cue
        self.cycleDuration = min(4.0, max(2.0, cycleDuration))
        self.props = props
        self.isFrontView = isFrontView
    }
}
struct SkeletonFrame: Equatable, Sendable {
    let pelvis: CGPoint
    let shoulder: CGPoint
    let head: CGPoint
    let knee: CGPoint
    let ankle: CGPoint
    let toe: CGPoint
    let knee2: CGPoint?
    let ankle2: CGPoint?
    let toe2: CGPoint?
    let elbow: CGPoint
    let wrist: CGPoint
    let elbow2: CGPoint?
    let wrist2: CGPoint?
}
/// Motor puro de cinemática directa e interpolación `ease-in-out`.
enum ExerciseAnimationEngine {
    static let canvasWidth: Double = 320
    static let canvasHeight: Double = 200
    private static let torsoLength: Double = 50
    private static let thighLength: Double = 42
    private static let shinLength: Double = 40
    private static let upperArmLength: Double = 28
    private static let forearmLength: Double = 26
    private static let headOffset: Double = 15
    private static let footLength: Double = 12
    static func easeInOut(_ t: Double) -> Double {
        let clamped = min(1.0, max(0.0, t))
        if clamped < 0.5 {
            return 2.0 * clamped * clamped
        }
        return 1.0 - pow(-2.0 * clamped + 2.0, 2.0) / 2.0
    }
    static func progress(elapsed: Double, cycleDuration: Double) -> Double {
        let duration = max(0.1, cycleDuration)
        let raw = elapsed.truncatingRemainder(dividingBy: duration)
        let normalized = raw < 0 ? (raw + duration) / duration : raw / duration
        let linear: Double
        if normalized < 0.45 {
            linear = normalized / 0.45
        } else if normalized < 0.55 {
            linear = 1.0
        } else {
            linear = 1.0 - (normalized - 0.55) / 0.45
        }
        return easeInOut(linear)
    }
    static func activePhase(progress: Double) -> ExerciseAnimationSpec.PhaseLabel {
        progress >= 0.5 ? .phaseB : .phaseA
    }
    static func lerp(_ a: Double, _ b: Double, _ k: Double) -> Double {
        a + (b - a) * k
    }
    static func interpolatePose(_ a: AnimationPose, _ b: AnimationPose, k: Double) -> AnimationPose {
        func lerpOpt(_ v1: Double?, _ v2: Double?) -> Double? {
            if let v1, let v2 { return lerp(v1, v2, k) }
            return v1 ?? v2
        }
        return AnimationPose(
            pelvisX: lerp(a.pelvisX, b.pelvisX, k),
            pelvisY: lerp(a.pelvisY, b.pelvisY, k),
            torso: lerp(a.torso, b.torso, k),
            neck: lerpOpt(a.neck, b.neck),
            thigh: lerp(a.thigh, b.thigh, k),
            shin: lerp(a.shin, b.shin, k),
            foot: lerp(a.foot, b.foot, k),
            upperArm: lerp(a.upperArm, b.upperArm, k),
            forearm: lerp(a.forearm, b.forearm, k),
            thigh2: lerpOpt(a.thigh2, b.thigh2),
            shin2: lerpOpt(a.shin2, b.shin2),
            foot2: lerpOpt(a.foot2, b.foot2),
            upperArm2: lerpOpt(a.upperArm2, b.upperArm2),
            forearm2: lerpOpt(a.forearm2, b.forearm2),
            frontArm: lerpOpt(a.frontArm, b.frontArm)
        )
    }
    static func forwardKinematics(pose: AnimationPose) -> SkeletonFrame {
        func advance(_ origin: CGPoint, degrees: Double, length: Double) -> CGPoint {
            let radians = degrees * .pi / 180.0
            return CGPoint(
                x: origin.x + length * cos(radians),
                y: origin.y + length * sin(radians)
            )
        }
        let pelvis = CGPoint(x: pose.pelvisX, y: pose.pelvisY)
        let shoulder = advance(pelvis, degrees: pose.torso, length: torsoLength)
        let head = advance(shoulder, degrees: pose.neck ?? pose.torso, length: headOffset)
        let knee = advance(pelvis, degrees: pose.thigh, length: thighLength)
        let ankle = advance(knee, degrees: pose.shin, length: shinLength)
        let toe = advance(ankle, degrees: pose.foot, length: footLength)
        var knee2: CGPoint?
        var ankle2: CGPoint?
        var toe2: CGPoint?
        if let th2 = pose.thigh2, let sh2 = pose.shin2 {
            let k = advance(pelvis, degrees: th2, length: thighLength)
            let a = advance(k, degrees: sh2, length: shinLength)
            knee2 = k
            ankle2 = a
            toe2 = advance(a, degrees: pose.foot2 ?? 0, length: footLength)
        }
        let elbow = advance(shoulder, degrees: pose.upperArm, length: upperArmLength)
        let wrist = advance(elbow, degrees: pose.forearm, length: forearmLength)
        var elbow2: CGPoint?
        var wrist2: CGPoint?
        if let ua2 = pose.upperArm2, let fa2 = pose.forearm2 {
            let e = advance(shoulder, degrees: ua2, length: upperArmLength)
            elbow2 = e
            wrist2 = advance(e, degrees: fa2, length: forearmLength)
        }
        return SkeletonFrame(
            pelvis: pelvis,
            shoulder: shoulder,
            head: head,
            knee: knee,
            ankle: ankle,
            toe: toe,
            knee2: knee2,
            ankle2: ankle2,
            toe2: toe2,
            elbow: elbow,
            wrist: wrist,
            elbow2: elbow2,
            wrist2: wrist2
        )
    }
}
