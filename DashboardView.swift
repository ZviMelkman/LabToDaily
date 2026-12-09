import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var healthManager: HealthKitManager
    @EnvironmentObject private var labStore: LabStore
    @State private var isShowingLabEntry = false
    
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
            authorizationSection
            metricsSection
            labsSection
            workoutsSection
            protocolSection
        }
        .listStyle(.insetGrouped)
        .sheet(isPresented: $isShowingLabEntry) {
            LabEntryView()
        }
    }
    
    private var authorizationSection: some View {
        Section {
            if healthManager.isAuthorized {
                Label("Connected to Apple Health", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else if let error = healthManager.authorizationError {
                Text(error)
                    .foregroundStyle(.red)
                    .font(.footnote)
            } else {
                Text("Requesting HealthKit access…")
                    .foregroundStyle(.secondary)
            }
            
            Button("Refresh Data") {
                Task { await healthManager.refreshAllData() }
            }
            .disabled(!healthManager.isAuthorized)
        } header: {
            Text("Health Authorization")
        }
    }
    
    private var metricsSection: some View {
        Section("Today’s Metrics") {
            MetricRow(title: "Steps", value: Int(healthManager.stepsToday).formatted(), unit: "steps")
            MetricRow(title: "Sleep (last night)", value: String(format: "%.1f", healthManager.sleepHoursLastNight), unit: "hrs")
            MetricRow(title: "Latest HRV", value: String(format: "%.0f", healthManager.latestHRV), unit: "ms")
        }
    }
    
    private var labsSection: some View {
        Section {
            if labStore.results.isEmpty {
                ContentUnavailableView(
                    "No Labs Yet",
                    systemImage: "flask",
                    description: Text("Add a biomarker result to start generating personalized protocols.")
                )
            } else {
                ForEach(labStore.results.prefix(6)) { result in
                    LabRow(result: result)
                }
                .onDelete { offsets in
                    // Only allow deleting from the visible prefix for simplicity in this prototype
                    let visible = Array(labStore.results.prefix(6))
                    for index in offsets {
                        labStore.delete(visible[index])
                    }
                }
            }
            
            Button {
                isShowingLabEntry = true
            } label: {
                Label("Add Lab Result", systemImage: "plus.circle")
            }
        } header: {
            Text("Labs")
        }
    }
    
    private var workoutsSection: some View {
        Section("Recent Workouts") {
            if healthManager.recentWorkouts.isEmpty {
                Text("No recent workouts")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(healthManager.recentWorkouts, id: \.uuid) { workout in
                    WorkoutRow(workout: workout)
                }
            }
        }
    }
    
    private var protocolSection: some View {
        Section("Today’s Protocol") {
            if recommendations.isEmpty {
                Text("Add lab or wearable data to generate recommendations.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(recommendations) { recommendation in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(recommendation.title)
                            .font(.headline)
                        Text(recommendation.detail)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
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
                .monospacedDigit()
            Text(unit)
                .foregroundStyle(.secondary)
        }
    }
}

private struct LabRow: View {
    let result: LabResult
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(result.type.rawValue)
                    .font(.headline)
                Text(result.date, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(result.value, specifier: "%.1f") \(result.unit)")
                .fontWeight(.medium)
                .monospacedDigit()
        }
    }
}

private struct WorkoutRow: View {
    let workout: HKWorkout
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(workout.workoutActivityType.displayName)
                .font(.headline)
            Text(workout.startDate, style: .date)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("\(Int(workout.duration / 60)) min")
                .font(.subheadline)
        }
    }
}

extension HKWorkoutActivityType {
    var displayName: String {
        switch self {
        case .running: return "Running"
        case .walking: return "Walking"
        case .cycling: return "Cycling"
        case .swimming: return "Swimming"
        case .traditionalStrengthTraining, .functionalStrengthTraining: return "Strength Training"
        case .yoga: return "Yoga"
        case .hiking: return "Hiking"
        default: return "Workout"
        }
    }
}

#Preview {
    DashboardView()
        .environmentObject(HealthKitManager())
        .environmentObject(LabStore())
}
