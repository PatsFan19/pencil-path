import SwiftUI

/// Name, grade and avatar for a new writer.
struct AddProfileView: View {
    @EnvironmentObject private var store: ProgressStore
    @Environment(\.presentationMode) private var presentationMode

    @State private var name = ""
    @State private var grade = 3
    @State private var avatar = Avatars.all[0].id
    @FocusState private var nameFocused: Bool

    private let avatarColumns = [GridItem(.adaptive(minimum: 72), spacing: 12)]

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Eyebrow("Writer's name")
                        TextField("Type a first name", text: $name)
                            .font(Theme.font(.title3))
                            .textInputAutocapitalization(.words)
                            .disableAutocorrection(true)
                            .submitLabel(.done)
                            .focused($nameFocused)
                            .padding(.horizontal, 14)
                            .frame(minHeight: Theme.tapSize)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.paper))
                            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.rule, lineWidth: 2))
                            .accessibilityIdentifier("profileName")
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Eyebrow("Grade")
                        HStack(spacing: 10) {
                            ForEach(ContentLibrary.supportedGrades, id: \.self) { g in
                                Button("Grade \(g)") { grade = g }
                                    .buttonStyle(OptionButtonStyle(mark: grade == g ? .selected : .none))
                                    .accessibilityAddTraits(grade == g ? .isSelected : [])
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Eyebrow("Pick a picture")
                        LazyVGrid(columns: avatarColumns, spacing: 12) {
                            ForEach(Avatars.all) { item in
                                Button {
                                    avatar = item.id
                                } label: {
                                    AvatarView(id: item.id, size: 64)
                                        .padding(4)
                                        .overlay(Circle().strokeBorder(avatar == item.id ? Theme.pencil : .clear, lineWidth: 4))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(item.name)
                                .accessibilityAddTraits(avatar == item.id ? .isSelected : [])
                            }
                        }
                    }

                    Button("Save") { save() }
                        .buttonStyle(PencilButtonStyle())
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                        .accessibilityIdentifier("saveProfile")
                }
                .padding(16)
                .readableWidth()
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("New writer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                }
            }
        }
        .navigationViewStyle(.stack)
        .onAppear { nameFocused = true }
    }

    private func save() {
        store.addProfile(name: name, grade: grade, avatar: avatar)
        presentationMode.wrappedValue.dismiss()
    }
}
