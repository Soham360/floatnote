import AppKit

private final class NotePanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

@main
final class Floatnote: NSObject, NSApplicationDelegate, NSTextViewDelegate {
    private let noteFile = NoteFile()
    private let editor = NSTextView()
    private let status = NSTextField(labelWithString: "Saved on this Mac")
    private var panel: NSPanel!
    private var unsaved = false

    static func main() {
        let application = NSApplication.shared
        let delegate = Floatnote()
        application.delegate = delegate
        application.setActivationPolicy(.accessory)
        application.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()
        buildPanel()
        showNote()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard urls.contains(where: { $0.scheme == "floatnote-panel" && $0.host == "show" })
        else { return }
        showNote()
    }

    func applicationShouldHandleReopen(_ application: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showNote()
        return false
    }

    private func showNote() {
        guard let panel else { return }
        if !unsaved {
            do {
                let text = try noteFile.read()
                if editor.string != text { editor.string = text }
                status.stringValue = "Saved on this Mac"
            } catch {
                status.stringValue = "Could not load saved note"
            }
        }
        panel.orderFrontRegardless()
        panel.makeKey()
    }

    private func buildPanel() {
        let size = NSRect(x: 0, y: 0, width: 370, height: 365)
        panel = NotePanel(
            contentRect: size,
            styleMask: [.titled, .closable, .resizable, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.title = "Floatnote"
        panel.level = .floating
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        if #available(macOS 13.0, *) {
            panel.collectionBehavior.insert(.canJoinAllApplications)
        }
        panel.contentMinSize = NSSize(width: 250, height: 175)

        editor.isRichText = false
        editor.importsGraphics = false
        editor.isAutomaticQuoteSubstitutionEnabled = false
        editor.isAutomaticDashSubstitutionEnabled = false
        editor.isAutomaticLinkDetectionEnabled = false
        editor.allowsUndo = true
        editor.font = .systemFont(ofSize: 15)
        editor.isVerticallyResizable = true
        editor.autoresizingMask = [.width]
        editor.textContainerInset = NSSize(width: 8, height: 8)
        editor.textContainer?.widthTracksTextView = true
        editor.delegate = self
        editor.setAccessibilityLabel("Note")

        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 346, height: 307))
        scroll.borderType = .bezelBorder
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        editor.frame = NSRect(origin: .zero, size: scroll.contentSize)
        editor.minSize = .zero
        editor.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        scroll.documentView = editor

        status.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        status.textColor = .secondaryLabelColor
        let exportButton = NSButton(title: "Export .txt", target: self, action: #selector(exportNote))
        let content = NSView()
        panel.contentView = content
        for view in [scroll, status, exportButton] as [NSView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(view)
        }
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 12),
            scroll.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -12),
            scroll.topAnchor.constraint(equalTo: content.topAnchor, constant: 10),
            scroll.bottomAnchor.constraint(equalTo: exportButton.topAnchor, constant: -10),
            status.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            status.centerYAnchor.constraint(equalTo: exportButton.centerYAnchor),
            status.trailingAnchor.constraint(lessThanOrEqualTo: exportButton.leadingAnchor, constant: -8),
            exportButton.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
            exportButton.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -10),
        ])
        panel.initialFirstResponder = editor

        if !panel.setFrameUsingName("FloatnotePanel"), let screen = NSScreen.main {
            let visible = screen.visibleFrame
            panel.setFrameTopLeftPoint(NSPoint(x: visible.maxX - size.width - 24, y: visible.maxY - 24))
        }
        panel.setFrameAutosaveName("FloatnotePanel")
    }

    func textDidChange(_ notification: Notification) {
        do {
            try noteFile.write(editor.string)
            unsaved = false
            status.stringValue = "Saved on this Mac"
        } catch {
            unsaved = true
            status.stringValue = "Couldn’t save. Export a copy."
        }
    }

    @objc private func exportNote() {
        let save = NSSavePanel()
        save.nameFieldStringValue = "Floatnote.txt"
        let text = editor.string
        save.beginSheetModal(for: panel) { response in
            guard response == .OK, let url = save.url else { return }
            do {
                try text.write(to: url, atomically: true, encoding: .utf8)
            } catch {
                self.status.stringValue = "Couldn’t export note"
            }
        }
    }

    private func buildMenu() {
        let menu = NSMenu()
        let app = NSMenuItem()
        let appMenu = NSMenu()
        app.submenu = appMenu
        appMenu.addItem(withTitle: "Close Floatnote", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        appMenu.addItem(withTitle: "Quit Floatnote", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(app)

        let edit = NSMenuItem(title: "Edit", action: nil, keyEquivalent: "")
        let editMenu = NSMenu(title: "Edit")
        edit.submenu = editMenu
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        menu.addItem(edit)
        NSApplication.shared.mainMenu = menu
    }
}
