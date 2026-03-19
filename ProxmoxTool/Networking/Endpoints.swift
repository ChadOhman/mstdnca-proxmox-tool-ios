import Foundation

enum Endpoint {
    // Auth
    case login
    case refresh
    case logout
    case me

    // Dashboard
    case dashboardSummary
    case dashboardAlerts

    // Guests
    case guests(page: Int, perPage: Int, tag: String?, status: String?, powerState: String?, search: String?)
    case guestDetail(id: StringOrInt)
    case guestPower(id: StringOrInt)

    // Hosts
    case hosts
    case hostDetail(id: StringOrInt, live: Bool)

    // Services
    case services

    // Push
    case pushList
    case pushRegister
    case pushDelete(id: StringOrInt)

    var path: String {
        switch self {
        case .login:               return "/api/v1/auth/login"
        case .refresh:             return "/api/v1/auth/refresh"
        case .logout:              return "/api/v1/auth/logout"
        case .me:                  return "/api/v1/me"
        case .dashboardSummary:    return "/api/v1/dashboard/summary"
        case .dashboardAlerts:     return "/api/v1/dashboard/alerts"
        case .guests:              return "/api/v1/guests"
        case .guestDetail(let id): return "/api/v1/guests/\(id)"
        case .guestPower(let id):  return "/api/v1/guests/\(id)/power"
        case .hosts:               return "/api/v1/hosts"
        case .hostDetail(let id, _): return "/api/v1/hosts/\(id)"
        case .services:            return "/api/v1/services"
        case .pushList:            return "/api/v1/push"
        case .pushRegister:        return "/api/v1/push/register"
        case .pushDelete(let id):  return "/api/v1/push/\(id)"
        }
    }

    var method: String {
        switch self {
        case .login, .refresh, .guestPower, .pushRegister:
            return "POST"
        case .logout, .pushDelete:
            return "DELETE"
        default:
            return "GET"
        }
    }

    var queryItems: [URLQueryItem]? {
        switch self {
        case .guests(let page, let perPage, let tag, let status, let powerState, let search):
            var items: [URLQueryItem] = [
                URLQueryItem(name: "page",     value: "\(page)"),
                URLQueryItem(name: "per_page", value: "\(perPage)")
            ]
            if let tag        = tag        { items.append(URLQueryItem(name: "tag",         value: tag)) }
            if let status     = status     { items.append(URLQueryItem(name: "status",      value: status)) }
            if let powerState = powerState { items.append(URLQueryItem(name: "power_state", value: powerState)) }
            if let search     = search, !search.isEmpty {
                items.append(URLQueryItem(name: "search", value: search))
            }
            return items
        case .hostDetail(_, let live) where live:
            return [URLQueryItem(name: "live", value: "true")]
        default:
            return nil
        }
    }
}
