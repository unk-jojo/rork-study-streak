import SwiftUI
import AuthenticationServices
import GoogleSignInSwift

struct AuthenticationView: View {
    @Bindable var viewModel: AuthenticationViewModel
    @State private var showForgotPassword: Bool = false
    @State private var forgotPasswordEmail: String = ""
    @State private var showForgotPasswordConfirmation: Bool = false
    @State private var activeField: AuthField? = nil
    @State private var appeared: Bool = false
    @State private var pulseIcon: Bool = false
    @State private var shakePassword: Bool = false
    @State private var selectedMode: Int = 0
    @FocusState private var focusedField: AuthField?

    private enum AuthField: Hashable {
        case name, email, password, confirm
    }

    var body: some View {
        ZStack {
            background

            ScrollView {
                VStack(spacing: 0) {
                    Spacer().frame(height: 52)

                    brandHero
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 16)

                    Spacer().frame(height: 32)

                    modeToggle
                        .padding(.horizontal, 24)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 12)

                    Spacer().frame(height: 28)

                    socialSignInSection
                        .padding(.horizontal, 24)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 18)

                    Spacer().frame(height: 20)

                    dividerRow
                        .padding(.horizontal, 24)
                        .opacity(appeared ? 1 : 0)

                    Spacer().frame(height: 20)

                    emailFormCard
                        .padding(.horizontal, 24)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 22)

                    Spacer().frame(height: 14)

                    inlineError
                        .padding(.horizontal, 24)

                    studentBadge
                        .padding(.horizontal, 24)
                        .opacity(appeared ? 1 : 0)

                    Spacer().frame(height: 4)

                    termsFooter
                        .opacity(appeared ? 1 : 0)

                    Spacer().frame(height: 50)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollIndicators(.hidden)
        }
        .alert("Reset Password", isPresented: $showForgotPassword) {
            TextField("Email address", text: $forgotPasswordEmail)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
            Button("Send Reset") {
                showForgotPasswordConfirmation = true
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Enter your student email to receive password reset instructions.")
        }
        .alert("Check Your Email", isPresented: $showForgotPasswordConfirmation) {
            Button("OK") { forgotPasswordEmail = "" }
        } message: {
            Text("If an account exists with that email, you'll receive reset instructions shortly.")
        }
        .onAppear {
            selectedMode = viewModel.isSignUp ? 1 : 0
            withAnimation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.05)) {
                appeared = true
            }
            withAnimation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) {
                pulseIcon = true
            }
            viewModel.restoreGoogleSignIn()
            if viewModel.isLockedOut {
                viewModel.startLockoutCountdown()
            }
        }
        .onChange(of: focusedField) { _, newValue in
            withAnimation(.snappy(duration: 0.25)) {
                activeField = newValue
            }
        }
        .onChange(of: selectedMode) { _, newValue in
            let wantSignUp = newValue == 1
            if viewModel.isSignUp != wantSignUp {
                focusedField = nil
                withAnimation(.snappy(duration: 0.35)) {
                    viewModel.toggleMode()
                    activeField = nil
                }
            }
        }
    }

    private var background: some View {
        ZStack {
            Color(.systemBackground)

            MeshGradient(width: 3, height: 3, points: [
                [0.0, 0.0], [0.5, 0.0], [1.0, 0.0],
                [0.0, 0.5], [0.5, 0.5], [1.0, 0.5],
                [0.0, 1.0], [0.5, 1.0], [1.0, 1.0]
            ], colors: [
                .orange.opacity(0.08), .clear, .red.opacity(0.04),
                .clear, .orange.opacity(0.05), .clear,
                .red.opacity(0.03), .clear, .orange.opacity(0.06)
            ])
        }
        .ignoresSafeArea()
    }

    private var brandHero: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.orange.opacity(0.18), .orange.opacity(0.03)],
                            center: .center,
                            startRadius: 8,
                            endRadius: 54
                        )
                    )
                    .frame(width: 100, height: 100)
                    .scaleEffect(pulseIcon ? 1.1 : 1.0)

                Image(systemName: "flame.fill")
                    .font(.system(size: 46, weight: .medium))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.orange, .red.opacity(0.85)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: .orange.opacity(0.35), radius: 14, y: 4)
                    .symbolEffect(.bounce, options: .nonRepeating, value: appeared)
            }

            VStack(spacing: 8) {
                Text("StudyStreak")
                    .font(.system(size: 36, weight: .bold, design: .default))
                    .foregroundStyle(.primary)

                Text("Your study companion")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var modeToggle: some View {
        HStack(spacing: 0) {
            modeButton(title: "Sign In", index: 0)
            modeButton(title: "Create Account", index: 1)
        }
        .padding(3)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .sensoryFeedback(.selection, trigger: selectedMode)
    }

    private func modeButton(title: String, index: Int) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.3)) {
                selectedMode = index
            }
        } label: {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(selectedMode == index ? .white : .secondary)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(
                    selectedMode == index ?
                    AnyShapeStyle(
                        LinearGradient(
                            colors: [.orange, .orange.opacity(0.88)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    ) :
                    AnyShapeStyle(Color.clear)
                )
                .clipShape(.rect(cornerRadius: 11))
        }
    }

    private var socialSignInSection: some View {
        VStack(spacing: 10) {
            SignInWithAppleButton(
                viewModel.isSignUp ? .signUp : .signIn,
                onRequest: { request in
                    request.requestedScopes = [.fullName, .email]
                },
                onCompletion: { result in
                    viewModel.handleAppleSignIn(result)
                }
            )
            .signInWithAppleButtonStyle(.black)
            .frame(height: 50)
            .clipShape(.rect(cornerRadius: 14))
            .shadow(color: .black.opacity(0.1), radius: 4, y: 2)

            Button {
                viewModel.signInWithGoogle()
            } label: {
                HStack(spacing: 10) {
                    if viewModel.isGoogleLoading {
                        ProgressView()
                            .controlSize(.small)
                            .tint(.primary)
                    } else {
                        GoogleLogoView()
                            .frame(width: 18, height: 18)
                    }
                    Text(viewModel.isSignUp ? "Sign up with Google" : "Continue with Google")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.primary)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 14))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color(.separator).opacity(0.3), lineWidth: 0.5)
                )
            }
            .disabled(viewModel.isGoogleLoading)
            .sensoryFeedback(.impact(flexibility: .soft), trigger: viewModel.isGoogleLoading)
        }
    }

    private var dividerRow: some View {
        HStack(spacing: 14) {
            Rectangle()
                .fill(Color(.separator).opacity(0.2))
                .frame(height: 0.5)
            Text("or")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.quaternary)
                .fixedSize()
            Rectangle()
                .fill(Color(.separator).opacity(0.2))
                .frame(height: 0.5)
        }
    }

    private var emailFormCard: some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                if viewModel.isSignUp {
                    StyledTextField(
                        icon: "person.fill",
                        placeholder: "Full Name",
                        text: $viewModel.displayName,
                        isFocused: activeField == .name
                    )
                    .focused($focusedField, equals: .name)
                    .textContentType(.name)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .email }
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                VStack(alignment: .leading, spacing: 5) {
                    StyledTextField(
                        icon: "envelope.fill",
                        placeholder: "Student Email",
                        text: $viewModel.email,
                        keyboardType: .emailAddress,
                        autocapitalization: .never,
                        isFocused: activeField == .email
                    )
                    .focused($focusedField, equals: .email)
                    .textContentType(.emailAddress)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .password }

                    if viewModel.showEmailWarning {
                        ValidationLabel(
                            icon: "exclamationmark.circle.fill",
                            text: "Enter a valid email address",
                            style: .error
                        )
                    }

                    if viewModel.showStudentEmailWarning {
                        ValidationLabel(
                            icon: "info.circle.fill",
                            text: "Tip: Use your school email for full access",
                            style: .info
                        )
                    }
                }
                .animation(.snappy(duration: 0.25), value: viewModel.showEmailWarning)
                .animation(.snappy(duration: 0.25), value: viewModel.showStudentEmailWarning)

                VStack(alignment: .leading, spacing: 0) {
                    StyledSecureField(
                        icon: "lock.fill",
                        placeholder: "Password",
                        text: $viewModel.password,
                        isFocused: activeField == .password
                    )
                    .focused($focusedField, equals: .password)
                    .textContentType(viewModel.isSignUp ? .newPassword : .password)
                    .submitLabel(viewModel.isSignUp ? .next : .go)
                    .onSubmit {
                        if viewModel.isSignUp {
                            focusedField = .confirm
                        } else {
                            viewModel.signInWithEmail()
                        }
                    }
                    .modifier(ShakeEffect(shakes: shakePassword ? 2 : 0))

                    if !viewModel.isSignUp {
                        HStack {
                            Spacer()
                            Button {
                                showForgotPassword = true
                            } label: {
                                Text("Forgot password?")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.orange)
                            }
                        }
                        .padding(.top, 6)
                        .padding(.trailing, 2)
                    }
                }

                if viewModel.isSignUp {
                    passwordStrengthSection
                        .transition(.opacity.combined(with: .move(edge: .top)))

                    StyledSecureField(
                        icon: "lock.rotation",
                        placeholder: "Confirm Password",
                        text: $viewModel.confirmPassword,
                        isFocused: activeField == .confirm
                    )
                    .focused($focusedField, equals: .confirm)
                    .textContentType(.newPassword)
                    .submitLabel(.go)
                    .onSubmit { viewModel.signInWithEmail() }
                    .transition(.move(edge: .top).combined(with: .opacity))

                    if !viewModel.confirmPassword.isEmpty {
                        HStack(spacing: 5) {
                            Image(systemName: viewModel.passwordsMatch ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .font(.system(size: 11))
                            Text(viewModel.passwordsMatch ? "Passwords match" : "Passwords don't match")
                                .font(.caption2.weight(.medium))
                        }
                        .foregroundStyle(viewModel.passwordsMatch ? .green : .red.opacity(0.8))
                        .padding(.leading, 4)
                        .transition(.opacity)
                    }
                }
            }
            .animation(.snappy(duration: 0.35), value: viewModel.isSignUp)

            if viewModel.isLockedOut {
                lockoutBanner
                    .padding(.top, 14)
            }

            submitButton
                .padding(.top, 16)

            if !viewModel.isSignUp && viewModel.authService.failedAttemptCount > 0 && !viewModel.isLockedOut {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 10))
                    Text("\(viewModel.authService.remainingLoginAttempts) attempts remaining")
                        .font(.caption2.weight(.medium))
                }
                .foregroundStyle(.orange)
                .padding(.top, 10)
                .transition(.opacity)
            }
        }
    }

    private var passwordStrengthSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(strengthBarColor(index: index))
                        .frame(height: 3)
                }
            }

            if !viewModel.password.isEmpty {
                HStack(spacing: 4) {
                    Image(systemName: strengthIcon)
                        .font(.system(size: 10, weight: .semibold))
                    Text(viewModel.passwordStrength.label)
                        .font(.caption2.weight(.semibold))
                }
                .foregroundStyle(viewModel.passwordStrength.color)
                .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .leading)))

                let requirements = viewModel.passwordRequirements
                FlowLayout(spacing: 5) {
                    ForEach(requirements) { req in
                        HStack(spacing: 3) {
                            Image(systemName: req.isMet ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 8))
                            Text(req.label)
                                .font(.system(size: 10, weight: .medium))
                        }
                        .foregroundStyle(req.isMet ? .green : .secondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(req.isMet ? Color.green.opacity(0.08) : Color(.quaternarySystemFill))
                        )
                    }
                }
                .animation(.snappy, value: viewModel.password)
            }
        }
    }

    private func strengthBarColor(index: Int) -> Color {
        switch viewModel.passwordStrength {
        case .empty: return Color(.quaternarySystemFill)
        case .weak: return index == 0 ? .red : Color(.quaternarySystemFill)
        case .medium: return index <= 1 ? .orange : Color(.quaternarySystemFill)
        case .strong: return .green
        }
    }

    private var strengthIcon: String {
        switch viewModel.passwordStrength {
        case .empty: return "circle"
        case .weak: return "exclamationmark.triangle.fill"
        case .medium: return "shield.lefthalf.filled"
        case .strong: return "checkmark.shield.fill"
        }
    }

    private var submitButton: some View {
        Button {
            focusedField = nil
            if viewModel.canSubmit {
                viewModel.signInWithEmail()
            } else if viewModel.isSignUp && viewModel.passwordStrength == .weak && !viewModel.password.isEmpty {
                withAnimation(.default) {
                    shakePassword.toggle()
                }
            }
        } label: {
            HStack(spacing: 8) {
                if viewModel.isLoading {
                    ProgressView()
                        .tint(.white)
                        .controlSize(.small)
                }
                Text(viewModel.isSignUp ? "Create Account" : "Sign In")
                    .font(.system(size: 17, weight: .semibold))

                if !viewModel.isLoading {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 14, weight: .bold))
                        .contentTransition(.symbolEffect(.replace))
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .foregroundStyle(.white)
            .background {
                if viewModel.isLockedOut {
                    RoundedRectangle(cornerRadius: 14).fill(Color.gray)
                } else if viewModel.canSubmit || !viewModel.isSignUp {
                    RoundedRectangle(cornerRadius: 14).fill(
                        LinearGradient(
                            colors: [.orange, .orange.opacity(0.85)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                } else {
                    RoundedRectangle(cornerRadius: 14).fill(Color.orange.opacity(0.3))
                }
            }
            .clipShape(.rect(cornerRadius: 14))
            .shadow(color: viewModel.canSubmit ? .orange.opacity(0.25) : .clear, radius: 8, y: 4)
        }
        .disabled(viewModel.isAnyLoading || viewModel.isLockedOut)
        .sensoryFeedback(.impact(weight: .medium), trigger: viewModel.isLoading)
        .animation(.snappy(duration: 0.2), value: viewModel.canSubmit)
    }

    private var lockoutBanner: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.red.opacity(0.1))
                    .frame(width: 38, height: 38)
                Image(systemName: "lock.trianglebadge.exclamationmark.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(.red)
                    .symbolEffect(.pulse, isActive: true)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Account Temporarily Locked")
                    .font(.caption.bold())
                if viewModel.lockoutSecondsRemaining > 0 {
                    Text("Try again in \(viewModel.lockoutTimeFormatted)")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                } else {
                    Text("Too many failed attempts")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()
        }
        .padding(12)
        .background(Color.red.opacity(0.06))
        .clipShape(.rect(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.red.opacity(0.12), lineWidth: 0.5)
        )
        .transition(.opacity.combined(with: .scale(scale: 0.96)))
    }

    @ViewBuilder
    private var inlineError: some View {
        if viewModel.showInlineError, let message = viewModel.errorMessage {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(.red)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Oops")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.red)
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    viewModel.dismissError()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(12)
            .background(Color.red.opacity(0.06))
            .clipShape(.rect(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.red.opacity(0.1), lineWidth: 0.5)
            )
            .transition(.move(edge: .top).combined(with: .opacity))
            .padding(.bottom, 6)
        }
    }

    private var studentBadge: some View {
        HStack(spacing: 10) {
            Image(systemName: "graduationcap.fill")
                .font(.system(size: 13))
                .foregroundStyle(.orange)
            Text("Works with school, college & personal emails")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 38)
    }

    private var termsFooter: some View {
        Text("By continuing, you agree to our Terms of Service and Privacy Policy")
            .font(.caption2)
            .foregroundStyle(.quaternary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 40)
    }
}

private struct ValidationLabel: View {
    let icon: String
    let text: String
    let style: ValidationStyle

    enum ValidationStyle {
        case error, warning, success, info

        var color: Color {
            switch self {
            case .error: return .red.opacity(0.8)
            case .warning: return .orange
            case .success: return .green
            case .info: return .blue.opacity(0.7)
            }
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10))
            Text(text)
                .font(.caption2.weight(.medium))
        }
        .foregroundStyle(style.color)
        .padding(.leading, 4)
        .transition(.opacity.combined(with: .move(edge: .top)))
    }
}

private struct StyledTextField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default
    var autocapitalization: TextInputAutocapitalization = .sentences
    var isFocused: Bool = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(isFocused ? .orange : .secondary)
                .frame(width: 20)
                .contentTransition(.symbolEffect(.replace))

            TextField(placeholder, text: $text)
                .keyboardType(keyboardType)
                .textInputAutocapitalization(autocapitalization)
                .autocorrectionDisabled()
                .font(.system(size: 16))

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.tertiary)
                }
                .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 50)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(
                    isFocused ? Color.orange.opacity(0.5) : Color(.separator).opacity(0.12),
                    lineWidth: isFocused ? 1.5 : 0.5
                )
        )
        .animation(.easeInOut(duration: 0.2), value: isFocused)
        .animation(.snappy, value: text.isEmpty)
    }
}

private struct StyledSecureField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var isFocused: Bool = false
    @State private var isRevealed: Bool = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(isFocused ? .orange : .secondary)
                .frame(width: 20)
                .contentTransition(.symbolEffect(.replace))

            ZStack(alignment: .leading) {
                if isRevealed {
                    TextField(placeholder, text: $text)
                        .font(.system(size: 16))
                } else {
                    SecureField(placeholder, text: $text)
                        .font(.system(size: 16))
                }
            }
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()

            Button {
                isRevealed.toggle()
            } label: {
                Image(systemName: isRevealed ? "eye.slash.fill" : "eye.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(.tertiary)
                    .contentTransition(.symbolEffect(.replace))
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 50)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(
                    isFocused ? Color.orange.opacity(0.5) : Color(.separator).opacity(0.12),
                    lineWidth: isFocused ? 1.5 : 0.5
                )
        )
        .animation(.easeInOut(duration: 0.2), value: isFocused)
    }
}

private struct GoogleLogoView: View {
    private let googleBlue = Color(red: 0.259, green: 0.522, blue: 0.957)
    private let googleRed = Color(red: 0.918, green: 0.263, blue: 0.208)
    private let googleYellow = Color(red: 0.976, green: 0.733, blue: 0.020)
    private let googleGreen = Color(red: 0.204, green: 0.659, blue: 0.325)

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            let strokeW = s * 0.22
            let r = (s - strokeW) / 2
            let center = CGPoint(x: s / 2, y: s / 2)

            Canvas { ctx, _ in
                let bluePath = Path { p in
                    p.addArc(center: center, radius: r, startAngle: .degrees(-45), endAngle: .degrees(10), clockwise: false)
                }
                ctx.stroke(bluePath, with: .color(googleBlue), style: StrokeStyle(lineWidth: strokeW, lineCap: .butt))

                let greenPath = Path { p in
                    p.addArc(center: center, radius: r, startAngle: .degrees(10), endAngle: .degrees(120), clockwise: false)
                }
                ctx.stroke(greenPath, with: .color(googleGreen), style: StrokeStyle(lineWidth: strokeW, lineCap: .butt))

                let yellowPath = Path { p in
                    p.addArc(center: center, radius: r, startAngle: .degrees(120), endAngle: .degrees(215), clockwise: false)
                }
                ctx.stroke(yellowPath, with: .color(googleYellow), style: StrokeStyle(lineWidth: strokeW, lineCap: .butt))

                let redPath = Path { p in
                    p.addArc(center: center, radius: r, startAngle: .degrees(215), endAngle: .degrees(315), clockwise: false)
                }
                ctx.stroke(redPath, with: .color(googleRed), style: StrokeStyle(lineWidth: strokeW, lineCap: .butt))

                let barRect = CGRect(
                    x: center.x - strokeW * 0.1,
                    y: center.y - strokeW / 2,
                    width: r + strokeW / 2 + strokeW * 0.1,
                    height: strokeW
                )
                ctx.fill(Path(barRect), with: .color(googleBlue))
            }
            .frame(width: s, height: s)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

private struct ShakeEffect: GeometryEffect {
    var shakes: CGFloat

    var animatableData: CGFloat {
        get { shakes }
        set { shakes = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: sin(shakes * .pi * 2) * 8, y: 0))
    }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth && currentX > 0 {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }
            lineHeight = max(lineHeight, size.height)
            currentX += size.width + spacing
        }

        return CGSize(width: maxWidth, height: currentY + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var currentX: CGFloat = bounds.minX
        var currentY: CGFloat = bounds.minY
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > bounds.maxX && currentX > bounds.minX {
                currentX = bounds.minX
                currentY += lineHeight + spacing
                lineHeight = 0
            }
            subview.place(at: CGPoint(x: currentX, y: currentY), proposal: .unspecified)
            lineHeight = max(lineHeight, size.height)
            currentX += size.width + spacing
        }
    }
}
