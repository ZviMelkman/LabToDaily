import Foundation

@MainActor
final class LabStore: ObservableObject {
    @Published var results: [LabResult] = [] {
        didSet { save() }
    }
    
    private let key = "labResults"
    
    init() {
        load()
    }
    
    func add(_ result: LabResult) {
        results.append(result)
        results.sort { $0.date > $1.date }
    }
    
    func latest(for type: LabResult.LabType) -> LabResult? {
        results.filter { $0.type == type }.max(by: { $0.date < $1.date })
    }
    
    private func save() {
        if let data = try? JSONEncoder().encode(results) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
    
    private func load() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([LabResult].self, from: data) {
            results = decoded
        }
    }
}

struct ProtocolEngine {
    static func generateRecommendations(
        labs: [LabResult],
        steps: Double,
        sleepHours: Double,
        hrv: Double
    ) -> [DailyRecommendation] {
        var recs: [DailyRecommendation] = []
        
        // Lab-based rules
        if let apoB = labs.first(where: { $0.type == .apoB }), apoB.value > 80 {
            recs.append(.init(title: "Focus on ApoB", detail: "ApoB is elevated. Prioritize fiber, limit refined carbs, and consider discussing further testing with your clinician.", priority: 1))
        }
        
        if let hba1c = labs.first(where: { $0.type == .hba1c }), hba1c.value >= 5.7 {
            recs.append(.init(title: "Stabilize blood sugar", detail: "HbA1c suggests room for improvement. Add a 10-minute walk after meals and reduce sugary drinks today.", priority: 1))
        }
        
        if let crp = labs.first(where: { $0.type == .hsCRP }), crp.value > 1.0 {
            recs.append(.init(title: "Lower inflammation", detail: "hs-CRP is above ideal. Emphasize sleep, add omega-3 rich foods, and keep intensity moderate today.", priority: 2))
        }
        
        if let vitD = labs.first(where: { $0.type == .vitaminD }), vitD.value < 40 {
            recs.append(.init(title: "Support Vitamin D", detail: "Vitamin D is low. Get morning sunlight if possible and consider a supplement discussion with your clinician.", priority: 2))
        }
        
        // Wearable-based rules
        if steps < 7000 {
            recs.append(.init(title: "Move more today", detail: "Steps are on the lower side. Aim for a 20–30 minute walk to support recovery and metabolic health.", priority: 3))
        }
        
        if sleepHours > 0 && sleepHours < 7 {
            recs.append(.init(title: "Protect sleep tonight", detail: "Last night’s sleep was short. Wind down earlier and keep the bedroom cool and dark.", priority: 2))
        }
        
        if hrv > 0 && hrv < 40 {
            recs.append(.init(title: "Prioritize recovery", detail: "HRV is lower than usual. Favor lighter movement and extra rest today.", priority: 2))
        }
        
        // Fallback if nothing triggered
        if recs.isEmpty {
            recs.append(.init(title: "Maintain momentum", detail: "Your numbers look solid. Keep consistent sleep and daily movement.", priority: 5))
            recs.append(.init(title: "Log a new lab", detail: "Add a recent biomarker when you have one to refine tomorrow’s protocol.", priority: 5))
            recs.append(.init(title: "Stay consistent", detail: "Small daily actions compound. You’re on track.", priority: 5))
        }
        
        return Array(recs.sorted { $0.priority < $1.priority }.prefix(3))
    }
}
