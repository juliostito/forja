import SwiftUI
/// Galería para explorar las 36 animaciones del catálogo de Forja.
struct ExerciseAnimationGalleryView: View {
    @State private var query = ""
    @State private var onlyPriority = false
    private var items: [(exercise: Exercise, spec: ExerciseAnimationSpec)] {
        let base: [Exercise]
        if onlyPriority {
            base = ExerciseAnimationLibrary.priorityIDs.compactMap { ExerciseCatalog.exercise($0) }
        } else {
            base = ExerciseCatalog.all
        }
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let filtered = trimmed.isEmpty
            ? base
            : base.filter {
                $0.name.lowercased().contains(trimmed) || $0.id.lowercased().contains(trimmed)
            }
        return filtered.compactMap { exercise in
            guard let spec = ExerciseAnimationLibrary.spec(for: exercise.id) else { return nil }
            return (exercise, spec)
        }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Toggle("Solo prioritarios (press, sentadilla goblet, RDL)", isOn: $onlyPriority)
                    .font(.subheadline)
                    .forjaCard()
                ForEach(items, id: \.exercise.id) { item in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(item.exercise.name)
                                .font(.headline)
                            Spacer()
                            if ExerciseAnimationLibrary.priorityIDs.contains(item.exercise.id) {
                                Pill(text: "Base", color: ForjaTheme.accent)
                            }
                        }
                        ExerciseAnimationView(spec: item.spec)
                    }
                    .forjaCard()
                }
            }
            .padding(16)
        }
        .background(ForjaTheme.page.ignoresSafeArea())
        .navigationTitle("Animaciones (\(items.count))")
        .searchable(text: $query, prompt: "Buscar ejercicio")
    }
}
#Preview {
    NavigationStack {
        ExerciseAnimationGalleryView()
    }
}
