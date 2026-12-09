import Foundation
import HealthKit

enum HealthKitError: LocalizedError {
    case notAvailable
    case authorizationFailed(Error)
    case queryFailed(Error)
    
    var errorDescription: String? {
        switch self {
        case .notAvailable:
            return "Health data is not available on this device."
        case .authorizationFailed(let error):
            return "Authorization failed: \(error.localizedDescription)"
        case .queryFailed(let error):
            return "Failed to read health data: \(error.localizedDescription)"
        }
    }
}

@MainActor
final class HealthKitManager: ObservableObject {
    private let store = HKHealthStore()
    
    @Published private(set) var isAuthorized = false
    @Published private(set) var authorizationError: String?
    
    @Published private(set) var stepsToday: Double = 0
    @Published private(set) var sleepHoursLastNight: Double = 0
    @Published private(set) var latestHRV: Double = 0 // milliseconds
    @Published private(set) var recentWorkouts: [HKWorkout] = []
    
    private var typesToRead: Set<HKObjectType> {
        var types = Set<HKObjectType>()
        if let steps = HKQuantityType.quantityType(forIdentifier: .stepCount) { types.insert(steps) }
        if let sleep = HKCategoryType.categoryType(forIdentifier: .sleepAnalysis) { types.insert(sleep) }
        if let hrv = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN) { types.insert(hrv) }
        types.insert(HKObjectType.workoutType())
        return types
    }
    
    func requestAuthorization() async {
        guard HKHealthStore.isHealthDataAvailable() else {
            authorizationError = HealthKitError.notAvailable.localizedDescription
            return
        }
        
        do {
            try await store.requestAuthorization(toShare: [], read: typesToRead)
            isAuthorized = true
            authorizationError = nil
            await refreshAllData()
        } catch {
            authorizationError = HealthKitError.authorizationFailed(error).localizedDescription
        }
    }
    
    func refreshAllData() async {
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.fetchStepsToday() }
            group.addTask { await self.fetchSleepLastNight() }
            group.addTask { await self.fetchLatestHRV() }
            group.addTask { await self.fetchRecentWorkouts() }
        }
    }
    
    private func fetchStepsToday() async {
        guard let type = HKQuantityType.quantityType(forIdentifier: .stepCount) else { return }
        
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: Date(), options: .strictStartDate)
        
        await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, result, error in
                Task { @MainActor in
                    if let sum = result?.sumQuantity() {
                        self.stepsToday = sum.doubleValue(for: .count())
                    }
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }
    
    private func fetchSleepLastNight() async {
        guard let type = HKCategoryType.categoryType(forIdentifier: .sleepAnalysis) else { return }
        
        let calendar = Calendar.current
        let end = calendar.startOfDay(for: Date())
        guard let start = calendar.date(byAdding: .day, value: -1, to: end) else { return }
        
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        
        await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, error in
                Task { @MainActor in
                    guard let categorySamples = samples as? [HKCategorySample] else {
                        continuation.resume()
                        return
                    }
                    
                    let asleepValues: Set<Int> = [
                        HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
                        HKCategoryValueSleepAnalysis.asleepCore.rawValue,
                        HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
                        HKCategoryValueSleepAnalysis.asleepREM.rawValue
                    ]
                    
                    let asleepSeconds = categorySamples
                        .filter { asleepValues.contains($0.value) }
                        .reduce(0.0) { $0 + $1.endDate.timeIntervalSince($1.startDate) }
                    
                    self.sleepHoursLastNight = asleepSeconds / 3600.0
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }
    
    private func fetchLatestHRV() async {
        guard let type = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN) else { return }
        
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        
        await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: type, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, error in
                Task { @MainActor in
                    if let sample = samples?.first as? HKQuantitySample {
                        self.latestHRV = sample.quantity.doubleValue(for: HKUnit.secondUnit(with: .milli))
                    }
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }
    
    private func fetchRecentWorkouts() async {
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        
        await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: HKObjectType.workoutType(), predicate: nil, limit: 5, sortDescriptors: [sort]) { _, samples, error in
                Task { @MainActor in
                    self.recentWorkouts = (samples as? [HKWorkout]) ?? []
                    continuation.resume()
                }
            }
            store.execute(query)
        }
    }
}
