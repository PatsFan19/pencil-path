import Foundation
import UIKit

/// The parent area's view of one writer's progress, and the exportable summary built from it.
struct ProgressReport {
    struct GradeSummary: Equatable {
        let grade: Int
        let lessonsDone: Int
        let lessonsTotal: Int
        let stars: Int
        let starsPossible: Int
        let writingDone: Int
        let writingTotal: Int
    }

    struct PracticeItem: Equatable {
        let lessonID: String
        let title: String
        let where_: String
        let stars: Int
        let wrong: Int
    }

    let profile: Profile
    let grades: [GradeSummary]
    /// Lessons with 1 star, or 3+ wrong answers on the latest try, in path order.
    let needsPractice: [PracticeItem]
    let streak: Int

    init(profile: Profile, library: ContentLibrary, today: Date = Date()) {
        self.profile = profile
        streak = DayKey.streak(activeDays: profile.activeDays, today: today)
        var grades: [GradeSummary] = []
        var practice: [PracticeItem] = []
        for grade in ContentLibrary.supportedGrades {
            let steps = library.steps(grade: grade)
            guard !steps.isEmpty else { continue }
            let lessons = steps.filter { $0.kind != .writing }
            let writing = steps.filter { $0.kind == .writing }
            grades.append(GradeSummary(
                grade: grade,
                lessonsDone: lessons.filter { profile.lessons[$0.id] != nil }.count,
                lessonsTotal: lessons.count,
                stars: lessons.reduce(0) { $0 + profile.stars($1.id) },
                starsPossible: lessons.count * 3,
                writingDone: writing.filter { profile.writing[$0.id]?.done == true }.count,
                writingTotal: writing.count))
            for step in lessons {
                guard let record = profile.lessons[step.id], record.needsPractice else { continue }
                practice.append(PracticeItem(lessonID: step.id, title: step.title,
                                             where_: "Grade \(grade), Week \(step.weekNumber), \(step.dayLabel)",
                                             stars: record.bestStars, wrong: record.lastWrong))
            }
        }
        self.grades = grades
        needsPractice = practice
    }

    /// Plain-text summary for the share sheet.
    func text(generated date: Date = Date()) -> String {
        let df = DateFormatter()
        df.dateStyle = .long
        var lines = ["Pencil Path progress for \(profile.name)",
                     "Current grade: \(profile.grade)",
                     "Report date: \(df.string(from: date))",
                     "Day streak: \(streak)",
                     ""]
        for g in grades where g.lessonsDone > 0 || g.writingDone > 0 || g.grade == profile.grade {
            lines.append("Grade \(g.grade)")
            lines.append("  Lessons finished: \(g.lessonsDone) of \(g.lessonsTotal)")
            lines.append("  Stars: \(g.stars) of \(g.starsPossible)")
            lines.append("  Writing challenges finished: \(g.writingDone) of \(g.writingTotal)")
            lines.append("")
        }
        lines.append("Skills that need practice")
        if needsPractice.isEmpty {
            lines.append("  None right now. Great work!")
        } else {
            for item in needsPractice {
                lines.append("  \(item.title) (\(item.where_)): \(item.stars) star\(item.stars == 1 ? "" : "s"), \(item.wrong) wrong on the latest try")
            }
        }
        return lines.joined(separator: "\n")
    }

    /// A simple one-or-more page PDF of the same summary, drawn with UIKit (works on iOS 15).
    func pdf(generated date: Date = Date()) -> Data {
        let page = CGRect(x: 0, y: 0, width: 612, height: 792)   // US Letter in points
        let margin: CGFloat = 54
        let renderer = UIGraphicsPDFRenderer(bounds: page)
        let body = text(generated: date)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12),
            .foregroundColor: UIColor.black,
        ]
        let attributed = NSAttributedString(string: body, attributes: attributes)
        let framesetter = CTFramesetterCreateWithAttributedString(attributed)
        return renderer.pdfData { ctx in
            var location = 0
            let textRect = page.insetBy(dx: margin, dy: margin)
            repeat {
                ctx.beginPage()
                let cg = ctx.cgContext
                cg.saveGState()
                // Core Text draws with a flipped y-axis.
                cg.translateBy(x: 0, y: page.height)
                cg.scaleBy(x: 1, y: -1)
                let path = CGPath(rect: CGRect(x: textRect.minX, y: margin, width: textRect.width, height: textRect.height), transform: nil)
                let frame = CTFramesetterCreateFrame(framesetter, CFRange(location: location, length: 0), path, nil)
                CTFrameDraw(frame, cg)
                cg.restoreGState()
                let visible = CTFrameGetVisibleStringRange(frame)
                location += visible.length
                if visible.length == 0 { break }
            } while location < attributed.length
        }
    }
}
