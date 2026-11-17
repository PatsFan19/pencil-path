import Foundation
import XCTest
@testable import PencilPath

/// Decodes a single question from a JSON snippet.
func makeQuestion(_ json: String, file: StaticString = #filePath, line: UInt = #line) -> Question {
    do {
        return try JSONDecoder().decode(Question.self, from: Data(json.utf8))
    } catch {
        XCTFail("Bad test question JSON: \(error)", file: file, line: line)
        fatalError()
    }
}

/// A fresh temporary directory for one test.
func makeTempDir() -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("pp-tests-\(UUID().uuidString)", isDirectory: true)
    try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

/// The app bundle that holds the content (unit tests run inside the app).
var appBundle: Bundle { Bundle(for: ProgressStore.self) }
