import SwiftUI

// MARK: - Models

struct TeamSquadResponse: Codable {
    let id: Int
    let name: String
    let crest: String?
    let coach: PlayerPerson?
    let squad: [PlayerPerson]
}

struct PlayerPerson: Codable, Identifiable {
    let id: Int
    let name: String
    let position: String?
    let dateOfBirth: String?
    let nationality: String?
    let shirtNumber: Int?
    let role: String?

    var displayPosition: String {
        let map: [String: String] = [
            "Goalkeeper": "门将",
            "Defence": "后卫",
            "Midfield": "中场",
            "Offence": "前锋",
            "Attacking Midfield": "攻击中场",
            "Central Midfield": "中央中场",
            "Defensive Midfield": "防守中场",
            "Left Winger": "左边锋",
            "Right Winger": "右边锋",
            "Centre-Forward": "中锋",
            "Left-Back": "左后卫",
            "Right-Back": "右后卫",
            "Centre-Back": "中后卫",
        ]
        return map[position ?? ""] ?? position ?? "未知"
    }

    var positionGroup: PositionGroup {
        switch position {
        case "Goalkeeper": return .goalkeeper
        case "Defence", "Left-Back", "Right-Back", "Centre-Back": return .defence
        case "Midfield", "Central Midfield", "Defensive Midfield",
             "Attacking Midfield": return .midfield
        case "Offence", "Left Winger", "Right Winger",
             "Centre-Forward": return .forward
        default: return .other
        }
    }

    var age: Int? {
        guard let dob = dateOfBirth else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        guard let date = formatter.date(from: dob) else { return nil }
        return Calendar.current.dateComponents([.year], from: date, to: Date()).year
    }

    var flagEmoji: String {
        let map: [String: String] = [
            "England": "🏴󠁧󠁢󠁥󠁮󠁧󠁿",
            "Brazil": "🇧🇷",
            "Germany": "🇩🇪",
            "France": "🇫🇷",
            "Spain": "🇪🇸",
            "Portugal": "🇵🇹",
            "Netherlands": "🇳🇱",
            "Belgium": "🇧🇪",
            "Argentina": "🇦🇷",
            "Japan": "🇯🇵",
            "South Korea": "🇰🇷",
            "Norway": "🇳🇴",
            "Sweden": "🇸🇪",
            "Denmark": "🇩🇰",
            "Switzerland": "🇨🇭",
            "Ghana": "🇬🇭",
            "Nigeria": "🇳🇬",
            "Cameroon": "🇨🇲",
            "Ivory Coast": "🇨🇮",
            "Ukraine": "🇺🇦",
            "Poland": "🇵🇱",
            "Scotland": "🏴󠁧󠁢󠁳󠁣󠁴󠁿",
            "Wales": "🏴󠁧󠁢󠁷󠁬󠁳󠁿",
            "Ireland": "🇮🇪",
            "Turkey": "🇹🇷",
            "Serbia": "🇷🇸",
            "Croatia": "🇭🇷",
            "United States": "🇺🇸",
            "Canada": "🇨🇦",
            "Australia": "🇦🇺",
        ]
        return map[nationality ?? ""] ?? "🌍"
    }
}

enum PositionGroup: String, CaseIterable {
    case goalkeeper = "门将"
    case defence = "后卫"
    case midfield = "中场"
    case forward = "前锋"
    case other = "其他"

    var color: Color {
        switch self {
        case .goalkeeper: return Color(red: 0.9, green: 0.6, blue: 0.1)
        case .defence: return Color(red: 0.1, green: 0.5, blue: 0.9)
        case .midfield: return Color(red: 0.2, green: 0.7, blue: 0.3)
        case .forward: return Color(red: 0.86, green: 0.11, blue: 0.18)
        case .other: return .gray
        }
    }
}

// MARK: - Service & ViewModel

class SquadService {
    static let shared = SquadService()

    func fetchSquad() async throws -> TeamSquadResponse {
        let urlString = "\(APIConfig.baseURL)/teams/\(APIConfig.arsenalID)"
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

        return try JSONDecoder().decode(TeamSquadResponse.self, from: data)
    }
}

@MainActor
class SquadViewModel: ObservableObject {
    @Published var squad: [PlayerPerson] = []
    @Published var coach: PlayerPerson?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var selectedGroup: PositionGroup? = nil
    @Published var searchText = ""

    var filteredSquad: [PlayerPerson] {
        var players = squad
        if let group = selectedGroup {
            players = players.filter { $0.positionGroup == group }
        }
        if !searchText.isEmpty {
            players = players.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
        return players
    }

    var groupedSquad: [(PositionGroup, [PlayerPerson])] {
        let groups: [PositionGroup] = [.goalkeeper, .defence, .midfield, .forward]
        return groups.compactMap { group in
            let players = filteredSquad.filter { $0.positionGroup == group }
            return players.isEmpty ? nil : (group, players)
        }
    }

    func fetch() async {
        isLoading = true
        errorMessage = nil
        do {
            let response = try await SquadService.shared.fetchSquad()
            squad = response.squad
            coach = response.coach
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

// MARK: - Player View

struct PlayerView: View {
    @StateObject private var viewModel = SquadViewModel()

    var body: some View {
        NavigationView {
            ZStack {
                Color(red: 0.95, green: 0.95, blue: 0.95).ignoresSafeArea()

                if viewModel.isLoading {
                    VStack(spacing: 16) {
                        ProgressView().scaleEffect(1.5)
                        Text("加载球员数据...").font(.subheadline).foregroundColor(.black)
                    }
                } else if let error = viewModel.errorMessage {
                    VStack(spacing: 20) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.system(size: 50))
                            .foregroundColor(Color(red: 0.86, green: 0.11, blue: 0.18).opacity(0.5))
                        Text(error).font(.subheadline).foregroundColor(.black)
                            .multilineTextAlignment(.center).padding(.horizontal, 40)
                        Button("重试") { Task { await viewModel.fetch() } }
                            .buttonStyle(.borderedProminent)
                            .tint(Color(red: 0.86, green: 0.11, blue: 0.18))
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 0) {

                            // Coach card
                            if let coach = viewModel.coach {
                                CoachCard(coach: coach)
                                    .padding(.horizontal, 16)
                                    .padding(.top, 16)
                                    .padding(.bottom, 8)
                            }

                            // Search bar
                            HStack {
                                Image(systemName: "magnifyingglass")
                                    .foregroundColor(.gray)
                                TextField("搜索球员", text: $viewModel.searchText)
                                    .foregroundColor(.black)
                            }
                            .padding(10)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .padding(.horizontal, 16)
                            .padding(.bottom, 8)

                            // Position filter
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    FilterChip(
                                        label: "全部",
                                        isSelected: viewModel.selectedGroup == nil,
                                        color: Color(red: 0.86, green: 0.11, blue: 0.18)
                                    ) { viewModel.selectedGroup = nil }

                                    ForEach(PositionGroup.allCases.filter { $0 != .other }, id: \.self) { group in
                                        FilterChip(
                                            label: group.rawValue,
                                            isSelected: viewModel.selectedGroup == group,
                                            color: group.color
                                        ) { viewModel.selectedGroup = group }
                                    }
                                }
                                .padding(.horizontal, 16)
                            }
                            .padding(.bottom, 12)

                            // Squad stats
                            SquadStatsRow(squad: viewModel.squad)
                                .padding(.horizontal, 16)
                                .padding(.bottom, 12)

                            // Player groups
                            ForEach(viewModel.groupedSquad, id: \.0) { group, players in
                                VStack(spacing: 0) {
                                    HStack {
                                        Circle()
                                            .fill(group.color)
                                            .frame(width: 8, height: 8)
                                        Text(group.rawValue)
                                            .font(.caption)
                                            .fontWeight(.semibold)
                                            .foregroundColor(.black)
                                        Text("(\(players.count))")
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                        Spacer()
                                    }
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 6)

                                    VStack(spacing: 0) {
                                        ForEach(players) { player in
                                            PlayerRow(player: player)
                                            if player.id != players.last?.id {
                                                Divider().padding(.leading, 60)
                                            }
                                        }
                                    }
                                    .background(Color.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                    .padding(.horizontal, 16)
                                    .padding(.bottom, 12)
                                }
                            }

                            Color.clear.frame(height: 20)
                        }
                    }
                    .refreshable { await viewModel.fetch() }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 1) {
                        Text("球员名单")
                            .font(.headline).foregroundColor(.black)
                        Text("\(viewModel.squad.count) 名球员")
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

// MARK: - Coach Card

struct CoachCard: View {
    let coach: PlayerPerson

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color(red: 0.86, green: 0.11, blue: 0.18).opacity(0.1))
                    .frame(width: 50, height: 50)
                Text("👔")
                    .font(.system(size: 24))
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("主教练")
                    .font(.caption2)
                    .foregroundColor(.gray)
                Text(coach.name)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.black)
                HStack(spacing: 4) {
                    Text(coach.flagEmoji).font(.caption)
                    Text(coach.nationality ?? "").font(.caption).foregroundColor(.gray)
                    if let age = coach.age {
                        Text("·").font(.caption).foregroundColor(.gray)
                        Text("\(age)岁").font(.caption).foregroundColor(.gray)
                    }
                }
            }
            Spacer()
        }
        .padding(14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - Squad Stats Row

struct SquadStatsRow: View {
    let squad: [PlayerPerson]

    var avgAge: Double {
        let ages = squad.compactMap { $0.age }
        guard !ages.isEmpty else { return 0 }
        return Double(ages.reduce(0, +)) / Double(ages.count)
    }

    var nationalities: Int {
        Set(squad.compactMap { $0.nationality }).count
    }

    var body: some View {
        HStack(spacing: 0) {
            SquadStatItem(value: "\(squad.count)", label: "球员总数")
            Divider().frame(height: 30)
            SquadStatItem(value: String(format: "%.1f", avgAge), label: "平均年龄")
            Divider().frame(height: 30)
            SquadStatItem(value: "\(nationalities)", label: "国籍数量")
        }
        .padding(.vertical, 10)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct SquadStatItem: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.black)
            Text(label)
                .font(.caption2)
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Player Row

struct PlayerRow: View {
    let player: PlayerPerson

    var body: some View {
        NavigationLink(destination: PlayerDetailView(player: player)) {
        HStack(spacing: 12) {
            // Shirt number
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(player.positionGroup.color.opacity(0.12))
                    .frame(width: 36, height: 36)
                if let number = player.shirtNumber {
                    Text("\(number)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(player.positionGroup.color)
                } else {
                    Text("—")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                }
            }

            // Name & details
            VStack(alignment: .leading, spacing: 3) {
                Text(player.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.black)
                HStack(spacing: 4) {
                    Text(player.flagEmoji).font(.caption)
                    Text(player.nationality ?? "").font(.caption).foregroundColor(.gray)
                    if let age = player.age {
                        Text("·").font(.caption).foregroundColor(.gray)
                        Text("\(age)岁").font(.caption).foregroundColor(.gray)
                    }
                }
            }

            Spacer()

            // Position badge
            Text(player.displayPosition)
                .font(.caption2)
                .fontWeight(.medium)
                .foregroundColor(player.positionGroup.color)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(player.positionGroup.color.opacity(0.12))
                )
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Filter Chip

struct FilterChip: View {
    let label: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(isSelected ? .white : .black)
                .padding(.horizontal, 16)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(isSelected ? color : Color.white)
                )
        }
    }
}
