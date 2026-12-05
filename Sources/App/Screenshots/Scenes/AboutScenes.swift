#if DEBUG
    @MainActor
    enum AboutScenes {
        static let all: [SceneSpec] = AboutTab.allCases.map { tab in
            SceneSpec(
                name: tab.rawValue,
                prepare: { $0.model.page = .about(tab) },
                expect: { $0.page == .about(tab) }
            )
        }
    }
#endif
