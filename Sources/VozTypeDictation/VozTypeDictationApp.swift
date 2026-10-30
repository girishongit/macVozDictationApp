import SwiftUI
import VozTypeDictationCore

@main
struct VozTypeDictationApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}
