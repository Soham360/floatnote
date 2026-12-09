import Foundation

private struct Request: Decodable {
    let command: String
    let previousNote: String?
}

private struct Reply: Encodable {
    let ok: Bool
    var error: String? = nil
}

private enum BridgeError: LocalizedError {
    case invalidMessage, applicationMissing, launchFailed

    var errorDescription: String? {
        switch self {
        case .invalidMessage: return "Floatnote received an invalid request."
        case .applicationMissing: return "Install the Floatnote Mac app and try again."
        case .launchFailed: return "macOS could not open the Floatnote panel."
        }
    }
}

@main
enum Bridge {
    static func main() {
        let reply: Reply
        do {
            let input = FileHandle.standardInput
            let header = try readExactly(4, from: input)
            let size = Int(header.withUnsafeBytes { $0.loadUnaligned(as: UInt32.self) })
            guard size > 0, size <= 64 * 1024 * 1024 else { throw BridgeError.invalidMessage }
            let request = try JSONDecoder().decode(Request.self, from: readExactly(size, from: input))
            guard request.command == "show" else { throw BridgeError.invalidMessage }

            let executable = URL(fileURLWithPath: CommandLine.arguments[0]).resolvingSymlinksInPath()
            let app = executable.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            guard FileManager.default.isExecutableFile(atPath: app.appendingPathComponent("Contents/MacOS/Floatnote").path)
            else { throw BridgeError.applicationMissing }

            try NoteFile().importIfEmpty(request.previousNote)
            let opener = Process()
            opener.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            opener.arguments = ["-g", "-a", app.path, "floatnote-panel://show"]
            opener.standardOutput = FileHandle.standardError
            opener.standardInput = FileHandle.nullDevice
            try opener.run()
            opener.waitUntilExit()
            guard opener.terminationStatus == 0 else { throw BridgeError.launchFailed }

            reply = Reply(ok: true)
        } catch {
            reply = Reply(ok: false, error: error.localizedDescription)
        }

        do {
            let body = try JSONEncoder().encode(reply)
            var size = UInt32(body.count)
            let header = withUnsafeBytes(of: &size) { Data($0) }
            try FileHandle.standardOutput.write(contentsOf: header + body)
        } catch {
            FileHandle.standardError.write(Data("Could not reply to Brave.\n".utf8))
        }
    }

    private static func readExactly(_ count: Int, from file: FileHandle) throws -> Data {
        var data = Data()
        while data.count < count {
            guard let chunk = try file.read(upToCount: count - data.count), !chunk.isEmpty
            else { throw BridgeError.invalidMessage }
            data.append(chunk)
        }
        return data
    }
}
