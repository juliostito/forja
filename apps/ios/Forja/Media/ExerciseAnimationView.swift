import SwiftUI
/// Componente reutilizable de animación fluida (60 fps, ciclo 2–4 s, ease-in-out).
struct ExerciseAnimationView: View {
    let spec: ExerciseAnimationSpec
    var showMetadata: Bool = true
    var height: CGFloat = 176
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var startDate = Date()
    init(spec: ExerciseAnimationSpec, showMetadata: Bool = true, height: CGFloat = 176) {
        self.spec = spec
        self.showMetadata = showMetadata
        self.height = height
    }
    init?(exerciseID: String, showMetadata: Bool = true, height: CGFloat = 176) {
        guard let found = ExerciseAnimationLibrary.spec(for: exerciseID) else { return nil }
        self.init(spec: found, showMetadata: showMetadata, height: height)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if reduceMotion {
                animatedCanvas(progress: 0.5)
                if showMetadata {
                    metadataRow(activePhase: .phaseB)
                }
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { context in
                    let elapsed = context.date.timeIntervalSince(startDate)
                    let progress = ExerciseAnimationEngine.progress(
                        elapsed: elapsed,
                        cycleDuration: spec.cycleDuration
                    )
                    let phase = ExerciseAnimationEngine.activePhase(progress: progress)
                    VStack(alignment: .leading, spacing: 8) {
                        animatedCanvas(progress: progress)
                        if showMetadata {
                            metadataRow(activePhase: phase)
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Animación de ejercicio. Tempo \(spec.tempo). \(spec.cue)")
    }
    private func animatedCanvas(progress: Double) -> some View {
        Canvas { context, size in
            let scaleX = size.width / ExerciseAnimationEngine.canvasWidth
            let scaleY = size.height / ExerciseAnimationEngine.canvasHeight
            let scale = min(scaleX, scaleY)
            let offsetX = (size.width - ExerciseAnimationEngine.canvasWidth * scale) / 2.0
            let offsetY = (size.height - ExerciseAnimationEngine.canvasHeight * scale) / 2.0
            context.translateBy(x: offsetX, y: offsetY)
            context.scaleBy(x: scale, y: scale)
            drawFloorAndProps(context: &context)
            if spec.isFrontView {
                drawFrontFigure(context: &context, progress: progress)
            } else {
                drawSideFigure(context: &context, progress: progress)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(Color(uiColor: .tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
    private func metadataRow(activePhase: ExerciseAnimationSpec.PhaseLabel) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Pill(
                    text: activePhase == .phaseA ? "A · \(spec.phaseALabel)" : "B · \(spec.phaseBLabel)",
                    color: activePhase == .phaseA ? ForjaTheme.blue : ForjaTheme.accent
                )
                Pill(text: "Tempo \(spec.tempo)", color: ForjaTheme.green)
                Spacer()
                Text(String(format: "%.1f s", spec.cycleDuration).replacingOccurrences(of: ".", with: ","))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Text(spec.cue)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
    private func drawFloorAndProps(context: inout GraphicsContext) {
        let floorColor = Color.secondary.opacity(0.35)
        var floor = Path()
        floor.move(to: CGPoint(x: 10, y: 181))
        floor.addLine(to: CGPoint(x: 310, y: 181))
        context.stroke(floor, with: .color(floorColor), lineWidth: 2)
        if let wallX = spec.props.wallX {
            let wallRect = CGRect(x: wallX - 4, y: 10, width: 6, height: 171)
            context.fill(Path(wallRect), with: .color(floorColor))
        }
        if let bench = spec.props.bench {
            let benchColor = Color.secondary.opacity(0.65)
            context.fill(Path(CGRect(x: bench.x, y: bench.y, width: bench.width, height: 7)), with: .color(benchColor))
            context.fill(Path(CGRect(x: bench.x + 8, y: bench.y + 7, width: 5, height: bench.height - 7)), with: .color(benchColor))
            context.fill(Path(CGRect(x: bench.x + bench.width - 13, y: bench.y + 7, width: 5, height: bench.height - 7)), with: .color(benchColor))
        }
    }
    private func drawFrontFigure(context: inout GraphicsContext, progress: Double) {
        let armDeg = ExerciseAnimationEngine.lerp(
            spec.phaseA.frontArm ?? 12,
            spec.phaseB.frontArm ?? 85,
            progress
        )
        let rad = armDeg * .pi / 180.0
        let ink = Color.primary
        let style = StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round)
        strokePolyline(context: &context, points: [CGPoint(x: 160, y: 52), CGPoint(x: 160, y: 100)], color: ink, style: style)
        strokePolyline(context: &context, points: [CGPoint(x: 160, y: 100), CGPoint(x: 150, y: 140), CGPoint(x: 148, y: 180)], color: ink, style: style)
        strokePolyline(context: &context, points: [CGPoint(x: 160, y: 100), CGPoint(x: 170, y: 140), CGPoint(x: 172, y: 180)], color: ink, style: style)
        strokePolyline(context: &context, points: [CGPoint(x: 144, y: 54), CGPoint(x: 176, y: 54)], color: ink, style: style)
        for sign in [-1.0, 1.0] {
            let sx = 160.0 + sign * 16.0
            let ex = sx + sign * 54.0 * sin(rad)
            let ey = 54.0 + 54.0 * cos(rad)
            strokePolyline(context: &context, points: [CGPoint(x: sx, y: 54), CGPoint(x: ex, y: ey)], color: ink, style: style)
            if spec.props.hasDumbbell {
                var db = Path()
                db.move(to: CGPoint(x: ex, y: ey - 8))
                db.addLine(to: CGPoint(x: ex, y: ey + 8))
                context.stroke(db, with: .color(ForjaTheme.accent), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            }
        }
        let headRect = CGRect(x: 160 - 12, y: 34 - 12, width: 24, height: 24)
        context.fill(Path(ellipseIn: headRect), with: .color(ink))
    }
    private func drawSideFigure(context: inout GraphicsContext, progress: Double) {
        let pose = ExerciseAnimationEngine.interpolatePose(spec.phaseA, spec.phaseB, k: progress)
        let frame = ExerciseAnimationEngine.forwardKinematics(pose: pose)
        let ink = Color.primary
        let muted = Color.secondary.opacity(0.6)
        if let k2 = frame.knee2, let a2 = frame.ankle2, let t2 = frame.toe2 {
            strokePolyline(
                context: &context,
                points: [frame.pelvis, k2, a2, t2],
                color: muted,
                style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round)
            )
        }
        if let e2 = frame.elbow2, let w2 = frame.wrist2 {
            strokePolyline(
                context: &context,
                points: [frame.shoulder, e2, w2],
                color: muted,
                style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round)
            )
        }
        strokePolyline(
            context: &context,
            points: [frame.pelvis, frame.knee, frame.ankle, frame.toe],
            color: ink,
            style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round)
        )
        strokePolyline(
            context: &context,
            points: [frame.pelvis, frame.shoulder],
            color: ink,
            style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round)
        )
        strokePolyline(
            context: &context,
            points: [frame.shoulder, frame.elbow, frame.wrist],
            color: ink,
            style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round)
        )
        let headRect = CGRect(x: frame.head.x - 11, y: frame.head.y - 11, width: 22, height: 22)
        context.fill(Path(ellipseIn: headRect), with: .color(ink))
        if spec.props.hasDumbbell {
            let w = frame.wrist
            context.fill(Path(CGRect(x: w.x - 9, y: w.y - 3, width: 18, height: 6)), with: .color(ForjaTheme.accent))
            context.fill(Path(CGRect(x: w.x - 11, y: w.y - 7, width: 5, height: 14)), with: .color(ForjaTheme.accent))
            context.fill(Path(CGRect(x: w.x + 6, y: w.y - 7, width: 5, height: 14)), with: .color(ForjaTheme.accent))
        }
    }
    private func strokePolyline(
        context: inout GraphicsContext,
        points: [CGPoint],
        color: Color,
        style: StrokeStyle
    ) {
        guard let first = points.first, points.count >= 2 else { return }
        var path = Path()
        path.move(to: first)
        for point in points.dropFirst() {
            path.addLine(to: point)
        }
        context.stroke(path, with: .color(color), style: style)
    }
}
#Preview("Press de pecho") {
    if let spec = ExerciseAnimationLibrary.spec(for: "press") {
        ExerciseAnimationView(spec: spec)
            .padding()
    }
}
