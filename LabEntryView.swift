import SwiftUI

struct LabEntryView: View {
    @EnvironmentObject var labStore: LabStore
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedType: LabResult.LabType = .apoB
    @State private var valueText = ""
    @State private var date = Date()
    
    var body: some View {
        NavigationStack {
            Form {
                Picker("Biomarker", selection: $selectedType) {
                    ForEach(LabResult.LabType.allCases) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
                
                HStack {
                    TextField("Value", text: $valueText)
                        .keyboardType(.decimalPad)
                    Text(selectedType.defaultUnit)
                        .foregroundStyle(.secondary)
                }
                
                DatePicker("Date", selection: $date, displayedComponents: .date)
                
                Section {
                    Text(selectedType.typicalRange)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Add Lab Result")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(Double(valueText) == nil)
                }
            }
        }
    }
    
    private func save() {
        guard let value = Double(valueText) else { return }
        let result = LabResult(
            type: selectedType,
            value: value,
            unit: selectedType.defaultUnit,
            date: date
        )
        labStore.add(result)
        dismiss()
    }
}

#Preview {
    LabEntryView()
        .environmentObject(LabStore())
}
