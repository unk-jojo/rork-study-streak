import SwiftUI

struct EmailVerificationView: View {
    @Bindable var viewModel: AuthenticationViewModel
    @FocusState private var focusedIndex: Int?
    @State private var shakeCode: Bool = false

    private let codeLength = 6

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.top, 16)

            Spacer().frame(height: 32)

            emailBadge

            Spacer().frame(height: 28)

            codeInputSection

            Spacer().frame(height: 12)

            errorLabel

            Spacer().frame(height: 24)

            verifyButton

            Spacer().frame(height: 16)

            resendSection

            Spacer().frame(height: 24)

            backButton
        }
        .padding(.horizontal, 24)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                focusedIndex = 0
            }
        }
    }

    private var header: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.orange.opacity(0.15), .orange.opacity(0.02)],
                            center: .center,
                            startRadius: 4,
                            endRadius: 44
                        )
                    )
                    .frame(width: 80, height: 80)

                Image(systemName: "envelope.badge.shield.half.filled.fill")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.orange, .red.opacity(0.8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .symbolEffect(.pulse, isActive: viewModel.isVerifying)
            }

            VStack(spacing: 6) {
                Text(viewModel.isLoginVerification ? "Verify Your Identity" : "Verify Your Email")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.primary)

                Text(viewModel.isLoginVerification
                     ? "Enter the 6-digit code to complete sign in"
                     : "Enter the 6-digit code sent to your email")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var emailBadge: some View {
        HStack(spacing: 8) {
            Image(systemName: "envelope.fill")
                .font(.system(size: 12))
                .foregroundStyle(.orange)
            Text(viewModel.email)
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.08))
        .clipShape(Capsule())
    }

    private var codeInputSection: some View {
        HStack(spacing: 8) {
            ForEach(0..<codeLength, id: \.self) { index in
                SingleDigitField(
                    text: $viewModel.verificationCode[index],
                    isFocused: focusedIndex == index,
                    hasError: viewModel.verificationError != nil
                )
                .focused($focusedIndex, equals: index)
                .onChange(of: viewModel.verificationCode[index]) { _, newValue in
                    handleDigitChange(at: index, newValue: newValue)
                }
                .onKeyPress(.delete) {
                    handleDelete(at: index)
                    return .handled
                }

                if index == 2 {
                    Text("–")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(.quaternary)
                }
            }
        }
        .modifier(ShakeModifier(shakes: shakeCode ? 2 : 0))
    }

    @ViewBuilder
    private var errorLabel: some View {
        if let error = viewModel.verificationError {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.system(size: 12))
                Text(error)
                    .font(.caption.weight(.medium))
            }
            .foregroundStyle(.red)
            .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }

    private var verifyButton: some View {
        Button {
            let code = viewModel.verificationCode.joined()
            if code.count == codeLength {
                viewModel.submitVerificationCode()
            } else {
                withAnimation(.default) { shakeCode.toggle() }
            }
        } label: {
            HStack(spacing: 8) {
                if viewModel.isVerifying {
                    ProgressView()
                        .tint(.white)
                        .controlSize(.small)
                }
                Text(viewModel.isLoginVerification ? "Verify & Sign In" : "Verify & Create Account")
                    .font(.system(size: 17, weight: .semibold))
                if !viewModel.isVerifying {
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 14, weight: .bold))
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .foregroundStyle(.white)
            .background(
                RoundedRectangle(cornerRadius: 14).fill(
                    LinearGradient(
                        colors: [.orange, .orange.opacity(0.85)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            )
            .clipShape(.rect(cornerRadius: 14))
            .shadow(color: .orange.opacity(0.25), radius: 8, y: 4)
        }
        .disabled(viewModel.isVerifying)
        .sensoryFeedback(.impact(weight: .medium), trigger: viewModel.isVerifying)
    }

    private var resendSection: some View {
        HStack(spacing: 4) {
            if viewModel.canResend {
                Text("Didn't receive the code?")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button {
                    viewModel.resendVerificationCode()
                } label: {
                    Text("Resend Code")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)
                }
                .sensoryFeedback(.impact(flexibility: .soft), trigger: viewModel.canResend)
            } else {
                Text("Resend code in")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("\(viewModel.resendCountdown)s")
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(.orange)
                    .contentTransition(.numericText())
            }
        }
        .animation(.snappy, value: viewModel.canResend)
    }

    private var backButton: some View {
        Button {
            viewModel.dismissVerification()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 12, weight: .semibold))
                Text(viewModel.isLoginVerification ? "Back to Sign In" : "Back to Sign Up")
                    .font(.subheadline.weight(.medium))
            }
            .foregroundStyle(.secondary)
        }
    }

    private func handleDigitChange(at index: Int, newValue: String) {
        let filtered = newValue.filter { $0.isNumber }

        if filtered.count > 1 {
            let digits = Array(filtered)
            for (i, digit) in digits.enumerated() {
                let targetIndex = index + i
                if targetIndex < codeLength {
                    viewModel.verificationCode[targetIndex] = String(digit)
                }
            }
            let nextIndex = min(index + digits.count, codeLength - 1)
            focusedIndex = nextIndex
            return
        }

        if filtered != newValue {
            viewModel.verificationCode[index] = filtered
        }

        if !filtered.isEmpty && index < codeLength - 1 {
            focusedIndex = index + 1
        }

        if viewModel.verificationCode.joined().count == codeLength {
            viewModel.verificationError = nil
        }
    }

    private func handleDelete(at index: Int) {
        if viewModel.verificationCode[index].isEmpty && index > 0 {
            focusedIndex = index - 1
            viewModel.verificationCode[index - 1] = ""
        } else {
            viewModel.verificationCode[index] = ""
        }
    }
}

private struct SingleDigitField: View {
    @Binding var text: String
    let isFocused: Bool
    let hasError: Bool

    var body: some View {
        TextField("", text: $text)
            .keyboardType(.numberPad)
            .textContentType(.oneTimeCode)
            .multilineTextAlignment(.center)
            .font(.system(size: 24, weight: .bold, design: .rounded))
            .frame(width: 46, height: 56)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        hasError ? Color.red.opacity(0.5) :
                        isFocused ? Color.orange.opacity(0.6) :
                        !text.isEmpty ? Color.orange.opacity(0.2) :
                        Color(.separator).opacity(0.15),
                        lineWidth: isFocused ? 2 : 1
                    )
            )
            .scaleEffect(isFocused ? 1.05 : 1.0)
            .animation(.snappy(duration: 0.2), value: isFocused)
    }
}

private struct ShakeModifier: GeometryEffect {
    var shakes: CGFloat

    var animatableData: CGFloat {
        get { shakes }
        set { shakes = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: sin(shakes * .pi * 2) * 8, y: 0))
    }
}
