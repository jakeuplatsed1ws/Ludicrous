import SwiftUI
@main struct LudicrousApp: App {
    @StateObject var store = Store()
    @StateObject var weather = Weather()
    var body: some Scene {
        WindowGroup { ContentView().environmentObject(store).environmentObject(weather).preferredColorScheme(.dark) }
    }
}
