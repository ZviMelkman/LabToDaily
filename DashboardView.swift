import SwiftUI
import HealthKit

struct DashboardView: View {
    @EnvironmentObject var healthManager: HealthKitManager
    @EnvironmentObject var labStore: LabStore
    @State private var showingLabEntry = false
    
    private var recommendations: [DailyRecommendation] {
        ProtocolEngine.generateRecommendations(
            labs: labStore.results,
            steps: healthManager.stepsToday,
            sleepHours: healthManager.sleepHoursLastNight,
            hrv: healthManager.latestHRV
        )
    }
    
    var body: some View {
        List {
            Section("Health Authorization") {
                if healthManager.isAuthorized {
                    Label("Connected to Apple Health", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                } else if let error = healthManager.authorizationError {
                    Text(error)
                        .foregroundStyle(.red)
                } else {
                    Text("Requesting HealthKit access…")
                }
                
                Button("Refresh Data") {
                    Task { await healthManager.refreshAllData() }
                }
                .disabled(!healthManager.isAuthorized)
            }
            
            Section("Today’s Metrics") {
                MetricRow(title: "Steps", value: "\(Int(healthManager.stepsToday))", unit: "steps")
                MetricRow(title: "Sleep (last night)", value: String(format: "%.1f", healthManager.sleepHoursLastNight), unit: "hrs")
                MetricRow(title: "Latest HRV", value: String(format: "%.0f", healthManager.latestHRV), unit: "ms")
            }
            
            Section("Labs") {
                if labStore.results.isEmpty {
                    Text("No labs added yet")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(labStore.results.prefix(5)) { result in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(result.type.rawValue)
                                    .font(.headline)
                                Text(result.date, style: .date)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(result.value, specifier: "%.1f") \(result.unit)")
                                .fontWeight(.semibold)
                        }
                    }
                }
                
                Button {
                    showingLabEntry = true
                } label: {
                    Label("Add Lab Result", systemImage: "plus")
                }
            }
            
            Section("Recent Workouts") {
                if healthManager.recentWorkouts.isEmpty {
                    Text("No recent workouts")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(healthManager.recentWorkouts, id: \.uuid) { workout in
                        VStack(alignment: .leading) {
                            Text(workout.workoutActivityType.name)
                                .font(.headline)
                            Text(workout.startDate, style: .date)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("\(Int(workout.duration / 60)) min")
                                .font(.subheadline)
                        }
                    }
                }
            }
            
            Section("Today’s Protocol") {
                ForEach(recommendations) { rec in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(rec.title)
                            .font(.headline)
                        Text(rec.detail)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .sheet(isPresented: $showingLabEntry) {
            LabEntryView()
        }
    }
}

private struct MetricRow: View {
    let title: String
    let value: String
    let unit: String
    
    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
            Text(unit)
                .foregroundStyle(.secondary)
        }
    }
}

extension HKWorkoutActivityType {
    var name: String {
        switch self {
        case .running: return "Running"
        case .walking: return "Walking"
        case .cycling: return "Cycling"
        case .swimming: return "Swimming"
        case .traditionalStrengthTraining: return "Strength"
        case .yoga: return "Yoga"
        case .functionalStrengthTraining: return "Functional Strength"
        default: return "Workout"
        }
    }
}

#Preview {
    DashboardView()
        .environmentObject(HealthKitManager())
        .environmentObject(LabStore())
}
