import SwiftUI
import Foundation
import Combine
#if os(iOS) && canImport(GoogleMobileAds)
import GoogleMobileAds
#endif

private enum WatchEarnGame: String, CaseIterable, Identifiable {
    case spinWheel = "spin_wheel"
    case scratchCard = "scratch_card"
    case mathQuiz = "math_quiz"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .spinWheel: return "🎡 Lucky Spin Wheel"
        case .scratchCard: return "✦ Scratch & Win Card"
        case .mathQuiz: return "🧠 Brain Quiz Challenge"
        }
    }

    var description: String {
        switch self {
        case .spinWheel: return "Spin the lucky wheel to win coins and unlock an ad."
        case .scratchCard: return "Scratch off the card to reveal hidden coins."
        case .mathQuiz: return "Solve a quick math question to claim your coins."
        }
    }

    var buttonTitle: String {
        switch self {
        case .spinWheel: return "PLAY SPIN WHEEL"
        case .scratchCard: return "PLAY SCRATCH CARD"
        case .mathQuiz: return "PLAY BRAIN QUIZ"
        }
    }

    var next: WatchEarnGame {
        switch self {
        case .spinWheel: return .scratchCard
        case .scratchCard: return .mathQuiz
        case .mathQuiz: return .spinWheel
        }
    }
}

private enum WatchEarnAPIError: LocalizedError {
    case invalidURL
    case invalidResponse
    case message(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The Watch & Earn service URL is invalid."
        case .invalidResponse:
            return "The Watch & Earn service returned an invalid response."
        case .message(let message):
            return message
        }
    }
}

private enum WatchEarnAPI {
    private static let baseURL = "https://grammardata.com.ng/grammar-data-api/"

    static func request(
        _ path: String,
        token: String,
        method: String = "GET",
        body: [String: Any]? = nil
    ) async throws -> [String: Any] {
        guard let url = URL(string: baseURL + path) else {
            throw WatchEarnAPIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        if method == "POST" {
            request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body ?? [:])
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw WatchEarnAPIError.invalidResponse
        }
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard 200..<300 ~= http.statusCode else {
            throw WatchEarnAPIError.message(
                json?["message"] as? String ?? "Watch & Earn request failed (HTTP \(http.statusCode))."
            )
        }
        guard let json else { throw WatchEarnAPIError.invalidResponse }
        guard json["success"] as? Bool == true else {
            throw WatchEarnAPIError.message(
                json["message"] as? String ?? "Watch & Earn request was not successful."
            )
        }
        return json
    }
}

#if os(iOS) && canImport(GoogleMobileAds)
@MainActor
private final class WatchEarnAdManager: NSObject, ObservableObject, FullScreenContentDelegate {
    private static let testRewardedAdUnitID = "ca-app-pub-3940256099942544/1712485313"

    private var rewardedAd: RewardedAd?
    private var rewardHandler: ((Int) -> Void)?
    private var dismissalHandler: (() -> Void)?
    private var failureHandler: ((String) -> Void)?
    private var didInitializeAds = false

    func loadAndPresent(
        onReward: @escaping (Int) -> Void,
        onDismiss: @escaping () -> Void,
        onFailure: @escaping (String) -> Void
    ) async {
        rewardHandler = onReward
        dismissalHandler = onDismiss
        failureHandler = onFailure

        if !didInitializeAds {
            MobileAds.shared.start()
            didInitializeAds = true
        }

        do {
            let ad = try await RewardedAd.load(
                with: Self.testRewardedAdUnitID,
                request: Request()
            )
            rewardedAd = ad
            ad.fullScreenContentDelegate = self
            ad.present(from: nil) { [weak self] in
                let amount = ad.adReward.amount.intValue
                self?.rewardHandler?(amount)
            }
        } catch {
            rewardedAd = nil
            failureHandler?(error.localizedDescription)
        }
    }

    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        rewardedAd = nil
        dismissalHandler?()
        clearHandlers()
    }

    func ad(
        _ ad: FullScreenPresentingAd,
        didFailToPresentFullScreenContentWithError error: Error
    ) {
        rewardedAd = nil
        failureHandler?(error.localizedDescription)
        clearHandlers()
    }

    private func clearHandlers() {
        rewardHandler = nil
        dismissalHandler = nil
        failureHandler = nil
    }
}
#else
@MainActor
private final class WatchEarnAdManager: ObservableObject {
    func loadAndPresent(
        onReward: @escaping (Int) -> Void,
        onDismiss: @escaping () -> Void,
        onFailure: @escaping (String) -> Void
    ) async {
        onFailure("Rewarded ads are available only in the iOS app.")
    }
}
#endif

struct WatchEarnView: View {
    @StateObject private var adManager = WatchEarnAdManager()

    let token: String
    let isDarkMode: Bool

    @State private var coinBalance = 0
    @State private var coinsEarnedToday = 0
    @State private var adCooldownSeconds = 0
    @State private var currentGame = WatchEarnGame.spinWheel
    @State private var activeGame: WatchEarnGame?
    @State private var gamePlayToken = ""
    @State private var gameCoinsWon = 20
    @State private var canWatchAd = false
    @State private var loadingBalance = false
    @State private var busy = false
    @State private var claimingGameReward = false
    @State private var statusMessage = ""
    @State private var statusIsError = false

    private let dailyCoinLimit = 100
    private let adCooldownDuration = 180
    private let preferences = UserDefaults.standard

    private var pageColor: Color {
        isDarkMode ? Color(hex: "0D2025") : Color(hex: "F4F7F5")
    }

    private var cardColor: Color {
        isDarkMode ? Color(hex: "18343B") : .white
    }

    private var titleColor: Color {
        isDarkMode ? .white : Color(hex: "183A40")
    }

    private var mutedColor: Color {
        isDarkMode ? Color(hex: "B6C7C9") : Color(hex: "718184")
    }

    private var isDailyLimitReached: Bool {
        coinsEarnedToday >= dailyCoinLimit
    }

    private var isAdEnabled: Bool {
        !busy && canWatchAd && adCooldownSeconds == 0 && !isDailyLimitReached
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                heading
                balanceCard

                if !statusMessage.isEmpty {
                    Text(statusMessage)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(statusIsError ? Color.red : mutedColor)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Text("DAILY REWARD ACTIVITIES")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(titleColor)
                    .padding(.top, 4)

                gameCard
                rewardedAdCard
                rulesCard
            }
            .padding(18)
        }
        .background(pageColor.ignoresSafeArea())
        .navigationTitle("Watch & Earn")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            restoreLocalState()
            await refreshBalance()
        }
        .task(id: adCooldownSeconds) {
            guard adCooldownSeconds > 0 else { return }
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            guard !Task.isCancelled else { return }
            adCooldownSeconds = max(0, adCooldownSeconds - 1)
            preferences.set(adCooldownSeconds, forKey: "watch_earn_cooldown")
        }
        .sheet(item: $activeGame) { game in
            gameSheet(for: game)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .interactiveDismissDisabled(claimingGameReward)
        }
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("GRAMMAR DATA")
                .font(.system(size: 11, weight: .heavy))
                .tracking(1)
                .foregroundStyle(isDarkMode ? Color(hex: "F2AD55") : Color(hex: "164B55"))
            Text("WATCH & EARN")
                .font(.system(size: 25, weight: .heavy))
                .foregroundStyle(titleColor)
            Text("Play interactive games and watch videos to earn reward coins.")
                .font(.system(size: 13))
                .foregroundStyle(mutedColor)
        }
    }

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("YOUR COIN BALANCE")
                .font(.system(size: 11, weight: .bold))
                .tracking(1)
                .foregroundStyle(.white.opacity(0.8))

            HStack(spacing: 9) {
                Text("✦")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Color(hex: "F2AD55"))
                Text("\(coinBalance)")
                    .font(.system(size: 34, weight: .heavy))
                    .foregroundStyle(.white)
                Text("coins")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.8))
                Spacer()
                Button {
                    Task { await refreshBalance() }
                } label: {
                    if loadingBalance {
                        ProgressView().tint(.white)
                    } else {
                        Text("Refresh")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                }
                .disabled(loadingBalance)
            }

            HStack(spacing: 4) {
                Text("Today's Progress:")
                    .foregroundStyle(.white.opacity(0.9))
                Text("\(coinsEarnedToday) / \(dailyCoinLimit) coins")
                    .fontWeight(.bold)
                    .foregroundStyle(Color(hex: "F2AD55"))
            }
            .font(.system(size: 12))
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(hex: "164B55"), in: RoundedRectangle(cornerRadius: 22))
    }

    private var gameCard: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .center) {
                Text(currentGame.title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(titleColor)
                Spacer(minLength: 4)
                if canWatchAd {
                    Text("Ad Unlocked ✓")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color(hex: "164B55"))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Color(hex: "164B55").opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
                }
            }
            Text(currentGame.description)
                .font(.system(size: 12))
                .foregroundStyle(mutedColor)

            Button(action: startGame) {
                Text(gameButtonTitle)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color(hex: "164B55"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .overlay {
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color(hex: "164B55").opacity(0.45), lineWidth: 1)
                    }
            }
            .disabled(busy || isDailyLimitReached)
            .opacity(busy || isDailyLimitReached ? 0.6 : 1)
        }
        .padding(16)
        .background(cardColor, in: RoundedRectangle(cornerRadius: 18))
    }

    private var gameButtonTitle: String {
        if isDailyLimitReached { return "DAILY LIMIT REACHED (100/100)" }
        if busy { return "PLEASE WAIT..." }
        return currentGame.buttonTitle
    }

    private var rewardedAdCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("▶  Watch Rewarded Video")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(titleColor)
                Spacer()
                if !canWatchAd && adCooldownSeconds == 0 && !isDailyLimitReached {
                    Text("🔒 Locked")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.red)
                }
            }

            Text(adDescription)
                .font(.system(size: 12))
                .foregroundStyle(mutedColor)

            Button(action: watchAd) {
                HStack(spacing: 8) {
                    if busy { ProgressView().tint(isAdEnabled ? .white : .gray) }
                    Text(adButtonTitle)
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(isAdEnabled ? .white : Color.gray)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(
                    isAdEnabled ? Color(hex: "164B55") : (isDarkMode ? Color(hex: "23444C") : Color(hex: "DCE5E7")),
                    in: RoundedRectangle(cornerRadius: 12)
                )
            }
            .disabled(!isAdEnabled)
        }
        .padding(16)
        .background(cardColor, in: RoundedRectangle(cornerRadius: 18))
    }

    private var adDescription: String {
        if isDailyLimitReached { return "Daily limit of 100 coins reached for today." }
        if adCooldownSeconds > 0 {
            return "Please wait \(max(1, (adCooldownSeconds + 59) / 60)) minute(s) before watching the next ad."
        }
        if !canWatchAd { return "Play an interactive game first to unlock this rewarded ad." }
        return "Watch a short test video ad to earn bonus coins."
    }

    private var adButtonTitle: String {
        if isDailyLimitReached { return "DAILY LIMIT REACHED (100/100)" }
        if adCooldownSeconds > 0 {
            return String(format: "PLEASE WAIT (%02d:%02d)", adCooldownSeconds / 60, adCooldownSeconds % 60)
        }
        if !canWatchAd { return "PLAY GAME FIRST 🔒" }
        if busy { return "PLEASE WAIT..." }
        return "WATCH TEST AD NOW ▶"
    }

    private var rulesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("IMPORTANT RULES")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(titleColor)
            Text("• Play an interactive game to unlock a rewarded video ad.\n• Watching an ad locks video ads until you play another game.\n• A 3-minute cooldown applies between video ads.\n• Daily reward earnings are capped at 100 coins.")
                .font(.system(size: 12))
                .lineSpacing(5)
                .foregroundStyle(mutedColor)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardColor, in: RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private func gameSheet(for game: WatchEarnGame) -> some View {
        switch game {
        case .spinWheel:
            SpinWheelGameView { won in
                claimGameReward(wonAmount: won)
            }
        case .scratchCard:
            ScratchCardGameView(coinsWon: gameCoinsWon) {
                claimGameReward(wonAmount: gameCoinsWon)
            }
        case .mathQuiz:
            MathQuizGameView(coinsWon: gameCoinsWon) {
                claimGameReward(wonAmount: gameCoinsWon)
            }
        }
    }

    private func restoreLocalState() {
        coinBalance = preferences.integer(forKey: "local_coin_balance")
        let today = Self.todayString()
        if preferences.string(forKey: "earned_date") == today {
            coinsEarnedToday = preferences.integer(forKey: "earned_today")
        } else {
            coinsEarnedToday = 0
            preferences.set(today, forKey: "earned_date")
            preferences.set(0, forKey: "earned_today")
        }

        let lastAdTime = preferences.double(forKey: "last_ad_timestamp")
        if lastAdTime > 0 {
            let elapsed = Int(Date().timeIntervalSince1970 - lastAdTime)
            adCooldownSeconds = max(0, adCooldownDuration - elapsed)
        }
    }

    private func refreshBalance() async {
        guard !loadingBalance else { return }
        guard !token.isEmpty else {
            coinBalance = max(coinBalance, preferences.integer(forKey: "local_coin_balance"))
            showMessage("Balance loaded from this device.")
            return
        }

        loadingBalance = true
        defer { loadingBalance = false }
        do {
            let json = try await WatchEarnAPI.request("coin_balance.php", token: token)
            let serverBalance = integer(json["data"].flatMap { ($0 as? [String: Any])?["balance"] }) ?? 0
            coinBalance = max(serverBalance, max(preferences.integer(forKey: "local_coin_balance"), coinBalance))
            preferences.set(coinBalance, forKey: "local_coin_balance")
            showMessage("Coin balance updated: \(coinBalance) coins.")
        } catch {
            coinBalance = max(coinBalance, preferences.integer(forKey: "local_coin_balance"))
            showMessage("Could not refresh the server balance. Showing this device's balance. \(error.localizedDescription)", error: true)
        }
    }

    private func startGame() {
        guard !isDailyLimitReached else {
            showMessage("You reached today's 100 coins limit. Please try again tomorrow.", error: true)
            return
        }
        guard !busy else { return }

        busy = true
        gameCoinsWon = Int.random(in: 15..<35)
        gamePlayToken = "token_\(Int(Date().timeIntervalSince1970 * 1000))"
        let game = currentGame
        showMessage("Preparing \(game.title)...")

        guard !token.isEmpty else {
            busy = false
            activeGame = game
            return
        }

        Task {
            do {
                let json = try await WatchEarnAPI.request(
                    "game_session_start.php",
                    token: token,
                    method: "POST",
                    body: ["mode": game.rawValue]
                )
                if let data = json["data"] as? [String: Any],
                   let serverToken = data["play_token"] as? String,
                   !serverToken.isEmpty {
                    gamePlayToken = serverToken
                }
            } catch {
                showMessage("Game session could not be verified; continuing locally. \(error.localizedDescription)", error: true)
            }
            busy = false
            activeGame = game
        }
    }

    private func claimGameReward(wonAmount: Int) {
        guard !claimingGameReward else { return }
        claimingGameReward = true

        let allowed = min(max(0, wonAmount), max(0, dailyCoinLimit - coinsEarnedToday))
        addEarnedCoins(allowed)
        activeGame = nil
        canWatchAd = true
        currentGame = currentGame.next
        showMessage("Claiming game reward...")

        guard !token.isEmpty, !gamePlayToken.isEmpty else {
            claimingGameReward = false
            showMessage("You earned \(allowed) coins. A rewarded ad is now unlocked.")
            return
        }

        Task {
            defer { claimingGameReward = false }
            do {
                let json = try await WatchEarnAPI.request(
                    "scratch_play.php",
                    token: token,
                    method: "POST",
                    body: ["play_token": gamePlayToken]
                )
                let data = json["data"] as? [String: Any] ?? [:]
                let serverWon = integer(data["coins_won"]) ?? allowed
                let serverBalance = integer(data["balance"]) ?? coinBalance
                coinBalance = max(serverBalance, max(coinBalance, preferences.integer(forKey: "local_coin_balance")))
                preferences.set(coinBalance, forKey: "local_coin_balance")
                showMessage("You earned \(serverWon) coins. A rewarded ad is now unlocked.")
            } catch {
                showMessage("You earned \(allowed) coins on this device, but the server could not verify the reward. \(error.localizedDescription)", error: true)
            }
        }
    }

    private func addEarnedCoins(_ amount: Int) {
        guard amount > 0 else { return }
        let today = Self.todayString()
        let priorEarned = preferences.string(forKey: "earned_date") == today
            ? preferences.integer(forKey: "earned_today")
            : 0
        let earned = min(amount, max(0, dailyCoinLimit - priorEarned))
        guard earned > 0 else { return }

        coinsEarnedToday = priorEarned + earned
        coinBalance += earned
        preferences.set(today, forKey: "earned_date")
        preferences.set(coinsEarnedToday, forKey: "earned_today")
        preferences.set(coinBalance, forKey: "local_coin_balance")
    }

    private func watchAd() {
        guard !isDailyLimitReached else {
            showMessage("You reached today's 100 coins limit. Please try again tomorrow.", error: true)
            return
        }
        guard canWatchAd else {
            showMessage("Play an interactive game first to unlock a rewarded video ad.", error: true)
            return
        }
        guard adCooldownSeconds == 0 else {
            showMessage("Please wait \(max(1, (adCooldownSeconds + 59) / 60)) minute(s) before watching another ad.", error: true)
            return
        }
        guard !busy else { return }

        busy = true
        showMessage("Preparing test rewarded ad...")
        Task {
            await adManager.loadAndPresent(
                onReward: { rewardAmount in
                    let remaining = max(0, dailyCoinLimit - coinsEarnedToday)
                    let earned = min(max(rewardAmount, 15), remaining)
                    if earned > 0 {
                        addEarnedCoins(earned)
                        showMessage("Congratulations! You earned \(earned) test reward coins.")
                    } else {
                        showMessage("Ad completed, but today's 100 coin limit has been reached.", error: true)
                    }
                },
                onDismiss: {
                    busy = false
                    startAdCooldown()
                    if statusIsError == false {
                        showMessage("Test ad completed. Refresh balance to check for server updates.")
                    }
                    Task { await refreshBalance() }
                },
                onFailure: { message in
                    busy = false
                    showMessage("Test ad could not be shown. \(message)", error: true)
                }
            )
        }
    }

    private func startAdCooldown() {
        preferences.set(Date().timeIntervalSince1970, forKey: "last_ad_timestamp")
        adCooldownSeconds = adCooldownDuration
        canWatchAd = false
    }

    private func showMessage(_ message: String, error: Bool = false) {
        statusMessage = message
        statusIsError = error
    }

    private func integer(_ value: Any?) -> Int? {
        if let number = value as? NSNumber { return number.intValue }
        if let string = value as? String { return Int(string) }
        return nil
    }

    private static func todayString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
}

private struct SpinWheelGameView: View {
    private let rewards = [15, 25, 10, 50, 20, 30, 40, 35]
    private let colors: [Color] = [
        Color(hex: "164B55"), Color(hex: "F2AD55"), Color(hex: "3F51B5"),
        Color(hex: "E91E63"), Color(hex: "009688"), Color(hex: "FF9800"),
        Color(hex: "9C27B0"), Color(hex: "4CAF50")
    ]
    let onClaim: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var rotation = 0.0
    @State private var isSpinning = false
    @State private var hasSpun = false
    @State private var wonCoins = 0

    var body: some View {
        VStack(spacing: 14) {
            Text("LUCKY SPIN WHEEL 🎡")
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(Color(hex: "164B55"))
            Text("Tap SPIN NOW to spin the wheel and win coins!")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            ZStack(alignment: .top) {
                ZStack {
                    ForEach(rewards.indices, id: \.self) { index in
                        WatchEarnWheelSlice(
                            startAngle: Double(index) * 45,
                            endAngle: Double(index + 1) * 45
                        )
                        .fill(colors[index])
                    }
                }
                .rotationEffect(.degrees(rotation))
                .frame(width: 220, height: 220)

                Image(systemName: "arrowtriangle.down.fill")
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundStyle(Color(hex: "F2AD55"))
                    .offset(y: -5)

                Text(hasSpun ? "+\(wonCoins)" : "SPIN")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(Color(hex: "164B55"))
                    .frame(width: 60, height: 60)
                    .background(.white, in: Circle())
                    .shadow(color: .black.opacity(0.2), radius: 5, y: 2)
                    .offset(y: 80)
            }
            .frame(height: 230)

            if hasSpun {
                Text("🎉 Congratulations! You won \(wonCoins) coins! 🎉")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color(hex: "F2AD55"))
                Button("CLAIM \(wonCoins) COINS NOW") {
                    onClaim(wonCoins)
                }
                .buttonStyle(WatchEarnPrimaryButtonStyle())
            } else {
                Button(isSpinning ? "SPINNING..." : "SPIN WHEEL NOW! 🎡", action: spin)
                    .disabled(isSpinning)
                    .buttonStyle(WatchEarnPrimaryButtonStyle())
            }

            Button("Cancel", role: .cancel) { dismiss() }
                .font(.system(size: 12))
                .disabled(isSpinning)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: "F4F7F5"))
        .interactiveDismissDisabled(isSpinning)
    }

    private func spin() {
        guard !isSpinning && !hasSpun else { return }
        isSpinning = true
        let index = Int.random(in: rewards.indices)
        wonCoins = rewards[index]
        let target = 360 * 5 + (Double(index) * 45) + 22.5
        withAnimation(.easeOut(duration: 3.5)) {
            rotation = target
        }
        Task {
            try? await Task.sleep(nanoseconds: 3_500_000_000)
            guard !Task.isCancelled else { return }
            isSpinning = false
            hasSpun = true
        }
    }
}

private struct WatchEarnWheelSlice: Shape {
    let startAngle: Double
    let endAngle: Double

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        var path = Path()
        path.move(to: center)
        path.addArc(
            center: center,
            radius: radius,
            startAngle: .degrees(startAngle - 90),
            endAngle: .degrees(endAngle - 90),
            clockwise: false
        )
        path.closeSubpath()
        return path
    }
}

private struct ScratchCardGameView: View {
    let coinsWon: Int
    let onClaim: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var paths: [[CGPoint]] = []
    @State private var currentPath: [CGPoint] = []
    @State private var scratchCount = 0

    private var canClaim: Bool { scratchCount > 15 }

    var body: some View {
        VStack(spacing: 13) {
            Text("SCRATCH & WIN ✦")
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(Color(hex: "164B55"))
            Text("Use your finger to scratch off the silver layer!")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(hex: "FFF8E7"))
                VStack(spacing: 5) {
                    Text("🎉 CONGRATULATIONS! 🎉")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color(hex: "F2AD55"))
                    Text("✦ \(coinsWon)")
                        .font(.system(size: 28, weight: .heavy))
                        .foregroundStyle(Color(hex: "164B55"))
                    Text("COINS WON")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color(hex: "164B55"))
                }

                if !canClaim {
                    Canvas { context, size in
                        context.fill(
                            Path(CGRect(origin: .zero, size: size)),
                            with: .color(Color(white: 0.75))
                        )
                        var erase = context
                        erase.blendMode = .clear
                        for points in paths + [currentPath] {
                            guard let first = points.first else { continue }
                            var path = Path()
                            path.move(to: first)
                            for point in points.dropFirst() {
                                path.addLine(to: point)
                            }
                            erase.stroke(
                                path,
                                with: .color(.clear),
                                style: StrokeStyle(lineWidth: 45, lineCap: .round, lineJoin: .round)
                            )
                        }
                    }
                    .compositingGroup()
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                currentPath.append(value.location)
                                scratchCount += 1
                            }
                            .onEnded { _ in
                                paths.append(currentPath)
                                currentPath = []
                            }
                    )
                }
            }
            .frame(width: 280, height: 150)
            .clipShape(RoundedRectangle(cornerRadius: 16))

            Button(canClaim ? "CLAIM \(coinsWon) COINS NOW" : "SCRATCH CARD TO REVEAL", action: onClaim)
                .buttonStyle(WatchEarnPrimaryButtonStyle())
                .disabled(!canClaim)
                .opacity(canClaim ? 1 : 0.55)

            Button("Cancel", role: .cancel) { dismiss() }
                .font(.system(size: 12))
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: "F4F7F5"))
    }
}

private struct MathQuizGameView: View {
    let coinsWon: Int
    let onClaim: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var firstNumber = Int.random(in: 10..<30)
    @State private var secondNumber = Int.random(in: 5..<20)
    @State private var selectedAnswer: Int?
    @State private var answers: [Int] = []

    private var correctAnswer: Int { firstNumber + secondNumber }
    private var isCorrect: Bool { selectedAnswer == correctAnswer }

    var body: some View {
        VStack(spacing: 12) {
            Text("BRAIN QUIZ CHALLENGE 🧠")
                .font(.system(size: 19, weight: .heavy))
                .foregroundStyle(Color(hex: "164B55"))
            Text("Select the correct answer to win coins!")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)

            Text("What is \(firstNumber) + \(secondNumber) = ?")
                .font(.system(size: 22, weight: .heavy))
                .foregroundStyle(Color(hex: "164B55"))
                .frame(maxWidth: .infinity)
                .padding(18)
                .background(Color(hex: "F4F7F5"), in: RoundedRectangle(cornerRadius: 16))

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(answers, id: \.self) { answer in
                    let selected = selectedAnswer == answer
                    Button {
                        selectedAnswer = answer
                    } label: {
                        Text("\(answer)")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(selected ? .white : Color(hex: "164B55"))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                selected ? (isCorrect ? Color.green : Color.red) : .clear,
                                in: RoundedRectangle(cornerRadius: 12)
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color(hex: "164B55").opacity(0.4), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                }
            }

            if isCorrect {
                Text("🎉 Correct! You won \(coinsWon) coins! 🎉")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color(hex: "F2AD55"))
                Button("CLAIM \(coinsWon) COINS NOW", action: onClaim)
                    .buttonStyle(WatchEarnPrimaryButtonStyle())
            } else if selectedAnswer != nil {
                Text("Incorrect answer! Please try again.")
                    .font(.system(size: 12))
                    .foregroundStyle(.red)
            }

            Button("Cancel", role: .cancel) { dismiss() }
                .font(.system(size: 12))
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: "F4F7F5"))
        .onAppear(perform: createAnswers)
    }

    private func createAnswers() {
        answers = Array(Set([
            correctAnswer,
            correctAnswer + 3,
            correctAnswer - 4,
            correctAnswer + 7
        ])).shuffled()
    }
}

private struct WatchEarnPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                Color(hex: "164B55").opacity(configuration.isPressed ? 0.78 : 1),
                in: RoundedRectangle(cornerRadius: 12)
            )
    }
}
