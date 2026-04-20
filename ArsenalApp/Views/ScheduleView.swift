import SwiftUI

struct ScheduleView: View {
    @EnvironmentObject var viewModel: MatchViewModel

    var body: some View {
        NavigationView {
            ZStack {
                Color(red: 0.95, green: 0.95, blue: 0.95)
                    .ignoresSafeArea()

                if viewModel.isLoading {
                    LoadingView()
                } else if let error = viewModel.errorMessage {
                    ErrorView(message: error) {
                        Task { await viewModel.refresh() }
                    }
                } else {
                    MatchListView()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HeaderTitleView()
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task { await viewModel.refresh() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(.black)
                    }
                }
            }
            .toolbarBackground(Color(red: 0.86, green: 0.11, blue: 0.18), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
    }
}

// MARK: - Header Title

struct HeaderTitleView: View {
    var body: some View {
        VStack(spacing: 1) {
            Text("Arsenal FC")
                .font(.headline)
                .foregroundColor(.black)
            Text("赛季日程")
                .font(.caption2)
                .foregroundColor(.black.opacity(0.7))
        }
    }
}

// MARK: - Match List

struct MatchListView: View {
    @EnvironmentObject var viewModel: MatchViewModel

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {

                FilterTabBar()
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)

                FormSummaryRow()
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)

                if let next = viewModel.nextMatch {
                    Section {
                        NextMatchCard(match: next)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 8)
                    } header: {
                        SectionHeaderView(title: "下一场")
                    }
                }

                if viewModel.upcomingMatches.count > 1 {
                    Section {
                        ForEach(viewModel.upcomingMatches.dropFirst()) { match in
                            MatchCard(match: match)
                                .padding(.horizontal, 16)
                                .padding(.bottom, 8)
                        }
                    } header: {
                        SectionHeaderView(title: "后续赛程")
                    }
                }

                if !viewModel.pastMatches.isEmpty {
                    Section {
                        ForEach(viewModel.pastMatches) { match in
                            MatchCard(match: match)
                                .padding(.horizontal, 16)
                                .padding(.bottom, 8)
                        }
                    } header: {
                        SectionHeaderView(title: "近期战绩")
                    }
                }

                Color.clear.frame(height: 20)
            }
        }
        .refreshable {
            await viewModel.refresh()
        }
    }
}

// MARK: - Section Header

struct SectionHeaderView: View {
    let title: String

    var body: some View {
        HStack {
            Text(title)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.black)
                .textCase(.none)
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 6)
        .background(Color(red: 0.95, green: 0.95, blue: 0.95))
    }
}

// MARK: - Filter Tab Bar

struct FilterTabBar: View {
    @EnvironmentObject var viewModel: MatchViewModel

    var body: some View {
        HStack(spacing: 8) {
            ForEach(FilterTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.selectedFilter = tab
                    }
                } label: {
                    Text(tab.rawValue)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(viewModel.selectedFilter == tab ? .white : .black)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .fill(viewModel.selectedFilter == tab ? Color(red: 0.86, green: 0.11, blue: 0.18) : Color.white)
                        )
                }
            }
            Spacer()
        }
    }
}

// MARK: - Form Summary

struct FormSummaryRow: View {
    @EnvironmentObject var viewModel: MatchViewModel

    var body: some View {
        HStack(spacing: 12) {
            StatPill(value: viewModel.winCount, label: "胜", color: .green)
            StatPill(value: viewModel.drawCount, label: "平", color: .orange)
            StatPill(value: viewModel.lossCount, label: "负", color: .red)
            Spacer()
            HStack(spacing: 5) {
                ForEach(viewModel.recentForm) { match in
                    FormDot(result: match.result)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white)
        )
    }
}

struct StatPill: View {
    let value: Int
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Text("\(value)")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.black)
            Text(label)
                .font(.caption2)
                .foregroundColor(.black)
        }
    }
}

struct FormDot: View {
    let result: MatchResult

    var dotColor: Color {
        switch result {
        case .win: return .green
        case .loss: return .red
        case .draw: return .orange
        case .upcoming: return .gray
        }
    }

    var body: some View {
        Circle()
            .fill(dotColor)
            .frame(width: 10, height: 10)
    }
}

// MARK: - Loading & Error

struct LoadingView: View {
    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            Text("加载赛程中...")
                .font(.subheadline)
                .foregroundColor(.black)
        }
    }
}

struct ErrorView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 50))
                .foregroundColor(Color(red: 0.86, green: 0.11, blue: 0.18).opacity(0.5))

            Text(message)
                .font(.subheadline)
                .foregroundColor(.black)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Button("重试") {
                onRetry()
            }
            .buttonStyle(.borderedProminent)
            .tint(Color(red: 0.86, green: 0.11, blue: 0.18))
        }
    }
}
