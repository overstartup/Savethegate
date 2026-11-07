import SwiftUI

@main
struct GateWallTestApp: App {
    var body: some Scene {
        WindowGroup {
            GameView()
                .ignoresSafeArea()
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
                .background(Color(red: 13 / 255, green: 8 / 255, blue: 32 / 255))
        }
    }
}
