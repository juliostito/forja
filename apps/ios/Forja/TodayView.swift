import SwiftUI

struct SessionRoute: Identifiable {
    let id = UUID()
    let type: SessionType
    let dayKey: String
    let date: Date
}

struct TodayView: View {
    @EnvironmentObject private var store: ForjaStore
    @EnvironmentObject private var nutritionStore: NutritionStore
    @State private var route: SessionRoute?
    @State private var travelAcceptedBanner = false

    private var travelStatus: TravelModeStatus {
        TravelModeEngine.evaluate(
            days: store.days,
            startDate: store.profile.startDate,
            calendar: store.calendar
        )
    }

    private var currentWeightKg: Double {
        store.sortedWeights.last?.kg ?? 104
    }

    private var proteinGoalG: Double {
        1.8 * currentWeightKg
    }

    private var todayProteinG: Double {
        nutritionStore.summary(for: nutritionStore.todayKey).proteinG
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    headerCard
                    TravelModeCard(status: travelStatus) {
                        travelAcceptedBanner = true
                        open(.minimal)
                    }
                    if travelAcceptedBanner {
                        Label("Modo viaje aceptado: se abrió la versión mínima (15 min) para conservar la racha.", systemImage: "airplane")
                            .font(.footnote)
                            .foregroundStyle(ForjaTheme.blue)
                            .forjaCard()
                    }
                    if let type = store.todaySessionType {
                        sessionCard(for: type)
                    } else {
                        restDayCard
                    }
                    proteinCard
                    HealthImportCard()
                    tibitsCard
                }
                .padding(16)
            }
            .background(ForjaTheme.page.ignoresSafeArea())
            .navigationTitle("Hoy")
            .sheet(item: $route) { route in
                SessionEditorView(sessionType: route.type, dayKey: route.dayKey, date: route.date)
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(Formatting.fullDayTitle(store.todayKey, calendar: store.calendar))
                .font(.title2.weight(.bold))
            Text(store.currentPhase.label)
                .font(.subheadline)
                .foregroundStyle(store.currentPhase.isDeload ? ForjaTheme.blue : .secondary)
            HStack(spacing: 8) {
                Pill(text: "Racha \(store.streak())", color: store.streak() > 0 ? ForjaTheme.green : .secondary)
                Pill(text: "Esta semana \(store.weekCount())/4", color: ForjaTheme.blue)
                Pill(text: "Semana \(store.currentPhase.totalWeek)")
            }
            if store.currentPhase.isDeload {
                Text("Hoy toca la mitad de las series, con la misma técnica. Es parte del plan.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .forjaCard()
    }

    private var proteinCard: some View {
        let ratio = min(1.0, max(0.0, todayProteinG / max(1.0, proteinGoalG)))
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Proteína de hoy", systemImage: "fork.knife")
                    .font(.headline)
                Spacer()
                Pill(
                    text: "\(Formatting.oneDecimal(todayProteinG)) / \(Formatting.oneDecimal(proteinGoalG)) g",
                    color: todayProteinG >= proteinGoalG ? ForjaTheme.green : ForjaTheme.accent
                )
            }
            ProgressView(value: ratio)
                .tint(todayProteinG >= proteinGoalG ? ForjaTheme.green : ForjaTheme.accent)
            Text("Meta 1,8 g × \(Formatting.oneDecimal(currentWeightKg)) kg (peso actual).")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .forjaCard()
    }

    private func sessionCard(for type: SessionType) -> some View {
        let planned = store.plannedExercises(for: type)
        let doneToday = store.isDone(dayKey: store.todayKey)
        let doneSets = store.record(for: store.todayKey)?.sets.count ?? 0
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(type.name)
                        .font(.title3.weight(.bold))
                    Text("\(type.subtitle) · ~\(type.minutes) min")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if doneToday {
                    Pill(text: "Hecha", color: ForjaTheme.green)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                ForEach(planned) { item in
                    HStack(alignment: .firstTextBaseline) {
                        Text(item.exercise.name)
                            .font(.subheadline)
                        Spacer()
                        Text("\(item.plannedSets) × \(rangeText(item.exercise))")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if doneSets > 0 {
                Text("Series registradas hoy: \(doneSets).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Button {
                open(type)
            } label: {
                Label(doneToday ? "Ver o editar sesión" : "Empezar sesión", systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(ForjaTheme.accent)

            Button {
                open(.minimal)
            } label: {
                Label("Versión mínima (15 min)", systemImage: "timer")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Text("Descanso sugerido: 90 s entre series (45 s en planchas y isométricos).")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .forjaCard()
    }

    private var restDayCard: some View {
        let doneToday = store.isDone(dayKey: store.todayKey)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Descanso activo")
                    .font(.title3.weight(.bold))
                Spacer()
                if doneToday {
                    Pill(text: "Con registro hoy", color: ForjaTheme.green)
                }
            }
            Text("Hoy no toca fuerza. Camina 20–30 min, haz el Big 3 de McGill (curl-up, side plank y bird dog) y duerme 7+ h.")
                .font(.subheadline)
            Text("El domingo es día de revisión semanal: mira tu peso promedio de 2 semanas y cómo van las marcas.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Button {
                open(.minimal)
            } label: {
                Label("Hacer la versión mínima (15 min)", systemImage: "timer")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
        .forjaCard()
    }

    private var tibitsCard: some View {
        let targets = store.targets
        return VStack(alignment: .leading, spacing: 8) {
            Text("Tus números de hoy")
                .font(.headline)
            HStack {
                statColumn(title: "Peso", value: Formatting.kg(store.latestWeight()))
                statColumn(title: "Pasos", value: "\(store.stepsGoal)")
                statColumn(title: "Proteína", value: "\(targets.prot) g")
                statColumn(title: "Agua", value: "\(targets.water) L")
            }
        }
        .forjaCard()
    }

    private func statColumn(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func rangeText(_ exercise: Exercise) -> String {
        "\(exercise.repLow)-\(exercise.repHigh) \(exercise.unitLabel)"
    }

    private func open(_ type: SessionType) {
        route = SessionRoute(type: type, dayKey: store.todayKey, date: Date())
    }
}

#Preview {
    TodayView()
        .environmentObject(ForjaStore(repository: InMemoryRepository()))
        .environmentObject(NutritionStore(repository: InMemoryNutritionRepository()))
}
