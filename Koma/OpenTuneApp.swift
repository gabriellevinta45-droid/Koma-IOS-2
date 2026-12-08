import CarPlay
import KomaCore
import SwiftUI

@main
struct KomaApp: App {
    @StateObject private var library: Library
    @StateObject private var player: Player

    init() {
        // One Library and one Player for the whole app: the phone UI and the
        // CarPlay scene both read and drive these exact objects.
        let library = Library.shared
        let player = Player.shared
        _library = StateObject(wrappedValue: library)
        _player = StateObject(wrappedValue: player)

        let lang = Locale.current.language.languageCode?.identifier ?? "en"
        let region = Locale.current.region?.identifier ?? "US"
        Innertube.shared.setLocale(language: lang, region: region)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .modifier(AppReadability())
                .environmentObject(library)
                .environmentObject(player)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
        }
    }
}
