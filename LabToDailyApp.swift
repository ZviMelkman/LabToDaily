import SwiftUI

@main
struct LabToDailyApp: App {
    @StateObject private var healthManager = HealthKitManager()
    @StateObject private var labStore = LabStore()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(healthManager)
                .environmentObject(labStore)
        }
    }
}
