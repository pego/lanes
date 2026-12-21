// Claude Code's own memory, brought into the shared one. Claude Code keeps
// notes of its own per project, in claude-config/projects/<project>/memory/,
// which the color's other lanes can't see and which would drift away from the
// shared memory. Lanes reads them (never writes them) when a session starts
// through Lanes and after each answer, and saves each one as a memory.
//
//   lanes-mcp import --lane <folder>
//
// A model wrote these notes, so they're tagged like remember's: out of
// CLAUDE.md and AGENTS.md until the user keeps them.

import CryptoKit
import Foundation

enum Import {
    // What Lanes did with one note, in memory/.import/<lane>.json: deleting
    // an imported memory in Lanes doesn't bring it back, and an unchanged
    // note isn't read again.
    struct Entry: Codable, Equatable {
        var stamp: String       // the file's date and size
        var hash: String        // of the memory's text
        var color: String
        var id: String?         // nil: nothing saved (a secret, or already there)
    }

    static let maxFiles = 500
    static let maxBytes = 64 * 1024

    static func run(server: Server) {
        guard server.lane.provider == "claude", !Hooks.extractorOff(server) else { return }
        let fm = FileManager.default
        let stateDir = server.lanesDir + "/memory/.import"
        let stateFile = stateDir + "/" + server.lane.folder + ".json"
        let old = fm.contents(atPath: stateFile)
        // Unreadable: stop, or everything the user deleted would come back.
        guard var state = old.map({ try? JSONDecoder().decode([String: Entry].self, from: $0) }) ?? [:] else { return }
        // nil when the folder can't be listed: that isn't "every note is gone".
        guard let files = notes(server) else { return }
        if files.isEmpty && state.isEmpty { return }

        guard (try? fm.createDirectory(atPath: stateDir, withIntermediateDirectories: true)) != nil else { return }
        // One import per lane at a time; the other one is doing this work.
        let fd = open(stateDir + "/" + server.lane.folder + ".lock", O_CREAT | O_RDWR | O_CLOEXEC, 0o600)
        guard fd >= 0 else { return }
        defer { close(fd) }
        guard flock(fd, LOCK_EX | LOCK_NB) == 0 else { return }
        // Read again: another import may have just finished.
        if let data = fm.contents(atPath: stateFile) {
            guard let now = try? JSONDecoder().decode([String: Entry].self, from: data) else { return }
            state = now
        }
        let before = state
        let color = server.lane.color
        let store = server.store
        var known = Set(store.all().map { MemoryHooks.normalized($0.text) })

        for (key, entry) in state where files[key] == nil {
            withdraw(entry, color: color, store: store)
            state[key] = nil
        }
        for (key, path) in files.sorted(by: { $0.key < $1.key }) {
            guard let a = try? fm.attributesOfItem(atPath: path), let date = a[.modificationDate] as? Date,
                  let size = (a[.size] as? NSNumber)?.intValue, size <= maxBytes else { continue }
            let stamp = "\(Int(date.timeIntervalSince1970 * 1000))-\(size)"
            let last = state[key]
            if last?.stamp == stamp { continue }
            guard let markdown = try? String(contentsOfFile: path, encoding: .utf8) else { continue }
            let note = MemoryHooks.claudeCodeNote(markdown)
            let text = note?.text ?? ""
            let hash = digest(text)
            // Only its date or frontmatter changed.
            if let last, last.hash == hash {
                state[key]?.stamp = stamp
                continue
            }
            if let last { withdraw(last, color: color, store: store) }
            var entry = Entry(stamp: stamp, hash: hash, color: color, id: nil)
            // remember refuses a text with a secret in it; the part cut off
            // counts too.
            if let note, !note.hasSecret, known.isDisjoint(with: note.forms) {
                do {
                    entry.id = try store.remember(text, tags: [MemoryHooks.modelTag],
                                                  from: "Claude Code · " + server.lane.name, now: min(date, Date())).id
                    known.insert(MemoryHooks.normalized(text))
                } catch MemoryError.unwritable {
                    // Nothing recorded: the next import tries again.
                    state[key] = nil
                    continue
                } catch {}
            }
            state[key] = entry
        }
        guard state != before, let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: URL(fileURLWithPath: stateFile), options: .atomic)
    }

    // The note changed or is gone: its memory goes too, unless the user kept
    // or edited it, or the lane has another color now.
    static func withdraw(_ entry: Entry, color: String, store: MemoryStore) {
        guard let id = entry.id, entry.color == color, let m = store.all().first(where: { $0.id == id }),
              !m.isKept, digest(m.text) == entry.hash else { return }
        try? store.forget(id)
    }

    // Claude Code's notes in this lane, as "<project>/<file>": path. The
    // MEMORY.md beside them is only their index. Notes that another lane or
    // Claude Code outside Lanes reads too (a linked folder) aren't this
    // lane's to share, so a link that leaves the lane's folder is skipped.
    static func notes(_ server: Server) -> [String: String]? {
        let fm = FileManager.default
        let projects = server.lane.dir + "/claude-config/projects"
        guard fm.fileExists(atPath: projects) else { return [:] }
        let base = Hooks.canonical(projects)
        guard !Hooks.otherConfigDirs(server).contains(where: { Hooks.canonical($0 + "/projects") == base }),
              let folders = try? fm.contentsOfDirectory(atPath: projects) else { return nil }
        var out: [String: String] = [:]
        for folder in folders.sorted() {
            let dir = projects + "/" + folder + "/memory"
            // The extractor's own folder isn't one of the user's projects.
            guard !folder.hasSuffix("-Lanes-memory--extract"), fm.fileExists(atPath: dir) else { continue }
            guard let names = try? fm.contentsOfDirectory(atPath: dir) else { return nil }
            for name in names.sorted() where name.hasSuffix(".md") && !name.hasPrefix(".") && name != "MEMORY.md" {
                let path = Hooks.canonical(dir + "/" + name)
                guard path.hasPrefix(base + "/") else { continue }
                if out.count >= maxFiles { return out }
                out[folder + "/" + name] = path
            }
        }
        return out
    }

    static func digest(_ s: String) -> String {
        SHA256.hash(data: Data(s.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}
