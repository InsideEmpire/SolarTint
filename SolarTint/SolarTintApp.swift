import SwiftUI

@main
struct SolarTintApp: App {
    var body: some Scene {
        // MenuBarExtra is Apple's native API for creating menu bar utility apps
        MenuBarExtra("SolarTint", systemImage: "sun.max.fill") {
            ContentView()
        }
        // This line is crucial: it renders the menu as a popover window instead of a traditional text-based dropdown list
        .menuBarExtraStyle(.window)
    }
}
