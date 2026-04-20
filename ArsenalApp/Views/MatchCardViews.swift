import SwiftUI

// MARK: - Next Match Highlight Card (red background)

struct NextMatchCard: View {
    let match: Match

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                CompetitionBadge(competition: match.competition, style: .light)
                Spacer()
                Text(match.formattedDate)
                    .font(.caption)
                    .foregroundColor(.black)
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 12)

            HStack(alignment: .center) {
                TeamColumnLight(team: match.homeTeam, alignment: .leading)
                Spacer()
                VStack(spacing: 6) {
                    Text("VS")
                        .font(.title2)
                        .fontWeight(.light)
                        .foregroundColor(.black.opacity(0.5))
                    Text(match.isArsenalHome ? "主场" : "客场")
                        .font(.caption)
                        .foregroundColor(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(.white.opacity(0.4)))
                }
                Spacer()
                TeamColumnLight(team: match.awayTeam, alignment: .trailing)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 14)

            if let venue = match.venueName {
                Divider().background(Color.black.opacity(0.2))
                HStack {
                    Image(systemName: "mappin.circle.fill")
                        .font(.caption)
                        .foregroundColor(.black.opacity(0.7))
                    Text(venue)
                        .font(.caption)
                        .foregroundColor(.black)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(red: 0.86, green: 0.11, blue: 0.18))
        )
    }
}

// MARK: - Regular Match Card

struct MatchCard: View {
    let match: Match

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                CompetitionBadge(competition: match.competition, style: .colored)
                Spacer()
                Text(match.formattedDate)
                    .font(.caption2)
                    .foregroundColor(.black)
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 10)

            Divider()
                .background(Color.gray.opacity(0.3))
                .padding(.horizontal, 14)

            HStack(alignment: .center) {
                TeamColumnDark(team: match.homeTeam, alignment: .leading)
                Spacer()
                ScoreColumn(match: match)
                Spacer()
                TeamColumnDark(team: match.awayTeam, alignment: .trailing)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.white)
        )
    }
}

// MARK: - Team Column (on white background)

struct TeamColumnDark: View {
    let team: Team
    let alignment: HorizontalAlignment

    var body: some View {
        VStack(alignment: alignment, spacing: 6) {
            CachedAsyncImage(url: team.logo, size: 36)

            Text(team.displayName)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.black)
                .lineLimit(2)
                .multilineTextAlignment(alignment == .leading ? .leading : .trailing)
                .frame(width: 90)
        }
    }
}

// MARK: - Team Column (on red background)

struct TeamColumnLight: View {
    let team: Team
    let alignment: HorizontalAlignment

    var body: some View {
        VStack(alignment: alignment, spacing: 6) {
            CachedAsyncImage(url: team.logo, size: 36)

            Text(team.displayName)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.black)
                .lineLimit(2)
                .multilineTextAlignment(alignment == .leading ? .leading : .trailing)
                .frame(width: 90)
        }
    }
}

// MARK: - Score Column

struct ScoreColumn: View {
    let match: Match

    var body: some View {
        VStack(spacing: 6) {
            if match.status.isFinished || match.status.isLive {
                Text(match.scoreText)
                    .font(.title3)
                    .fontWeight(.semibold)
                    .monospacedDigit()
                    .foregroundColor(.black)

                ResultBadge(result: match.result, status: match.status)
            } else {
                Image(systemName: "clock")
                    .font(.title3)
                    .foregroundColor(.black)
                Text("待开赛")
                    .font(.caption2)
                    .foregroundColor(.black)
            }
        }
        .frame(minWidth: 70)
    }
}

// MARK: - Result Badge

struct ResultBadge: View {
    let result: MatchResult
    let status: MatchStatus

    var label: String {
        if case .live(let elapsed) = status { return "\(elapsed)'" }
        return result.label
    }

    var badgeColor: Color {
        if case .live = status { return .green }
        switch result {
        case .win: return .green
        case .loss: return .red
        case .draw: return .orange
        case .upcoming: return .blue
        }
    }

    var body: some View {
        Text(label)
            .font(.caption2)
            .fontWeight(.semibold)
            .foregroundColor(.black)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(badgeColor.opacity(0.25)))
    }
}

// MARK: - Competition Badge

enum BadgeStyle { case colored, light }

struct CompetitionBadge: View {
    let competition: Competition
    let style: BadgeStyle

    var bgColor: Color {
        switch competition.tag {
        case .ucl: return Color(red: 0.75, green: 0.80, blue: 1.0)
        case .cup: return Color(red: 1.0, green: 0.85, blue: 0.6)
        case .epl: return Color(red: 0.70, green: 0.95, blue: 0.75)
        }
    }

    var body: some View {
        Text(competition.shortName)
            .font(.caption2)
            .fontWeight(.bold)
            .foregroundColor(.black)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 5).fill(bgColor)
            )
    }
}
