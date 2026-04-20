import Foundation

struct MockData {

    static let arsenal = Team(id: 42, name: "Arsenal FC", logo: "https://media.api-sports.io/football/teams/42.png")

    static func opponent(_ id: Int, _ name: String) -> Team {
        Team(id: id, name: name, logo: "https://media.api-sports.io/football/teams/\(id).png")
    }

    static let epl = Competition(id: 39, name: "Premier League", logo: "")
    static let ucl = Competition(id: 2, name: "UEFA Champions League", logo: "")

    static func makeDate(_ str: String) -> Date {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm"
        f.timeZone = TimeZone(identifier: "Asia/Shanghai")
        return f.date(from: str) ?? Date()
    }

    static let matches: [Match] = [
        // ---- 已结束的英超比赛 ----
        Match(
            id: 1001, date: makeDate("2026-03-02 00:30"),
            homeTeam: arsenal, awayTeam: opponent(49, "Chelsea"),
            homeGoals: 2, awayGoals: 1,
            status: .finished, competition: epl, round: "Round 27", venueName: "Emirates Stadium"
        ),
        Match(
            id: 1002, date: makeDate("2026-02-23 00:30"),
            homeTeam: opponent(47, "Tottenham"), awayTeam: arsenal,
            homeGoals: 1, awayGoals: 4,
            status: .finished, competition: epl, round: "Round 26", venueName: "Tottenham Hotspur Stadium"
        ),
        Match(
            id: 1003, date: makeDate("2026-02-13 04:00"),
            homeTeam: opponent(55, "Brentford"), awayTeam: arsenal,
            homeGoals: 1, awayGoals: 1,
            status: .finished, competition: epl, round: "Round 25", venueName: "Gtech Community Stadium"
        ),
        Match(
            id: 1004, date: makeDate("2026-04-12 19:30"),
            homeTeam: arsenal, awayTeam: opponent(35, "Bournemouth"),
            homeGoals: 1, awayGoals: 2,
            status: .finished, competition: epl, round: "Round 31", venueName: "Emirates Stadium"
        ),
        // ---- 已结束的欧冠比赛 ----
        Match(
            id: 2001, date: makeDate("2026-03-18 04:00"),
            homeTeam: arsenal, awayTeam: opponent(168, "Bayer Leverkusen"),
            homeGoals: 2, awayGoals: 0,
            status: .finished, competition: ucl, round: "Round of 16", venueName: "Emirates Stadium"
        ),
        Match(
            id: 2002, date: makeDate("2026-04-08 03:00"),
            homeTeam: opponent(1, "Sporting CP"), awayTeam: arsenal,
            homeGoals: 0, awayGoals: 1,
            status: .finished, competition: ucl, round: "Quarter-final", venueName: "Estádio José Alvalade"
        ),
        // ---- 即将到来的欧冠 ----
        Match(
            id: 2003, date: makeDate("2026-04-16 03:00"),
            homeTeam: arsenal, awayTeam: opponent(1, "Sporting CP"),
            homeGoals: nil, awayGoals: nil,
            status: .upcoming, competition: ucl, round: "Quarter-final", venueName: "Emirates Stadium"
        ),
        // ---- 即将到来的英超 ----
        Match(
            id: 1005, date: makeDate("2026-04-19 23:30"),
            homeTeam: opponent(50, "Manchester City"), awayTeam: arsenal,
            homeGoals: nil, awayGoals: nil,
            status: .upcoming, competition: epl, round: "Round 32", venueName: "Etihad Stadium"
        ),
        Match(
            id: 1006, date: makeDate("2026-04-26 00:30"),
            homeTeam: arsenal, awayTeam: opponent(34, "Newcastle"),
            homeGoals: nil, awayGoals: nil,
            status: .upcoming, competition: epl, round: "Round 33", venueName: "Emirates Stadium"
        ),
        Match(
            id: 1007, date: makeDate("2026-05-03 00:30"),
            homeTeam: arsenal, awayTeam: opponent(36, "Fulham"),
            homeGoals: nil, awayGoals: nil,
            status: .upcoming, competition: epl, round: "Round 34", venueName: "Emirates Stadium"
        ),
        Match(
            id: 1008, date: makeDate("2026-05-10 23:30"),
            homeTeam: opponent(48, "West Ham"), awayTeam: arsenal,
            homeGoals: nil, awayGoals: nil,
            status: .upcoming, competition: epl, round: "Round 35", venueName: "London Stadium"
        ),
        Match(
            id: 1009, date: makeDate("2026-05-17 22:00"),
            homeTeam: arsenal, awayTeam: opponent(55, "Burnley"),
            homeGoals: nil, awayGoals: nil,
            status: .upcoming, competition: epl, round: "Round 36", venueName: "Emirates Stadium"
        ),
        Match(
            id: 1010, date: makeDate("2026-05-24 23:00"),
            homeTeam: opponent(52, "Crystal Palace"), awayTeam: arsenal,
            homeGoals: nil, awayGoals: nil,
            status: .upcoming, competition: epl, round: "Round 37", venueName: "Selhurst Park"
        ),
    ].sorted { $0.date < $1.date }
}
