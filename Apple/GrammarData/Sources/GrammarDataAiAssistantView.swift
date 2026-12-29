import SwiftUI

private enum AssistantPalette {
    static let teal = Color(red: 29/255, green: 68/255, blue: 80/255)
    static let canvas = Color(red: 244/255, green: 246/255, blue: 243/255)
    static let ink = Color(red: 25/255, green: 52/255, blue: 58/255)
    static let muted = Color(red: 124/255, green: 139/255, blue: 141/255)
    static let userBubble = Color(red: 29/255, green: 68/255, blue: 80/255)
}

private enum AssistantLanguage: String, CaseIterable, Identifiable {
    case hausa, english, yoruba, igbo, french, arabic
    var id: String { rawValue }
    var name: String {
        switch self {
        case .hausa: return "Hausa"
        case .english: return "English"
        case .yoruba: return "Yorùbá"
        case .igbo: return "Asụsụ Igbo"
        case .french: return "Français"
        case .arabic: return "العربية"
        }
    }
    var flag: String {
        switch self {
        case .hausa, .yoruba, .igbo: return "🇳🇬"
        case .english: return "🇬🇧"
        case .french: return "🇫🇷"
        case .arabic: return "🇸🇦"
        }
    }
}

private struct AssistantMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
}

struct GrammarDataAiAssistantView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var language: AssistantLanguage = .hausa
    @State private var showLanguagePicker = false
    @State private var input = ""
    @State private var thinking = false
    @State private var messages: [AssistantMessage] = []

    var body: some View {
        VStack(spacing: 0) {
            suggestionBar
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 11) {
                        ForEach(messages) { message in
                            messageBubble(message)
                                .id(message.id)
                        }
                        if thinking {
                            HStack(spacing: 8) {
                                ProgressView().tint(AssistantPalette.teal)
                                Text(thinkingText)
                                    .font(.system(size: 12))
                                    .foregroundStyle(AssistantPalette.muted)
                                Spacer()
                            }
                            .padding(.horizontal, 5)
                            .id("thinking")
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 14)
                }
                .onChange(of: messages.count) { _ in
                    if let last = messages.last {
                        withAnimation(.easeOut(duration: 0.25)) {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
                .onChange(of: thinking) { value in
                    if value { withAnimation { proxy.scrollTo("thinking", anchor: .bottom) } }
                }
            }
            inputBar
        }
        .background(AssistantPalette.canvas.ignoresSafeArea())
        .navigationBarBackButtonHidden(false)
        .toolbar {
            ToolbarItem(placement: .principal) {
                HStack(spacing: 9) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(.white.opacity(0.18), in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Grammar Data AI Agent")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                        Text("Online • \(language.flag) \(language.name)")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.white.opacity(0.85))
                    }
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showLanguagePicker = true } label: {
                    Image(systemName: "globe")
                        .foregroundStyle(.white)
                }
            }
        }
        .toolbarBackground(AssistantPalette.teal, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .sheet(isPresented: $showLanguagePicker) {
            languageSheet
        }
        .onAppear {
            if messages.isEmpty {
                messages = [AssistantMessage(text: welcomeText, isUser: false)]
            }
        }
    }

    private var suggestionBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(suggestions.indices, id: \.self) { index in
                    Button(suggestions[index].0) { send(suggestions[index].1) }
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(AssistantPalette.teal)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.white, in: Capsule())
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
        }
    }

    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField(placeholder, text: $input, axis: .vertical)
                .lineLimit(1...4)
                .padding(.horizontal, 15)
                .padding(.vertical, 12)
                .background(AssistantPalette.canvas, in: RoundedRectangle(cornerRadius: 23))
                .overlay(RoundedRectangle(cornerRadius: 23).stroke(AssistantPalette.muted.opacity(0.35)))
                .onSubmit { send(input) }
            Button { send(input) } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(AssistantPalette.teal, in: Circle())
            }
            .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || thinking)
            .opacity(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1)
        }
        .padding(12)
        .background(.white)
    }

    private func messageBubble(_ message: AssistantMessage) -> some View {
        HStack {
            if message.isUser { Spacer(minLength: 42) }
            Text(message.text)
                .font(.system(size: 14))
                .lineSpacing(4)
                .foregroundStyle(message.isUser ? .white : AssistantPalette.ink)
                .padding(14)
                .background(
                    message.isUser ? AssistantPalette.userBubble : .white,
                    in: RoundedRectangle(cornerRadius: 17)
                )
                .shadow(color: .black.opacity(message.isUser ? 0.03 : 0.05), radius: 3, y: 1)
            if !message.isUser { Spacer(minLength: 42) }
        }
    }

    private var languageSheet: some View {
        NavigationStack {
            List {
                ForEach(AssistantLanguage.allCases) { item in
                    Button {
                        language = item
                        messages = [AssistantMessage(text: welcomeText(for: item), isUser: false)]
                        showLanguagePicker = false
                    } label: {
                        HStack(spacing: 12) {
                            Text(item.flag).font(.title2)
                            Text(item.name).foregroundStyle(AssistantPalette.ink)
                            Spacer()
                            if language == item {
                                Image(systemName: "checkmark").foregroundStyle(AssistantPalette.teal)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Select Language")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { showLanguagePicker = false }
                        .foregroundStyle(AssistantPalette.teal)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var welcomeText: String { welcomeText(for: language) }

    private func welcomeText(for lang: AssistantLanguage) -> String {
        switch lang {
        case .hausa:
            return "Sannu! Ni ne Grammar Data Admin AI Assistant 🤖\n\nZan iya taimaka maka da:\n• Sanya kuɗi a Wallet (Paga Dedicated Account)\n• Sayan Data da Airtime\n• Watch & Earn (Spin Wheel, Scratch Card, Quiz da Ads)\n• Social Media na Admin\n• Biometric da Passcode Security\n• Vendor API Keys\n\nYaya zan taimake ka yau?"
        case .english:
            return "Hello! I am the Grammar Data Admin AI Assistant 🤖\n\nI can help with:\n• Wallet funding (Paga Dedicated Account)\n• Buying Data and Airtime\n• Watch & Earn games and ads\n• Official Admin Social Media\n• Biometric and Passcode Security\n• Vendor API Keys\n\nHow can I help you today?"
        case .yoruba:
            return "Pẹlẹ o! Emi ni Grammar Data Admin AI Assistant 🤖\n\nMo le ran ọ lọwọ pẹlu Wallet, rira Data ati Airtime, Watch & Earn, Social Media Admin ati aabo PIN/biometric.\n\nBawo ni mo ṣe le ran ọ lọwọ loni?"
        case .igbo:
            return "Nnọọ! Abụ m Grammar Data Admin AI Assistant 🤖\n\nEnwere m ike inyere gị aka na Wallet, ịzụta Data na Airtime, Watch & Earn, Social Media na nchekwa PIN/biometric.\n\nKedu ka m ga-esi nyere gị aka taa?"
        case .french:
            return "Bonjour ! Je suis l'assistant Grammar Data 🤖\n\nJe peux vous aider avec le portefeuille, les achats Data/Airtime, Watch & Earn, les réseaux sociaux et la sécurité.\n\nComment puis-je vous aider ?"
        case .arabic:
            return "مرحباً! أنا مساعد Grammar Data 🤖\n\nيمكنني مساعدتك في المحفظة وشراء البيانات والرصيد والألعاب والأمان وروابط التواصل.\n\nكيف يمكنني مساعدتك؟"
        }
    }

    private var placeholder: String {
        switch language {
        case .hausa: return "Rubuta saƙonka a nan..."
        case .english: return "Type your message here..."
        case .yoruba: return "Kọ ifiranṣẹ rẹ nibi..."
        case .igbo: return "Dee ozi gị ebe a..."
        case .french: return "Écrivez votre message ici..."
        case .arabic: return "اكتب رسالتك هنا..."
        }
    }

    private var thinkingText: String {
        switch language {
        case .hausa: return "Grammar Data AI yana bincike..."
        case .english: return "Grammar Data AI is analyzing..."
        case .yoruba: return "Grammar Data AI n ṣe àyẹ̀wò..."
        case .igbo: return "Grammar Data AI na-enyocha..."
        case .french: return "Grammar Data AI analyse..."
        case .arabic: return "جاري تحليل الإجابة..."
        }
    }

    private var suggestions: [(String, String)] {
        switch language {
        case .hausa:
            return [("💳 Funding Wallet", "Yaya zan sa kudi a wallet?"), ("📶 Sayan Data", "Yaya ake sayan data?"), ("🎮 Watch & Earn", "Yaya Watch and Earn yake aiki?"), ("🌐 Social Media", "Ina samun social media na admin?")]
        case .english:
            return [("💳 Fund Wallet", "How do I fund my wallet?"), ("📶 Buy Data", "How do I buy data?"), ("🎮 Watch & Earn", "How does Watch and Earn work?"), ("🌐 Social Media", "Where are the admin social links?")]
        case .yoruba:
            return [("💳 Wallet", "Bawo ni mo ṣe le fi owo sinu wallet?"), ("📶 Data", "Bawo ni mo ṣe le ra data?"), ("🎮 Watch & Earn", "Bawo ni Watch and Earn ṣe n ṣiṣẹ?"), ("🌐 Social", "Nibo ni social media admin wa?")]
        case .igbo:
            return [("💳 Wallet", "Kedu ka m ga-esi tinye ego na wallet?"), ("📶 Data", "Kedu ka m ga-esi zụta data?"), ("🎮 Watch & Earn", "Kedu ka Watch and Earn si arụ ọrụ?"), ("🌐 Social", "Ebee ka njikọ social admin dị?")]
        case .french:
            return [("💳 Portefeuille", "Comment recharger mon portefeuille ?"), ("📶 Data", "Comment acheter des forfaits data ?"), ("🎮 Jeux", "Comment fonctionne Watch and Earn ?"), ("🌐 Réseaux", "Où trouver les réseaux sociaux admin ?")]
        case .arabic:
            return [("💳 المحفظة", "كيف أشحن محفظتي؟"), ("📶 البيانات", "كيف أشتري باقات البيانات؟"), ("🎮 الألعاب", "كيف يعمل Watch and Earn؟"), ("🌐 التواصل", "أين روابط الإدارة؟")]
        }
    }

    private func send(_ text: String) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, !thinking else { return }
        messages.append(AssistantMessage(text: clean, isUser: true))
        input = ""
        thinking = true
        let selected = language
        Task {
            try? await Task.sleep(nanoseconds: 650_000_000)
            let answer = response(to: clean, language: selected)
            messages.append(AssistantMessage(text: answer, isUser: false))
            thinking = false
        }
    }

    private func response(to input: String, language: AssistantLanguage) -> String {
        let q = input.lowercased()
        if containsAny(q, ["wallet", "fund", "paga", "account", "sa kudi", "kuɗi"]) {
            return localized(
                "💳 Yadda ake sa kuɗi a Wallet:\n1. Duba Dedicated Paga Account Number a Home.\n2. Kwafi lambar ka tura kuɗi daga bank app.\n3. Idan kuɗin bai shigo ba, duba transaction history sannan ka tuntuɓi Support.",
                "💳 To fund your Wallet:\n1. Find your Dedicated Paga Account Number on Home.\n2. Copy it and transfer from your bank app.\n3. If the credit does not appear, check transaction history and contact Support.",
                "💳 Lọ sí Home, wo Dedicated Paga Account Number rẹ, daakọ rẹ, kí o sì fi owó ránṣẹ́ láti bank app rẹ. Bí kò bá wọlé, ṣàyẹ̀wò History kí o sì kan Support.",
                "💳 Lelee Dedicated Paga Account Number na Home, detuo ya, zipụ ego site na bank app gị. Ọ bụrụ na ọ pụtaghị, lelee History ma kpọtụrụ Support.",
                "💳 Pour recharger votre portefeuille, utilisez le numéro Paga dédié affiché sur Home. Si le crédit n'apparaît pas, vérifiez l'historique et contactez le support.",
                "💳 استخدم رقم حساب Paga المخصص الظاهر في الصفحة الرئيسية لتحويل الأموال. إذا لم يظهر الرصيد، راجع السجل واتصل بالدعم."
            )
        }
        if containsAny(q, ["data", "airtime", "sme", "gifting", "buy", "saya", "sayan"]) {
            return localized(
                "📶 Sayan Data/Airtime:\n1. Buɗe Buy Data ko Airtime.\n2. Zaɓi network da package/amount.\n3. Shigar da lambar waya.\n4. Tabbatar da ciniki da PIN ko Face ID.\nIdan transaction ya tsaya Pending, duba History kafin ka sake siya.",
                "📶 Buying Data/Airtime:\n1. Open Buy Data or Airtime.\n2. Select the network and package/amount.\n3. Enter the phone number.\n4. Confirm with your transaction PIN or Face ID.\nIf a transaction is Pending, check History before trying again.",
                "📶 Ṣí Buy Data tàbí Airtime, yan network àti package, tẹ nọ́mbà fóònù, kí o sì jẹ́rìí pẹ̀lú PIN tàbí Face ID. Bí ó bá dúró Pending, ṣàyẹ̀wò History kí o tó tún ra.",
                "📶 Mepee Buy Data ma ọ bụ Airtime, họrọ network na package, tinye nọmba ekwentị, ma kwenye na PIN ma ọ bụ Face ID. Ọ bụrụ na ọ bụ Pending, lelee History tupu ịzụta ọzọ.",
                "📶 Ouvrez Buy Data ou Airtime, choisissez le réseau et le forfait, saisissez le numéro puis confirmez avec votre PIN ou Face ID. Pour un statut Pending, vérifiez History avant de recommencer.",
                "📶 افتح Buy Data أو Airtime، واختر الشبكة والباقـة، وأدخل رقم الهاتف ثم أكد باستخدام PIN أو Face ID. إذا كانت العملية معلقة، راجع السجل قبل المحاولة مجدداً."
            )
        }
        if containsAny(q, ["game", "watch", "spin", "scratch", "quiz", "ad", "coin", "wasan"]) {
            return localized(
                "🎮 Watch & Earn:\nAkwai Spin Wheel, Scratch Card da Brain Quiz. A tsarin Android ɗinmu, ana buƙatar buga game kafin buɗe Rewarded Ad. Ana da cooldown na minti 3 da iyakar coins 100 a rana.",
                "🎮 Watch & Earn includes Spin Wheel, Scratch Card and Brain Quiz. The Android app's current rules require playing one game before a Rewarded Ad unlocks, with a 3-minute cooldown and a 100-coin daily limit.",
                "🎮 Watch & Earn ní Spin Wheel, Scratch Card àti Brain Quiz. Ṣeré kan kí Rewarded Ad tó ṣí; àkókò ìdádúró jẹ́ ìṣẹ́jú mẹ́ta, ààlà ojoojúmọ́ sì jẹ́ coins 100.",
                "🎮 Watch & Earn nwere Spin Wheel, Scratch Card na Brain Quiz. Gwuo otu egwuregwu tupu Rewarded Ad emepee; oge ichere bụ nkeji 3, oke kwa ụbọchị bụ coins 100.",
                "🎮 Watch & Earn comprend Spin Wheel, Scratch Card et Brain Quiz. Jouez à un jeu avant de débloquer une publicité récompensée ; délai de 3 minutes et limite de 100 pièces par jour.",
                "🎮 يتضمن Watch & Earn عجلة الحظ وبطاقة الخدش والاختبار. العب لعبة لفتح الإعلان المكافئ؛ فترة الانتظار 3 دقائق والحد اليومي 100 عملة."
            )
        }
        if containsAny(q, ["social", "whatsapp", "tiktok", "telegram", "facebook", "media"]) {
            return localized(
                "🌐 Don samun hanyoyin sadarwar Admin, je Support sannan ka zaɓi Admin Social Media. Danna Open Link a kan shafin da kake so.",
                "🌐 Open Support, choose Admin Social Media, then tap Open Link beside the official page you want.",
                "🌐 Lọ sí Support, yan Admin Social Media, kí o tẹ Open Link lẹ́gbẹ̀ẹ́ ojú-òpó tí o fẹ́.",
                "🌐 Gaa Support, họrọ Admin Social Media, wee pịa Open Link n'akụkụ ibe ịchọrọ.",
                "🌐 Ouvrez Support, choisissez Admin Social Media, puis appuyez sur Open Link à côté du compte souhaité.",
                "🌐 افتح Support ثم اختر Admin Social Media واضغط Open Link بجوار الحساب المطلوب."
            )
        }
        if containsAny(q, ["fingerprint", "biometric", "face id", "passcode", "security", "pin"]) {
            return localized(
                "🔒 Tsaro: Je Profile domin duba saitunan Passcode/Biometric. Transaction PIN daban yake da App Passcode. Kada ka raba PIN ko kalmar sirri da kowa.",
                "🔒 Security: Open Profile to review Passcode/Biometric settings. Your transaction PIN is different from your app passcode. Never share your PIN or password.",
                "🔒 Aabo: Lọ sí Profile láti ṣàyẹ̀wò Passcode/Biometric. Transaction PIN yàtọ̀ sí app passcode. Má ṣe pín PIN rẹ.",
                "🔒 Nchekwa: Gaa Profile lelee Passcode/Biometric. Transaction PIN dị iche na app passcode. Ekekọrịtala PIN gị.",
                "🔒 Sécurité : ouvrez Profile pour consulter Passcode/Biometric. Le PIN de transaction est différent du code de l'application. Ne le partagez jamais.",
                "🔒 الأمان: افتح Profile لمراجعة إعدادات Passcode/Biometric. رقم PIN للمعاملات مختلف عن رمز التطبيق. لا تشاركه."
            )
        }
        if containsAny(q, ["vendor", "api", "developer", "key"]) {
            return localized(
                "👨‍💻 Vendor API: Je Profile ka duba Become a Vendor. Bayan amincewar Admin, za a iya samun API credentials da bayanan haɗin kai a wurin da aka tanada.",
                "👨‍💻 Vendor API: Open Profile and look for Become a Vendor. After admin approval, your API credentials and integration details are provided in the vendor area.",
                "👨‍💻 Vendor API: Lọ sí Profile kí o wo Become a Vendor. Lẹ́yìn ìfọwọ́sí admin, a ó pèsè API credentials rẹ.",
                "👨‍💻 Vendor API: Gaa Profile chọọ Become a Vendor. Mgbe admin kwadoro, a ga-enye gị API credentials.",
                "👨‍💻 Vendor API : ouvrez Profile et recherchez Become a Vendor. Après approbation, vos identifiants API seront disponibles.",
                "👨‍💻 Vendor API: افتح Profile وابحث عن Become a Vendor. بعد موافقة الإدارة ستتوفر بيانات API."
            )
        }
        if containsAny(q, ["email", "call", "contact", "support", "help"]) {
            return localized(
                "✉️ Sadarwa da Support:\nEmail: grammardatasupport@gmail.com\nDon kiran Admin, je Support → Call Support. Zaɓi admin sannan danna Call.",
                "✉️ Contact Support:\nEmail: grammardatasupport@gmail.com\nTo call an admin, open Support → Call Support, select an admin and tap Call.",
                "✉️ Kan Support: grammardatasupport@gmail.com. Láti pe admin, lọ sí Support → Call Support.",
                "✉️ Kpọtụrụ Support na grammardatasupport@gmail.com. Iji kpọọ admin, gaa Support → Call Support.",
                "✉️ Contact : grammardatasupport@gmail.com. Pour appeler un administrateur, ouvrez Support → Call Support.",
                "✉️ للتواصل: grammardatasupport@gmail.com. للاتصال بالمسؤول افتح Support ثم Call Support."
            )
        }
        return localized(
            "Na gode da tambayarka. Zan iya taimaka maka game da Wallet, Data, Airtime, Watch & Earn, Social Media, tsaro da Vendor API. Ka yi ƙarin bayani game da matsalar ko ka tuntuɓi Support idan ta shafi asusunka ko kuɗi.",
            "Thanks for your question. I can help with Wallet, Data, Airtime, Watch & Earn, Social Media, security and Vendor API. Please add a little more detail, or contact Support for account-specific or payment issues.",
            "O ṣeun. Mo lè ran ọ́ lọ́wọ́ pẹ̀lú Wallet, Data, Airtime, Watch & Earn, Social Media àti ààbò. Jọ̀wọ́ ṣàlàyé sí i tàbí kan Support fún ọ̀ràn àkọọ́lẹ̀.",
            "Daalụ maka ajụjụ gị. Enwere m ike inyere gị aka na Wallet, Data, Airtime, Watch & Earn, Social Media na nchekwa. Biko kọwakwuo ma ọ bụ kpọtụrụ Support.",
            "Merci pour votre question. Je peux aider avec Wallet, Data, Airtime, Watch & Earn, Social Media et la sécurité. Donnez plus de détails ou contactez le support pour un problème de compte.",
            "شكراً على سؤالك. يمكنني المساعدة في المحفظة والبيانات والرصيد والألعاب والتواصل والأمان. يرجى توضيح المزيد أو الاتصال بالدعم لمشكلات الحساب."
        )
    }

    private func localized(_ ha: String, _ en: String, _ yo: String, _ ig: String, _ fr: String, _ ar: String) -> String {
        switch language {
        case .hausa: return ha
        case .english: return en
        case .yoruba: return yo
        case .igbo: return ig
        case .french: return fr
        case .arabic: return ar
        }
    }

    private func containsAny(_ text: String, _ terms: [String]) -> Bool {
        terms.contains { text.localizedCaseInsensitiveContains($0) }
    }
}
