import Foundation

@MainActor
final class LabStore: ObservableObject {
    @Published private(set) var results: [LabResult] = [] {
        didSet { persist() }
    }
    
    private let storageKey = "labResults.v1"
    
    init() {
        load()
    }
    
    func add(_ result: LabResult) {
        results.append(result)
        results.sort { $0.date > $1.date }
    }
    
    func delete(_ result: LabResult) {
        results.removeAll { $0.id == result.id }
    }
    
    func latest(for type: LabResult.LabType) -> LabResult? {
        results
            .filter { $0.type == type }
            .max(by: { $0.date < $1.date })
    }
    
    private func persist() {
        do {
            let data = try JSONEncoder().encode(results)
            UserDefaults.standard.set(data, forKey: storageKey)
        } catch {
            // In production, log this properly
            print("Failed to persist labs: \(error)")
        }
    }
    
    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return }
        do {
            results = try JSONDecoder().decode([LabResult].self, from: data)
        } catch {
            print("Failed to load labs: \(error)")
        }
    }
}

enum ProtocolEngine {
    static func generateRecommendations(
        labs: [LabResult],
        steps: Double,
        sleepHours: Double,
        hrv: Double
    ) -> [DailyRecommendation] {
        var recommendations: [DailyRecommendation] = []
        
        // Lab-based rules (higher priority)
        if let apoB = labs.latest(for: .apoB), apoB.value > 80 {
            recommendations.append(.init(
                title: "Address elevated ApoB",
                detail: "ApoB is above the ideal range. Focus on soluble fiber, reduce refined carbohydrates, and discuss further options with your clinician.",
                priority: 1
            ))
        }
        
        if let hba1c = labs.latest(for: .hba1c), hba1c.value >= 5.7 {
            recommendations.append(.init(
                title: "Improve glycemic control",
                detail: "HbA1c suggests room for improvement. Take a 10–15 minute walk after meals and limit sugary beverages today.",
                priority: 1
            ))
        }
        
        if let crp = labs.latest(for: .hsCRP), crp.value > 1.0 {
            recommendations.append(.init(
                title: "Reduce inflammation",
                detail: "hs-CRP is elevated. Prioritize sleep quality, include omega-3 rich foods, and keep training intensity moderate.",
                priority: 2
            ))
        }
        
        if let vitaminD = labs.latest(for: .vitaminD), vitaminD.value < 40 {
            recommendations.append(.init(
                title: "Support Vitamin D levels",
                detail: "Vitamin D is below ideal. Seek morning sunlight when possible and consider discussing supplementation with your clinician.",
                priority: 2
            ))
        }
        
        // Wearable-based rules
        if steps > 0 && steps < 7000 {
            recommendations.append(.init(
                title: "Increase daily movement",
                detail: "Step count is lower than optimal. Aim for a 20–30 minute walk to support metabolic and cardiovascular health.",
                priority: 3
            ))
        }
        
        if sleepHours > 0 && sleepHours < 7 {
            recommendations.append(.init(
                title: "Protect sleep tonight",
                detail: "Last night’s sleep was insufficient. Aim for an earlier wind-down and a cool, dark bedroom.",
                priority: 2
            ))
        }
        
        if hrv > 0 && hrv < 40 {
            recommendations.append(.init(
                title: "Prioritize recovery",
                detail: "HRV is lower than typical. Favor lighter movement and additional rest today.",
                priority: 2
            ))
        }
        
        // Fallback recommendations
        if recommendations.isEmpty {
            recommendations = [
                .init(title: "Maintain consistency", detail: "Your current numbers look solid. Continue with regular movement and quality sleep.", priority: 5),
                .init(title: "Log recent labs", detail: "Add any new biomarker results to refine future protocols.", priority: 5),
                .init(title: "Small daily actions", detail: "Consistent habits compound over time. You’re on a good path.", priority: 5)
            ]
        }
        
        return Array(recommendations.sorted { $0.priority < $1.priority }.prefix(3))
    }
}

private extension Array where Element == LabResult {
    func latest(for type: LabResult.LabType) -> LabResult? {
        filter { $0.type == type }.max(by: { $0.date < $1.date })
    }
}
