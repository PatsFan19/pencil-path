import SwiftUI

/// "Who's writing today?" Up to 6 writers per device.
struct ProfilePickerView: View {
    @EnvironmentObject private var store: ProgressStore
    @State private var addingProfile = false

    private let columns = [GridItem(.adaptive(minimum: 140), spacing: 14)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                BrandHeader(subtitle: "Writing practice for grades 3–5")

                Text(store.profiles.isEmpty ? "Add a writer to get started." : "Who's writing today?")
                    .font(Theme.font(.title2, weight: .bold))
                    .foregroundColor(Theme.ink)

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(store.profiles) { profile in
                        Button {
                            store.selectProfile(profile.id)
                        } label: {
                            VStack(spacing: 8) {
                                AvatarView(id: profile.avatar, size: 72)
                                Text(profile.name)
                                    .font(Theme.font(.headline, weight: .bold))
                                    .lineLimit(2)
                                    .multilineTextAlignment(.center)
                                Text("Grade \(profile.grade)")
                                    .font(Theme.font(.subheadline))
                                    .foregroundColor(Theme.soft)
                            }
                            .foregroundColor(Theme.ink)
                            .frame(maxWidth: .infinity, minHeight: 150)
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 16).fill(Theme.paper))
                        }
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(profile.name), grade \(profile.grade)")
                        .accessibilityHint("Starts writing as \(profile.name)")
                        .accessibilityAddTraits(.isButton)
                    }

                    if store.canAddProfile {
                        Button {
                            addingProfile = true
                        } label: {
                            VStack(spacing: 8) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 48))
                                    .foregroundColor(Theme.pencil)
                                Text("Add a writer")
                                    .font(Theme.font(.headline, weight: .bold))
                                    .foregroundColor(Theme.ink)
                            }
                            .frame(maxWidth: .infinity, minHeight: 150)
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.rule, style: StrokeStyle(lineWidth: 2, dash: [6])))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("addWriter")
                    }
                }
            }
            .padding(16)
            .readableWidth()

            GrownUpsButton()
                .padding(.bottom, 24)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarHidden(true)
        .sheet(isPresented: $addingProfile) {
            AddProfileView()
                .environmentObject(store)
        }
    }
}

/// Pencil logo and app name.
struct BrandHeader: View {
    let subtitle: String

    var body: some View {
        HStack(spacing: 12) {
            PencilLogo()
                .frame(width: 52, height: 52)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Pencil Path")
                    .font(Theme.font(.largeTitle, weight: .heavy))
                    .foregroundColor(Theme.ink)
                Text(subtitle)
                    .font(Theme.font(.subheadline))
                    .foregroundColor(Theme.soft)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The web app's tilted pencil, drawn with shapes.
struct PencilLogo: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            ZStack {
                Path { p in
                    p.move(to: CGPoint(x: w * 0.12, y: w * 0.38))
                    p.addLine(to: CGPoint(x: -w * 0.08, y: w * 0.5))
                    p.addLine(to: CGPoint(x: w * 0.12, y: w * 0.62))
                }
                .fill(Theme.soft)
                RoundedRectangle(cornerRadius: 2).fill(Theme.pencil)
                    .frame(width: w * 0.7, height: w * 0.23)
                    .position(x: w * 0.46, y: w * 0.5)
                Rectangle().fill(Theme.margin)
                    .frame(width: w * 0.15, height: w * 0.23)
                    .position(x: w * 0.73, y: w * 0.5)
            }
            .rotationEffect(.degrees(-35))
        }
    }
}
