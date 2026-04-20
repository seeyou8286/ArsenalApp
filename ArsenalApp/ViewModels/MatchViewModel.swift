import Foundation
import SwiftUI

enum FilterTab: String, CaseIterable {
    case all = "全部"
    case epl = "英超"
    case ucl = "欧冠"
}

@MainActor
class MatchViewModel: ObservableObject {
    @Published var matches: [Match] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var selectedFilter: FilterTab = .all
    @Published var lastUpdated: Date?

    private let service: MatchServiceProtocol

    init(service: MatchServiceProtocol = FootballAPIService()) {
        self.service = service
    }

    var filteredMatches: [Match] {
        switch selectedFilter {
        case .all:
            return matches
        case .epl:
            return matches.filter { $0.competition.tag == .epl }
        case .ucl:
            return matches.filter { $0.competition.tag == .ucl }
        }
    }

    var upcomingMatches: [Match] {
        filteredMatches.filter { $0.status.isUpcoming || $0.status.isLive }
            .sorted { $0.date < $1.date }
    }

    var pastMatches: [Match] {
        filteredMatches.filter { $0.status.isFinished }
            .sorted { $0.date > $1.date }
    }

    var nextMatch: Match? {
        upcomingMatches.first
    }

    var recentForm: [Match] {
        Array(pastMatches.prefix(5))
    }

    var winCount: Int {
        pastMatches.filter { $0.result == .win }.count
    }

    var drawCount: Int {
        pastMatches.filter { $0.result == .draw }.count
    }

    var lossCount: Int {
        pastMatches.filter { $0.result == .loss }.count
    }

    func fetchMatches() async {
        isLoading = true
        errorMessage = nil

        do {
            matches = try await service.fetchArsenalFixtures()
            lastUpdated = Date()
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func refresh() async {
        await fetchMatches()
    }
}
