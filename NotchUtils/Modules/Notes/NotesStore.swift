import Foundation
import Combine

/// Persists a single text scratchpad to disk with debounced auto-save.
@MainActor
final class NotesStore: ObservableObject {

    @Published var text: String = ""

    /// File on disk. Exposed `internal` for unit testing with a temp URL.
    let fileURL: URL

    private var saveCancellable: AnyCancellable?

    // MARK: - Init

    /// Production init — uses the shared Application Support directory.
    convenience init() {
        let url = AppSupport.subdirectory("Notes").appendingPathComponent("scratchpad.txt")
        self.init(fileURL: url)
    }

    /// Injectable init for unit tests.
    init(fileURL: URL) {
        self.fileURL = fileURL
        text = (try? String(contentsOf: fileURL, encoding: .utf8)) ?? ""
        setupAutoSave()
    }

    // MARK: - Persistence

    private func setupAutoSave() {
        saveCancellable = $text
            .dropFirst()
            .debounce(for: .milliseconds(500), scheduler: RunLoop.main)
            .sink { [weak self] text in self?.save(text) }
    }

    /// Saves immediately. Called by the debounce sink; also available for tests.
    func save(_ text: String? = nil) {
        let content = text ?? self.text
        try? content.data(using: .utf8)?.write(to: fileURL, options: .atomic)
    }

    // MARK: - Derived

    /// First non-empty line, truncated to 50 chars. Used by DashboardView.
    var summary: String {
        let first = text
            .components(separatedBy: .newlines)
            .first(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }) ?? ""
        return first.isEmpty ? "Empty" : String(first.prefix(50))
    }
}
