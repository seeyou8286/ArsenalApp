import Foundation

// MARK: - API Configuration

struct APIConfig {
    static let apiKey = "9335374458494eb59300e72c84e5553e"
    static let baseURL = "https://api.football-data.org/v4"
    static let arsenalID = 57
    static let season = 2025
}

// MARK: - football-data.org Response Models

struct MatchesResponse: Codable {
    let matches: [FDMatch]
}

struct FDMatch: Codable {
    let id: Int
    let utcDate: String
    let status: String
    let homeTeam: FDTeam
    let awayTeam: FDTeam
    let score: FDScore
    let competition: FDCompetition
    let stage: String?
    let matchday: Int?
}

struct FDTeam: Codable {
    let id: Int?
    let name: String
    let shortName: String?
    let crest: String?
}

struct FDScore: Codable {
    let winner: String?
    let fullTime: FDGoals
    let halfTime: FDGoals
}

struct FDGoals: Codable {
    let home: Int?
    let away: Int?
}

struct FDCompetition: Codable {
    let id: Int
    let name: String
    let emblem: String?
}

// MARK: - Network Errors

enum NetworkError: LocalizedError {
    case invalidURL
    case noData
    case decodingFailed(String)
    case apiKeyMissing
    case serverError(Int)
    case noInternetConnection

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "无效的请求地址"
        case .noData: return "没有收到数据"
        case .decodingFailed(let msg): return "数据解析失败: \(msg)"
        case .apiKeyMissing: return "请先配置 API Key"
        case .serverError(let code): return "服务器错误 (\(code))"
        case .noInternetConnection: return "网络连接失败，请检查网络"
        }
    }
}

// MARK: - Service Protocol

protocol MatchServiceProtocol {
    func fetchArsenalFixtures() async throws -> [Match]
}

// MARK: - Real API Service

class FootballAPIService: MatchServiceProtocol {

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchArsenalFixtures() async throws -> [Match] {
        async let eplMatches = fetchMatches(competitionID: "PL")
        async let uclMatches = fetchMatches(competitionID: "CL")

        let (epl, ucl) = try await (eplMatches, uclMatches)
        print("EPL matches count: \(epl.count)")
        print("UCL matches count: \(ucl.count)")
        return (epl + ucl).sorted { $0.date < $1.date }
    }

    private func fetchMatches(competitionID: String) async throws -> [Match] {
        let urlString = "\(APIConfig.baseURL)/teams/\(APIConfig.arsenalID)/matches?competitions=\(competitionID)&season=\(APIConfig.season)"

        guard let url = URL(string: urlString) else { throw NetworkError.invalidURL }

        var request = URLRequest(url: url)
        request.setValue(APIConfig.apiKey, forHTTPHeaderField: "X-Auth-Token")
        request.timeoutInterval = 15

        let (data, response) = try await session.data(for: request)

        print("API Response [\(competitionID)]: \(String(data: data, encoding: .utf8) ?? "no data")")

        if let httpResponse = response as? HTTPURLResponse {
            guard (200...299).contains(httpResponse.statusCode) else {
                throw NetworkError.serverError(httpResponse.statusCode)
            }
        }

        do {
            let decoded = try JSONDecoder().decode(MatchesResponse.self, from: data)
            return decoded.matches.compactMap { Match.fromFD($0) }
        } catch {
            throw NetworkError.decodingFailed(error.localizedDescription)
        }
    }
}

// MARK: - Mock Service

class MockFootballService: MatchServiceProtocol {
    func fetchArsenalFixtures() async throws -> [Match] {
        try await Task.sleep(nanoseconds: 800_000_000)
        return MockData.matches
    }
}

// MARK: - Match Factory for football-data.org

extension Match {
    static func fromFD(_ fd: FDMatch) -> Match? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        guard let date = formatter.date(from: fd.utcDate) else { return nil }

        let matchStatus: MatchStatus
        switch fd.status {
        case "SCHEDULED", "TIMED": matchStatus = .upcoming
        case "IN_PLAY", "PAUSED": matchStatus = .live(elapsed: 0)
        case "FINISHED": matchStatus = .finished
        case "POSTPONED": matchStatus = .postponed
        case "CANCELLED", "ABANDONED": matchStatus = .cancelled
        default: matchStatus = .upcoming
        }

        let home = Team(
            id: fd.homeTeam.id ?? 0,
            name: fd.homeTeam.name,
            logo: fd.homeTeam.crest ?? ""
        )
        let away = Team(
            id: fd.awayTeam.id ?? 0,
            name: fd.awayTeam.name,
            logo: fd.awayTeam.crest ?? ""
        )
        let competition = Competition(
            id: fd.competition.id,
            name: fd.competition.name,
            logo: fd.competition.emblem ?? ""
        )

        return Match(
            id: fd.id,
            date: date,
            homeTeam: home,
            awayTeam: away,
            homeGoals: fd.score.fullTime.home,
            awayGoals: fd.score.fullTime.away,
            status: matchStatus,
            competition: competition,
            round: fd.matchday.map { "第\($0)轮" } ?? fd.stage ?? "",
            venueName: nil
        )
    }
}
