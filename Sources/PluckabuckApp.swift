import SwiftUI

@main
struct PluckabuckApp: App {
    /// Detect XCTest host execution so CI unit tests never spin up live microphone capture.
    private var isRunningUnitTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    var body: some Scene {
        WindowGroup {
            if isRunningUnitTests {
                Color.black
                    .ignoresSafeArea()
            } else {
                TunerMainView()
                    .preferredColorScheme(.dark)
                    .tint(NeonPalette.cyberCyan)
            }
        }
    }
}
