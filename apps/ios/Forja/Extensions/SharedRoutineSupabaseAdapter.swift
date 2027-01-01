import Foundation
enum SharedRoutineRole: String, Codable, CaseIterable, Sendable {
    case editor
    case viewer
    var displayName: String {
        switch self {
        case .editor: return "Editor"
        case .viewer: return "Lector"
        }
    }
    var canRead: Bool { true }
    var canEdit: Bool {
        self == .editor
    }
}
struct SharedRoutineMember: Identifiable, Equatable, Codable, Sendable {
    let id: UUID
    var alias: String
    var role: SharedRoutineRole
    var joinedAt: Date
}
struct SharedRoutine: Identifiable, Equatable, Codable, Sendable {
    let id: UUID
    var title: String
    var ownerMemberID: UUID
    var inviteCode: String
    var members: [SharedRoutineMember]
    var updatedAt: Date
}
enum SharedRoutineError: Error, Equatable, LocalizedError {
    case notConnected
    case unauthorized(role: SharedRoutineRole)
    case routineNotFound
    case memberNotFound
    var errorDescription: String? {
        switch self {
        case .notConnected:
            return "Supabase aún no está conectado. Configura URL y anon key cuando habilites la nube."
        case .unauthorized(let role):
            return "Tu rol «\(role.displayName)» no permite modificar esta rutina."
        case .routineNotFound:
            return "No se encontró la rutina compartida."
        case .memberNotFound:
            return "No se encontró el miembro en la rutina."
        }
    }
}
struct SupabaseRoutineConfig: Equatable, Sendable {
    var projectURL: URL?
    var anonKey: String?
    var isConfigured: Bool {
        projectURL != nil && (anonKey?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false)
    }
    static let unconfigured = SupabaseRoutineConfig(projectURL: nil, anonKey: nil)
}
@MainActor
protocol SharedRoutineRepository: AnyObject {
    func listRoutines() throws -> [SharedRoutine]
    func createRoutine(title: String, ownerAlias: String) throws -> SharedRoutine
    func addMember(routineID: UUID, alias: String, role: SharedRoutineRole) throws -> SharedRoutine
    func updateRole(routineID: UUID, memberID: UUID, newRole: SharedRoutineRole) throws -> SharedRoutine
    func removeMember(routineID: UUID, memberID: UUID) throws -> SharedRoutine
}
/// Adaptador que envuelve un ForjaRepository y aplica permisos de rol (editor / viewer).
/// Implementa exactamente los 12 métodos del protocolo ForjaRepository de la rama DeepSeek.
@MainActor
final class SharedRoutineForjaRepositoryAdapter: ForjaRepository {
    private let wrapped: ForjaRepository
    var role: SharedRoutineRole
    init(wrapping repository: ForjaRepository, role: SharedRoutineRole) {
        self.wrapped = repository
        self.role = role
    }
    private func requireEditPermission() throws {
        guard role.canEdit else {
            throw SharedRoutineError.unauthorized(role: role)
        }
    }
    func loadProfile() throws -> UserProfile? {
        try wrapped.loadProfile()
    }
    func saveProfile(_ profile: UserProfile) throws {
        try requireEditPermission()
        try wrapped.saveProfile(profile)
    }
    func loadDays() throws -> [WorkoutDayRecord] {
        try wrapped.loadDays()
    }
    func saveDay(_ record: WorkoutDayRecord) throws {
        try requireEditPermission()
        try wrapped.saveDay(record)
    }
    func deleteDay(dayKey: String) throws {
        try requireEditPermission()
        try wrapped.deleteDay(dayKey: dayKey)
    }
    func loadCalibrations() throws -> [CalibrationRecord] {
        try wrapped.loadCalibrations()
    }
    func saveCalibration(_ record: CalibrationRecord) throws {
        try requireEditPermission()
        try wrapped.saveCalibration(record)
    }
    func loadWeights() throws -> [WeightEntry] {
        try wrapped.loadWeights()
    }
    func saveWeight(_ entry: WeightEntry) throws {
        try requireEditPermission()
        try wrapped.saveWeight(entry)
    }
    func deleteWeight(dayKey: String) throws {
        try requireEditPermission()
        try wrapped.deleteWeight(dayKey: dayKey)
    }
    func loadHealth() throws -> [HealthSnapshot] {
        try wrapped.loadHealth()
    }
    func saveHealth(_ snapshot: HealthSnapshot) throws {
        try requireEditPermission()
        try wrapped.saveHealth(snapshot)
    }
}
@MainActor
final class SupabaseRoutineAdapter: SharedRoutineRepository {
    static let routinesTable = "shared_routines"
    static let membersTable = "shared_routine_members"
    let config: SupabaseRoutineConfig
    init(config: SupabaseRoutineConfig = .unconfigured) {
        self.config = config
    }
    func listRoutines() throws -> [SharedRoutine] {
        throw SharedRoutineError.notConnected
    }
    func createRoutine(title: String, ownerAlias: String) throws -> SharedRoutine {
        throw SharedRoutineError.notConnected
    }
    func addMember(routineID: UUID, alias: String, role: SharedRoutineRole) throws -> SharedRoutine {
        throw SharedRoutineError.notConnected
    }
    func updateRole(routineID: UUID, memberID: UUID, newRole: SharedRoutineRole) throws -> SharedRoutine {
        throw SharedRoutineError.notConnected
    }
    func removeMember(routineID: UUID, memberID: UUID) throws -> SharedRoutine {
        throw SharedRoutineError.notConnected
    }
}
@MainActor
final class InMemorySharedRoutineRepository: SharedRoutineRepository {
    private var routines: [UUID: SharedRoutine] = [:]
    func listRoutines() throws -> [SharedRoutine] {
        routines.values.sorted { $0.updatedAt > $1.updatedAt }
    }
    func createRoutine(title: String, ownerAlias: String) throws -> SharedRoutine {
        let ownerID = UUID()
        let now = Date()
        let owner = SharedRoutineMember(id: ownerID, alias: ownerAlias, role: .editor, joinedAt: now)
        let code = String(UUID().uuidString.prefix(6)).uppercased()
        let routine = SharedRoutine(
            id: UUID(),
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            ownerMemberID: ownerID,
            inviteCode: code,
            members: [owner],
            updatedAt: now
        )
        routines[routine.id] = routine
        return routine
    }
    func addMember(routineID: UUID, alias: String, role: SharedRoutineRole) throws -> SharedRoutine {
        guard var routine = routines[routineID] else {
            throw SharedRoutineError.routineNotFound
        }
        let member = SharedRoutineMember(
            id: UUID(),
            alias: alias.trimmingCharacters(in: .whitespacesAndNewlines),
            role: role,
            joinedAt: Date()
        )
        routine.members.append(member)
        routine.updatedAt = Date()
        routines[routineID] = routine
        return routine
    }
    func updateRole(routineID: UUID, memberID: UUID, newRole: SharedRoutineRole) throws -> SharedRoutine {
        guard var routine = routines[routineID] else {
            throw SharedRoutineError.routineNotFound
        }
        guard let idx = routine.members.firstIndex(where: { $0.id == memberID }) else {
            throw SharedRoutineError.memberNotFound
        }
        routine.members[idx].role = newRole
        routine.updatedAt = Date()
        routines[routineID] = routine
        return routine
    }
    func removeMember(routineID: UUID, memberID: UUID) throws -> SharedRoutine {
        guard var routine = routines[routineID] else {
            throw SharedRoutineError.routineNotFound
        }
        guard routine.members.contains(where: { $0.id == memberID }) else {
            throw SharedRoutineError.memberNotFound
        }
        routine.members.removeAll { $0.id == memberID }
        routine.updatedAt = Date()
        routines[routineID] = routine
        return routine
    }
}
