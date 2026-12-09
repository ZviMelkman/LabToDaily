import Foundation
import HealthKit

@MainActor
final class HealthKitManager: ObservableObject {
    private let store = HKHealthStore()
    
    @Published var isAuthorized = false
    @Published var authorizationError: String?
    
    @Published var stepsToday: Double = 0
    @Published var sleepHoursLastNight: Double = 0
    @Published var latestHRV: Double = 0 // ms
    @Published var recentWorkouts: [HKWorkout] = []
    
    private var typesToRead: Set<HKObjectType> {
        var types = Set<HKObjectType>()
        
        if let steps = HKQuantityType.quantityType(forIdentifier: .stepCount) {
            types.insert(steps)
        }
        if let sleep = HKCategoryType.categoryType(forIdentifier: .sleepAnalysis) {
            types.insert(sleep)
        }
        if let hrv = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN) {
            types.insert(hrv)
        }
        types.insert(HKObjectType.workoutType())
        
        return types
    }
    
    func requestAuthorization() async {
        guard HKHealthStore.isHealthDataAvailable() else {
            authorizationError = "Health data is not available on this device."
            return
        }
        
        do {
            try await store.requestAuthorization(toShare: [], read: typesToRead)
            isAuthorized = true
            await refreshAllData()
        } catch {
            authorizationError = error.localizedDescription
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
        
        let query = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, result, error in
            Task { @MainActor in
                if let sum = result?.sumQuantity() {
                    self.stepsToday = sum.doubleValue(for: HKUnit.count())
                }
            }
        }
        store.execute(query)
    }
    
    private func fetchSleepLastNight() async {
        guard let type = HKCategoryType.categoryType(forIdentifier: .sleepAnalysis) else { return }
        
        let calendar = Calendar.current
        let end = calendar.startOfDay(for: Date())
        let start = calendar.date(byAdding: .day, value: -1, to: end)!
        
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        
        let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, error in
            Task { @MainActor in
                guard let categorySamples = samples as? [HKCategorySample] else { return }
                
                let asleepSeconds = categorySamples
                    .filter { $0.value == HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue ||
                              $0.value == HKCategoryValueSleepAnalysis.asleepCore.rawValue ||
                              $0.value == HKCategoryValueSleepAnalysis.asleepDeep.rawValue ||
                              $0.value == HKCategoryValueSleepAnalysis.asleepREM.rawValue }
                    .reduce(0.0) { $0 + $1.endDate.timeIntervalSince($1.startDate) }
                
                self.sleepHoursLastNight = asleepSeconds / 3600.0
            }
        }
        store.execute(query)
    }
    
    private func fetchLatestHRV() async {
        guard let type = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN) else { return }
        
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        let query = HKSampleQuery(sampleType: type, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, error in
            Task { @MainActor in
                if let sample = samples?.first as? HKQuantitySample {
                    self.latestHRV = sample.quantity.doubleValue(for: HKUnit.secondUnit(with: .milli))
                }
            }
        }
        store.execute(query)
    }
    
    private func fetchRecentWorkouts() async {
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        let query = HKSampleQuery(sampleType: HKObjectType.workoutType(), predicate: nil, limit: 5, sortDescriptors: [sort]) { _, samples, error in
            Task { @MainActor in
                self.recentWorkouts = (samples as? [HKWorkout]) ?? []
            }
        }
        store.execute(query)
    }
}
