import SwiftUI
import UIKit

private enum SupportPalette {
    static let teal = Color(red: 29/255, green: 68/255, blue: 80/255)
    static let canvas = Color(red: 244/255, green: 246/255, blue: 243/255)
    static let ink = Color(red: 25/255, green: 52/255, blue: 58/255)
    static let muted = Color(red: 124/255, green: 139/255, blue: 141/255)
    static let mist = Color(red: 232/255, green: 239/255, blue: 236/255)
}

private struct SupportAdmin: Identifiable {
    let id: String
    let name: String
    let role: String
    let phone: String
    let imageURL: URL?
}

private struct SupportSocial: Identifiable {
    let id: String
    let name: String
    let handle: String
    let url: URL
    let platform: String
    let emoji: String
}

struct SupportView: View {
    @State private var admins: [SupportAdmin] = []
    @State private var socials: [SupportSocial] = []
    @State private var loadingAdmins = false
    @State private var loadingSocials = false
    @State private var adminError = ""
    @State private var showAdmins = false
    @State private var showSocials = false
    @State private var showAI = false

    private let email = "grammardatasupport@gmail.com"

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("SUPPORT CENTRE")
                            .font(.system(size: 11, weight: .heavy))
                            .tracking(1.7)
                            .foregroundStyle(SupportPalette.teal)
                        Text("How can we\nhelp you?")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(SupportPalette.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 18)

                    NavigationLink {
                        GrammarDataAiAssistantView()
                    } label: {
                        VStack(alignment: .leading, spacing: 11) {
                            Text("AI ADMIN ASSISTANT 🤖")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1)
                                .foregroundStyle(.white.opacity(0.72))
                            Text("Need instant help?")
                                .font(.system(size: 23, weight: .bold))
                                .foregroundStyle(.white)
                            Text("Chat with Grammar Data AI Agent for help with wallet funding, data, airtime and account security.")
                                .font(.system(size: 13))
                                .lineSpacing(3)
                                .foregroundStyle(.white.opacity(0.88))
                            HStack {
                                Text("Chat with AI Agent")
                                    .font(.system(size: 14, weight: .bold))
                                Image(systemName: "arrow.right")
                            }
                            .foregroundStyle(SupportPalette.teal)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 11)
                            .background(.white, in: RoundedRectangle(cornerRadius: 13))
                            .padding(.top, 4)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(21)
                        .background(SupportPalette.teal, in: RoundedRectangle(cornerRadius: 25))
                    }
                    .buttonStyle(.plain)

                    Text("CONTACT OPTIONS")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(SupportPalette.ink)
                        .padding(.top, 3)

                    contactTile(
                        title: "Live AI Chat",
                        subtitle: "Instant help from Grammar Data AI Assistant",
                        icon: "bubble.left.and.bubble.right.fill"
                    ) {
                        showAI = true
                    }

                    contactTile(
                        title: "Send an email",
                        subtitle: "Send a message to \(email)",
                        icon: "envelope.fill"
                    ) {
                        openURLString("mailto:\(email)?subject=Grammar%20Data%20App%20-%20Support%20Request")
                    }

                    contactTile(
                        title: "Call support",
                        subtitle: "Speak to our support team and admins",
                        icon: "phone.fill"
                    ) {
                        showAdmins = true
                        Task { await loadAdmins() }
                    }

                    contactTile(
                        title: "Admin Social Media",
                        subtitle: "WhatsApp, TikTok and official handles",
                        icon: "globe"
                    ) {
                        showSocials = true
                        Task { await loadSocials() }
                    }

                    Text("GRAMMAR DATA  •  CUSTOMER CARE & AI SUPPORT")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1)
                        .foregroundStyle(SupportPalette.muted)
                        .padding(.top, 4)
                        .padding(.bottom, 24)
                }
                .padding(.horizontal, 20)
            }
            .background(SupportPalette.canvas.ignoresSafeArea())
            .navigationTitle("Support")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showAdmins) { adminsSheet }
            .sheet(isPresented: $showSocials) { socialsSheet }
            .sheet(isPresented: $showAI) {
                NavigationStack { GrammarDataAiAssistantView() }
            }
        }
    }

    private func contactTile(
        title: String,
        subtitle: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 13) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(SupportPalette.teal)
                    .frame(width: 45, height: 45)
                    .background(SupportPalette.mist, in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(SupportPalette.ink)
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(SupportPalette.muted)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(SupportPalette.teal)
            }
            .padding(14)
            .background(.white, in: RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }

    private var adminsSheet: some View {
        NavigationStack {
            Group {
                if loadingAdmins {
                    ProgressView("Loading support admins...")
                        .tint(SupportPalette.teal)
                } else if !adminError.isEmpty && admins.isEmpty {
                    VStack(spacing: 14) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 30))
                            .foregroundStyle(SupportPalette.muted)
                        Text(adminError)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(SupportPalette.ink)
                        Button("Retry") { Task { await loadAdmins() } }
                            .buttonStyle(.borderedProminent)
                            .tint(SupportPalette.teal)
                    }
                    .padding(24)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(admins) { admin in
                                HStack(spacing: 12) {
                                    adminAvatar(admin)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(admin.name)
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundStyle(SupportPalette.ink)
                                        Text(admin.role.uppercased())
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundStyle(SupportPalette.teal)
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 4)
                                            .background(SupportPalette.mist, in: RoundedRectangle(cornerRadius: 6))
                                        Text(admin.phone)
                                            .font(.system(size: 12))
                                            .foregroundStyle(SupportPalette.muted)
                                    }
                                    Spacer()
                                    Button {
                                        openURLString("tel:\(admin.phone.filter { $0.isNumber || $0 == "+" })")
                                    } label: {
                                        Label("Call", systemImage: "phone.fill")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 13)
                                            .padding(.vertical, 10)
                                            .background(SupportPalette.teal, in: RoundedRectangle(cornerRadius: 11))
                                    }
                                }
                                .padding(12)
                                .background(SupportPalette.canvas, in: RoundedRectangle(cornerRadius: 16))
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .background(.white)
            .navigationTitle("Call Support Admin")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { showAdmins = false }
                        .foregroundStyle(SupportPalette.teal)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder
    private func adminAvatar(_ admin: SupportAdmin) -> some View {
        if let url = admin.imageURL {
            AsyncImage(url: url) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFill()
                } else {
                    avatarPlaceholder
                }
            }
            .frame(width: 50, height: 50)
            .clipShape(Circle())
        } else {
            avatarPlaceholder
        }
    }

    private var avatarPlaceholder: some View {
        Image(systemName: "person.fill")
            .font(.system(size: 23))
            .foregroundStyle(SupportPalette.teal)
            .frame(width: 50, height: 50)
            .background(SupportPalette.mist, in: Circle())
    }

    private var socialsSheet: some View {
        NavigationStack {
            Group {
                if loadingSocials && socials.isEmpty {
                    ProgressView("Loading official social links...")
                        .tint(SupportPalette.teal)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(socials) { social in
                                HStack(spacing: 12) {
                                    Text(social.emoji)
                                        .font(.system(size: 23))
                                        .frame(width: 46, height: 46)
                                        .background(SupportPalette.mist, in: Circle())
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(social.name)
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(SupportPalette.ink)
                                        Text(social.handle)
                                            .font(.system(size: 12))
                                            .foregroundStyle(SupportPalette.muted)
                                            .lineLimit(2)
                                    }
                                    Spacer(minLength: 4)
                                    Link(destination: social.url) {
                                        Text("Open Link")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 13)
                                            .padding(.vertical, 9)
                                            .background(SupportPalette.teal, in: RoundedRectangle(cornerRadius: 11))
                                    }
                                }
                                .padding(12)
                                .background(SupportPalette.canvas, in: RoundedRectangle(cornerRadius: 16))
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .background(.white)
            .navigationTitle("Admin Social Media")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { showSocials = false }
                        .foregroundStyle(SupportPalette.teal)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    @MainActor
    private func loadAdmins() async {
        loadingAdmins = true
        adminError = ""
        let urls = [
            "https://api.grammardata.com.ng/admin/support_admins.php?action=get_json",
            "https://api.grammardata.com.ng/support_admins.php"
        ]
        var lastError = "Could not load support admins from server."
        for address in urls {
            guard let url = URL(string: address) else { continue }
            do {
                var request = URLRequest(url: url)
                request.httpMethod = "GET"
                request.timeoutInterval = 12
                request.setValue("application/json", forHTTPHeaderField: "Accept")
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                    lastError = "Server returned an error. Please try again."
                    continue
                }
                let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
                let rows = json["admins"] as? [[String: Any]] ?? []
                let parsed = rows.compactMap { row -> SupportAdmin? in
                    let phone = (row["phone"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !phone.isEmpty else { return nil }
                    let image = (row["imageUrl"] as? String) ?? (row["image_url"] as? String) ?? ""
                    return SupportAdmin(
                        id: "\(row["id"] ?? UUID().uuidString)",
                        name: row["name"] as? String ?? "Grammar Admin",
                        role: row["role"] as? String ?? "Support Admin",
                        phone: phone,
                        imageURL: URL(string: image)
                    )
                }
                if (json["success"] as? Bool ?? true) || (json["status"] as? String == "success") {
                    admins = parsed
                    adminError = parsed.isEmpty ? "No support admins available right now." : ""
                    loadingAdmins = false
                    return
                }
                lastError = json["message"] as? String ?? lastError
            } catch {
                lastError = error.localizedDescription
            }
        }
        admins = []
        adminError = lastError
        loadingAdmins = false
    }

    @MainActor
    private func loadSocials() async {
        loadingSocials = true
        let urls = [
            "https://api.grammardata.com.ng/admin/support_socials.php?action=get_json",
            "https://api.grammardata.com.ng/support_socials.php",
            "https://grammardata.com.ng/grammar-data-api/social_links.php"
        ]
        for address in urls {
            guard let url = URL(string: address) else { continue }
            do {
                var request = URLRequest(url: url)
                request.httpMethod = "GET"
                request.timeoutInterval = 12
                request.setValue("application/json", forHTTPHeaderField: "Accept")
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { continue }
                let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
                let rows = (json["socials"] as? [[String: Any]]) ?? (json["data"] as? [[String: Any]]) ?? []
                let parsed = rows.compactMap { row -> SupportSocial? in
                    let rawURL = (row["url"] as? String) ?? (row["link"] as? String) ?? ""
                    guard let link = URL(string: rawURL), ["https", "http"].contains(link.scheme?.lowercased() ?? "") else { return nil }
                    let platform = (row["platform"] as? String ?? "web").lowercased()
                    let emoji: String
                    if platform.contains("whatsapp") { emoji = "💬" }
                    else if platform.contains("tiktok") { emoji = "🎵" }
                    else if platform.contains("telegram") { emoji = "✈️" }
                    else if platform.contains("facebook") { emoji = "📘" }
                    else if platform.contains("youtube") { emoji = "▶️" }
                    else if platform.contains("instagram") { emoji = "📷" }
                    else if platform.contains("twitter") || platform == "x" { emoji = "🐦" }
                    else { emoji = "🌐" }
                    return SupportSocial(
                        id: "\(row["id"] ?? UUID().uuidString)",
                        name: row["name"] as? String ?? row["title"] as? String ?? "Grammar Data Social",
                        handle: row["handle"] as? String ?? row["username"] as? String ?? rawURL,
                        url: link,
                        platform: platform,
                        emoji: row["emoji"] as? String ?? emoji
                    )
                }
                if parsed.isEmpty == false,
                   (json["success"] as? Bool ?? true) || (json["status"] as? String == "success") {
                    socials = parsed
                    loadingSocials = false
                    return
                }
            } catch {
                continue
            }
        }
        // Keep Android's fallback entries when the server has no usable social links.
        socials = [
            SupportSocial(id: "1", name: "WhatsApp Channel", handle: "Grammar Data WhatsApp", url: URL(string: "https://whatsapp.com/channel/")!, platform: "whatsapp", emoji: "💬"),
            SupportSocial(id: "2", name: "TikTok Account", handle: "@grammardata", url: URL(string: "https://www.tiktok.com/")!, platform: "tiktok", emoji: "🎵"),
            SupportSocial(id: "3", name: "Telegram Community", handle: "t.me/grammardata", url: URL(string: "https://t.me/")!, platform: "telegram", emoji: "✈️"),
            SupportSocial(id: "4", name: "Facebook Page", handle: "Grammar Data Official", url: URL(string: "https://facebook.com/")!, platform: "facebook", emoji: "📘")
        ]
        loadingSocials = false
    }

    private func openURLString(_ value: String) {
        guard let url = URL(string: value) else { return }
        UIApplication.shared.open(url)
    }
}
