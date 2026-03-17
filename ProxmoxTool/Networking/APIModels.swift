import Foundation

// MARK: - Generic API wrapper

struct APIResponse<T: Decodable>: Decodable {
    let data: T
}

struct APIListResponse<T: Decodable>: Decodable {
    let data: [T]
    let meta: PaginationMeta?
}

struct PaginationMeta: Decodable {
    let page: Int
    let perPage: Int
    let total: Int

    enum CodingKeys: String, CodingKey {
        case page
        case perPage = "per_page"
        case total
    }
}

// MARK: - Auth

struct LoginRequest: Encodable {
    let username: String
    let password: String
}

struct AuthTokens: Decodable {
    let accessToken: String
    let refreshToken: String

    enum CodingKeys: String, CodingKey {
        case accessToken  = "access_token"
        case refreshToken = "refresh_token"
    }
}

struct RefreshRequest: Encodable {
    let refreshToken: String

    enum CodingKeys: String, CodingKey {
        case refreshToken = "refresh_token"
    }
}

// MARK: - User

struct UserProfile: Decodable {
    let id: String
    let username: String
    let displayName: String
    let role: UserRole
    let timezone: String
    let permissions: UserPermissions
    let allowedTags: [String]

    enum CodingKeys: String, CodingKey {
        case id, username, timezone, role, permissions
        case displayName  = "display_name"
        case allowedTags  = "allowed_tags"
    }
}

enum UserRole: String, Decodable, Comparable {
    case viewer    = "viewer"
    case `operator` = "operator"
    case admin     = "admin"
    case superAdmin = "super_admin"

    private var rank: Int {
        switch self {
        case .viewer:     return 0
        case .operator:   return 1
        case .admin:      return 2
        case .superAdmin: return 3
        }
    }

    static func < (lhs: UserRole, rhs: UserRole) -> Bool { lhs.rank < rhs.rank }
}

struct UserPermissions: Decodable {
    let canPowerAction: Bool
    let canViewHosts: Bool
    let canManageUpdates: Bool

    enum CodingKeys: String, CodingKey {
        case canPowerAction   = "can_power_action"
        case canViewHosts     = "can_view_hosts"
        case canManageUpdates = "can_manage_updates"
    }
}

// MARK: - Dashboard

struct DashboardSummary: Decodable {
    let totalHosts: Int
    let totalGuests: Int
    let totalUpdates: Int
    let securityUpdates: Int
    let rebootRequired: Int
    let guestsRunning: Int
    let guestsStopped: Int
    let vms: Int
    let containers: Int
    let guestsUpToDate: Int
    let guestsError: Int
    let guestsNeverScanned: Int
    let autoUpdateEnabled: Bool
    let totalServices: Int
    let servicesRunning: Int
    let servicesFailed: Int

    enum CodingKeys: String, CodingKey {
        case vms, containers
        case totalHosts        = "total_hosts"
        case totalGuests       = "total_guests"
        case totalUpdates      = "total_updates"
        case securityUpdates   = "security_updates"
        case rebootRequired    = "reboot_required"
        case guestsRunning     = "guests_running"
        case guestsStopped     = "guests_stopped"
        case guestsUpToDate    = "guests_up_to_date"
        case guestsError       = "guests_error"
        case guestsNeverScanned = "guests_never_scanned"
        case autoUpdateEnabled = "auto_update_enabled"
        case totalServices     = "total_services"
        case servicesRunning   = "services_running"
        case servicesFailed    = "services_failed"
    }
}

struct DashboardAlert: Decodable, Identifiable {
    let id: String
    let type: String
    let message: String
    let severity: String
    let guestId: String?

    enum CodingKeys: String, CodingKey {
        case id, type, message, severity
        case guestId = "guest_id"
    }
}

// MARK: - Guests

struct GuestListItem: Decodable, Identifiable {
    let id: String
    let name: String
    let vmid: String
    let guestType: GuestType
    let ipAddress: String?
    let powerState: PowerState
    let status: String
    let pendingUpdates: Int
    let securityUpdates: Int
    let rebootRequired: Bool
    let tags: [String]

    enum CodingKeys: String, CodingKey {
        case id, name, vmid, status, tags
        case guestType       = "guest_type"
        case ipAddress       = "ip_address"
        case powerState      = "power_state"
        case pendingUpdates  = "pending_updates"
        case securityUpdates = "security_updates"
        case rebootRequired  = "reboot_required"
    }
}

struct GuestDetail: Decodable, Identifiable {
    let id: String
    let name: String
    let vmid: String
    let guestType: GuestType
    let ipAddress: String?
    let powerState: PowerState
    let status: String
    let pendingUpdates: Int
    let securityUpdates: Int
    let rebootRequired: Bool
    let tags: [String]
    let services: [GuestService]

    enum CodingKeys: String, CodingKey {
        case id, name, vmid, status, tags, services
        case guestType       = "guest_type"
        case ipAddress       = "ip_address"
        case powerState      = "power_state"
        case pendingUpdates  = "pending_updates"
        case securityUpdates = "security_updates"
        case rebootRequired  = "reboot_required"
    }
}

struct GuestService: Decodable, Identifiable {
    let id: String
    let name: String
    let status: ServiceStatus
    let description: String?
}

enum GuestType: String, Decodable {
    case vm = "vm"
    case container = "ct"

    var displayName: String {
        switch self {
        case .vm:        return "VM"
        case .container: return "CT"
        }
    }
}

enum PowerState: String, Decodable {
    case running = "running"
    case stopped = "stopped"
    case unknown

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = PowerState(rawValue: raw) ?? .unknown
    }
}

enum ServiceStatus: String, Decodable {
    case running = "running"
    case failed  = "failed"
    case unknown

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = ServiceStatus(rawValue: raw) ?? .unknown
    }
}

// MARK: - Power action

struct PowerActionRequest: Encodable {
    let action: PowerAction
}

enum PowerAction: String, CaseIterable {
    case start    = "start"
    case shutdown = "shutdown"
    case stop     = "stop"
    case reboot   = "reboot"

    var displayName: String {
        switch self {
        case .start:    return "Start"
        case .shutdown: return "Shutdown"
        case .stop:     return "Force Stop"
        case .reboot:   return "Reboot"
        }
    }

    var isDestructive: Bool { self == .stop }
}

// MARK: - Hosts

struct HostListItem: Decodable, Identifiable {
    let id: String
    let name: String
    let status: String
    let totalGuests: Int
    let runningGuests: Int

    enum CodingKeys: String, CodingKey {
        case id, name, status
        case totalGuests   = "total_guests"
        case runningGuests = "running_guests"
    }
}

struct HostDetail: Decodable, Identifiable {
    let id: String
    let name: String
    let status: String
    let totalGuests: Int
    let runningGuests: Int
    let cpuUsage: Double?
    let memoryUsage: Double?
    let uptimeSeconds: Int?

    enum CodingKeys: String, CodingKey {
        case id, name, status
        case totalGuests   = "total_guests"
        case runningGuests = "running_guests"
        case cpuUsage      = "cpu_usage"
        case memoryUsage   = "memory_usage"
        case uptimeSeconds = "uptime_seconds"
    }
}

// MARK: - Services

struct ServiceGroup: Decodable, Identifiable {
    let id: String
    let guestName: String
    let guestId: String
    let services: [ServiceItem]

    enum CodingKeys: String, CodingKey {
        case services
        case guestName = "guest_name"
        case guestId   = "guest_id"
        case id        = "guest_id"
    }
}

struct ServiceItem: Decodable, Identifiable {
    let id: String
    let name: String
    let status: ServiceStatus
    let description: String?
}

// MARK: - Push notifications

struct PushWebhook: Decodable, Identifiable {
    let id: String
    let url: String
    let platform: String
    let events: [String]
    let createdAt: String?

    enum CodingKeys: String, CodingKey {
        case id, url, platform, events
        case createdAt = "created_at"
    }
}

struct PushRegisterRequest: Encodable {
    let url: String
    let deviceToken: String
    let platform: String
    let events: [String]

    enum CodingKeys: String, CodingKey {
        case url, platform, events
        case deviceToken = "device_token"
    }
}
