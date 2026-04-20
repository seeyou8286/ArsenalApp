import SwiftUI

// MARK: - Scorer Models

struct ScorersResponse: Codable {
    let scorers: [ScorerEntry]
}

struct ScorerEntry: Codable {
    let player: ScorerPlayer
    let team: ScorerTeam?
    let goals: Int?
    let assists: Int?
    let penalties: Int?
    let playedMatches: Int?
}

struct ScorerPlayer: Codable {
    let id: Int
    let name: String
}

struct ScorerTeam: Codable {
    let id: Int
}

// MARK: - Player Matches Models

struct PersonMatchesResponse: Codable {
    let matches: [PersonMatch]
}

struct PersonMatch: Codable {
    let id: Int
    let utcDate: String
    let status: String
    let competition: PersonMatchCompetition
    let homeTeam: PersonMatchTeam
    let awayTeam: PersonMatchTeam
    let score: PersonMatchScore
}

struct PersonMatchCompetition: Codable {
    let id: Int
    let name: String
}

struct PersonMatchTeam: Codable {
    let id: Int?
    let name: String
}

struct PersonMatchScore: Codable {
    let fullTime: PersonMatchGoals
}

struct PersonMatchGoals: Codable {
    let home: Int?
    let away: Int?
}

// MARK: - TheSportsDB Models

struct SportsDBResponse: Codable {
    let player: [SportsDBPlayer]?
}

struct SportsDBPlayer: Codable {
    let strThumb: String?
    let strCutout: String?
    let strRender: String?
}

// MARK: - Player Stats Model

struct PlayerStats {
    var eplGoals: Int = 0
    var eplAssists: Int = 0
    var eplPenalties: Int = 0
    var eplMatches: Int = 0
    var uclGoals: Int = 0
    var uclAssists: Int = 0
    var uclMatches: Int = 0
    var recentMatches: [PersonMatch] = []

    var totalGoals: Int { eplGoals + uclGoals }
    var totalAssists: Int { eplAssists + uclAssists }
    var totalMatches: Int { eplMatches + uclMatches }
}

// MARK: - Player Detail ViewModel

@MainActor
class PlayerDetailViewModel: ObservableObject {
    @Published var stats: PlayerStats?
    @Published var photoURL: String?
    @Published var isLoading = false
    @Published var errorMessage: String?

    static var eplScorersCache: [ScorerEntry]?
    static var uclScorersCache: [ScorerEntry]?
    static var photoCache: [String: String] = [:]

    func fetchStats(for player: PlayerPerson) async {
        isLoading = true
        errorMessage = nil

        async let statsTask: Void = fetchStatsOnly(for: player)
        async let photoTask: Void = fetchPhoto(for: player.name)

        await statsTask
        await photoTask

        isLoading = false
    }

    private func fetchStatsOnly(for player: PlayerPerson) async {
        do {
            async let eplTask = fetchScorers(competition: "PL")
            async let uclTask = fetchScorers(competition: "CL")
            async let matchesTask = fetchPlayerMatches(playerID: player.id)

            let (epl, ucl, matches) = try await (eplTask, uclTask, matchesTask)

            var playerStats = PlayerStats()

            if let eplEntry = epl.first(where: { $0.player.id == player.id }) {
                playerStats.eplGoals = eplEntry.goals ?? 0
                playerStats.eplAssists = eplEntry.assists ?? 0
                playerStats.eplPenalties = eplEntry.penalties ?? 0
            }

            if let uclEntry = ucl.first(where: { $0.player.id == player.id }) {
                playerStats.uclGoals = uclEntry.goals ?? 0
                playerStats.uclAssists = uclEntry.assists ?? 0
            }

            let finished = matches.filter { $0.status == "FINISHED" }
            playerStats.eplMatches = finished.filter { $0.competition.id == 2021 }.count
            playerStats.uclMatches = finished.filter { $0.competition.id == 2001 }.count
            playerStats.recentMatches = Array(finished.prefix(5))

            stats = playerStats
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func fetchPhoto(for name: String) async {
        // 先查缓存
        if let cached = PlayerDetailViewModel.photoCache[name] {
            photoURL = cached.isEmpty ? nil : cached
            return
        }

        let encodedName = name.replacingOccurrences(of: " ", with: "_")
        guard let url = URL(string: "https://www.thesportsdb.com/api/v1/json/123/searchplayers.php?p=\(encodedName)") else { return }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode(SportsDBResponse.self, from: data)
            let photoStr = decoded.player?.first?.strThumb
                        ?? decoded.player?.first?.strCutout
                        ?? ""
            PlayerDetailViewModel.photoCache[name] = photoStr
            photoURL = photoStr.isEmpty ? nil : photoStr
        } catch {
            PlayerDetailViewModel.photoCache[name] = ""
        }
    }

    private func fetchScorers(competition: String) async throws -> [ScorerEntry] {
        if competition == "PL", let cached = PlayerDetailViewModel.eplScorersCache { return cached }
        if competition == "CL", let cached = PlayerDetailViewModel.uclScorersCache { return cached }

        let url = URL(string: "\(APIConfig.baseURL)/competitions/\(competition)/scorers?limit=100")!
        var request = URLRequest(url: url)
        request.setValue(APIConfig.apiKey, forHTTPHeaderField: "X-Auth-Token")
        request.timeoutInterval = 15

        let (data, _) = try await URLSession.shared.data(for: request)
        let decoded = try JSONDecoder().decode(ScorersResponse.self, from: data)

        if competition == "PL" { PlayerDetailViewModel.eplScorersCache = decoded.scorers }
        if competition == "CL" { PlayerDetailViewModel.uclScorersCache = decoded.scorers }

        return decoded.scorers
    }

    private func fetchPlayerMatches(playerID: Int) async throws -> [PersonMatch] {
        let urlString = "\(APIConfig.baseURL)/persons/\(playerID)/matches?competitions=PL,CL&limit=60&dateFrom=2025-08-01&dateTo=2026-06-30"
        guard let url = URL(string: urlString) else { throw NetworkError.invalidURL }

        var request = URLRequest(url: url)
        request.setValue(APIConfig.apiKey, forHTTPHeaderField: "X-Auth-Token")
        request.timeoutInterval = 15

        let (data, _) = try await URLSession.shared.data(for: request)
        let decoded = try JSONDecoder().decode(PersonMatchesResponse.self, from: data)

        return decoded.matches.filter {
            $0.homeTeam.id == APIConfig.arsenalID || $0.awayTeam.id == APIConfig.arsenalID
        }
    }
}

// MARK: - Player Detail View

struct PlayerDetailView: View {
    let player: PlayerPerson
    @StateObject private var viewModel = PlayerDetailViewModel()

    var body: some View {
        ZStack {
            Color(red: 0.95, green: 0.95, blue: 0.95).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 12) {

                    PlayerDetailHeader(player: player, photoURL: viewModel.photoURL)
                        .padding(.horizontal, 16)
                        .padding(.top, 16)

                    if viewModel.isLoading {
                        VStack(spacing: 12) {
                            ProgressView().scaleEffect(1.2)
                            Text("加载数据中...").font(.caption).foregroundColor(.gray)
                        }
                        .padding(.top, 40)
                    } else if let error = viewModel.errorMessage {
                        Text(error).font(.caption).foregroundColor(.red).padding()
                    } else if let stats = viewModel.stats {
                        StatsSection(stats: stats).padding(.horizontal, 16)
                        CompBreakdown(stats: stats).padding(.horizontal, 16)
                        if !stats.recentMatches.isEmpty {
                            RecentMatchesSection(matches: stats.recentMatches)
                                .padding(.horizontal, 16)
                        }
                    }

                    Color.clear.frame(height: 20)
                }
            }
        }
        .navigationTitle(player.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.fetchStats(for: player) }
    }
}

// MARK: - Header with Photo

struct PlayerDetailHeader: View {
    let player: PlayerPerson
    let photoURL: String?

    var body: some View {
        HStack(spacing: 16) {

            // 头像
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(player.positionGroup.color.opacity(0.12))
                    .frame(width: 90, height: 90)

                if let urlStr = photoURL, let url = URL(string: urlStr) {
                    CachedAsyncImage(url: urlStr, size: 90)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                } else {
                    // 无头像时显示号码+国旗
                    VStack(spacing: 2) {
                        if let num = player.shirtNumber {
                            Text("\(num)")
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(player.positionGroup.color)
                        }
                        Text(player.flagEmoji).font(.title2)
                    }
                }
            }

            // 信息
            VStack(alignment: .leading, spacing: 6) {
                Text(player.name)
                    .font(.title3).fontWeight(.bold).foregroundColor(.black)

                Text(player.displayPosition)
                    .font(.caption).fontWeight(.medium)
                    .foregroundColor(player.positionGroup.color)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(player.positionGroup.color.opacity(0.12))
                    )

                HStack(spacing: 10) {
                    if let num = player.shirtNumber {
                        Label("#\(num)", systemImage: "tshirt.fill")
                            .font(.caption).foregroundColor(.gray)
                    }
                    if let age = player.age {
                        Label("\(age)岁", systemImage: "birthday.cake")
                            .font(.caption).foregroundColor(.gray)
                    }
                }

                HStack(spacing: 4) {
                    Text(player.flagEmoji)
                    if let nat = player.nationality {
                        Text(nat).font(.caption).foregroundColor(.gray)
                    }
                }
            }
            Spacer()
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Stats Section

struct StatsSection: View {
    let stats: PlayerStats

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("本赛季数据")
                .font(.caption).fontWeight(.semibold).foregroundColor(.gray).padding(.leading, 4)

            HStack(spacing: 10) {
                BigStatCard(value: "\(stats.totalMatches)", label: "队伍赛数", icon: "figure.run", color: .blue)
                BigStatCard(value: "\(stats.totalGoals)", label: "进球", icon: "soccerball", color: Color(red: 0.86, green: 0.11, blue: 0.18))
                BigStatCard(value: "\(stats.totalAssists)", label: "助攻", icon: "hand.thumbsup.fill", color: .green)
                BigStatCard(value: "\(stats.eplPenalties)", label: "点球", icon: "scope", color: .orange)
            }

            Text("* 队伍赛数为阿森纳本赛季参赛场次，非球员实际上场数")
                .font(.caption2).foregroundColor(.gray).padding(.leading, 4)
        }
    }
}

struct BigStatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 18)).foregroundColor(color)
            Text(value).font(.system(size: 22, weight: .bold)).foregroundColor(.black)
            Text(label).font(.caption2).foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Competition Breakdown

struct CompBreakdown: View {
    let stats: PlayerStats

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("赛事分项")
                .font(.caption).fontWeight(.semibold).foregroundColor(.gray).padding(.leading, 4)

            VStack(spacing: 0) {
                CompRow(name: "英超",
                        color: Color(red: 0.70, green: 0.95, blue: 0.75),
                        matches: stats.eplMatches,
                        goals: stats.eplGoals,
                        assists: stats.eplAssists)
                Divider().padding(.horizontal, 14)
                CompRow(name: "欧冠",
                        color: Color(red: 0.75, green: 0.80, blue: 1.0),
                        matches: stats.uclMatches,
                        goals: stats.uclGoals,
                        assists: stats.uclAssists)
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

struct CompRow: View {
    let name: String
    let color: Color
    let matches: Int
    let goals: Int
    let assists: Int

    var body: some View {
        HStack {
            Text(name)
                .font(.caption2).fontWeight(.bold).foregroundColor(.black)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 5).fill(color))
            Spacer()
            HStack(spacing: 20) {
                CompStat(value: matches, label: "场次")
                CompStat(value: goals, label: "进球")
                CompStat(value: assists, label: "助攻")
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
    }
}

struct CompStat: View {
    let value: Int
    let label: String

    var body: some View {
        VStack(spacing: 1) {
            Text("\(value)").font(.system(size: 16, weight: .semibold)).foregroundColor(.black)
            Text(label).font(.system(size: 9)).foregroundColor(.gray)
        }
    }
}

// MARK: - Recent Matches

struct RecentMatchesSection: View {
    let matches: [PersonMatch]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("最近比赛")
                .font(.caption).fontWeight(.semibold).foregroundColor(.gray).padding(.leading, 4)

            VStack(spacing: 0) {
                ForEach(matches, id: \.id) { match in
                    RecentMatchRow(match: match)
                    if match.id != matches.last?.id {
                        Divider().padding(.horizontal, 14)
                    }
                }
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

struct RecentMatchRow: View {
    let match: PersonMatch

    var formattedDate: String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        guard let date = formatter.date(from: match.utcDate) else { return "" }
        let df = DateFormatter()
        df.locale = Locale(identifier: "zh_CN")
        df.dateFormat = "M月d日"
        return df.string(from: date)
    }

    var isArsenalHome: Bool { match.homeTeam.id == APIConfig.arsenalID }
    var opponent: String { isArsenalHome ? match.awayTeam.name : match.homeTeam.name }

    var scoreText: String {
        guard let h = match.score.fullTime.home, let a = match.score.fullTime.away else { return "-" }
        return "\(h) - \(a)"
    }

    var result: String {
        guard let h = match.score.fullTime.home, let a = match.score.fullTime.away else { return "" }
        let ag = isArsenalHome ? h : a
        let og = isArsenalHome ? a : h
        if ag > og { return "胜" }
        if ag < og { return "负" }
        return "平"
    }

    var resultColor: Color {
        switch result {
        case "胜": return .green
        case "负": return .red
        default: return .orange
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            Text(formattedDate)
                .font(.caption2).foregroundColor(.gray).frame(width: 44)

            Text(match.competition.id == 2001 ? "欧冠" : "英超")
                .font(.caption2).fontWeight(.bold).foregroundColor(.black)
                .padding(.horizontal, 6).padding(.vertical, 2)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(match.competition.id == 2001 ?
                              Color(red: 0.75, green: 0.80, blue: 1.0) :
                              Color(red: 0.70, green: 0.95, blue: 0.75))
                )

            Text(isArsenalHome ? "主" : "客")
                .font(.caption2).foregroundColor(.gray)

            Text(opponent)
                .font(.caption).foregroundColor(.black)
                .lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)

            Text(scoreText)
                .font(.caption).fontWeight(.semibold).foregroundColor(.black).monospacedDigit()

            Text(result)
                .font(.caption2).fontWeight(.bold).foregroundColor(resultColor).frame(width: 20)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
    }
}
