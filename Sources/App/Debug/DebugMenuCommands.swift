import AppKit
import SwiftUI

#if DEBUG
    struct DebugMenuCommands: Commands {
        let relauncher: AppRelauncher

        var body: some Commands {
            CommandMenu("Debug") {
                Button("Force Onboarding (Relaunch)") {
                    relaunch(["-MGForceOnboarding"])
                }
                Button("Reset State (Relaunch)…") {
                    confirmAndReset()
                }
                Divider()
                Menu("Concurrency Cap (Relaunch)") {
                    ForEach([1, 2, 3, 4, 5, 6], id: \.self) { cap in
                        Button("\(cap)") {
                            relaunch(["-MGConcurrencyCap", String(cap)])
                        }
                    }
                }
            }
        }

        private func confirmAndReset() {
            let alert = NSAlert()
            alert.messageText = "Reset all local state?"
            alert.informativeText =
                "This wipes the download queue, history, and preferences, then relaunches. This cannot be undone."
            alert.addButton(withTitle: "Reset and Relaunch")
            alert.addButton(withTitle: "Cancel")
            alert.alertStyle = .warning
            guard alert.runModal() == .alertFirstButtonReturn else { return }
            relaunch(["-MGResetState"])
        }

        private func relaunch(_ arguments: [String]) {
            do {
                try relauncher.relaunch(withExtraArguments: arguments)
            } catch {
                NSAlert(error: error).runModal()
            }
        }
    }
#endif
