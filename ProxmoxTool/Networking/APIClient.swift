import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case unauthorized
    case forbidden
    case notFound
    case serverError(Int, String?)
    case decodingError(Error)
    case networkError(Error)
    case unknown

    var errorDescription: String? {
        switch self {
        case .invalidURL:              return "Invalid server URL"
        case .unauthorized:            return "Authentication required. Please log in again."
        case .forbidden:               return "You don't have permission to perform this action."
        case .notFound:                return "The requested resource was not found."
        case .serverError(let code, let msg):
            return msg ?? "Server error (\(code))"
        case .decodingError:           return "Failed to parse server response."
        case .networkError(let err):   return err.localizedDescription
        case .unknown:                 return "An unknown error occurred."
        }
    }
}

@MainActor
final class APIClient {
    static let shared = APIClient()

    private let urlSession: URLSession
    private let jsonDecoder: JSONDecoder

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        urlSession = URLSession(configuration: config)
        jsonDecoder = JSONDecoder()
    }

    // MARK: - Core request

    func request<T: Decodable>(_ endpoint: Endpoint, body: Encodable? = nil) async throws -> T {
        let req = try buildRequest(endpoint, body: body)
        return try await performRequest(req, endpoint: endpoint, body: body, isRetry: false)
    }

    func requestVoid(_ endpoint: Endpoint, body: Encodable? = nil) async throws {
        let req = try buildRequest(endpoint, body: body)
        let (_, response) = try await urlSession.data(for: req)
        try validate(response: response)
    }

    // MARK: - Build request

    private func buildRequest(_ endpoint: Endpoint, body: Encodable?) throws -> URLRequest {
        let baseURL = SessionManager.shared.serverURL
        guard !baseURL.isEmpty,
              var components = URLComponents(string: baseURL + endpoint.path) else {
            throw APIError.invalidURL
        }
        components.queryItems = endpoint.queryItems

        guard let url = components.url else { throw APIError.invalidURL }

        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if let token = KeychainManager.shared.read(key: .accessToken) {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        if let body = body {
            request.httpBody = try JSONEncoder().encode(body)
        }

        return request
    }

    // MARK: - Perform request with 401 retry

    private func performRequest<T: Decodable>(
        _ request: URLRequest,
        endpoint: Endpoint,
        body: Encodable?,
        isRetry: Bool
    ) async throws -> T {
        let (data, response) = try await urlSession.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else { throw APIError.unknown }

        if httpResponse.statusCode == 401 && !isRetry {
            try await refreshTokens()
            let retryReq = try buildRequest(endpoint, body: body)
            return try await performRequest(retryReq, endpoint: endpoint, body: body, isRetry: true)
        }

        try validate(response: response, data: data)
        return try decode(T.self, from: data)
    }

    // MARK: - Token refresh

    private func refreshTokens() async throws {
        guard let refreshToken = KeychainManager.shared.read(key: .refreshToken) else {
            SessionManager.shared.logout()
            throw APIError.unauthorized
        }

        let body = RefreshRequest(refreshToken: refreshToken)
        guard var components = URLComponents(string: SessionManager.shared.serverURL + Endpoint.refresh.path),
              let url = components.url else {
            throw APIError.invalidURL
        }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await urlSession.data(for: req)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            SessionManager.shared.logout()
            throw APIError.unauthorized
        }

        let tokens = try decode(APIResponse<AuthTokens>.self, from: data)
        KeychainManager.shared.save(key: .accessToken,  value: tokens.data.accessToken)
        KeychainManager.shared.save(key: .refreshToken, value: tokens.data.refreshToken)
    }

    // MARK: - Helpers

    private func validate(response: URLResponse, data: Data? = nil) throws {
        guard let http = response as? HTTPURLResponse else { throw APIError.unknown }
        switch http.statusCode {
        case 200...299: return
        case 401:       throw APIError.unauthorized
        case 403:       throw APIError.forbidden
        case 404:       throw APIError.notFound
        default:
            let message: String? = data.flatMap {
                (try? JSONSerialization.jsonObject(with: $0) as? [String: Any])?["message"] as? String
            }
            throw APIError.serverError(http.statusCode, message)
        }
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try jsonDecoder.decode(type, from: data)
        } catch {
            throw APIError.decodingError(error)
        }
    }
}
