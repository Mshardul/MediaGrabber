import SwiftUI

struct HomeDownloadsTable: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        @Bindable var appModel = appModel
        return DownloadsTable(
            store: appModel.rowStore,
            columnConfig: $appModel.columnConfig,
            scrollToRowID: $appModel.scrollToRowID,
            onAction: { id, action in
                Task { await appModel.handleRowAction(id, action: action) }
            },
            onBatchAction: { action in
                Task { await appModel.handleBatchAction(action) }
            },
            onClearSelection: {
                appModel.clearTableSelection()
            },
            onPlaylistGroupAction: { id, action in
                Task { await appModel.handlePlaylistGroupAction(id, action: action) }
            },
            onTogglePlaylistGroupCollapsed: { id, isCollapsed in
                Task { await appModel.setPlaylistGroupCollapsed(id: id, isCollapsed) }
            },
            onRowReorder: { from, to in
                Task { await appModel.handleRowReorder(from: from, to: to) }
            },
            onOpenRow: { id in
                Task { await appModel.openFinishedRow(id) }
            },
            onGrabLink: {
                appModel.showGrabView()
            }
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
