import Foundation

struct NoteFile {
    let url: URL

    init(base: URL = FileManager.default.homeDirectoryForCurrentUser) {
        url = base.appendingPathComponent("Library/Application Support/Floatnote/Note.txt")
    }

    func read() throws -> String {
        do {
            return try String(contentsOf: url, encoding: .utf8)
        } catch let error as NSError where error.domain == NSCocoaErrorDomain
            && error.code == NSFileReadNoSuchFileError {
            return ""
        }
    }

    func write(_ text: String, overwrite: Bool = true) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        try Data(text.utf8).write(to: url, options: overwrite ? .atomic : .withoutOverwriting)
    }

    func importIfEmpty(_ text: String?) throws {
        guard let text, !text.isEmpty else { return }
        do {
            try write(text, overwrite: false)
        } catch let error as NSError where error.domain == NSCocoaErrorDomain
            && error.code == NSFileWriteFileExistsError {
            // A native note already exists. Keep the previous browser copy available.
        }
    }
}
