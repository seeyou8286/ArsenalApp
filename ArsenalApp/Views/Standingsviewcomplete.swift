//
//  StandingsResponse.swift
//  ArsenalApp
//
//  Created by chao chen on 2026/4/17.
//


import Foundation

// MARK: - Standings API Response

struct StandingsResponse: Codable {
    let standings: [StandingGroup]
}

struct StandingGroup: Codable {
    let type: String
    let table: [StandingEntry]
}

struct StandingEntry: Codable {
    let position: Int
    let team: StandingTeam
    let playedGames: Int
    let won: Int
    let draw: Int
    let lost: Int
    let points: Int
    let goalsFor: Int
    let goalsAgainst: Int
    let goalDifference: Int
    let form: String?
}

struct StandingTeam: Codable {
    let id: Int
    let name: String
    let shortName: String?
    let crest: String?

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
            58: "阿斯顿维拉",
            351: "诺丁汉森林",
            71: "桑德兰",
        ]
        return nameMap[id] ?? (shortName ?? name)
    }
}

// MARK: - Standings Service

class StandingsService {
    static let shared = StandingsService()

    func fetchStandings() async throws -> [StandingEntry] {
        let urlString = "\(APIConfig.baseURL)/competitions/PL/standings?season=\(APIConfig.season)"
        guard let url = URL(string: urlString) else { throw NetworkError.invalidURL }

        var request = URLRequest(url: url)
        request.setValue(APIConfig.apiKey, forHTTPHeaderField: "X-Auth-Token")
        request.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: request)

        if let httpResponse = response as? HTTPURLResponse {
            guard (200...299).contains(httpResponse.statusCode) else {
                throw NetworkError.serverError(httpResponse.statusCode)
            }
        }

        let decoded = try JSONDecoder().decode(StandingsResponse.self, from: data)
        return decoded.standings.first(where: { $0.type == "TOTAL" })?.table ?? []
    }
}

// MARK: - Standings ViewModel

@MainActor
class StandingsViewModel: ObservableObject {
    @Published var standings: [StandingEntry] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    func fetch() async {
        isLoading = true
        errorMessage = nil
        do {
            standings = try await StandingsService.shared.fetchStandings()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
import SwiftUI

struct StandingsView: View {
    @StateObject private var viewModel = StandingsViewModel()

    var body: some View {
        NavigationView {
            ZStack {
                Color(red: 0.95, green: 0.95, blue: 0.95)
                    .ignoresSafeArea()

                if viewModel.isLoading {
                    VStack(spacing: 16) {
                        ProgressView().scaleEffect(1.5)
                        Text("加载积分榜...").font(.subheadline).foregroundColor(.black)
                    }
                } else if let error = viewModel.errorMessage {
                    VStack(spacing: 20) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.system(size: 50))
                            .foregroundColor(Color(red: 0.86, green: 0.11, blue: 0.18).opacity(0.5))
                        Text(error)
                            .font(.subheadline).foregroundColor(.black)
                            .multilineTextAlignment(.center).padding(.horizontal, 40)
                        Button("重试") { Task { await viewModel.fetch() } }
                            .buttonStyle(.borderedProminent)
                            .tint(Color(red: 0.86, green: 0.11, blue: 0.18))
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 0) {
                            // Arsenal highlight card
                            if let arsenalEntry = viewModel.standings.first(where: { $0.team.id == 57 }) {
                                ArsenalHighlightCard(entry: arsenalEntry)
                                    .padding(16)
                            }

                            // Table header
                            StandingsHeader()
                                .padding(.horizontal, 16)
                                .padding(.bottom, 4)

                            // Table rows
                            VStack(spacing: 0) {
                                ForEach(viewModel.standings, id: \.position) { entry in
                                    StandingsRow(entry: entry)
                                    if entry.position < viewModel.standings.count {
                                        Divider().padding(.leading, 16)
                                    }
                                }
                            }
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .padding(.horizontal, 16)
                            .padding(.bottom, 24)
                        }
                    }
                    .refreshable { await viewModel.fetch() }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 1) {
                        Text("英超积分榜")
                            .font(.headline).foregroundColor(.black)
                        Text("2025/26 赛季")
                            .font(.caption2).foregroundColor(.black.opacity(0.7))
                    }
                }
            }
            .toolbarBackground(Color(red: 0.86, green: 0.11, blue: 0.18), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .task { await viewModel.fetch() }
    }
}

// MARK: - Arsenal Highlight Card

struct ArsenalHighlightCard: View {
    let entry: StandingEntry

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text("🏆")
                            .font(.caption)
                        Text("当前排名")
                            .font(.caption)
                            .foregroundColor(.black.opacity(0.7))
                    }
                    HStack(alignment: .bottom, spacing: 4) {
                        Text("#\(entry.position)")
                            .font(.system(size: 36, weight: .bold))
                            .foregroundColor(.black)
                        Text("阿森纳")
                            .font(.headline)
                            .foregroundColor(.black)
                            .padding(.bottom, 4)
                    }
                }
                Spacer()
                CachedAsyncImage(url: entry.team.crest ?? "", size: 64)
            }

            // Stats row
            HStack(spacing: 0) {
                ArsenalStatItem(value: "\(entry.points)", label: "积分")
                Divider().frame(height: 30)
                ArsenalStatItem(value: "\(entry.playedGames)", label: "场次")
                Divider().frame(height: 30)
                ArsenalStatItem(value: "\(entry.won)", label: "胜")
                Divider().frame(height: 30)
                ArsenalStatItem(value: "\(entry.draw)", label: "平")
                Divider().frame(height: 30)
                ArsenalStatItem(value: "\(entry.lost)", label: "负")
                Divider().frame(height: 30)
                ArsenalStatItem(value: "\(entry.goalDifference > 0 ? "+" : "")\(entry.goalDifference)", label: "净胜球")
            }
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.2))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            // Form
            if let form = entry.form, !form.isEmpty {
                HStack(spacing: 6) {
                    Text("近期状态")
                        .font(.caption)
                        .foregroundColor(.black.opacity(0.7))
                    HStack(spacing: 4) {
                        ForEach(Array(form.split(separator: ",").prefix(5).enumerated()), id: \.offset) { _, result in
                            FormBadge(result: String(result))
                        }
                    }
                    Spacer()
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(red: 0.86, green: 0.11, blue: 0.18))
        )
    }
}

struct ArsenalStatItem: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.black)
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(.black.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
    }
}

struct FormBadge: View {
    let result: String

    var color: Color {
        switch result {
        case "W": return .green
        case "L": return .red
        case "D": return .orange
        default: return .gray
        }
    }

    var label: String {
        switch result {
        case "W": return "胜"
        case "L": return "负"
        case "D": return "平"
        default: return result
        }
    }

    var body: some View {
        Text(label)
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(.white)
            .frame(width: 24, height: 24)
            .background(Circle().fill(color))
    }
}

// MARK: - Table Header

struct StandingsHeader: View {
    var body: some View {
        HStack {
            Text("#")
                .frame(width: 24, alignment: .center)
            Text("球队")
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("场")
                .frame(width: 28, alignment: .center)
            Text("胜")
                .frame(width: 28, alignment: .center)
            Text("平")
                .frame(width: 28, alignment: .center)
            Text("负")
                .frame(width: 28, alignment: .center)
            Text("净")
                .frame(width: 32, alignment: .center)
            Text("分")
                .frame(width: 32, alignment: .center)
        }
        .font(.caption2)
        .fontWeight(.semibold)
        .foregroundColor(.black.opacity(0.5))
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }
}

// MARK: - Standings Row

struct StandingsRow: View {
    let entry: StandingEntry

    var isArsenal: Bool { entry.team.id == 57 }

    var positionColor: Color {
        switch entry.position {
        case 1...4: return Color(red: 0.1, green: 0.5, blue: 0.9)   // 欧冠
        case 5: return Color(red: 0.9, green: 0.6, blue: 0.1)        // 欧联
        case 18...20: return .red                                      // 降级
        default: return .clear
        }
    }

    var body: some View {
        HStack {
            // Position indicator
            ZStack {
                if positionColor != .clear {
                    Rectangle()
                        .fill(positionColor)
                        .frame(width: 3)
                        .offset(x: -4)
                }
                Text("\(entry.position)")
                    .font(.caption)
                    .fontWeight(isArsenal ? .bold : .regular)
                    .foregroundColor(isArsenal ? Color(red: 0.86, green: 0.11, blue: 0.18) : .black)
                    .frame(width: 24, alignment: .center)
            }

            // Team
            HStack(spacing: 8) {
                CachedAsyncImage(url: entry.team.crest ?? "", size: 22)
                Text(entry.team.displayName)
                    .font(.caption)
                    .fontWeight(isArsenal ? .bold : .regular)
                    .foregroundColor(isArsenal ? Color(red: 0.86, green: 0.11, blue: 0.18) : .black)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text("\(entry.playedGames)")
                .frame(width: 28, alignment: .center)
            Text("\(entry.won)")
                .frame(width: 28, alignment: .center)
            Text("\(entry.draw)")
                .frame(width: 28, alignment: .center)
            Text("\(entry.lost)")
                .frame(width: 28, alignment: .center)
            Text("\(entry.goalDifference > 0 ? "+" : "")\(entry.goalDifference)")
                .frame(width: 32, alignment: .center)
            Text("\(entry.points)")
                .frame(width: 32, alignment: .center)
                .fontWeight(isArsenal ? .bold : .regular)
                .foregroundColor(isArsenal ? Color(red: 0.86, green: 0.11, blue: 0.18) : .black)
        }
        .font(.caption)
        .foregroundColor(.black)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(isArsenal ? Color(red: 0.86, green: 0.11, blue: 0.18).opacity(0.05) : Color.white)
    }
}