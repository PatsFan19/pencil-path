import SwiftUI

/// A gate that keeps children out of the grown-up area (required for Kids Category apps).
/// It asks a two-digit multiplication written in words, typed as a number. Grades 3–5 kids practice
/// multiplication, so the numbers are 12–19 times 12–19 and spelled out to make it harder to guess.
struct GateChallenge: Equatable {
    let a: Int
    let b: Int
    var answer: Int { a * b }
    var question: String { "What is \(GateChallenge.words(a)) times \(GateChallenge.words(b))?" }

    static func random() -> GateChallenge {
        GateChallenge(a: Int.random(in: 12...19), b: Int.random(in: 12...19))
    }

    func accepts(_ typed: String) -> Bool {
        Int(typed.trimmingCharacters(in: .whitespaces)) == answer
    }

    static func words(_ n: Int) -> String {
        let teens = ["twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
        return (12...19).contains(n) ? teens[n - 12] : String(n)
    }
}

struct ParentalGateView: View {
    let onPass: () -> Void
    let onCancel: () -> Void

    @State private var challenge = GateChallenge.random()
    @State private var typed = ""
    @State private var wrong = false
    @FocusState private var focused: Bool

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 40))
                        .foregroundColor(Theme.soft)
                        .accessibilityHidden(true)
                    Text("For grown-ups")
                        .font(Theme.font(.title, weight: .heavy))
                    Text("To open the parent area, answer this question.")
                        .font(Theme.font(.body))
                        .foregroundColor(Theme.soft)
                    Text(challenge.question)
                        .font(Theme.font(.title3, weight: .bold))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("gateQuestion")
                    TextField("Answer", text: $typed)
                        .keyboardType(.numberPad)
                        .font(Theme.font(.title2))
                        .padding(.horizontal, 14)
                        .frame(minHeight: Theme.tapSize)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.paper))
                        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.rule, lineWidth: 2))
                        .focused($focused)
                        .accessibilityIdentifier("gateAnswer")
                    if wrong {
                        Text("That's not right. Here's a new question.")
                            .font(Theme.font(.body, weight: .bold))
                            .foregroundColor(Theme.bad)
                    }
                    Button("Continue") { check() }
                        .buttonStyle(PencilButtonStyle())
                        .disabled(typed.isEmpty)
                        .accessibilityIdentifier("gateContinue")
                }
                .foregroundColor(Theme.ink)
                .padding(20)
                .readableWidth()
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", action: onCancel) }
            }
        }
        .navigationViewStyle(.stack)
        .onAppear { focused = true }
    }

    private func check() {
        if challenge.accepts(typed) {
            onPass()
        } else {
            wrong = true
            typed = ""
            challenge = GateChallenge.random()
        }
    }
}
