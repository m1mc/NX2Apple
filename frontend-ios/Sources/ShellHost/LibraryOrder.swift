import Foundation
import ShellUI

/// When a game was last played, in the game's own defaults suite. A separate key from the `launcher.<VAR>` choices,
/// so Reset to tested defaults keeps it.
public struct LastPlayedStore {
    public static let key = "shell.lastPlayed"
    private let defaults: UserDefaults
    public init(defaults: UserDefaults) { self.defaults = defaults }
    public var date: Date? { defaults.object(forKey: Self.key) as? Date }
    public func record(_ date: Date) { defaults.set(date, forKey: Self.key) }
}

/// The library's order: grouped by franchise / theme first, then playable state, then alphabetical by title.
/// Applied when the library loads or reloads, never on a single game's change of state, so nothing moves under the player's finger.
public enum LibraryOrder {
    public static let curatedOrder: [String] = [
        // 1. The Legend of Zelda series
        "01007EF00011E000", // 塞尔达传说：旷野之息
        "0100F2C0115B6000", // 塞尔达传说：王国之泪
        "0400486024DEC000", // 时之笛 重制版
        "01006BB00C6F0000", // 塞尔达传说 织梦岛
        // 2. Super Mario & Luigi series
        "0100000000010000", // 超级马力欧：奥德赛
        "010028600EBDA000", // 超级马力欧 3D世界 + 狂怒世界
        "010015100B514000", // 超级马力欧兄弟 惊奇
        "0100A3900C3E2000", // 纸片马力欧：折纸国王
        "0100965017338000", // 超级马力欧派对 空前盛会
        "0100DCA0064A6000", // 路易吉洋馆3
        // 3. Nintendo First-Party Classics
        "01004D300C5AE000", // 星之卡比：探索发现
        "0100B7C00933A000", // 皮克敏4
        "01006F8002326000", // 集合啦！动物森友会
        "0400380020056000", // 斯普拉遁：涂击队
        "0400E88025B1A000", // 星际火狐
        // 4. Ori series
        "010061D00DB74000", // 奥日与黑暗森林：终极版
        "01008DD013200000", // 奥日与萤火意志
        // 5. Co-op & Puzzle Platformers
        "010092A0172E4000", // 双人成行
        "0100E5D00CC0C000", // 毛线小精灵2
        "01004240237F6000", // 只只大冒险2
        "010066101A55A000", // 小小梦魇3
        // 6. RPG, Adventure & Board Games
        "0100A9D01C446000", // 勇者斗恶龙VII 重制版
        "0100A7C01B792000", // 我的世界：地下城2
        "01006BD018B54000", // 勇敢小骑士
        "010097F018538000", // 潜水员戴夫
        "0100092011764000", // 银星围棋 DX
    ]

    private static let curatedRank: [String: Int] = Dictionary(uniqueKeysWithValues: curatedOrder.enumerated().map { ($1, $0) })

    static func group(_ game: GameTile, lastPlayed: Date?) -> Int {
        if curatedRank[game.id.uppercased()] != nil { return 0 }
        if lastPlayed != nil { return 0 }
        switch game.state {
        case .playable: return 1
        case .joiningGameData: return 2
        case .needsGameData, .needsDataUpdate: return 3
        case .needsAppUpdate: return 4
        case .broken: return 5
        }
    }

    /// The ids in library order.
    public static func ids(of games: [GameTile], lastPlayed: [String: Date]) -> [String] {
        games.sorted { a, b in
            let (ra, rb) = (curatedRank[a.id.uppercased()], curatedRank[b.id.uppercased()])
            if let ra, let rb, ra != rb { return ra < rb }
            if ra != nil && rb == nil { return true }
            if ra == nil && rb != nil { return false }
            let (da, db) = (lastPlayed[a.id], lastPlayed[b.id])
            let (ga, gb) = (group(a, lastPlayed: da), group(b, lastPlayed: db))
            if ga != gb { return ga < gb }
            if let da, let db, da != db { return da > db }
            let byTitle = a.title.localizedCaseInsensitiveCompare(b.title)
            return byTitle == .orderedSame ? a.id < b.id : byTitle == .orderedAscending
        }.map(\.id)
    }
}
