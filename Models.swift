import Foundation

struct LabResult: Identifiable, Codable, Equatable {
    var id = UUID()
    var type: LabType
    var value: Double
    var unit: String
    var date: Date
    
    enum LabType: String, Codable, CaseIterable, Identifiable {
        case apoB = "ApoB"
        case hba1c = "HbA1c"
        case hsCRP = "hs-CRP"
        case vitaminD = "Vitamin D"
        case ldl = "LDL-C"
        case hdl = "HDL-C"
        case triglycerides = "Triglycerides"
        case fastingGlucose = "Fasting Glucose"
        
        var id: String { rawValue }
        
        var defaultUnit: String {
            switch self {
            case .apoB: return "mg/dL"
            case .hba1c: return "%"
            case .hsCRP: return "mg/L"
            case .vitaminD: return "ng/mL"
            case .ldl, .hdl, .triglycerides, .fastingGlucose: return "mg/dL"
            }
        }
        
        var typicalRange: String {
            switch self {
            case .apoB: return "Ideal < 80"
            case .hba1c: return "Ideal < 5.7"
            case .hsCRP: return "Ideal < 1.0"
            case .vitaminD: return "Ideal 40–60"
            case .ldl: return "Ideal < 100"
            case .hdl: return "Ideal > 60"
            case .triglycerides: return "Ideal < 150"
            case .fastingGlucose: return "Ideal < 100"
            }
        }
    }
}

struct DailyRecommendation: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    let priority: Int // lower = higher priority
}
