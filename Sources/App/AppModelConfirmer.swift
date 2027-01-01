import Foundation
import GrabberKit

@MainActor
final class AppModelConfirmer: Confirming, @unchecked Sendable {
    weak var model: AppModel?

    func confirm(_ request: ConfirmationRequest) async -> Bool {
        guard let model else { return false }
        return await model.confirm(request)
    }
}

extension AppModel {
    func confirm(_ request: ConfirmationRequest) async -> Bool {
        if let key = request.suppressionKey, suppression.isSuppressed(key) {
            return true
        }
        if let answer = askWithoutWindow?(request) {
            return answer
        }
        return await withCheckedContinuation { continuation in
            confirmations.append((request, continuation))
            presentNextConfirmation()
        }
    }

    var isQuestionPresented: Bool {
        pendingConfirmation != nil || isPasscodePromptShown || nameClash != nil
    }

    var isDialogPresented: Bool {
        isQuestionPresented || openHealthCategory != nil || presentedLicense != nil
    }

    // A question waits while the passcode dialog is open, and one already showing stays.
    func presentNextConfirmation() {
        guard pendingConfirmation == nil, !isPasscodePromptShown else { return }
        pendingConfirmation = confirmations.first?.request
    }

    func resolveConfirmation(_ confirmed: Bool, suppressFutures: Bool) {
        if confirmed, suppressFutures, let key = pendingConfirmation?.suppressionKey {
            suppression.setSuppressed(key)
        }
        guard !confirmations.isEmpty else {
            pendingConfirmation = nil
            return
        }
        let answered = confirmations.removeFirst()
        pendingConfirmation = nil
        presentNextConfirmation()
        answered.continuation.resume(returning: confirmed)
    }
}
