import Cocoa

// Finder launches this app when a .json / .txt file is double-clicked.
// Each run opens one Ghostty window with the files in Neovim.

func shQuote(_ s: String) -> String {
    "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'"
}

final class Delegate: NSObject, NSApplicationDelegate {
    func application(_ sender: NSApplication, openFiles filenames: [String]) {
        if !filenames.isEmpty {
            let files = filenames.map(shQuote).joined(separator: " ")
            let cmd = "shell:/bin/zsh -lic \(shQuote("exec nvim \"$@\"")) zsh \(files)"
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            p.arguments = ["-na", "/Applications/Ghostty.app", "--args", "--initial-command=\(cmd)"]
            do {
                try p.run()
                p.waitUntilExit()
                sender.reply(toOpenOrPrint: .success)
            } catch {
                sender.reply(toOpenOrPrint: .failure)
            }
        }
        sender.terminate(nil)
    }
}

let app = NSApplication.shared
let delegate = Delegate()
app.delegate = delegate
app.run()
