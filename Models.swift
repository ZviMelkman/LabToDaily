import Foundation

struct LabResult: Identifiable, Codable, Equatable, Hashable {
    let id: UUID
    let type: LabType
    let value: Double
    let unit: String
    let date: Date
    
    init(id: UUID = UUID(), type: LabType, value: Double, unit: String? = nil, date: Date = Date()) {
        self.id = id
        self.type = type
        self.value = value
        self.unit = unit ?? type.defaultUnit
        self.date = date
    }
    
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
            case .apoB, .ldl, .hdl, .triglycerides, .fastingGlucose: return "mg/dL"
            case .hba1c: return "%"
            case .hsCRP: return "mg/L"
            case .vitaminD: return "ng/mL"
            }
        }
        
        var idealDescription: String {
            switch self {
            case .apoB: return "Ideal < 80 mg/dL"
            case .hba1c: return "Ideal < 5.7%"
            case .hsCRP: return "Ideal < 1.0 mg/L"
            case .vitaminD: return "Ideal 40–60 ng/mL"
            case .ldl: return "Ideal < 100 mg/dL"
            case .hdl: return "Ideal > 60 mg/dL"
            case .triglycerides: return "Ideal < 150 mg/dL"
            case .fastingGlucose: return "Ideal < 100 mg/dL"
            }
        }
    }
}

struct DailyRecommendation: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let detail: String
    let priority: Int
}
