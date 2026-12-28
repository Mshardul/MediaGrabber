import GrabberKit
import SwiftUI

struct AfterDownloadingGroup: View {
    private static let defaultApp = "Default app"

    @Environment(AppModel.self) private var appModel

    @State private var videoPlayers: [PlayerApp] = []
    @State private var audioPlayers: [PlayerApp] = []

    var body: some View {
        @Bindable var prefs = appModel.prefs
        return PrefGroup("After downloading") {
            PrefRow("Open on double-click", icon: .pointer) {
                OnOffSegment("Open on double-click", isOn: $prefs.opensOnDoubleClick)
            }
            PrefRow("Video player", icon: .video) {
                playerPicker(videoPlayers, selection: $prefs.videoPlayerID)
            }
            PrefRow("Audio player", icon: .audio) {
                playerPicker(audioPlayers, selection: $prefs.audioPlayerID)
            }
        }
        .onAppear {
            videoPlayers = appModel.mediaOpener.players(for: .video)
            audioPlayers = appModel.mediaOpener.players(for: .audio)
        }
    }

    private func label(for chosen: String?, in players: [PlayerApp]) -> String {
        guard let chosen else { return Self.defaultApp }
        if let player = players.first(where: { $0.bundleID == chosen }) {
            return player.name
        }
        return appModel.mediaOpener.applicationURL(bundleID: chosen)?
            .deletingPathExtension().lastPathComponent ?? "App not found"
    }

    private func playerPicker(_ players: [PlayerApp], selection: Binding<String?>) -> some View {
        SkinnedPicker(
            caption: "Player",
            rows: [SkinnedPickerRow(id: String?.none, title: Self.defaultApp, subtitle: nil)]
                + players.map { SkinnedPickerRow(id: Optional($0.bundleID), title: $0.name, subtitle: nil) },
            selection: selection,
            triggerLabel: label(for: selection.wrappedValue, in: players),
            fillsWidth: true
        )
    }
}
