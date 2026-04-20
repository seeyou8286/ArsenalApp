import XCTest
@testable import ArsenalApp

@MainActor
final class MatchViewModelTests: XCTestCase {

    var viewModel: MatchViewModel!

    override func setUp() {
        super.setUp()
        viewModel = MatchViewModel(service: MockFootballService())
    }

    // MARK: - Initial State Tests

    func testInitialState() {
        XCTAssertTrue(viewModel.matches.isEmpty, "初始化时 matches 应为空")
        XCTAssertFalse(viewModel.isLoading, "初始化时不应加载")
        XCTAssertNil(viewModel.errorMessage, "初始化时不应有错误")
        XCTAssertEqual(viewModel.selectedFilter, .all, "默认 filter 应为全部")
    }

    // MARK: - Fetch Tests

    func testFetchMatchesSuccess() async {
        await viewModel.fetchMatches()

        XCTAssertFalse(viewModel.matches.isEmpty, "加载后 matches 不应为空")
        XCTAssertFalse(viewModel.isLoading, "加载完成后 isLoading 应为 false")
        XCTAssertNil(viewModel.errorMessage, "成功加载后不应有错误信息")
        XCTAssertNotNil(viewModel.lastUpdated, "加载成功后 lastUpdated 应被设置")
    }

    func testFetchMatchesLoadsAllCompetitions() async {
        await viewModel.fetchMatches()

        let hasEPL = viewModel.matches.contains { $0.competition.tag == .epl }
        let hasUCL = viewModel.matches.contains { $0.competition.tag == .ucl }

        XCTAssertTrue(hasEPL, "应包含英超比赛")
        XCTAssertTrue(hasUCL, "应包含欧冠比赛")
    }

    func testMatchesAreSortedByDate() async {
        await viewModel.fetchMatches()

        let dates = viewModel.matches.map { $0.date }
        let sortedDates = dates.sorted()
        XCTAssertEqual(dates, sortedDates, "比赛应按日期升序排列")
    }

    // MARK: - Filter Tests

    func testFilterAll() async {
        await viewModel.fetchMatches()
        viewModel.selectedFilter = .all
        XCTAssertEqual(viewModel.filteredMatches.count, viewModel.matches.count, "全部 filter 应显示所有比赛")
    }

    func testFilterEPL() async {
        await viewModel.fetchMatches()
        viewModel.selectedFilter = .epl

        let allAreEPL = viewModel.filteredMatches.allSatisfy { $0.competition.tag == .epl }
        XCTAssertTrue(allAreEPL, "英超 filter 应只显示英超比赛")
    }

    func testFilterUCL() async {
        await viewModel.fetchMatches()
        viewModel.selectedFilter = .ucl

        let allAreUCL = viewModel.filteredMatches.allSatisfy { $0.competition.tag == .ucl }
        XCTAssertTrue(allAreUCL, "欧冠 filter 应只显示欧冠比赛")
    }

    // MARK: - Upcoming / Past Split Tests

    func testUpcomingMatchesAreCorrect() async {
        await viewModel.fetchMatches()

        let allUpcoming = viewModel.upcomingMatches.allSatisfy { $0.status.isUpcoming || $0.status.isLive }
        XCTAssertTrue(allUpcoming, "upcomingMatches 应只包含未开赛的比赛")
    }

    func testPastMatchesAreCorrect() async {
        await viewModel.fetchMatches()

        let allPast = viewModel.pastMatches.allSatisfy { $0.status.isFinished }
        XCTAssertTrue(allPast, "pastMatches 应只包含已结束的比赛")
    }

    func testNextMatchIsClosest() async {
        await viewModel.fetchMatches()

        guard let next = viewModel.nextMatch else {
            XCTFail("应有下一场比赛"); return
        }

        for match in viewModel.upcomingMatches {
            XCTAssertLessThanOrEqual(next.date, match.date, "nextMatch 应是最近的未开赛比赛")
        }
    }

    // MARK: - Win/Loss/Draw Stats Tests

    func testWinDrawLossCountsAreAccurate() async {
        await viewModel.fetchMatches()

        let total = viewModel.winCount + viewModel.drawCount + viewModel.lossCount
        XCTAssertEqual(total, viewModel.pastMatches.count, "胜平负总数应等于已结束比赛数量")
    }
}

// MARK: - Match Model Tests

final class MatchModelTests: XCTestCase {

    func testIsArsenalHome() {
        let match = MockData.matches.first { $0.homeTeam.isArsenal }!
        XCTAssertTrue(match.isArsenalHome, "主队是阿森纳时 isArsenalHome 应为 true")
    }

    func testIsArsenalAway() {
        let match = MockData.matches.first { !$0.homeTeam.isArsenal }!
        XCTAssertFalse(match.isArsenalAway, "客队是阿森纳时 isArsenalHome 应为 false")
    }

    func testWinResult() {
        // Arsenal wins 4-1 at home
        let match = matchWithGoals(arsenalHome: true, arsenalGoals: 4, opponentGoals: 1)
        XCTAssertEqual(match.result, .win)
    }

    func testLossResult() {
        let match = matchWithGoals(arsenalHome: true, arsenalGoals: 0, opponentGoals: 2)
        XCTAssertEqual(match.result, .loss)
    }

    func testDrawResult() {
        let match = matchWithGoals(arsenalHome: true, arsenalGoals: 1, opponentGoals: 1)
        XCTAssertEqual(match.result, .draw)
    }

    func testUpcomingResult() {
        let match = matchWithGoals(arsenalHome: true, arsenalGoals: nil, opponentGoals: nil)
        XCTAssertEqual(match.result, .upcoming)
    }

    func testScoreTextForFinishedMatch() {
        let match = matchWithGoals(arsenalHome: true, arsenalGoals: 3, opponentGoals: 1)
        XCTAssertEqual(match.scoreText, "3 - 1")
    }

    func testScoreTextForUpcomingMatch() {
        let match = matchWithGoals(arsenalHome: true, arsenalGoals: nil, opponentGoals: nil)
        XCTAssertEqual(match.scoreText, "vs")
    }

    func testOpponentIsCorrect() {
        let arsenal = MockData.arsenal
        let city = MockData.opponent(50, "Manchester City")

        let homeMatch = Match(id: 1, date: Date(), homeTeam: arsenal, awayTeam: city,
                              homeGoals: nil, awayGoals: nil, status: .upcoming,
                              competition: MockData.epl, round: "R1", venueName: nil)
        XCTAssertEqual(homeMatch.opponent.id, city.id, "主场比赛对手应是客队")

        let awayMatch = Match(id: 2, date: Date(), homeTeam: city, awayTeam: arsenal,
                              homeGoals: nil, awayGoals: nil, status: .upcoming,
                              competition: MockData.epl, round: "R1", venueName: nil)
        XCTAssertEqual(awayMatch.opponent.id, city.id, "客场比赛对手应是主队")
    }

    func testTeamDisplayName() {
        let arsenal = MockData.arsenal
        XCTAssertEqual(arsenal.displayName, "阿森纳", "Arsenal 应显示为 '阿森纳'")

        let city = MockData.opponent(50, "Manchester City")
        XCTAssertEqual(city.displayName, "曼彻斯特城")
    }

    func testCompetitionShortName() {
        XCTAssertEqual(MockData.epl.shortName, "英超")
        XCTAssertEqual(MockData.ucl.shortName, "欧冠")
    }

    // MARK: - Helpers

    private func matchWithGoals(arsenalHome: Bool, arsenalGoals: Int?, opponentGoals: Int?) -> Match {
        let opponent = MockData.opponent(50, "Manchester City")
        let home: Team = arsenalHome ? MockData.arsenal : opponent
        let away: Team = arsenalHome ? opponent : MockData.arsenal
        let hGoals = arsenalHome ? arsenalGoals : opponentGoals
        let aGoals = arsenalHome ? opponentGoals : arsenalGoals
        let status: MatchStatus = (arsenalGoals == nil) ? .upcoming : .finished

        return Match(id: 999, date: Date(), homeTeam: home, awayTeam: away,
                     homeGoals: hGoals, awayGoals: aGoals,
                     status: status, competition: MockData.epl, round: "R1", venueName: nil)
    }
}

// MARK: - Error Handling Test

final class NetworkErrorTests: XCTestCase {

    func testApiKeyMissingError() async {
        let service = FootballAPIService()  // API key is "YOUR_API_KEY_HERE"
        do {
            _ = try await service.fetchArsenalFixtures()
            XCTFail("应该抛出 apiKeyMissing 错误")
        } catch NetworkError.apiKeyMissing {
            // 正确！
        } catch {
            XCTFail("应该是 apiKeyMissing 错误，但得到: \(error)")
        }
    }

    func testErrorMessages() {
        XCTAssertNotNil(NetworkError.apiKeyMissing.errorDescription)
        XCTAssertNotNil(NetworkError.noInternetConnection.errorDescription)
        XCTAssertNotNil(NetworkError.serverError(404).errorDescription)
    }
}

// MARK: - Match extension needed for tests

extension Match {
    var isArsenalAway: Bool { !isArsenalHome }
}
