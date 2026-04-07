import SwiftUI
import WebKit

struct BSWebLoginView: View {
    let institutionURL: String
    let onLoginSuccess: ([HTTPCookie]) -> Void
    let onDismiss: () -> Void
    @State private var isLoading: Bool = true
    @State private var errorMessage: String?
    @State private var pageTitle: String = "Sign In"
    @State private var loadProgress: Double = 0
    @State private var retryToken: UUID = UUID()

    var body: some View {
        NavigationStack {
            ZStack {
                BSWebViewRepresentable(
                    institutionURL: institutionURL,
                    isLoading: $isLoading,
                    pageTitle: $pageTitle,
                    errorMessage: $errorMessage,
                    loadProgress: $loadProgress,
                    onLoginSuccess: onLoginSuccess,
                    retryToken: retryToken
                )

                if isLoading && errorMessage == nil {
                    VStack(spacing: 16) {
                        ProgressView(value: loadProgress)
                            .progressViewStyle(.linear)
                            .tint(.orange)
                            .frame(width: 200)

                        Text("Connecting to Brightspace...")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Text(cleanDisplayURL)
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.ultraThinMaterial)
                }

                if let error = errorMessage {
                    VStack(spacing: 20) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.system(size: 44))
                            .foregroundStyle(.orange)

                        Text("Connection Error")
                            .font(.title3.bold())

                        Text(error)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)

                        Button {
                            errorMessage = nil
                            isLoading = true
                            retryToken = UUID()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.clockwise")
                                Text("Try Again")
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.orange.gradient)
                            .clipShape(Capsule())
                        }

                        VStack(spacing: 4) {
                            Text("Make sure you're using the correct URL:")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                            Text(cleanDisplayURL)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(.systemGroupedBackground))
                }
            }
            .navigationTitle(pageTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { onDismiss() }
                }
            }
        }
    }

    private var cleanDisplayURL: String {
        var url = institutionURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if url.hasPrefix("https://") { url = String(url.dropFirst(8)) }
        if url.hasPrefix("http://") { url = String(url.dropFirst(7)) }
        return url
    }
}

struct BSWebViewRepresentable: UIViewRepresentable {
    let institutionURL: String
    @Binding var isLoading: Bool
    @Binding var pageTitle: String
    @Binding var errorMessage: String?
    @Binding var loadProgress: Double
    let onLoginSuccess: ([HTTPCookie]) -> Void
    let retryToken: UUID

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"

        context.coordinator.progressObservation = webView.observe(\.estimatedProgress) { webView, _ in
            Task { @MainActor in
                self.loadProgress = webView.estimatedProgress
            }
        }

        loadURL(in: webView)
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        if context.coordinator.lastRetryToken != retryToken {
            context.coordinator.lastRetryToken = retryToken
            context.coordinator.hasDetectedLogin = false
            loadURL(in: uiView)
        }
    }

    private func loadURL(in webView: WKWebView) {
        var cleanURL = institutionURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanURL.hasPrefix("https://") && !cleanURL.hasPrefix("http://") {
            cleanURL = "https://\(cleanURL)"
        }
        while cleanURL.hasSuffix("/") {
            cleanURL = String(cleanURL.dropLast())
        }

        let loginURLs = [
            "\(cleanURL)/d2l/login",
            "\(cleanURL)/d2l/lp/auth/login/login.d2l",
            cleanURL
        ]

        if let url = URL(string: loginURLs[0]) {
            webView.load(URLRequest(url: url))
        }
    }

    class Coordinator: NSObject, WKNavigationDelegate {
        let parent: BSWebViewRepresentable
        var hasDetectedLogin = false
        var lastRetryToken: UUID?
        var progressObservation: NSKeyValueObservation?
        private var loginCheckCount = 0

        init(parent: BSWebViewRepresentable) {
            self.parent = parent
        }

        deinit {
            progressObservation?.invalidate()
        }

        nonisolated func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            Task { @MainActor in
                parent.isLoading = true
                parent.errorMessage = nil
            }
        }

        nonisolated func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            Task { @MainActor in
                parent.isLoading = false

                if let title = webView.title, !title.isEmpty, !title.contains("Error"), !title.contains("404") {
                    parent.pageTitle = title
                }

                guard !hasDetectedLogin else { return }
                guard let url = webView.url else { return }
                let urlString = url.absoluteString.lowercased()

                let loginPages = ["/d2l/login", "/d2l/lp/auth/", "login.d2l", "saml", "adfs", "shibboleth", "cas/login", "idp/profile"]
                let isOnLoginPage = loginPages.contains { urlString.contains($0) }

                let homePaths = ["/d2l/home", "/d2l/le/", "/d2l/lms/", "/d2l/lp/", "/d2l/ep/"]
                let isOnHome = homePaths.contains { urlString.contains($0) }

                let isLoggedIn = isOnHome || (urlString.contains("/d2l/") && !isOnLoginPage)

                if isLoggedIn {
                    loginCheckCount += 1
                    if loginCheckCount >= 1 {
                        hasDetectedLogin = true
                        extractAndSaveCookies(from: webView)
                    }
                } else {
                    loginCheckCount = 0
                }
            }
        }

        private func extractAndSaveCookies(from webView: WKWebView) {
            webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { cookies in
                let relevantCookies = cookies.filter { cookie in
                    let name = cookie.name.lowercased()
                    return name.contains("d2l") || name.contains("session") || name.contains("auth") ||
                           name.contains("bnes") || name.contains(".aspxauth") || name.contains("__requestverificationtoken")
                }

                let cookiesToSave = relevantCookies.isEmpty ? cookies : relevantCookies

                for cookie in cookiesToSave {
                    HTTPCookieStorage.shared.setCookie(cookie)
                }

                Task { @MainActor in
                    self.parent.onLoginSuccess(cookiesToSave)
                }
            }
        }

        nonisolated func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            Task { @MainActor in
                parent.isLoading = false
                let nsError = error as NSError
                if nsError.code != NSURLErrorCancelled {
                    if nsError.code == NSURLErrorNotConnectedToInternet {
                        parent.errorMessage = "No internet connection. Please check your connection and try again."
                    } else if nsError.code == NSURLErrorCannotFindHost || nsError.code == NSURLErrorDNSLookupFailed {
                        parent.errorMessage = "Could not find this Brightspace server. Please double-check your institution URL."
                    } else if nsError.code == NSURLErrorTimedOut {
                        parent.errorMessage = "Connection timed out. The server may be slow or unreachable."
                    } else if nsError.code == NSURLErrorServerCertificateUntrusted || nsError.code == NSURLErrorSecureConnectionFailed {
                        parent.errorMessage = "Secure connection failed. The server's certificate could not be verified."
                    } else {
                        parent.errorMessage = "Could not connect to Brightspace. Please check the URL and try again."
                    }
                }
            }
        }

        nonisolated func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            Task { @MainActor in
                parent.isLoading = false
            }
        }

        nonisolated func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            .allow
        }

        nonisolated func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) {
            if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
               let trust = challenge.protectionSpace.serverTrust {
                return (.useCredential, URLCredential(trust: trust))
            }
            return (.performDefaultHandling, nil)
        }
    }
}
