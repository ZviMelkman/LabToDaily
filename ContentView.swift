import SwiftUI

struct ContentView: View {
    @EnvironmentObject var healthManager: HealthKitManager
    @EnvironmentObject var labStore: LabStore
    
    var body: some View {
        NavigationStack {
            DashboardView()
                .navigationTitle("LabToDaily")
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
