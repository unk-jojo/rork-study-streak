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
    @State private var showHelp: Bool = false
    @State private var loginDetected: Bool = false
    @State private var successScale: CGFloat = 0.5

    var body: some View {
        NavigationStack {
            ZStack {
                BSWebViewRepresentable(
                    institutionURL: institutionURL,
                    isLoading: $isLoading,
                    pageTitle: $pageTitle,
                    errorMessage: $errorMessage,
                    loadProgress: $loadProgress,
                    loginDetected: $loginDetected,
                    onLoginSuccess: onLoginSuccess,
                    retryToken: retryToken
                )

                if isLoading && errorMessage == nil && !loginDetected {
                    VStack(spacing: 0) {
                        Spacer()
                        HStack(spacing: 12) {
                            ProgressView()
                                .controlSize(.small)
                                .tint(.orange)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Connecting...")
                                    .font(.caption.weight(.semibold))
                                Text(cleanDisplayURL)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Text("\(Int(loadProgress * 100))%")
                                .font(.caption2.bold().monospacedDigit())
                                .foregroundStyle(.orange)
                        }
                        .padding(14)
                        .background(.ultraThinMaterial)
                    }
                    .allowsHitTesting(false)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                if loginDetected {
                    VStack(spacing: 20) {
                        Spacer()

                        ZStack {
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [.green.opacity(0.15), .green.opacity(0.03), .clear],
                                        center: .center,
                                        startRadius: 10,
                                        endRadius: 60
                                    )
                                )
                                .frame(width: 120, height: 120)

                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 48))
                                .foregroundStyle(.green)
                                .symbolEffect(.bounce, options: .nonRepeating)
                        }
                        .scaleEffect(successScale)

                        VStack(spacing: 6) {
                            Text("You're in!")
                                .font(.title3.bold())

                            Text("Syncing your courses...")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        ProgressView()
                            .controlSize(.small)
                            .tint(.green)

                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.ultraThickMaterial)
                    .transition(.opacity)
                    .onAppear {
                        withAnimation(.spring(duration: 0.5, bounce: 0.4)) {
                            successScale = 1.0
                        }
                    }
                }

                if let error = errorMessage {
                    VStack(spacing: 24) {
                        Spacer()

                        ZStack {
                            Circle()
                                .fill(Color.orange.opacity(0.1))
                                .frame(width: 80, height: 80)

                            Image(systemName: "wifi.exclamationmark")
                                .font(.system(size: 34))
                                .foregroundStyle(.orange)
                        }

                        VStack(spacing: 8) {
                            Text("Connection Error")
                                .font(.title3.bold())

                            Text(error)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                        }

                        VStack(spacing: 12) {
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
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(
                                    LinearGradient(colors: [.orange, .red.opacity(0.85)], startPoint: .leading, endPoint: .trailing)
                                )
                                .clipShape(.rect(cornerRadius: 12))
                            }
                            .padding(.horizontal, 40)

                            Button {
                                showHelp = true
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "questionmark.circle")
                                    Text("Troubleshoot")
                                }
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                            }
                        }

                        HStack(spacing: 4) {
                            Image(systemName: "link")
                                .font(.system(size: 9))
                            Text(cleanDisplayURL)
                                .font(.caption)
                        }
                        .foregroundStyle(.tertiary)

                        Spacer()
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
                        .disabled(loginDetected)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if !loginDetected && errorMessage == nil {
                        Menu {
                            Button {
                                errorMessage = nil
                                isLoading = true
                                retryToken = UUID()
                            } label: {
                                Label("Reload", systemImage: "arrow.clockwise")
                            }
                            Button {
                                showHelp = true
                            } label: {
                                Label("Help", systemImage: "questionmark.circle")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                    }
                }
            }
            .sheet(isPresented: $showHelp) {
                BSLoginHelpSheet()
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

struct BSLoginHelpSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Check your URL", systemImage: "link")
                            .font(.subheadline.weight(.semibold))
                        Text("Make sure you're using the exact URL your school provides for Brightspace. Common formats:\n\u{2022} myschool.brightspace.com\n\u{2022} learn.myschool.edu\n\u{2022} lms.myschool.ca\n\u{2022} d2l.myschool.edu")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 12) {
                        Label("SSO / Single Sign-On", systemImage: "person.badge.key")
                            .font(.subheadline.weight(.semibold))
                        Text("Your school likely uses a separate login page. This is normal and fully supported:\n\u{2022} Microsoft (Entra ID / Office 365)\n\u{2022} Google Workspace\n\u{2022} Shibboleth / SAML\n\u{2022} CAS (Central Authentication)\n\u{2022} ADFS\n\u{2022} Okta\n\u{2022} Duo MFA\nSign in exactly as you would on a computer.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 12) {
                        Label("Multi-Factor Authentication", systemImage: "lock.shield")
                            .font(.subheadline.weight(.semibold))
                        Text("If your school uses MFA (Duo, Microsoft Authenticator, etc.), you'll be prompted to approve the login. Keep your authenticator app ready.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 12) {
                        Label("Check your internet", systemImage: "wifi")
                            .font(.subheadline.weight(.semibold))
                        Text("Ensure you have a stable internet connection. Try switching between Wi-Fi and cellular data.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 12) {
                        Label("VPN or campus network", systemImage: "network")
                            .font(.subheadline.weight(.semibold))
                        Text("Some schools require you to be on campus Wi-Fi or connected to a VPN to access Brightspace.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Common Issues")
                }

                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Find your school's URL", systemImage: "magnifyingglass")
                            .font(.subheadline.weight(.semibold))
                        Text("If you're not sure what URL to use:\n1. Search for \"[your school name] Brightspace\" on Google\n2. Check your school's IT help page\n3. Look in your school email for a Brightspace link\n4. Ask classmates or your school's help desk")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Can't find your school?")
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("If you're still having trouble, try signing in to Brightspace in Safari first, then come back and try again. Your session may carry over.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Still not working?")
                }
            }
            .navigationTitle("Login Help")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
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
    @Binding var loadProgress: Double
    @Binding var loginDetected: Bool
    let onLoginSuccess: ([HTTPCookie]) -> Void
    let retryToken: UUID

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.preferences.javaScriptCanOpenWindowsAutomatically = true

        let loginCheckScript = WKUserScript(
            source: """
            (function() {
                var reported = false;
                function checkD2LLogin() {
                    if (reported) return;
                    var url = window.location.href.toLowerCase();
                    var hasD2LNav = document.querySelector('.d2l-navigation, .d2l-minibar, [class*="d2l-navigation"], d2l-navigation, d2l-mini-bar, .d2l-body-standard, .d2l-page-main, #d2l_minibar, .d2l-branding-navigation-header-bar');
                    var hasD2LBody = document.querySelector('.d2l-body, .d2l-typography, d2l-my-courses, d2l-organization-homepage');
                    var hasD2LWidget = document.querySelector('.d2l-widget, .d2l-course-selector, .homepage-widget, .d2l-homepage');
                    var hasD2LHeader = document.querySelector('d2l-navigation-main-header, d2l-navigation-band, .d2l-navigation-s-header');
                    var hasD2LContent = document.querySelector('.d2l-page-main, d2l-my-courses, .d2l-datalist, .d2l-collapsepane');
                    var isD2LPage = url.indexOf('/d2l/') !== -1;
                    var loginIndicators = ['/d2l/login', '/d2l/lp/auth/login', 'login.d2l'];
                    var isLogin = loginIndicators.some(function(p) { return url.indexOf(p) !== -1; });
                    var hasAnyD2L = hasD2LNav || hasD2LBody || hasD2LWidget || hasD2LHeader || hasD2LContent;
                    if (hasAnyD2L && isD2LPage && !isLogin) {
                        reported = true;
                        window.webkit.messageHandlers.loginDetected.postMessage('authenticated');
                    }
                }
                function startChecking() {
                    checkD2LLogin();
                    setTimeout(checkD2LLogin, 300);
                    setTimeout(checkD2LLogin, 800);
                    setTimeout(checkD2LLogin, 1500);
                    setTimeout(checkD2LLogin, 3000);
                    setTimeout(checkD2LLogin, 5000);
                }
                if (document.readyState === 'complete' || document.readyState === 'interactive') {
                    startChecking();
                } else {
                    document.addEventListener('DOMContentLoaded', startChecking);
                }
                var observer = new MutationObserver(function() { checkD2LLogin(); });
                observer.observe(document.documentElement, { childList: true, subtree: true });
                setTimeout(function() { observer.disconnect(); }, 15000);
            })();
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
        config.userContentController.addUserScript(loginCheckScript)
        config.userContentController.add(context.coordinator, name: "loginDetected")

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"

        context.coordinator.progressObservation = webView.observe(\.estimatedProgress) { webView, _ in
            Task { @MainActor in
                self.loadProgress = webView.estimatedProgress
            }
        }

        context.coordinator.titleObservation = webView.observe(\.title) { webView, _ in
            Task { @MainActor in
                if let title = webView.title, !title.isEmpty,
                   !title.lowercased().contains("error"),
                   !title.contains("404"),
                   !title.lowercased().contains("not found") {
                    self.pageTitle = title
                }
            }
        }

        context.coordinator.webViewRef = webView
        context.coordinator.startCookiePolling(webView: webView)

        context.coordinator.urlObservation = webView.observe(\.url) { webView, _ in
            Task { @MainActor in
                guard !context.coordinator.hasDetectedLogin else { return }
                guard let url = webView.url?.absoluteString.lowercased() else { return }
                let homePaths = ["/d2l/home", "/d2l/le/", "/d2l/lms/", "/d2l/lp/homepage", "/d2l/my"]
                let loginPaths = ["/d2l/login", "/d2l/lp/auth/login", "login.d2l"]
                let isHome = homePaths.contains { url.contains($0) }
                let isLogin = loginPaths.contains { url.contains($0) }
                if isHome && !isLogin {
                    context.coordinator.hasDetectedLogin = true
                    context.coordinator.cookieCheckTimer?.invalidate()
                    withAnimation(.easeInOut(duration: 0.3)) {
                        self.loginDetected = true
                    }
                    context.coordinator.extractAndSaveCookies(from: webView)
                }
            }
        }

        discoverAndLoad(in: webView, coordinator: context.coordinator)
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        if context.coordinator.lastRetryToken != retryToken {
            context.coordinator.lastRetryToken = retryToken
            context.coordinator.hasDetectedLogin = false
            context.coordinator.navigationCount = 0
            context.coordinator.jsDetectedLogin = false
            context.coordinator.fallbackAttempt = 0
            context.coordinator.isDiscovering = false
            context.coordinator.startCookiePolling(webView: uiView)
            discoverAndLoad(in: uiView, coordinator: context.coordinator)
        }
    }

    func cleanBaseURL() -> String {
        var cleanURL = institutionURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanURL.hasPrefix("https://") && !cleanURL.hasPrefix("http://") {
            cleanURL = "https://\(cleanURL)"
        }
        while cleanURL.hasSuffix("/") {
            cleanURL = String(cleanURL.dropLast())
        }
        if cleanURL.hasSuffix("/d2l/home") {
            cleanURL = String(cleanURL.dropLast(9))
        }
        if cleanURL.hasSuffix("/d2l/login") {
            cleanURL = String(cleanURL.dropLast(10))
        }
        if cleanURL.hasSuffix("/d2l/lp/auth/login/login.d2l") {
            cleanURL = String(cleanURL.dropLast(27))
        }
        if cleanURL.hasSuffix("/d2l") {
            cleanURL = String(cleanURL.dropLast(4))
        }
        return cleanURL
    }

    private func discoverAndLoad(in webView: WKWebView, coordinator: Coordinator) {
        let baseURL = cleanBaseURL()
        coordinator.isDiscovering = true
        coordinator.discoveryBaseURL = baseURL

        Task {
            let resolvedURL = await discoverBrightspaceServer(baseURL: baseURL)
            await MainActor.run {
                coordinator.isDiscovering = false
                if let resolved = resolvedURL, let url = URL(string: resolved) {
                    coordinator.resolvedBaseURL = resolved.replacingOccurrences(of: "/d2l/home", with: "").replacingOccurrences(of: "/d2l/login", with: "").replacingOccurrences(of: "/d2l/lp/auth/login/login.d2l", with: "")
                    while coordinator.resolvedBaseURL?.hasSuffix("/") == true {
                        coordinator.resolvedBaseURL = String(coordinator.resolvedBaseURL!.dropLast())
                    }
                    webView.load(URLRequest(url: url))
                } else {
                    if let url = URL(string: "\(baseURL)/d2l/home") {
                        coordinator.resolvedBaseURL = baseURL
                        webView.load(URLRequest(url: url))
                    }
                }
            }
        }
    }

    private func discoverBrightspaceServer(baseURL: String) async -> String? {
        let pathsToTry = [
            "/d2l/home",
            "/d2l/login",
            "/d2l/lp/auth/login/login.d2l",
            ""
        ]

        let noRedirectConfig = URLSessionConfiguration.default
        noRedirectConfig.timeoutIntervalForRequest = 10
        let noRedirectSession = URLSession(configuration: noRedirectConfig)

        for path in pathsToTry {
            let testURL = "\(baseURL)\(path)"
            guard let url = URL(string: testURL) else { continue }

            var request = URLRequest(url: url)
            request.timeoutInterval = 10
            request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")

            do {
                let (_, response) = try await noRedirectSession.data(for: request)
                if let httpResponse = response as? HTTPURLResponse {
                    let status = httpResponse.statusCode
                    if status >= 200 && status < 400 {
                        if status >= 300, let location = httpResponse.value(forHTTPHeaderField: "Location") {
                            if location.hasPrefix("http") {
                                return location
                            }
                            return "\(baseURL)\(location)"
                        }
                        return testURL
                    }
                    if status == 401 || status == 403 {
                        return testURL
                    }
                }
            } catch let error as URLError where error.code == .cannotFindHost || error.code == .dnsLookupFailed {
                continue
            } catch let error as URLError where error.code == .timedOut {
                continue
            } catch {
                let nsError = error as NSError
                if nsError.code == NSURLErrorServerCertificateUntrusted || nsError.code == NSURLErrorSecureConnectionFailed {
                    return testURL
                }
                continue
            }
        }

        let altPrefixes = ["https://brightspace.", "https://d2l.", "https://learn.", "https://lms."]
        let host = baseURL.replacingOccurrences(of: "https://", with: "").replacingOccurrences(of: "http://", with: "")
        let hostParts = host.components(separatedBy: ".")

        if hostParts.count >= 2 {
            let domain: String
            if hostParts.count == 2 {
                domain = host
            } else {
                domain = hostParts.dropFirst().joined(separator: ".")
            }

            for prefix in altPrefixes {
                let altURL = "\(prefix)\(domain)/d2l/home"
                if altURL == "\(baseURL)/d2l/home" { continue }
                guard let url = URL(string: altURL) else { continue }

                var request = URLRequest(url: url)
                request.timeoutInterval = 8
                request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")

                do {
                    let (_, response) = try await noRedirectSession.data(for: request)
                    if let httpResponse = response as? HTTPURLResponse {
                        let status = httpResponse.statusCode
                        if (status >= 200 && status < 400) || status == 401 || status == 403 {
                            return altURL
                        }
                    }
                } catch {
                    continue
                }
            }
        }

        return nil
    }

    class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        let parent: BSWebViewRepresentable
        var hasDetectedLogin = false
        var jsDetectedLogin = false
        var lastRetryToken: UUID?
        var progressObservation: NSKeyValueObservation?
        var titleObservation: NSKeyValueObservation?
        var urlObservation: NSKeyValueObservation?
        var navigationCount = 0
        var fallbackAttempt = 0
        var isDiscovering = false
        var discoveryBaseURL: String?
        var resolvedBaseURL: String?
        weak var webViewRef: WKWebView?
        var cookieCheckTimer: Timer?

        private let fallbackPaths = [
            "/d2l/login",
            "/d2l/lp/auth/login/login.d2l",
            ""
        ]

        init(parent: BSWebViewRepresentable) {
            self.parent = parent
        }

        deinit {
            progressObservation?.invalidate()
            titleObservation?.invalidate()
            urlObservation?.invalidate()
            cookieCheckTimer?.invalidate()
        }

        func startCookiePolling(webView: WKWebView) {
            cookieCheckTimer?.invalidate()
            cookieCheckTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self, weak webView] _ in
                guard let self, let webView else { return }
                Task { @MainActor in
                    guard !self.hasDetectedLogin else {
                        self.cookieCheckTimer?.invalidate()
                        return
                    }
                    let cookies = await webView.configuration.websiteDataStore.httpCookieStore.allCookies()
                    let hasD2LSession = cookies.contains { cookie in
                        let name = cookie.name.lowercased()
                        return name == "d2lsessionval" || name == "d2lsecuresessionval" || name == ".d2lauth"
                    }
                    if hasD2LSession {
                        if let url = webView.url?.absoluteString.lowercased() {
                            let loginPages = ["/d2l/login", "/d2l/lp/auth/login", "login.d2l"]
                            let isOnLoginPage = loginPages.contains { url.contains($0) }
                            if !isOnLoginPage {
                                self.hasDetectedLogin = true
                                self.cookieCheckTimer?.invalidate()
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    self.parent.loginDetected = true
                                }
                                self.extractAndSaveCookies(from: webView)
                            }
                        }
                    }
                }
            }
        }

        nonisolated func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "loginDetected" else { return }
            Task { @MainActor in
                guard !hasDetectedLogin else { return }
                jsDetectedLogin = true
                hasDetectedLogin = true
                withAnimation(.easeInOut(duration: 0.3)) {
                    parent.loginDetected = true
                }
                if let webView = message.webView {
                    extractAndSaveCookies(from: webView)
                }
            }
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
                navigationCount += 1

                guard !hasDetectedLogin else { return }
                guard let url = webView.url else { return }
                let urlString = url.absoluteString.lowercased()

                let loginPages = [
                    "/d2l/login", "/d2l/lp/auth/login", "login.d2l",
                    "saml", "saml2", "adfs", "shibboleth",
                    "cas/login", "idp/profile", "idp/authn",
                    "oauth2/authorize", "oauth2/v2.0/authorize",
                    "microsoftonline.com", "login.microsoftonline", "login.microsoft.com",
                    "accounts.google.com", "auth.google.com",
                    "okta.com/login", "okta.com/oauth2",
                    "pingfederate", "pingone",
                    "duo.com", "duosecurity.com",
                    "starrezhosting.com/auth",
                    "/wayf", "/discovery",
                    "auth0.com",
                    "login.windows.net",
                    "sts.windows.net",
                    "login.live.com",
                    "onelogin.com",
                    "keycloak",
                    "forgerock"
                ]
                let isOnLoginPage = loginPages.contains { urlString.contains($0) }

                let homePaths = [
                    "/d2l/home", "/d2l/le/", "/d2l/lms/", "/d2l/lp/",
                    "/d2l/ep/", "/d2l/my", "/d2l/lp/navbars/",
                    "/d2l/lp/ouhome/", "/d2l/minibar",
                    "/d2l/le/discovery", "/d2l/lp/homepage/",
                    "/d2l/le/content/", "/d2l/lp/profile/",
                    "/d2l/le/calendar", "/d2l/le/news/",
                    "/d2l/common/", "/d2l/lp/manageHomepage/",
                    "/d2l/le/lessons/", "/d2l/le/grades/"
                ]
                let isOnHome = homePaths.contains { urlString.contains($0) }

                let isLoggedIn = isOnHome || (urlString.contains("/d2l/") && !isOnLoginPage && navigationCount >= 2)

                if isLoggedIn {
                    hasDetectedLogin = true
                    cookieCheckTimer?.invalidate()
                    withAnimation(.easeInOut(duration: 0.3)) {
                        parent.loginDetected = true
                    }
                    extractAndSaveCookies(from: webView)
                    return
                }

                let cookies = await webView.configuration.websiteDataStore.httpCookieStore.allCookies()
                let hasD2LSession = cookies.contains { cookie in
                    let name = cookie.name.lowercased()
                    return name == "d2lsessionval" || name == "d2lsecuresessionval" || name == ".d2lauth"
                }
                if hasD2LSession && !isOnLoginPage && urlString.contains("/d2l") {
                    hasDetectedLogin = true
                    cookieCheckTimer?.invalidate()
                    withAnimation(.easeInOut(duration: 0.3)) {
                        parent.loginDetected = true
                    }
                    extractAndSaveCookies(from: webView)
                }
            }
        }

        func extractAndSaveCookies(from webView: WKWebView) {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1.5))

                let wkCookies = await webView.configuration.websiteDataStore.httpCookieStore.allCookies()
                for cookie in wkCookies {
                    HTTPCookieStorage.shared.setCookie(cookie)
                }

                try? await Task.sleep(for: .seconds(1.0))

                let secondPass = await webView.configuration.websiteDataStore.httpCookieStore.allCookies()
                for cookie in secondPass {
                    HTTPCookieStorage.shared.setCookie(cookie)
                }

                let allCookies = HTTPCookieStorage.shared.cookies ?? []
                var merged: [String: HTTPCookie] = [:]
                for c in allCookies { merged[c.name + c.domain] = c }
                for c in wkCookies { merged[c.name + c.domain] = c }
                for c in secondPass { merged[c.name + c.domain] = c }
                self.parent.onLoginSuccess(Array(merged.values))
            }
        }

        nonisolated func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            Task { @MainActor in
                let nsError = error as NSError
                guard nsError.code != NSURLErrorCancelled else { return }

                let isHostError = nsError.code == NSURLErrorCannotFindHost ||
                    nsError.code == NSURLErrorDNSLookupFailed ||
                    nsError.code == NSURLErrorTimedOut ||
                    nsError.code == NSURLErrorCannotConnectToHost ||
                    nsError.code == NSURLErrorNetworkConnectionLost

                if isHostError && fallbackAttempt < fallbackPaths.count {
                    let baseURL = resolvedBaseURL ?? discoveryBaseURL ?? parent.cleanBaseURL()
                    let fallbackPath = fallbackPaths[fallbackAttempt]
                    fallbackAttempt += 1

                    let fallbackURLString = "\(baseURL)\(fallbackPath)"
                    if let fallbackURL = URL(string: fallbackURLString) {
                        webView.load(URLRequest(url: fallbackURL))
                        return
                    }
                }

                parent.isLoading = false

                switch nsError.code {
                case NSURLErrorNotConnectedToInternet:
                    parent.errorMessage = "No internet connection. Check your connection and try again."
                case NSURLErrorCannotFindHost, NSURLErrorDNSLookupFailed:
                    parent.errorMessage = "Could not find this Brightspace server. Double-check your institution URL — it should look like \"myschool.brightspace.com\".\n\nTip: Try searching for your school name instead of typing the URL manually."
                case NSURLErrorTimedOut:
                    parent.errorMessage = "Connection timed out. The server may be slow or temporarily unavailable. Try again in a moment."
                case NSURLErrorServerCertificateUntrusted, NSURLErrorSecureConnectionFailed:
                    parent.errorMessage = "Secure connection failed. Your school's server certificate could not be verified. Try using your school's VPN if available."
                case NSURLErrorNetworkConnectionLost:
                    parent.errorMessage = "Connection was lost. Please check your network and try again."
                case NSURLErrorCannotConnectToHost:
                    parent.errorMessage = "Cannot reach the Brightspace server. The server may be down for maintenance. Try again later."
                default:
                    parent.errorMessage = "Could not connect to Brightspace. Please verify the URL and try again.\n\nError: \(nsError.localizedDescription)"
                }
            }
        }

        nonisolated func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            Task { @MainActor in
                let nsError = error as NSError
                guard nsError.code != NSURLErrorCancelled else { return }
                parent.isLoading = false
            }
        }

        nonisolated func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            if let url = navigationAction.request.url {
                let scheme = url.scheme?.lowercased() ?? ""
                if scheme != "https" && scheme != "http" && scheme != "about" && scheme != "blob" && scheme != "data" && scheme != "javascript" {
                    return .cancel
                }
            }
            return .allow
        }

        nonisolated func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse) async -> WKNavigationResponsePolicy {
            if let httpResponse = navigationResponse.response as? HTTPURLResponse {
                let url = httpResponse.url?.absoluteString.lowercased() ?? ""
                if httpResponse.statusCode >= 200 && httpResponse.statusCode < 400 {
                    let d2lApiPaths = ["/d2l/api/", "/d2l/lp/", "/d2l/le/", "/d2l/common/"]
                    if d2lApiPaths.contains(where: { url.contains($0) }) {
                        Task { @MainActor in
                            if !hasDetectedLogin {
                                hasDetectedLogin = true
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    parent.loginDetected = true
                                }
                                extractAndSaveCookies(from: webView)
                            }
                        }
                    }
                }
            }
            return .allow
        }

        nonisolated func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) {
            if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
               let trust = challenge.protectionSpace.serverTrust {
                return (.useCredential, URLCredential(trust: trust))
            }
            return (.performDefaultHandling, nil)
        }

        nonisolated func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil || navigationAction.targetFrame?.isMainFrame == false {
                webView.load(navigationAction.request)
            }
            return nil
        }
    }
}
