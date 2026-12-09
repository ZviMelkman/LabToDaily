import SwiftUI

struct LabEntryView: View {
    @EnvironmentObject private var labStore: LabStore
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedType: LabResult.LabType = .apoB
    @State private var valueText = ""
    @State private var selectedDate = Date()
    
    private var isValid: Bool {
        Double(valueText.replacingOccurrences(of: ",", with: ".")) != nil
    }
    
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
                        .textFieldStyle(.roundedBorder)
                    Text(selectedType.defaultUnit)
                        .foregroundStyle(.secondary)
                }
                
                DatePicker("Date Collected", selection: $selectedDate, displayedComponents: .date)
                
                Section {
                    Text(selectedType.idealDescription)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Add Lab Result")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!isValid)
                }
            }
        }
    }
    
    private func save() {
        let normalized = valueText.replacingOccurrences(of: ",", with: ".")
        guard let value = Double(normalized) else { return }
        
        let result = LabResult(
            type: selectedType,
            value: value,
            date: selectedDate
        )
        labStore.add(result)
        dismiss()
    }
}

#Preview {
    LabEntryView()
        .environmentObject(LabStore())
}
