import GrabberKit
import SwiftUI

struct OnboardingView: View {
    static let youtubeCheckTitle = "YouTube check"
    @Bindable var installer: OnboardingInstaller
    let onContinue: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().overlay(theme.palette.hair)
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s5) {
                    intro
                    VStack(spacing: 0) {
                        ForEach(OnboardingStepID.allCases, id: \.self) { step in
                            row(step)
                            Divider().overlay(theme.palette.hair)
                        }
                    }
                    continueRow
                }
                .frame(maxWidth: 560, alignment: .leading)
                .padding(.vertical, Spacing.s7)
                .frame(maxWidth: .infinity)
            }
        }
        .background(theme.palette.ground.ignoresSafeArea())
        .task { await installer.check() }
    }

    private var header: some View {
        HStack(spacing: Spacing.s3) {
            MotifView(isActive: true, size: 20)
            Text("MediaGrabber")
                .textRole(.brand)
                .foregroundStyle(theme.palette.text)
            Spacer()
        }
        .padding(.horizontal, Spacing.s5)
        .padding(.vertical, Spacing.s3)
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text("FIRST RUN")
                .textRole(.kicker)
                .foregroundStyle(theme.palette.accentInk)
            Text("Let\u{2019}s get you set up.")
                .textRole(.onboardingHeadline)
                .foregroundStyle(theme.palette.headline)
            Text("The downloader is included. One short check confirms it can reach a known video.")
                .textRole(.body)
                .foregroundStyle(theme.palette.dim)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var continueRow: some View {
        HStack(spacing: Spacing.s3) {
            primaryButton("Continue", enabled: installer.canProceedToHome, action: onContinue)
            if !installer.canProceedToHome {
                Text("Continue unlocks once the check passes.")
                    .textRole(.small)
                    .foregroundStyle(theme.palette.faint)
            }
        }
    }

    @ViewBuilder
    private func row(_ step: OnboardingStepID) -> some View {
        let state = installer.steps[step] ?? .pending
        HStack(alignment: .top, spacing: Spacing.s4) {
            icon(for: state, index: OnboardingStepID.allCases.firstIndex(of: step) ?? 0)
                .frame(width: 28, height: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.s2) {
                Text(title(for: step))
                    .textRole(.bodyStrong)
                    .foregroundStyle(theme.palette.text)
                    .accessibilityLabel("\(title(for: step)), \(spokenState(state))")
                Text(summary(for: step, state: state))
                    .textRole(.body)
                    .foregroundStyle(theme.palette.dim)
                    .fixedSize(horizontal: false, vertical: true)
                actions(for: step, state: state)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, Spacing.s4)
    }

    @ViewBuilder
    private func icon(for state: OnboardingStepState, index: Int) -> some View {
        switch state {
        case .done, .skipped:
            Circle().fill(theme.palette.accent)
                .overlay(
                    Icon(kind: .check, size: 12)
                        .foregroundStyle(theme.palette.onAccent)
                )
        case .running:
            ProgressView().controlSize(.small).tint(theme.palette.accent)
        case .failed:
            Circle().stroke(theme.palette.dangerInk, lineWidth: 1.5)
                .overlay(
                    Icon(kind: .alert, size: 12)
                        .foregroundStyle(theme.palette.dangerInk)
                )
        case .pending:
            Circle().stroke(theme.palette.stroke, lineWidth: 1.5)
                .overlay(
                    Text("\(index + 1)")
                        .textRole(.data)
                        .foregroundStyle(theme.palette.dim)
                )
        }
    }

    @ViewBuilder
    private func actions(for step: OnboardingStepID, state: OnboardingStepState) -> some View {
        switch (step, state) {
        case (.botCheckShield, .pending):
            primaryButton("Set up", enabled: installer.canProceedToHome) {
                Task { await installer.installShieldOnly() }
            }
            .screenshotHook("onboarding.setUpShield") { await installer.installShieldOnly() }
        case (_, .failed):
            Button("Try again") { Task { await retry(step) } }
                .appButton(.text, height: .compact)
        default:
            EmptyView()
        }
    }

    private func retry(_ step: OnboardingStepID) async {
        switch step {
        case .botCheckShield:
            await installer.installShieldOnly()
        case .testRun:
            await installer.check()
        }
    }

    private func primaryButton(_ title: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .appButton(.main, height: .large)
            .disabled(!enabled)
    }

    private func spokenState(_ state: OnboardingStepState) -> String {
        switch state {
        case .done: "done"
        case .skipped: "already set up"
        case .running: "in progress"
        case .failed: "needs attention"
        case .pending: "not started"
        }
    }

    private func title(for step: OnboardingStepID) -> String {
        switch step {
        case .botCheckShield: Self.youtubeCheckTitle
        case .testRun: "Test run"
        }
    }

    private func summary(for step: OnboardingStepID, state: OnboardingStepState) -> String {
        switch state {
        case .skipped:
            "Already installed."
        case .done:
            step == .testRun ? "Everything works." : "Installed."
        case let .running(text):
            text.isEmpty ? "Working on it\u{2026}" : text
        case let .failed(reason):
            failureSummary(for: step, reason: reason)
        case .pending:
            pendingSummary(for: step)
        }
    }

    private func failureSummary(for step: OnboardingStepID, reason: String) -> String {
        switch step {
        case .botCheckShield: reason
        case .testRun: "The check didn't pass."
        }
    }

    private func pendingSummary(for step: OnboardingStepID) -> String {
        switch step {
        case .botCheckShield: "Helps YouTube downloads get through. Recommended, not required."
        case .testRun: "We'll check a known video to confirm everything works."
        }
    }
}
