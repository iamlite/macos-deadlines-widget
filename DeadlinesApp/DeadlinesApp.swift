import SwiftUI
import WidgetKit

@main
struct DeadlinesApp: App {
    init() {
        // Opening the app is the manual lever for refreshing the widget:
        // chronod otherwise serves the provider's cached timeline for
        // hours, so a feed update would not show. Ask for fresh timelines
        // on every launch and the provider refetches the feed.
        WidgetCenter.shared.reloadAllTimelines()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
