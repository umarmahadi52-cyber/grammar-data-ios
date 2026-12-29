import SwiftUI

private struct DeveloperPlatformsResponse: Decodable {
    let success: Bool
    let message: String?
    let platforms: [DeveloperPlatformItem]?
}

private struct DeveloperPlatformItem: Decodable, Identifiable {
    let id: Int
    let platformName: String
    let platformType: String
    let description: String
    let logoURL: String
    let platformURL: String
    let buttonLabel: String

    enum CodingKeys: String, CodingKey {
        case id
        case platformName = "platform_name"
        case platformType = "platform_type"
        case description
        case logoURL = "logo_url"
        case platformURL = "platform_url"
        case buttonLabel = "button_label"
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(Int.self, forKey: .id)
        platformName = try values.decodeIfPresent(String.self, forKey: .platformName) ?? ""
        platformType = try values.decodeIfPresent(String.self, forKey: .platformType) ?? "app"
        description = try values.decodeIfPresent(String.self, forKey: .description) ?? ""
        logoURL = try values.decodeIfPresent(String.self, forKey: .logoURL) ?? ""
        platformURL = try values.decodeIfPresent(String.self, forKey: .platformURL) ?? ""
        buttonLabel = try values.decodeIfPresent(String.self, forKey: .buttonLabel) ?? "OPEN PLATFORM"
    }

    var isWebsite: Bool { platformType.localizedCaseInsensitiveCompare("website") == .orderedSame }
}

struct DeveloperSiteView: View {
    let token: String
    let isDarkMode: Bool

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var platforms: [DeveloperPlatformItem] = []
    @State private var loading = true
    @State private var errorMessage = ""
    @State private var isGridView = true

    private var page: Color { isDarkMode ? Color(hex: "0D2025") : Color(hex: "F4F7F5") }
    private var card: Color { isDarkMode ? Color(hex: "18343B") : .white }
    private var heading: Color { isDarkMode ? .white : Color(hex: "183A40") }
    private var muted: Color { isDarkMode ? Color(hex: "B6C7C9") : Color(hex: "7C8B8D") }

    var body: some View {
        VStack(spacing: 0) {
            header
            Text("Explore platforms published by GRAMMAR DATA.")
                .font(.system(size: 13)).foregroundStyle(muted)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 18).padding(.top, 3).padding(.bottom, 14)
            content
        }
        .background(page.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .task { await loadPlatforms() }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left").font(.system(size: 19, weight: .bold))
                    .foregroundStyle(Color(hex: "164B55")).frame(width: 36, height: 40)
            }.buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 3) {
                Text("DEVELOPER SITE").font(.system(size: 10, weight: .heavy)).tracking(1.4)
                    .foregroundStyle(isDarkMode ? Color(hex: "F2AD55") : Color(hex: "164B55"))
                Text("Apps & Websites").font(.system(size: 23, weight: .bold)).foregroundStyle(heading)
            }
            Spacer(minLength: 4)
            Button { isGridView = true } label: {
                Image(systemName: "square.grid.2x2.fill").font(.system(size: 19, weight: .bold))
                    .foregroundStyle(isGridView ? Color(hex: "F2AD55") : muted).frame(width: 30, height: 38)
            }.buttonStyle(.plain)
            Button { isGridView = false } label: {
                Image(systemName: "list.bullet").font(.system(size: 20, weight: .bold))
                    .foregroundStyle(!isGridView ? Color(hex: "F2AD55") : muted).frame(width: 30, height: 38)
            }.buttonStyle(.plain)
            Button { Task { await loadPlatforms() } } label: {
                Image(systemName: "arrow.clockwise").font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color(hex: "164B55")).frame(width: 34, height: 38)
            }.buttonStyle(.plain).disabled(loading)
        }
        .padding(.horizontal, 14).padding(.top, 12).padding(.bottom, 9)
    }

    @ViewBuilder private var content: some View {
        if loading && platforms.isEmpty {
            ProgressView().tint(Color(hex: "F2AD55")).frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if platforms.isEmpty {
            VStack(spacing: 14) {
                Image(systemName: "square.stack.3d.up").font(.system(size: 38)).foregroundStyle(muted)
                Text(errorMessage.isEmpty ? "No platforms available yet." : errorMessage)
                    .font(.system(size: 14)).foregroundStyle(muted).multilineTextAlignment(.center)
                Button { Task { await loadPlatforms() } } label: {
                    Text("TRY AGAIN").font(.system(size: 12, weight: .heavy)).foregroundStyle(.white)
                        .padding(.horizontal, 22).padding(.vertical, 11)
                        .background(Color(hex: "164B55")).clipShape(RoundedRectangle(cornerRadius: 11))
                }.buttonStyle(.plain)
            }.padding(28).frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if isGridView {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(platforms) { platform in platformCard(platform, grid: true) }
                }.padding(.horizontal, 14).padding(.bottom, 24)
            }.refreshable { await loadPlatforms() }
        } else {
            ScrollView {
                LazyVStack(spacing: 13) {
                    ForEach(platforms) { platform in platformCard(platform, grid: false) }
                }.padding(.horizontal, 16).padding(.bottom, 24)
            }.refreshable { await loadPlatforms() }
        }
    }

    @ViewBuilder private func platformCard(_ platform: DeveloperPlatformItem, grid: Bool) -> some View {
        VStack(spacing: grid ? 10 : 0) {
            if grid {
                platformLogo(platform, size: 76)
                platformDetails(platform, grid: true)
                openButton(platform, compact: true)
            } else {
                HStack(spacing: 13) {
                    platformLogo(platform, size: 78)
                    VStack(alignment: .leading, spacing: 6) {
                        platformDetails(platform, grid: false)
                        openButton(platform, compact: false)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(grid ? 13 : 14).frame(maxWidth: .infinity, alignment: grid ? .center : .leading)
        .background(card).clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(isDarkMode ? 0 : 0.05), radius: 4, y: 2)
    }

    private func platformDetails(_ platform: DeveloperPlatformItem, grid: Bool) -> some View {
        VStack(alignment: grid ? .center : .leading, spacing: 5) {
            Text(platform.platformName).font(.system(size: grid ? 15 : 17, weight: .bold))
                .foregroundStyle(heading).multilineTextAlignment(grid ? .center : .leading)
                .lineLimit(grid ? 2 : 3)
            Text(platform.isWebsite ? "WEBSITE" : "MOBILE APP")
                .font(.system(size: 10, weight: .heavy)).tracking(1).foregroundStyle(Color(hex: "F2AD55"))
            if !platform.description.isEmpty {
                Text(platform.description).font(.system(size: grid ? 11 : 12)).foregroundStyle(muted)
                    .lineSpacing(2).multilineTextAlignment(grid ? .center : .leading).lineLimit(grid ? 3 : nil)
            } else if grid { Color.clear.frame(height: 12) }
        }.frame(maxWidth: .infinity, alignment: grid ? .center : .leading)
    }

    private func platformLogo(_ platform: DeveloperPlatformItem, size: CGFloat) -> some View {
        AsyncImage(url: URL(string: platform.logoURL)) { phase in
            switch phase {
            case .success(let image): image.resizable().scaledToFit().padding(5)
            case .empty, .failure: logoInitial(platform)
            @unknown default: logoInitial(platform)
            }
        }.frame(width: size, height: size).background(Color(hex: "EAF0ED"))
            .clipShape(RoundedRectangle(cornerRadius: 15))
    }

    private func logoInitial(_ platform: DeveloperPlatformItem) -> some View {
        Text(String(platform.platformName.prefix(1)).uppercased())
            .font(.system(size: 28, weight: .heavy)).foregroundStyle(Color(hex: "164B55"))
    }

    private func openButton(_ platform: DeveloperPlatformItem, compact: Bool) -> some View {
        Button {
            guard let url = URL(string: platform.platformURL),
                  ["http", "https"].contains(url.scheme?.lowercased() ?? "") else {
                errorMessage = "This platform link could not be opened."; return
            }
            openURL(url)
        } label: {
            Text(platform.buttonLabel.isEmpty ? "OPEN PLATFORM" : platform.buttonLabel.uppercased())
                .font(.system(size: compact ? 10 : 11, weight: .heavy)).foregroundStyle(Color(hex: "183A40"))
                .lineLimit(1).minimumScaleFactor(0.75).frame(maxWidth: compact ? .infinity : nil)
                .padding(.horizontal, compact ? 8 : 18).padding(.vertical, 9)
                .background(Color(hex: "F2AD55")).clipShape(RoundedRectangle(cornerRadius: 11))
        }.buttonStyle(.plain)
    }

    @MainActor private func loadPlatforms() async {
        guard !loading else { return }
        loading = true; errorMessage = ""
        defer { loading = false }
        do {
            guard let url = URL(string: "https://api.grammardata.com.ng/developer_platforms.php") else {
                throw URLError(.badURL)
            }
            var request = URLRequest(url: url)
            request.httpMethod = "GET"; request.timeoutInterval = 15
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
            let result = try JSONDecoder().decode(DeveloperPlatformsResponse.self, from: data)
            guard (200...299).contains(http.statusCode), result.success else {
                throw DeveloperSiteError.message(result.message ?? "Unable to load Developer Site.")
            }
            platforms = (result.platforms ?? []).filter {
                $0.id > 0 && !$0.platformName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                !$0.platformURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
            if platforms.isEmpty { errorMessage = "No platforms have been published yet." }
        } catch { errorMessage = error.localizedDescription }
    }
}

private enum DeveloperSiteError: LocalizedError {
    case message(String)
    var errorDescription: String? { if case .message(let value) = self { return value }; return nil }
}
