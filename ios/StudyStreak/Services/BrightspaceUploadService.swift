import Foundation

extension BrightspaceService {

    func submitToDropbox(orgUnitId: Int, folderId: Int, comment: String, fileURLs: [URL]) async throws {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/le/\(detectedAPIVersion)/\(orgUnitId)/dropbox/folders/\(folderId)/submissions/mysubmissions/"
        let boundary = UUID().uuidString

        var bodyData = Data()
        let dash = "--\(boundary)"
        let crlf = "\r\n"

        bodyData.append(Data((dash + crlf).utf8))
        bodyData.append(Data(("Content-Type: application/json" + crlf + crlf).utf8))
        let commentText = comment.isEmpty ? "Submitted via StudyStreak" : comment
        let escapedComment = commentText
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
            .replacingOccurrences(of: "\r", with: "")
        let jsonBlock = "{\"Text\":\"\(escapedComment)\",\"Html\":null}"
        bodyData.append(Data(jsonBlock.utf8))
        bodyData.append(Data(crlf.utf8))

        for fileURL in fileURLs {
            let fileName = fileURL.lastPathComponent
            let fileData = try Data(contentsOf: fileURL)
            let mimeType = mimeTypeFor(fileURL)

            bodyData.append(Data((dash + crlf).utf8))
            bodyData.append(Data(("Content-Disposition: form-data; name=\"\(fileName)\"; filename=\"\(fileName)\"" + crlf).utf8))
            bodyData.append(Data(("Content-Type: \(mimeType)" + crlf + crlf).utf8))
            bodyData.append(fileData)
            bodyData.append(Data(crlf.utf8))
        }

        bodyData.append(Data((dash + "--" + crlf).utf8))

        let contentType = "multipart/mixed; boundary=\(boundary)"

        let (_, httpResponse) = try await uploadRequest(
            url: urlString,
            method: "POST",
            contentType: contentType,
            body: bodyData
        )

        guard httpResponse.statusCode >= 200 && httpResponse.statusCode < 300 else {
            if httpResponse.statusCode == 403 {
                throw BrightspaceError.apiFailed("Permission denied. The dropbox may be closed or you don't have access.")
            } else if httpResponse.statusCode == 404 {
                throw BrightspaceError.apiFailed("Dropbox folder not found. It may have been removed.")
            } else if httpResponse.statusCode == 401 {
                throw BrightspaceError.sessionExpired
            }
            throw BrightspaceError.apiFailed("Submission failed (HTTP \(httpResponse.statusCode))")
        }
    }

    func fetchMyDropboxSubmissions(orgUnitId: Int, folderId: Int) async throws -> [BSDropboxSubmission] {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/le/\(detectedAPIVersion)/\(orgUnitId)/dropbox/folders/\(folderId)/submissions/mysubmissions/"

        do {
            let (data, httpResponse) = try await authenticatedRequest(url: urlString)
            guard httpResponse.statusCode == 200 else { return [] }
            return (try? JSONDecoder().decode([BSDropboxSubmission].self, from: data)) ?? []
        } catch {
            return []
        }
    }

    private func uploadRequest(url: String, method: String, contentType: String, body: Data, retryCount: Int = 0) async throws -> (Data, HTTPURLResponse) {
        switch currentAuthMode {
        case .oauth2:
            return try await oauthUpload(url: url, method: method, contentType: contentType, body: body, retryCount: retryCount)
        case .cookieSession:
            return try await cookieUpload(url: url, method: method, contentType: contentType, body: body, retryCount: retryCount)
        }
    }

    private func oauthUpload(url: String, method: String, contentType: String, body: Data, retryCount: Int) async throws -> (Data, HTTPURLResponse) {
        let token = try await getValidAccessToken()
        guard let requestURL = URL(string: url) else {
            throw BrightspaceError.apiFailed("Invalid URL")
        }
        var request = URLRequest(url: requestURL)
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        request.setValue("\(body.count)", forHTTPHeaderField: "Content-Length")
        request.timeoutInterval = 120
        request.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BrightspaceError.apiFailed("Invalid response")
        }
        if httpResponse.statusCode == 401 && retryCount < 1 {
            try await refreshAccessToken()
            return try await oauthUpload(url: url, method: method, contentType: contentType, body: body, retryCount: retryCount + 1)
        }
        return (data, httpResponse)
    }

    private func cookieUpload(url: String, method: String, contentType: String, body: Data, retryCount: Int) async throws -> (Data, HTTPURLResponse) {
        guard let requestURL = URL(string: url) else {
            throw BrightspaceError.apiFailed("Invalid URL")
        }
        var request = URLRequest(url: requestURL)
        request.httpMethod = method
        request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        request.setValue("\(body.count)", forHTTPHeaderField: "Content-Length")
        request.setValue("XMLHttpRequest", forHTTPHeaderField: "X-Requested-With")
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")
        if let baseURL = institutionBaseURL {
            request.setValue("\(baseURL)/d2l/home", forHTTPHeaderField: "Referer")
            request.setValue(baseURL, forHTTPHeaderField: "Origin")
        }
        request.httpShouldHandleCookies = true
        request.timeoutInterval = 120
        request.httpBody = body

        var allCookies: [String: HTTPCookie] = [:]
        for cookie in (HTTPCookieStorage.shared.cookies ?? []) {
            allCookies[cookie.name + cookie.domain] = cookie
        }
        if let baseURL = institutionBaseURL, let baseRequestURL = URL(string: baseURL) {
            for cookie in (HTTPCookieStorage.shared.cookies(for: baseRequestURL) ?? []) {
                allCookies[cookie.name + cookie.domain] = cookie
            }
            if let apiURL = URL(string: "\(baseURL)/d2l/api") {
                for cookie in (HTTPCookieStorage.shared.cookies(for: apiURL) ?? []) {
                    allCookies[cookie.name + cookie.domain] = cookie
                }
            }
        }
        for cookie in (HTTPCookieStorage.shared.cookies(for: requestURL) ?? []) {
            allCookies[cookie.name + cookie.domain] = cookie
        }
        let headers = HTTPCookie.requestHeaderFields(with: Array(allCookies.values))
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }

        let (data, response) = try await cookieSession.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BrightspaceError.apiFailed("Invalid response")
        }
        persistResponseCookies(from: httpResponse, for: requestURL)

        if (httpResponse.statusCode == 401 || httpResponse.statusCode == 403) && retryCount < 1 {
            restoreSavedCookies()
            try await Task.sleep(for: .seconds(1))
            return try await cookieUpload(url: url, method: method, contentType: contentType, body: body, retryCount: retryCount + 1)
        }
        return (data, httpResponse)
    }

    private func mimeTypeFor(_ url: URL) -> String {
        let ext = url.pathExtension.lowercased()
        switch ext {
        case "pdf": return "application/pdf"
        case "doc": return "application/msword"
        case "docx": return "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        case "ppt": return "application/vnd.ms-powerpoint"
        case "pptx": return "application/vnd.openxmlformats-officedocument.presentationml.presentation"
        case "xls": return "application/vnd.ms-excel"
        case "xlsx": return "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        case "txt": return "text/plain"
        case "jpg", "jpeg": return "image/jpeg"
        case "png": return "image/png"
        case "gif": return "image/gif"
        case "heic": return "image/heic"
        case "mp4": return "video/mp4"
        case "mov": return "video/quicktime"
        case "zip": return "application/zip"
        case "csv": return "text/csv"
        case "html", "htm": return "text/html"
        case "py": return "text/x-python"
        case "java": return "text/x-java-source"
        case "js": return "application/javascript"
        case "c", "cpp", "h": return "text/plain"
        default: return "application/octet-stream"
        }
    }
}
