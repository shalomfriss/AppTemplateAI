import SwiftUI

struct AddTodoSheet: View {
    @Binding var isPresented: Bool
    @Binding var newTodoTitle: String
    let onAdd: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Todo title", text: $newTodoTitle)
                        .autocorrectionDisabled()
                } header: {
                    Text("Title")
                } footer: {
                    Text("Enter a descriptive title for your todo item")
                }
            }
            .navigationTitle("New Todo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        isPresented = false
                        newTodoTitle = ""
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        onAdd()
                    }
                    .disabled(newTodoTitle.isEmpty)
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
