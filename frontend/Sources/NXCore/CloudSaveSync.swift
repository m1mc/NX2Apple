import Foundation

/// A Mac game's cloud saves as the engine reads them (#499), and what its last session's log says about the sync.
///
/// Where the folder comes from, in dm/mac/launcher.c's order (docs/frontends.md, "The cloud saves folder"): the first
/// `DM_SAVE_SYNC` line of `~/Library/Application Support/nxnative/<title ID>/env.txt`, then of the app's own
/// `Contents/Resources/dm/env.txt`, then `cloudSaves.folder` in the app's preferences domain. `icloud` is iCloud Drive ›
/// nxnative Saves, `0` or an empty value is off. The save is `<folder>/<TITLE ID>/save.dmsync`, or `<folder>/save.dmsync` for a
/// folder that is already the game's own (dm/host/save_sync.c, cloud_file).
package enum CloudSaveSync {
    package static let key = "DM_SAVE_SYNC"
    /// The key in the app's preferences domain (dm/mac/launcher.c, cloud_saves_folder).
    package static let preferenceKey = "cloudSaves.folder"
    package static let icloudFolder = "nxnative Saves"

    /// Where the folder that counts was set.
    package enum Source: Equatable { case playerEnv, appEnv, preference, none }

    /// The folder setting that counts, as the engine resolves it.
    package struct Setting: Equatable {
        package var source: Source
        /// The value as written (`icloud`, a path, `0`), nil when nothing sets it.
        package var value: String?
        /// The folder it means, nil when cloud saves are off.
        package var folder: String?
        package init(source: Source, value: String?, folder: String?) { self.source = source; self.value = value; self.folder = folder }
        package var isOn: Bool { folder != nil }
    }

    /// The first `DM_SAVE_SYNC` value of an env.txt, read as launcher.c's env_file does: `KEY=VALUE` lines, `#` starts a comment,
    /// spaces around the key and at the end of the value are dropped, the first line for a key wins.
    package static func envValue(_ text: String) -> String? { envLine(text)?.value }

    private static func envLine(_ text: String) -> (index: Int, value: String, ending: String)? {
        for (i, raw) in text.components(separatedBy: "\n").enumerated() {
            let line = raw.drop(while: { $0 == " " || $0 == "\t" })
            guard !line.hasPrefix("#"), let eq = line.firstIndex(of: "="), eq != line.startIndex,
                  line[..<eq].trimmingCharacters(in: .whitespaces) == key else { continue }
            var value = String(line[line.index(after: eq)...])
            var ending = ""
            while let last = value.last, last == "\r" || last == " " || last == "\t" { ending = String(last) + ending; value.removeLast() }
            return (i, value, ending)
        }
        return nil
    }

    /// The folder a value means: nil for off (`0`, empty), iCloud Drive › nxnative Saves for `icloud`, else the path as written
    /// without a trailing slash.
    package static func folder(for value: String?, home: String = NSHomeDirectory()) -> String? {
        guard let value, !value.isEmpty, value != "0" else { return nil }
        if value == "icloud" { return home + "/Library/Mobile Documents/com~apple~CloudDocs/" + icloudFolder }
        var path = (value as NSString).expandingTildeInPath
        while path.count > 1 && path.hasSuffix("/") { path.removeLast() }
        return path
    }

    /// The setting that counts, from the two env.txt texts (nil when the file is missing) and the preference.
    package static func resolve(playerEnv: String?, appEnv: String?, preference: String?, home: String = NSHomeDirectory()) -> Setting {
        if let v = playerEnv.flatMap(envValue) { return Setting(source: .playerEnv, value: v, folder: folder(for: v, home: home)) }
        if let v = appEnv.flatMap(envValue) { return Setting(source: .appEnv, value: v, folder: folder(for: v, home: home)) }
        if let v = preference, !v.isEmpty { return Setting(source: .preference, value: v, folder: folder(for: v, home: home)) }
        return Setting(source: .none, value: nil, folder: nil)
    }

    private static let canonicalFolderNames: [String: String] = [
        "01007EF00011E000": "塞尔达传说旷野之息",
        "0100000000010000": "超级马力欧奥德赛",
        "0100A7C01B792000": "我的世界地下城2",
        "0100E5D00CC0C000": "毛线小精灵2",
        "01006F8002326000": "集合啦！动物森友会",
        "0100F2C0115B6000": "塞尔达传说王国之泪",
        "0100092011764000": "银星围棋DX",
        "0100C3601518C000": "文明7",
        "0100DCA0064A6000": "路易吉洋馆3",
        "010028600EBDA000": "超级马力欧3D世界+狂怒世界",
        "01004D300C5AE000": "星之卡比探索发现",
        "0100A9D01C446000": "勇者斗恶龙VII重制版",
        "0100A3900C3E2000": "纸片马力欧折纸国王",
        "01004240237F6000": "只只大冒险2",
        "010036F01706A000": "大山冒险奇迹之地",
        "010097F018538000": "潜水员戴夫",
        "01006BD018B54000": "勇敢小骑士",
        "010092A0172E4000": "双人成行",
        "010066101A55A000": "小小梦魇3",
        "0400380020056000": "斯普拉遁涂击队",
        "0400486024DEC000": "时之笛重制版",
        "010015100B514000": "超级马力欧兄弟惊奇",
        "0100965017338000": "超级马力欧派对空前盛会",
        "01006BB00C6F0000": "塞尔达传说织梦岛",
        "0100B7C00933A000": "皮克敏4",
        "010061D00DB74000": "奥日与黑暗森林终极版",
        "01008DD013200000": "奥日与萤火意志",
        "010022E013A1A000": "花之灵",
        "040032B023CA4000": "星轨豪华版",
        "0400E88025B1A000": "星际火狐",
        "01000A001E978000": "MIO轨道记忆",
        "0100CB90204BC000": "NBA弹跳",
        "0100778026330000": "足球传奇2025",
        "01005650262C8000": "足球杯2026",
        "01003AD01D316000": "拉娜之星",
        "010015401F89E000": "拉娜之星2",
    ]

    package static func folderName(forTitle title: String?, titleID: String) -> String? {
        let id = titleID.uppercased()
        if let canonical = canonicalFolderNames[id] { return canonical }
        guard let title, !title.isEmpty else { return nil }
        var clean = title
        for ch in ["：", ":", "/", "\\", " "] {
            clean = clean.replacingOccurrences(of: ch, with: "")
        }
        guard !clean.isEmpty, clean != ".", clean != "..", clean.caseInsensitiveCompare(id) != .orderedSame else { return nil }
        return clean
    }

    package static func isNX2AppleContainer(_ folder: URL, upperTitleID: String) -> Bool {
        let last = folder.lastPathComponent
        if last.caseInsensitiveCompare("NX2Apple") == .orderedSame { return true }
        let parent = folder.deletingLastPathComponent()
        if parent.lastPathComponent.caseInsensitiveCompare("NX2Apple") == .orderedSame { return true }
        let grandparent = parent.deletingLastPathComponent()
        return last.caseInsensitiveCompare(upperTitleID) == .orderedSame
            && grandparent.lastPathComponent.caseInsensitiveCompare("NX2Apple") == .orderedSame
    }

    /// `<folder>/<ChineseName>/save.dmsync` (or `<folder>/save.dmsync`) inside `NX2Apple` where TID subdirectories are disabled,
    /// and `<folder>/<TITLE ID>/save.dmsync` (or `<folder>/save.dmsync`) for legacy folders outside `NX2Apple`.
    package static func saveFile(folder: String, titleID: String, gameName: String? = nil) -> String {
        let id = titleID.uppercased()
        var clean = folder
        while clean.count > 1 && clean.hasSuffix("/") { clean.removeLast() }
        let url = URL(fileURLWithPath: clean, isDirectory: true)
        let last = url.lastPathComponent
        let resolvedName = folderName(forTitle: gameName, titleID: id)
        if isNX2AppleContainer(url, upperTitleID: id) {
            if last.caseInsensitiveCompare("NX2Apple") == .orderedSame {
                if let name = resolvedName { return clean + "/" + name + "/save.dmsync" }
                return clean + "/save.dmsync"
            }
            if last.caseInsensitiveCompare(id) == .orderedSame {
                let parent = url.deletingLastPathComponent()
                if parent.lastPathComponent.caseInsensitiveCompare("NX2Apple") == .orderedSame {
                    if let name = resolvedName { return parent.path + "/" + name + "/save.dmsync" }
                    return parent.path + "/save.dmsync"
                }
                return parent.path + "/save.dmsync"
            }
            return clean + "/save.dmsync"
        }
        if last.uppercased() == id || (resolvedName.map { last == $0 } ?? false) {
            return clean + "/save.dmsync"
        }
        return clean + "/" + id + "/save.dmsync"
    }

    /// The player's env.txt with its first `DM_SAVE_SYNC` line set to `value`, or the line added at the end when it has none.
    /// Comments and every other line stay as they are.
    package static func settingEnv(_ text: String?, to value: String) -> String {
        let text = text ?? ""
        var lines = text.components(separatedBy: "\n")
        if let line = envLine(text) {
            lines[line.index] = "\(key)=\(value)\(line.ending)"
            return lines.joined(separator: "\n")
        }
        let body = text.isEmpty || text.hasSuffix("\n") ? text : text + "\n"
        return body + "\(key)=\(value)\n"
    }

    /// What the folder holds for the game: a notice before the first play, so a wrong folder shows (#490).
    package enum FolderCheck: Equatable { case missing, noSave, hasSave(Date?) }

    package static func check(folder: String, titleID: String, gameName: String? = nil, fm: FileManager = .default) -> FolderCheck {
        var isDir: ObjCBool = false
        guard fm.fileExists(atPath: folder, isDirectory: &isDir), isDir.boolValue else { return .missing }
        let file = saveFile(folder: folder, titleID: titleID, gameName: gameName)
        guard fm.fileExists(atPath: file) else { return .noSave }
        return .hasSave((try? fm.attributesOfItem(atPath: file))?[.modificationDate] as? Date)
    }

    /// What the last session's log says about the sync: the last result of the `save sync:` lines (dm/host/save_sync.c).
    package enum LogState: Equatable {
        case off(String)              // "off: <why>"
        case inStep                   // the save here and the cloud's are the same
        case broughtIn(String)        // a newer save came from the cloud, from the device named
        case waitingToSend            // this device's save is newer and goes to the cloud, and no send followed in this log
        case sent(String)             // "sent: <n> files, saved <time>, to <file>": the part before ", to"
        case offline                  // the cloud's save could not be read in time: sent later
        case waitingForChoice         // both changed: neither replaced the other, the launcher asks at the next start (#957)
        case nothingYet               // no save here or in the cloud yet
        case failed(String)           // a [RED] line, its text
    }

    /// The state the log ends with, nil when the session did not sync (cloud saves off, or the game never mounted its save).
    package static func state(fromLog text: String) -> LogState? {
        var state: LogState?
        for raw in text.split(separator: "\n", omittingEmptySubsequences: true) {
            let line = String(raw)
            guard let at = line.range(of: "save sync: ") else { continue }
            let message = String(line[at.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
            if line.contains("[RED] save sync:") { state = .failed(message); continue }
            if message.hasPrefix("off: ") { state = .off(String(message.dropFirst(5))) }
            else if message.hasPrefix("sent: ") {
                let detail = message.dropFirst(6)
                state = .sent(String(detail.range(of: ", to ").map { detail[..<$0.lowerBound] } ?? detail))
            }
            else if message == "in step with the cloud" { state = .inStep }
            else if message.hasPrefix("brought in the cloud's save") {
                let from = message.range(of: "(from ").flatMap { r in message[r.upperBound...].range(of: ", saved ").map { String(message[r.upperBound..<$0.lowerBound]) } }
                state = .broughtIn(from ?? "")
            }
            else if message.hasPrefix("this device's save") && message.hasSuffix("it goes to the cloud") { state = .waitingToSend }
            else if message.hasSuffix("cannot be read now; sending later") || message.hasPrefix("the cloud's save did not come within") { state = .offline }
            else if message == "no save here or in the cloud yet" { state = .nothingYet }
            else if message.hasPrefix("both changed: ") || (message.hasPrefix("not sent: ") && message.hasSuffix("until the player chooses at the next start")) { state = .waitingForChoice }
        }
        return state
    }
}
