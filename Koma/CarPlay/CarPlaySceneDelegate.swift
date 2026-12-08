import CarPlay
import KomaCore
import UIKit

/// CarPlay scene delegate.
///
/// The CarPlay screen only appears when the app is signed with
/// `com.apple.developer.carplay-audio`, an entitlement Apple gives to paid
/// Developer Program accounts after a request. The code compiles and ships
/// either way; without the entitlement iOS simply never routes CarPlay here.
///
/// Everything below drives the same Player and Library the phone UI uses, so
/// what plays on the head unit is what plays in the app. Track title, artist
/// and artwork reach the head unit through MPNowPlayingInfoCenter, which
/// Player already keeps current — nothing to duplicate here.
@MainActor
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {

    private var interfaceController: CPInterfaceController?

    private var player: Player { Player.shared }
    private var library: Library { Library.shared }

    // MARK: - CPTemplateApplicationSceneDelegate

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = interfaceController
        CPNowPlayingTemplate.shared.nowPlayingButtons = [.playPause, .previousTrack, .nextTrack]

        let tabs = CPTabBarTemplate(templates: [
            CPNowPlayingTemplate.shared,
            libraryTemplate(),
            playlistsTemplate(),
        ])
        interfaceController.setRootTemplate(tabs, animated: true, completion: nil)
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = nil
    }

    // MARK: - Templates

    private func libraryTemplate() -> CPListTemplate {
        var sections: [CPListSection] = []

        let recent = Array(library.recent.prefix(25))
        if !recent.isEmpty {
            sections.append(
                CPListSection(
                    items: recent.map { songItem($0, queue: recent) },
                    header: "Recently played",
                    sectionIndexTitle: nil
                )
            )
        }

        let liked = Array(library.liked.prefix(25))
        if !liked.isEmpty {
            sections.append(
                CPListSection(
                    items: liked.map { songItem($0, queue: liked) },
                    header: "Liked",
                    sectionIndexTitle: nil
                )
            )
        }

        if sections.isEmpty {
            sections.append(
                CPListSection(items: [
                    CPListItem(
                        text: "Nothing saved yet",
                        detailText: "Like a song in the app and it shows up here.",
                        image: UIImage(systemName: "heart"),
                        handler: { _, completion in completion() }
                    )
                ])
            )
        }

        let template = CPListTemplate(title: "Library", sections: sections)
        template.tabTitle = "Library"
        template.tabImage = UIImage(systemName: "music.note.list")
        return template
    }

    private func playlistsTemplate() -> CPListTemplate {
        let playlists = library.playlists

        let items: [CPListItem]
        if playlists.isEmpty {
            items = [
                CPListItem(
                    text: "No playlists",
                    detailText: "Create one in the app.",
                    image: UIImage(systemName: "music.note.list"),
                    handler: { _, completion in completion() }
                )
            ]
        } else {
            items = playlists.map { playlist in
                CPListItem(
                    text: playlist.name,
                    detailText: "\(playlist.songs.count) songs",
                    image: UIImage(systemName: "music.note.list"),
                    handler: { [weak self] _, completion in
                        guard let self, !playlist.songs.isEmpty else { return completion() }
                        let songs = playlist.songs
                        Task { @MainActor in self.player.play(songs) }
                        completion()
                    }
                )
            }
        }

        let template = CPListTemplate(title: "Playlists", sections: [CPListSection(items: items)])
        template.tabTitle = "Playlists"
        template.tabImage = UIImage(systemName: "rectangle.stack")
        return template
    }

    // MARK: - Items

    private func songItem(_ song: Song, queue: [Song]) -> CPListItem {
        CPListItem(
            text: song.title,
            detailText: song.artist,
            image: nil,
            handler: { [weak self] _, completion in
                guard let self else { return completion() }
                let start = queue.firstIndex(of: song) ?? 0
                Task { @MainActor in self.player.play(queue, from: start) }
                completion()
            }
        )
    }
}
