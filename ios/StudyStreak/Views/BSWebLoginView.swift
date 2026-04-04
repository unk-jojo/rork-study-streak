import SwiftUI
import WebKit

struct BSWebLoginView: View {
    let institutionURL: String
    let onLoginSuccess: ([HTTPCookie]) -> Void
    let onDismiss: () -> Void
    @State private var isLoading: Bool = true
    @State private var errorMessage: String?
    @State private var pageTitle: String = "Sign In"

    var body: some View {
        NavigationStack {
            ZStack {
                BSWebViewRepresentable(
                    institutionURL: institutionURL,
                    isLoading: $isLoading,
                    pageTitle: $pageTitle,
                    errorMessage: $errorMessage,
                    onLoginSuccess: onLoginSuccess
                )

                if isLoading {
                    VStack(spacing: 16) {
                        ProgressView()
                            .controlSize(.large)
                        Text("Loading Brightspace...")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.ultraThinMaterial)
                }

                if let error = errorMessage {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(.orange)
                        Text("Connection Error")
                            .font(.headline)
                        Text(error)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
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
}

struct BSWebViewRepresentable: UIViewRepresentable {
    let institutionURL: String
    @Binding var isLoading: Bool
    @Binding var pageTitle: String
    @Binding var errorMessage: String?
    let onLoginSuccess: ([HTTPCookie]) -> Void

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

        var cleanURL = institutionURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanURL.hasPrefix("https://") && !cleanURL.hasPrefix("http://") {
            cleanURL = "https://\(cleanURL)"
        }
        if cleanURL.hasSuffix("/") {
            cleanURL = String(cleanURL.dropLast())
        }

        if let url = URL(string: "\(cleanURL)/d2l/login") {
            webView.load(URLRequest(url: url))
        }

        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    class Coordinator: NSObject, WKNavigationDelegate {
        let parent: BSWebViewRepresentable
        private var hasDetectedLogin = false
        private var loginCheckTimer: Timer?

        init(parent: BSWebViewRepresentable) {
            self.parent = parent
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

                if let title = webView.title, !title.isEmpty {
                    parent.pageTitle = title
                }

                guard !hasDetectedLogin else { return }
                guard let url = webView.url else { return }
                let urlString = url.absoluteString.lowercased()

                let isLoggedIn = urlString.contains("/d2l/home") ||
                    urlString.contains("/d2l/le/") ||
                    urlString.contains("/d2l/lms/") ||
                    urlString.contains("/d2l/lp/") ||
                    (urlString.contains("/d2l/") && !urlString.contains("/d2l/login") && !urlString.contains("/d2l/lp/auth/"))

                if isLoggedIn {
                    hasDetectedLogin = true
                    webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { cookies in
                        let relevantCookies = cookies.filter { cookie in
                            let name = cookie.name.lowercased()
                            return name.contains("d2l") || name.contains("session") || name.contains("auth") || name.contains("bnes")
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
            }
        }

        nonisolated func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            Task { @MainActor in
                parent.isLoading = false
                let nsError = error as NSError
                if nsError.code != NSURLErrorCancelled {
                    parent.errorMessage = "Could not connect to Brightspace. Please check the URL and try again."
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
    }
}
