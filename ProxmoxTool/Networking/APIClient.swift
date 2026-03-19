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
final class APIClient: NSObject {
    static let shared = APIClient()

    private var urlSession: URLSession
    private let jsonDecoder: JSONDecoder
    private var currentSSLBypassSetting: Bool = false
    
    private override init() {
        jsonDecoder = JSONDecoder()
        urlSession = URLSession.shared // Temporary assignment
        super.init()
        print("🏗️ APIClient initializing...")
        currentSSLBypassSetting = SSLSettings.shared.allowsInvalidCertificates
        updateURLSession()
        print("🏗️ APIClient initialization complete")
    }
    
    private func updateURLSession() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        
        // Configure SSL bypass at the URLSessionConfiguration level
        if currentSSLBypassSetting {
            print("🔧 Configuring URLSession for SSL bypass")
            // Disable caching to ensure fresh connections
            config.urlCache = nil
            config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
            
            // Additional configurations that might help with SSL bypass
            config.waitsForConnectivity = false
            config.allowsCellularAccess = true
            config.allowsConstrainedNetworkAccess = true
            config.allowsExpensiveNetworkAccess = true
        } else {
            print("🔧 Configuring URLSession for strict SSL validation")
        }
        
        // Only invalidate old session if it's not the shared session
        let oldSession = urlSession
        
        // Create new session first
        urlSession = URLSession(configuration: config, delegate: self, delegateQueue: nil)
        
        // Then invalidate old session after a brief delay to avoid cancelling active requests
        if oldSession != URLSession.shared {
            DispatchQueue.global().asyncAfter(deadline: .now() + 0.1) {
                oldSession.invalidateAndCancel()
            }
        }
        
        print("🔧 URLSession updated with delegate: \(self)")
        print("🔧 URLSession delegate is set: \(urlSession.delegate != nil)")
        print("🔧 SSL bypass setting: \(currentSSLBypassSetting)")
    }
    
    // MARK: - SSL Certificate Validation
    
    nonisolated var allowsInvalidSSLCertificates: Bool {
        get {
            SSLSettings.shared.allowsInvalidCertificates
        }
        set {
            print("🔄 Setting SSL bypass to: \(newValue)")
            SSLSettings.shared.allowsInvalidCertificates = newValue
            
            // Only recreate URLSession if setting actually changed
            Task { @MainActor in
                if self.currentSSLBypassSetting != newValue {
                    print("🔄 SSL setting changed from \(self.currentSSLBypassSetting) to \(newValue), updating URLSession")
                    self.currentSSLBypassSetting = newValue
                    self.updateURLSession()
                } else {
                    print("🔄 SSL setting unchanged, no URLSession update needed")
                }
            }
        }
    }

    // MARK: - Core request

    func request<T: Decodable>(_ endpoint: Endpoint, body: Encodable? = nil) async throws -> T {
        print("🚀 Making request to: \(endpoint.path)")
        
        // Ensure URLSession is configured correctly for current SSL setting
        await ensureURLSessionIsConfigured()
        
        print("🚀 URLSession delegate: \(urlSession.delegate != nil ? "YES" : "NO")")
        let req = try buildRequest(endpoint, body: body)
        return try await performRequest(req, endpoint: endpoint, body: body, isRetry: false)
    }

    func requestVoid(_ endpoint: Endpoint, body: Encodable? = nil) async throws {
        print("🚀 Making void request to: \(endpoint.path)")
        
        // Ensure URLSession is configured correctly for current SSL setting
        await ensureURLSessionIsConfigured()
        
        print("🚀 URLSession delegate: \(urlSession.delegate != nil ? "YES" : "NO")")
        let req = try buildRequest(endpoint, body: body)
        let (_, response) = try await urlSession.data(for: req)
        try validate(response: response)
    }
    
    private func ensureURLSessionIsConfigured() async {
        // Check if URLSession needs to be recreated based on current SSL setting
        let currentGlobalSSLSetting = SSLSettings.shared.allowsInvalidCertificates
        print("🔍 Checking URLSession configuration - SSL bypass: \(currentGlobalSSLSetting), cached: \(currentSSLBypassSetting)")
        
        // Only update if settings are out of sync
        if currentSSLBypassSetting != currentGlobalSSLSetting {
            print("🔄 SSL settings out of sync, updating URLSession")
            currentSSLBypassSetting = currentGlobalSSLSetting
            updateURLSession()
        } else {
            print("✅ URLSession configuration is current")
        }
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
        KeychainManager.shared.save(key: .accessToken, value: tokens.data.accessToken)
        if let refreshToken = tokens.data.refreshToken {
            KeychainManager.shared.save(key: .refreshToken, value: refreshToken)
        }
    }

    // MARK: - Helpers

    private func validate(response: URLResponse, data: Data? = nil) throws {
        guard let http = response as? HTTPURLResponse else { throw APIError.unknown }
        
        // Debug: Print response status and headers
        print("📡 HTTP Response: \(http.statusCode)")
        if let data = data, let responseString = String(data: data, encoding: .utf8) {
            print("📡 Response data: \(responseString)")
        }
        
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
            // Debug: Print the actual response data when decoding fails
            if let responseString = String(data: data, encoding: .utf8) {
                print("🐛 Decoding failed. Server response:")
                print("🐛 Response: \(responseString)")
                print("🐛 Expected type: \(type)")
                print("🐛 Error: \(error)")
            } else {
                print("🐛 Decoding failed with non-UTF8 data. Data length: \(data.count)")
                print("🐛 Expected type: \(type)")
                print("🐛 Error: \(error)")
            }
            throw APIError.decodingError(error)
        }
    }
}

// MARK: - URLSessionDelegate

extension APIClient: URLSessionDelegate, URLSessionTaskDelegate {
    
    // Session-level delegate methods
    nonisolated func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        
        print("🔐 SSL Challenge received - Method: \(challenge.protectionSpace.authenticationMethod)")
        print("🔐 Host: \(challenge.protectionSpace.host)")
        print("🔐 SSL Bypass enabled: \(allowsInvalidSSLCertificates)")
        
        // Check if we should bypass SSL certificate validation
        if allowsInvalidSSLCertificates {
            print("🔐 Bypassing SSL certificate validation for any challenge type")
            // Accept any challenge when SSL bypass is enabled
            if let serverTrust = challenge.protectionSpace.serverTrust {
                let credential = URLCredential(trust: serverTrust)
                completionHandler(.useCredential, credential)
                return
            } else {
                // For non-server trust challenges, just use credential
                completionHandler(.useCredential, nil)
                return
            }
        }
        
        // Only handle server trust challenges normally (SSL/TLS)
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust else {
            print("🔐 Not a server trust challenge, using default handling")
            completionHandler(.performDefaultHandling, nil)
            return
        }
        
        print("🔐 Using default SSL validation")
        // Use default handling (strict SSL validation)
        completionHandler(.performDefaultHandling, nil)
    }
    
    // Task-level delegate methods
    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        
        print("🔐 Task SSL Challenge received - Method: \(challenge.protectionSpace.authenticationMethod)")
        print("🔐 Task Host: \(challenge.protectionSpace.host)")
        print("🔐 Task SSL Bypass enabled: \(allowsInvalidSSLCertificates)")
        
        // Check if we should bypass SSL certificate validation
        if allowsInvalidSSLCertificates {
            print("🔐 Task: Bypassing SSL certificate validation for any challenge type")
            // Accept any challenge when SSL bypass is enabled
            if let serverTrust = challenge.protectionSpace.serverTrust {
                let credential = URLCredential(trust: serverTrust)
                completionHandler(.useCredential, credential)
                return
            } else {
                // For non-server trust challenges, just use credential
                completionHandler(.useCredential, nil)
                return
            }
        }
        
        // Only handle server trust challenges normally (SSL/TLS)
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust else {
            print("🔐 Task: Not a server trust challenge, using default handling")
            completionHandler(.performDefaultHandling, nil)
            return
        }
        
        print("🔐 Task: Using default SSL validation")
        // Use default handling (strict SSL validation)
        completionHandler(.performDefaultHandling, nil)
    }
    
    // Additional delegate methods for debugging
    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error = error {
            print("🚨 Task completed with error: \(error)")
        } else {
            print("✅ Task completed successfully")
        }
    }
    
    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, didCreateTask newTask: URLSessionTask) {
        print("🔄 New task created: \(newTask)")
    }
    
    nonisolated func urlSession(_ session: URLSession, didBecomeInvalidWithError error: Error?) {
        if let error = error {
            print("⚠️ URLSession became invalid with error: \(error)")
        } else {
            print("⚠️ URLSession became invalid")
        }
    }
}

// MARK: - SSL Settings Storage

/// Thread-safe storage for SSL certificate validation settings
final class SSLSettings {
    static let shared = SSLSettings()
    
    private let accessQueue = DispatchQueue(label: "SSLSettings.access", attributes: .concurrent)
    private var _allowsInvalidCertificates: Bool = false
    
    private init() {}
    
    var allowsInvalidCertificates: Bool {
        get {
            accessQueue.sync { _allowsInvalidCertificates }
        }
        set {
            accessQueue.async(flags: .barrier) {
                self._allowsInvalidCertificates = newValue
            }
        }
    }
}
