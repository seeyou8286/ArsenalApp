import Foundation

// MARK: - API Response Models

struct FixturesResponse: Codable {
    let response: [FixtureWrapper]
}

struct FixtureWrapper: Codable {
    let fixture: FixtureDetail
    let league: LeagueInfo
    let teams: TeamsInfo
    let goals: GoalsInfo
    let score: ScoreInfo
}

struct FixtureDetail: Codable {
    let id: Int
    let date: String
    let status: FixtureStatus
    let venue: VenueInfo?
}

struct FixtureStatus: Codable {
    let short: String
    let long: String
    let elapsed: Int?
}

struct VenueInfo: Codable {
    let name: String?
    let city: String?
}

struct LeagueInfo: Codable {
    let id: Int
    let name: String
    let logo: String
    let round: String?
}

struct TeamsInfo: Codable {
    let home: TeamDetail
    let away: TeamDetail
}

struct TeamDetail: Codable {
    let id: Int
    let name: String
    let logo: String
    let winner: Bool?
}

struct GoalsInfo: Codable {
    let home: Int?
    let away: Int?
}

struct ScoreInfo: Codable {
    let halftime: GoalsInfo
    let fulltime: GoalsInfo
}

// MARK: - App Domain Models

struct Match: Identifiable {
    let id: Int
    let date: Date
    let homeTeam: Team
    let awayTeam: Team
    let homeGoals: Int?
    let awayGoals: Int?
    let status: MatchStatus
    let competition: Competition
    let round: String
    let venueName: String?

    var isArsenalHome: Bool {
        homeTeam.isArsenal
    }

    var opponent: Team {
        isArsenalHome ? awayTeam : homeTeam
    }

    var arsenalGoals: Int? {
        isArsenalHome ? homeGoals : awayGoals
    }

    var opponentGoals: Int? {
        isArsenalHome ? awayGoals : homeGoals
    }

    var result: MatchResult {
        guard let ag = arsenalGoals, let og = opponentGoals else { return .upcoming }
        if ag > og { return .win }
        if ag < og { return .loss }
        return .draw
    }

    var scoreText: String {
        guard let h = homeGoals, let a = awayGoals else { return "vs" }
        return "\(h) - \(a)"
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEEE HH:mm"
        return formatter.string(from: date)
    }

    var shortDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        return formatter.string(from: date)
    }
}

struct Team: Identifiable {
    let id: Int
    let name: String
    let logo: String

    var isArsenal: Bool {
        id == 57
    }

    var displayName: String {
        let nameMap: [Int: String] = [
            57: "阿森纳",
            65: "曼彻斯特城",
            66: "曼联",
            64: "利物浦",
            61: "切尔西",
            73: "热刺",
            397: "布莱顿",
            328: "伯恩利",
            63: "富勒姆",
            563: "西汉姆",
            354: "水晶宫",
            341: "利兹联",
            57307: "伊普斯维奇",
            1044: "伯恩茅斯",
            62: "埃弗顿",
            76: "狼队",
            402: "布伦特福德",
            67: "纽卡斯尔",
            498: "体育CP",
            3: "勒沃库森",
            78: "马德里竞技",
            654: "奥林匹亚科斯",
            930: "布拉格斯拉维亚",
            851: "布鲁日",
            108: "国际米兰",
            10601: "卡拉特",
            5: "拜仁慕尼黑",
            58: "阿斯顿维拉",
            351: "诺丁汉森林",
            71: "桑德兰",
            77: "毕尔巴鄂竞技",
        ]
        return nameMap[id] ?? name
    }
}

enum MatchStatus {
    case upcoming
    case live(elapsed: Int)
    case finished
    case postponed
    case cancelled

    var isFinished: Bool {
        if case .finished = self { return true }
        return false
    }

    var isLive: Bool {
        if case .live = self { return true }
        return false
    }

    var isUpcoming: Bool {
        if case .upcoming = self { return true }
        return false
    }
}

enum MatchResult {
    case win, loss, draw, upcoming

    var label: String {
        switch self {
        case .win: return "胜"
        case .loss: return "负"
        case .draw: return "平"
        case .upcoming: return ""
        }
    }

    var color: String {
        switch self {
        case .win: return "win"
        case .loss: return "loss"
        case .draw: return "draw"
        case .upcoming: return "upcoming"
        }
    }
}

struct Competition: Identifiable {
    let id: Int
    let name: String
    let logo: String

    var shortName: String {
        let map: [Int: String] = [
            39: "英超",
            2: "欧冠",
            45: "英格兰杯",
            48: "联赛杯",
        ]
        return map[id] ?? name
    }

    var tag: CompetitionTag {
        switch id {
        case 2001: return .ucl
        case 45, 48: return .cup
        default: return .epl
        }
    }
}

enum CompetitionTag {
    case epl, ucl, cup
}

// MARK: - Convenience Factory

extension Match {
    static func from(_ wrapper: FixtureWrapper) -> Match? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        guard let date = formatter.date(from: wrapper.fixture.date) else { return nil }

        let statusShort = wrapper.fixture.status.short
        let matchStatus: MatchStatus
        switch statusShort {
        case "NS", "TBD": matchStatus = .upcoming
        case "1H", "2H", "ET", "BT", "P", "LIVE", "HT":
            matchStatus = .live(elapsed: wrapper.fixture.status.elapsed ?? 0)
        case "FT", "AET", "PEN": matchStatus = .finished
        case "PST": matchStatus = .postponed
        case "CANC", "ABD": matchStatus = .cancelled
        default: matchStatus = .upcoming
        }

        let home = Team(id: wrapper.teams.home.id, name: wrapper.teams.home.name, logo: wrapper.teams.home.logo)
        let away = Team(id: wrapper.teams.away.id, name: wrapper.teams.away.name, logo: wrapper.teams.away.logo)
        let competition = Competition(id: wrapper.league.id, name: wrapper.league.name, logo: wrapper.league.logo)

        return Match(
            id: wrapper.fixture.id,
            date: date,
            homeTeam: home,
            awayTeam: away,
            homeGoals: wrapper.goals.home,
            awayGoals: wrapper.goals.away,
            status: matchStatus,
            competition: competition,
            round: wrapper.league.round ?? "",
            venueName: wrapper.fixture.venue?.name
        )
    }
}
