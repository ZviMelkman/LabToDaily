import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var healthManager: HealthKitManager
    
    var body: some View {
        NavigationStack {
            DashboardView()
                .navigationTitle("LabToDaily")
                .navigationBarTitleDisplayMode(.large)
        }
        .task {
            await healthManager.requestAuthorization()
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(HealthKitManager())
        .environmentObject(LabStore())
}
