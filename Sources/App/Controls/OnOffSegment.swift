import SwiftUI

struct OnOffSegment: View {
    private let caption: String
    @Binding private var isOn: Bool

    init(_ caption: String, isOn: Binding<Bool>) {
        self.caption = caption
        _isOn = isOn
    }

    var body: some View {
        SkinnedSegment(caption, options: [true, false], selection: $isOn) { $0 ? "On" : "Off" }
    }
}
