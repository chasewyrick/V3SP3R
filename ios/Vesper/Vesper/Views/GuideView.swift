import SwiftUI

struct GuideView: View {
    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var flipper: FlipperService
    @AppStorage("vesper.guide.flipperBluetoothOn") private var flipperBluetoothOn = false
    @State private var walkthroughPage = 0

    private let pages = WalkthroughPage.all
    private let videos = GuideVideo.all
    private let wifiResources = GuideResource.wifiRepos
    private let linuxWifiTools = GuideResource.linuxWifiTools
    private let communityProjects = GuideResource.communityProjects
    private let samplePrompts = [
        "What's my battery level and firmware version?",
        "List the files in /ext and tell me what's there.",
        "List my Sub-GHz captures.",
        "How much free space is on my SD card?",
        "Open the Infrared app and tell me what's on screen.",
    ]

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 22) {
                    heroSection
                    quickNav(proxy: proxy)
                    checklistSection.id(GuideJump.checklist)
                    walkthroughSection.id(GuideJump.walkthrough)
                    samplePromptsSection.id(GuideJump.prompts)
                    capabilitiesSection.id(GuideJump.capabilities)
                    videosSection.id(GuideJump.videos)
                    wifiResourcesSection.id(GuideJump.wifi)
                    communityProjectsSection.id(GuideJump.projects)
                    foldersSection.id(GuideJump.folders)
                    faqSection.id(GuideJump.faq)
                    officialLinksSection.id(GuideJump.links)
                    safetyFooter
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 28)
            }
        }
        .background(VesperTheme.background.ignoresSafeArea())
        .navigationTitle("Guide")
        .navigationBarTitleDisplayMode(.large)
        .vesperOrangeNavigation()
    }

    private func quickNav(proxy: ScrollViewProxy) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(GuideJump.allCases, id: \.self) { jump in
                    Button {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            proxy.scrollTo(jump, anchor: .top)
                        }
                    } label: {
                        Label(jump.title, systemImage: jump.icon)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(VesperTheme.accentDeep)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(VesperTheme.card, in: Capsule())
                            .overlay(Capsule().stroke(VesperTheme.stroke, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Hero

    private var heroSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.title2)
                    .foregroundStyle(VesperTheme.accent)
                Text("Your Flipper, with an AI copilot")
                    .font(.title2.weight(.bold))
            }
            Text("Vesper controls your Flipper Zero over Bluetooth LE and lets you ask in plain English or by voice. This guide walks you from setup to your first AI command.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
    }

    // MARK: - Checklist

    private var checklistSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            GuideSectionHeader(title: "Setup checklist", icon: "checklist")
            VStack(spacing: 0) {
                GuideTaskRow(
                    title: "Flipper Bluetooth is ON",
                    subtitle: "On the Flipper: Main Menu → Settings → Bluetooth → ON",
                    done: flipperBluetoothOn,
                    buttonTitle: flipperBluetoothOn ? "Done" : "Mark done",
                    action: { flipperBluetoothOn.toggle() }
                )
                Divider().padding(.leading, 12)
                GuideTaskRow(
                    title: "OpenRouter API key saved",
                    subtitle: "Settings tab → paste your sk-or-… key → Save API key",
                    done: !app.apiKey.isEmpty,
                    buttonTitle: app.apiKey.isEmpty ? "Settings" : "Open",
                    action: { app.selectedTab = .settings }
                )
                Divider().padding(.leading, 12)
                GuideTaskRow(
                    title: "Flipper connected",
                    subtitle: "Device tab → Scan → tap your Flipper → confirm the PIN",
                    done: flipper.isConnected,
                    buttonTitle: flipper.isConnected ? "Open" : "Device",
                    action: { app.selectedTab = .device }
                )
                Divider().padding(.leading, 12)
                GuideTaskRow(
                    title: "First request sent",
                    subtitle: "Chat tab, a suggestion chip, or the mic button",
                    done: hasChatted,
                    buttonTitle: hasChatted ? "Open" : "Chat",
                    action: { app.selectedTab = .chat }
                )
            }
            .vesperSurface(radius: 16)
        }
    }

    private var hasChatted: Bool {
        app.chat.contains { entry in
            if case .user = entry.kind { return true }
            return false
        }
    }

    // MARK: - Walkthrough

    private var walkthroughSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            GuideSectionHeader(title: "Interactive walkthrough", icon: "map.fill")
            Text("Swipe or use Back / Next. Each step links to the right place in Vesper.")
                .font(.caption)
                .foregroundStyle(.secondary)
            TabView(selection: $walkthroughPage) {
                ForEach(pages.indices, id: \.self) { index in
                    WalkthroughCard(
                        page: pages[index],
                        index: index,
                        total: pages.count,
                        openTab: { tab in app.selectedTab = tab }
                    )
                    .padding(.horizontal, 2)
                    .padding(.vertical, 4)
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 326)
            HStack(spacing: 10) {
                Button {
                    withAnimation { walkthroughPage = max(0, walkthroughPage - 1) }
                } label: {
                    Label("Back", systemImage: "chevron.left")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(walkthroughPage == 0)

                Spacer()

                HStack(spacing: 6) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        Circle()
                            .fill(index == walkthroughPage ? VesperTheme.accent : Color.secondary.opacity(0.3))
                            .frame(width: 7, height: 7)
                    }
                }

                Spacer()

                Button {
                    withAnimation { walkthroughPage = min(pages.count - 1, walkthroughPage + 1) }
                } label: {
                    Label("Next", systemImage: "chevron.right")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(walkthroughPage == pages.count - 1)
            }
        }
    }

    // MARK: - Sample prompts

    private var samplePromptsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            GuideSectionHeader(title: "Try asking Vesper", icon: "text.bubble.fill")
            Text("Tap a prompt to send it in Chat. You can also tap the mic in Chat and simply say it.")
                .font(.caption)
                .foregroundStyle(.secondary)
            VStack(spacing: 8) {
                ForEach(samplePrompts, id: \.self) { prompt in
                    Button {
                        app.selectedTab = .chat
                        app.ask(prompt)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "sparkles")
                                .foregroundStyle(VesperTheme.accent)
                            Text(prompt)
                                .font(.subheadline)
                                .foregroundStyle(Color.primary)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 6)
                            Image(systemName: "arrow.up.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color.secondary)
                        }
                        .padding(12)
                        .vesperSurface(radius: 12)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Capabilities

    private var capabilitiesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            GuideSectionHeader(title: "What Vesper can do", icon: "square.grid.2x2.fill")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                GuideFeatureCard(icon: "bubble.left.and.bubble.right.fill", title: "Chat & voice", detail: "Ask by text or voice; optionally hear replies read aloud.")
                GuideFeatureCard(icon: "magnifyingglass", title: "Inspect", detail: "Device info, battery, storage, list and read files.")
                GuideFeatureCard(icon: "folder.badge.plus", title: "Create & edit", detail: "Write .sub/.ir/.txt/.nfc files, make folders, rename or delete.")
                GuideFeatureCard(icon: "app.badge.fill", title: "Apps & buttons", detail: "Launch or exit Flipper apps and press the real buttons.")
                GuideFeatureCard(icon: "antenna.radiowaves.left.and.right", title: "Transmit & emulate", detail: "Sub-GHz/IR transmit and NFC, RFID, iButton emulation — always approved.")
                GuideFeatureCard(icon: "rectangle.on.rectangle", title: "Screen mirror", detail: "See the 128×64 Flipper screen live and steer it from Device.")
                GuideFeatureCard(icon: "lock.shield.fill", title: "Guard rails", detail: "SD-card sandbox, risk tiers and two-step approval for high-risk actions.")
                GuideFeatureCard(icon: "list.bullet.rectangle", title: "Audit trail", detail: "Recent tool calls, risks and outcomes in Settings.")
            }

            DisclosureGroup {
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(ToolCatalog.all, id: \.name) { tool in
                        HStack(spacing: 6) {
                            Text(tool.name)
                                .font(.caption.monospaced())
                            GuideRiskBadge(risk: tool.risk)
                            Spacer(minLength: 0)
                        }
                    }
                }
                .padding(.top, 6)
            } label: {
                Text("All 16 AI tools")
                    .font(.subheadline.weight(.medium))
            }
            .padding(12)
            .vesperSurface(radius: 14)
        }
    }

    // MARK: - Videos

    private var videosSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            GuideSectionHeader(title: "Video tutorials", icon: "play.rectangle.fill")
            Text("Videos open in YouTube (or the YouTube app if installed).")
                .font(.caption)
                .foregroundStyle(.secondary)
            VStack(spacing: 9) {
                ForEach(videos) { video in
                    if let url = video.url {
                        Link(destination: url) {
                            GuideVideoCard(video: video)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Wi-Fi resources

    private var wifiResourcesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            GuideSectionHeader(title: "Wi-Fi & ESP32 repos on GitHub", icon: "wifi")
            Text("Flipper Zero has no Wi-Fi radio of its own. These open-source projects add Wi-Fi testing capabilities through an ESP32 board (such as the official Wi-Fi Developer Board) flashed separately. Vesper's built-in AI tools do not flash or drive these boards.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 9) {
                ForEach(wifiResources) { resource in
                    if let url = resource.url {
                        Link(destination: url) {
                            GuideResourceCard(resource: resource)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Text("Desktop & Linux Wi-Fi testing tools")
                .font(.subheadline.weight(.bold))
                .padding(.top, 8)
            Text("Wifite2 and the tools below do not run on Flipper Zero or iPhone — they need a computer (for example Kali Linux) and a Wi-Fi adapter that supports monitor mode and packet injection. They are reference links for authorized labs only.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 9) {
                ForEach(linuxWifiTools) { resource in
                    if let url = resource.url {
                        Link(destination: url) {
                            GuideResourceCard(resource: resource)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Text("Only scan, test or transmit against networks and devices you own or have explicit written authorization to test. Interfering with public networks or safety systems is illegal.")
                .font(.caption2.weight(.medium))
                .foregroundStyle(VesperTheme.warning)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Community projects

    private var communityProjectsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            GuideSectionHeader(title: "Community projects & apps", icon: "shippingbox.fill")
            Text("Open-source firmware, app catalogs, plugin packs, signal libraries and developer tools built by the Flipper Zero community. Links open GitHub; check firmware compatibility before installing anything on your Flipper.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 9) {
                ForEach(communityProjects) { resource in
                    if let url = resource.url {
                        Link(destination: url) {
                            GuideResourceCard(resource: resource)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Text("Third-party apps and firmware are not audited by Vesper. Use them only on devices you own or are explicitly authorized to test.")
                .font(.caption2.weight(.medium))
                .foregroundStyle(VesperTheme.warning)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Folder map

    private var foldersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            GuideSectionHeader(title: "Flipper SD card map (/ext)", icon: "folder.fill")
            VStack(alignment: .leading, spacing: 9) {
                ForEach(GuideFolder.all) { folder in
                    VStack(alignment: .leading, spacing: 1) {
                        Text(folder.path)
                            .font(.caption.monospaced().weight(.semibold))
                        Text(folder.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(12)
            .vesperSurface(radius: 14)
            Text("Folder names vary slightly by firmware. Vesper only reads or writes under /ext; /int and system paths are blocked.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - FAQ

    private var faqSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            GuideSectionHeader(title: "Troubleshooting", icon: "wrench.and.screwdriver.fill")
            VStack(spacing: 0) {
                ForEach(GuideFAQ.all.indices, id: \.self) { index in
                    DisclosureGroup {
                        Text(GuideFAQ.all[index].answer)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 4)
                    } label: {
                        Text(GuideFAQ.all[index].question)
                            .font(.subheadline.weight(.medium))
                            .multilineTextAlignment(.leading)
                    }
                    .padding(12)
                    if index < GuideFAQ.all.count - 1 {
                        Divider().padding(.leading, 12)
                    }
                }
            }
            .vesperSurface(radius: 14)
        }
    }

    // MARK: - Official links

    private var officialLinksSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            GuideSectionHeader(title: "Official links", icon: "link")
            VStack(spacing: 0) {
                ForEach(GuideLink.all.indices, id: \.self) { index in
                    if let url = GuideLink.all[index].url {
                        Link(destination: url) {
                            HStack(spacing: 10) {
                                Image(systemName: GuideLink.all[index].icon)
                                    .foregroundStyle(VesperTheme.accent)
                                    .frame(width: 22)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(GuideLink.all[index].title)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(Color.primary)
                                    Text(GuideLink.all[index].subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 6)
                                Image(systemName: "arrow.up.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Color.secondary)
                            }
                            .padding(12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    if index < GuideLink.all.count - 1 {
                        Divider().padding(.leading, 44)
                    }
                }
            }
            .vesperSurface(radius: 14)
        }
    }

    private var safetyFooter: some View {
        Text("Use Vesper only on devices you own or are explicitly authorized to test. Every AI action that changes or transmits requires your approval. Wi-Fi tools require compatible ESP32 hardware and firmware installed separately; follow the laws in your jurisdiction.")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 2)
    }
}

// MARK: - Data models

private enum GuideJump: String, CaseIterable, Hashable {
    case checklist, walkthrough, prompts, capabilities, videos, wifi, projects, folders, faq, links

    var title: String {
        switch self {
        case .checklist: return "Start"
        case .walkthrough: return "Walkthrough"
        case .prompts: return "Prompts"
        case .capabilities: return "Features"
        case .videos: return "Videos"
        case .wifi: return "Wi-Fi repos"
        case .projects: return "Projects"
        case .folders: return "Folders"
        case .faq: return "Troubleshooting"
        case .links: return "Links"
        }
    }

    var icon: String {
        switch self {
        case .checklist: return "checklist"
        case .walkthrough: return "map.fill"
        case .prompts: return "text.bubble.fill"
        case .capabilities: return "square.grid.2x2.fill"
        case .videos: return "play.rectangle.fill"
        case .wifi: return "wifi"
        case .projects: return "shippingbox.fill"
        case .folders: return "folder.fill"
        case .faq: return "wrench.and.screwdriver.fill"
        case .links: return "link"
        }
    }
}

private struct WalkthroughPage: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let text: String
    let tip: String
    let tab: AppTab?
    let buttonTitle: String?
    let linkTitle: String?
    let linkURL: URL?

    init(
        icon: String,
        title: String,
        text: String,
        tip: String,
        tab: AppTab? = nil,
        buttonTitle: String? = nil,
        linkTitle: String? = nil,
        linkURL: URL? = nil
    ) {
        self.icon = icon
        self.title = title
        self.text = text
        self.tip = tip
        self.tab = tab
        self.buttonTitle = buttonTitle
        self.linkTitle = linkTitle
        self.linkURL = linkURL
    }

    static let all: [WalkthroughPage] = [
        WalkthroughPage(
            icon: "power",
            title: "Power up & update",
            text: "Charge your Flipper Zero over USB-C. Updating the firmware is optional but recommended so Bluetooth RPC and apps are current.",
            tip: "Use qFlipper on a computer or the official Flipper Mobile App to update.",
            linkTitle: "Flipper first-start docs",
            linkURL: URL(string: "https://docs.flipper.net/zero/basics/first-start")
        ),
        WalkthroughPage(
            icon: "antenna.radiowaves.left.and.right",
            title: "Turn Bluetooth ON",
            text: "On the Flipper: Main Menu → Settings → Bluetooth → ON. Keep the Flipper awake and within about a metre of your iPhone.",
            tip: "If pairing is stuck, choose Forget All Paired Devices on the Flipper and try again.",
            tab: .device,
            buttonTitle: "Open Device"
        ),
        WalkthroughPage(
            icon: "link",
            title: "Pair with Vesper",
            text: "Open the Device tab and tap Scan. When your Flipper appears, tap it. Confirm the pairing PIN shown on the Flipper and on the iPhone.",
            tip: "Only one phone can hold the Bluetooth connection at a time — disconnect qFlipper or other apps.",
            tab: .device,
            buttonTitle: "Open Device"
        ),
        WalkthroughPage(
            icon: "key.fill",
            title: "Add an OpenRouter key",
            text: "Create an API key at openrouter.ai → Keys, then paste it into Settings → Save API key. Add a few dollars of credit; typical chats cost pennies.",
            tip: "The key is stored in the iOS Keychain and sent only to OpenRouter.",
            tab: .settings,
            buttonTitle: "Open Settings",
            linkTitle: "Get an OpenRouter key",
            linkURL: URL(string: "https://openrouter.ai/keys")
        ),
        WalkthroughPage(
            icon: "bubble.left.and.bubble.right.fill",
            title: "Ask by text or voice",
            text: "In Chat, type a request or tap the mic and speak. Low-risk reads run instantly; writes, transmits, emulation, deletes and reboots wait for your approval.",
            tip: "Try “What's my battery level?” or “List my Sub-GHz captures”.",
            tab: .chat,
            buttonTitle: "Open Chat"
        ),
        WalkthroughPage(
            icon: "av.remote.fill",
            title: "Mirror the screen",
            text: "In Device, tap Start mirror to watch the Flipper's 128×64 display live. Use the on-screen D-pad to press the real buttons.",
            tip: "Tap for a short press and hold for a long press. Hold Back to leave an app.",
            tab: .device,
            buttonTitle: "Open Device"
        ),
    ]
}

private struct GuideVideo: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    let duration: String
    let source: String
    let urlString: String
    var url: URL? { URL(string: urlString) }

    static let all: [GuideVideo] = [
        GuideVideo(
            title: "Flipper Zero Quick Start Guide",
            detail: "Official quick-start covering setup and the first things to do with your Flipper.",
            duration: "2:25",
            source: "YouTube · Flipper Zero",
            urlString: "https://www.youtube.com/watch?v=KeFrVW2VE4M"
        ),
        GuideVideo(
            title: "Getting Started with Flipper Zero",
            detail: "Walkthrough of initial setup, updating firmware with the mobile app, and more.",
            duration: "Video",
            source: "YouTube",
            urlString: "https://www.youtube.com/watch?v=rENJknlWq9o"
        ),
        GuideVideo(
            title: "Flipper Zero: Intro & Getting Started",
            detail: "Tech Highlight overview of the startup workflow and the device's capabilities.",
            duration: "Video",
            source: "YouTube",
            urlString: "https://www.youtube.com/watch?v=bn4tcA1rTYM"
        ),
        GuideVideo(
            title: "Flipper Zero official channel",
            detail: "More official videos, tutorials, firmware news and demos.",
            duration: "Channel",
            source: "YouTube · Flipper Zero",
            urlString: "https://www.youtube.com/c/FlipperZero/videos"
        ),
    ]
}

private struct GuideResource: Identifiable {
    let id = UUID()
    let name: String
    let repo: String
    let blurb: String
    let tag: String
    let icon: String
    let urlString: String
    var url: URL? { URL(string: urlString) }

    static let wifiRepos: [GuideResource] = [
        GuideResource(
            name: "ESP32 Marauder",
            repo: "justcallmekoko/ESP32Marauder",
            blurb: "Open-source Wi-Fi and BLE testing firmware for ESP32 boards, including the Flipper Wi-Fi Dev Board. Flash the board separately; use on networks you own or are authorized to test.",
            tag: "ESP32 firmware",
            icon: "wifi",
            urlString: "https://github.com/justcallmekoko/ESP32Marauder"
        ),
        GuideResource(
            name: "WiFi Marauder companion app",
            repo: "0xchocolate/flipperzero-wifi-marauder",
            blurb: "Flipper-side companion app (FAP) that sends commands to a Marauder-flashed dev board over GPIO UART. Match the build to your Flipper firmware channel.",
            tag: "Flipper FAP",
            icon: "app.badge.fill",
            urlString: "https://github.com/0xchocolate/flipperzero-wifi-marauder"
        ),
        GuideResource(
            name: "Flipper Lab — ESP32 WiFi Marauder",
            repo: "lab.flipper.net/apps/esp32_wifi_marauder",
            blurb: "Official Flipper app catalog listing for the WiFi Marauder companion app. Install it on stock firmware and connect a compatible ESP32 board.",
            tag: "App catalog",
            icon: "square.grid.3x3.fill",
            urlString: "https://lab.flipper.net/apps/esp32_wifi_marauder"
        ),
        GuideResource(
            name: "UberGuidoZ/Flipper — Wi-Fi DevBoard",
            repo: "UberGuidoZ/Flipper",
            blurb: "Community-maintained collection of guides and files, including Wi-Fi DevBoard and Marauder install notes plus firmware links.",
            tag: "Guides & files",
            icon: "books.vertical.fill",
            urlString: "https://github.com/UberGuidoZ/Flipper"
        ),
        GuideResource(
            name: "Bruce firmware",
            repo: "BruceDevices/firmware",
            blurb: "Multi-purpose ESP32 firmware with Wi-Fi, BLE and Sub-GHz features for several Flipper-compatible boards. Check board support before flashing.",
            tag: "ESP32 firmware",
            icon: "hammer.fill",
            urlString: "https://github.com/BruceDevices/firmware"
        ),
        GuideResource(
            name: "Momentum Firmware",
            repo: "Next-Flip/Momentum-Firmware",
            blurb: "Feature-rich custom Flipper firmware with extra apps. If you use a Wi-Fi board, install a companion app that matches this firmware.",
            tag: "Flipper firmware",
            icon: "bolt.fill",
            urlString: "https://github.com/Next-Flip/Momentum-Firmware"
        ),
        GuideResource(
            name: "Unleashed Firmware",
            repo: "DarkFlippers/unleashed-firmware",
            blurb: "Popular custom Flipper firmware with broader GPIO and Wi-Fi companion app support. Read its warnings before flashing your Flipper.",
            tag: "Flipper firmware",
            icon: "hare.fill",
            urlString: "https://github.com/DarkFlippers/unleashed-firmware"
        ),
    ]

    static let linuxWifiTools: [GuideResource] = [
        GuideResource(
            name: "Wifite2",
            repo: "derv82/wifite2",
            blurb: "Automated Wi-Fi auditing tool for Linux (WPA/WPS/WEP) used for authorized penetration tests. Requires a monitor-mode adapter; does not run on Flipper Zero or iOS.",
            tag: "Linux · automated audits",
            icon: "terminal.fill",
            urlString: "https://github.com/derv82/wifite2"
        ),
        GuideResource(
            name: "Aircrack-ng",
            repo: "aircrack-ng/aircrack-ng",
            blurb: "Suite for 802.11 capture, injection testing and audit workflows on desktop operating systems. Needs compatible monitor-mode Wi-Fi hardware.",
            tag: "Linux/macOS/Windows",
            icon: "antenna.radiowaves.left.and.right",
            urlString: "https://github.com/aircrack-ng/aircrack-ng"
        ),
        GuideResource(
            name: "hcxtools / hcxdumptool",
            repo: "ZerBea/hcxtools",
            blurb: "Utilities for converting and analyzing captured WPA/WPA2 material during authorized audits. Desktop only; pair with compatible capture hardware.",
            tag: "Capture analysis",
            icon: "doc.text.magnifyingglass",
            urlString: "https://github.com/ZerBea/hcxtools"
        ),
        GuideResource(
            name: "Kismet",
            repo: "kismetwireless/kismet",
            blurb: "Passive wireless network detector, sniffer and intrusion-detection system. Useful for authorized site surveys and passive monitoring.",
            tag: "Passive survey",
            icon: "map.fill",
            urlString: "https://github.com/kismetwireless/kismet"
        ),
        GuideResource(
            name: "Bettercap",
            repo: "bettercap/bettercap",
            blurb: "Swiss-army network reconnaissance and MITM testing toolkit for your own lab environments. Runs on desktop OSes, not on Flipper or iOS.",
            tag: "Network testing",
            icon: "shield.lefthalf.filled",
            urlString: "https://github.com/bettercap/bettercap"
        ),
        GuideResource(
            name: "wifipumpkin3",
            repo: "P0cL4bs/wifipumpkin3",
            blurb: "Framework for authorized rogue-AP and captive-portal lab simulations on Linux. Requires a monitor-mode adapter and explicit permission.",
            tag: "Rogue AP lab",
            icon: "wifi.router.fill",
            urlString: "https://github.com/P0cL4bs/wifipumpkin3"
        ),
        GuideResource(
            name: "Airgeddon",
            repo: "v1s1t0r1sh3r3/airgeddon",
            blurb: "Bash multi-use Wi-Fi auditing framework for Linux aimed at authorized tests and training labs. Bring your own compatible adapter.",
            tag: "Linux · auditing framework",
            icon: "terminal",
            urlString: "https://github.com/v1s1t0r1sh3r3/airgeddon"
        ),
        GuideResource(
            name: "Wireshark",
            repo: "wireshark/wireshark",
            blurb: "Network protocol analyzer for inspecting packet captures produced by any of the tools above.",
            tag: "Packet analysis",
            icon: "waveform",
            urlString: "https://github.com/wireshark/wireshark"
        ),
    ]


    static let communityProjects: [GuideResource] = [
        GuideResource(
            name: "Flipper Application Catalog",
            repo: "flipperdevices/flipper-application-catalog",
            blurb: "Official catalog metadata for Flipper apps. Browse and install reviewed apps from Flipper Lab or the official mobile app.",
            tag: "App catalog",
            icon: "square.grid.3x3.fill",
            urlString: "https://github.com/flipperdevices/flipper-application-catalog"
        ),
        GuideResource(
            name: "Awesome Flipper Zero",
            repo: "djsime1/awesome-flipperzero",
            blurb: "Huge curated directory of Flipper Zero apps, firmware, guides, hardware modules and developer resources.",
            tag: "Curated directory",
            icon: "star.fill",
            urlString: "https://github.com/djsime1/awesome-flipperzero"
        ),
        GuideResource(
            name: "Flipper Zero Firmware (official)",
            repo: "flipperdevices/flipperzero-firmware",
            blurb: "Stock firmware source, documentation and release notes. The stable starting point for official apps.",
            tag: "Official firmware",
            icon: "cpu",
            urlString: "https://github.com/flipperdevices/flipperzero-firmware"
        ),
        GuideResource(
            name: "Momentum Firmware",
            repo: "Next-Flip/Momentum-Firmware",
            blurb: "Feature-rich custom firmware with extra apps and stability improvements. Check app compatibility before flashing.",
            tag: "Custom firmware",
            icon: "bolt.fill",
            urlString: "https://github.com/Next-Flip/Momentum-Firmware"
        ),
        GuideResource(
            name: "Unleashed Firmware",
            repo: "DarkFlippers/unleashed-firmware",
            blurb: "Popular custom firmware focused on unlocked features and broader app support. Read its warnings first.",
            tag: "Custom firmware",
            icon: "hare.fill",
            urlString: "https://github.com/DarkFlippers/unleashed-firmware"
        ),
        GuideResource(
            name: "RogueMaster Firmware",
            repo: "RogueMaster/flipperzero-firmware-wPlugins",
            blurb: "Community firmware fork bundling many plugins and apps. Review release notes before updating.",
            tag: "Custom firmware",
            icon: "wrench.and.screwdriver.fill",
            urlString: "https://github.com/RogueMaster/flipperzero-firmware-wPlugins"
        ),
        GuideResource(
            name: "all-the-plugins",
            repo: "xMasterX/all-the-plugins",
            blurb: "Large community pack of Flipper apps and plugins with builds for popular custom firmware.",
            tag: "App pack",
            icon: "puzzlepiece.extension.fill",
            urlString: "https://github.com/xMasterX/all-the-plugins"
        ),
        GuideResource(
            name: "Good FAPs (official apps)",
            repo: "flipperdevices/flipperzero-good-faps",
            blurb: "Official quality Flipper applications maintained by the Flipper team and contributors.",
            tag: "Official apps",
            icon: "checkmark.seal.fill",
            urlString: "https://github.com/flipperdevices/flipperzero-good-faps"
        ),
        GuideResource(
            name: "Flipper IRDB",
            repo: "Lucaslhm/Flipper-IRDB",
            blurb: "Community library of infrared remote files (.ir) for TVs, air conditioners, soundbars and more.",
            tag: "IR library",
            icon: "av.remote.fill",
            urlString: "https://github.com/Lucaslhm/Flipper-IRDB"
        ),
        GuideResource(
            name: "ufbt ? Micro Flipper Build Tool",
            repo: "flipperdevices/flipperzero-ufbt",
            blurb: "Command-line tool for building, linting and installing Flipper Zero applications from source.",
            tag: "Developer tool",
            icon: "hammer.fill",
            urlString: "https://github.com/flipperdevices/flipperzero-ufbt"
        ),
        GuideResource(
            name: "qFlipper",
            repo: "flipperdevices/qFlipper",
            blurb: "Official desktop application for Flipper firmware updates, file management and backups over USB.",
            tag: "Desktop app",
            icon: "desktopcomputer",
            urlString: "https://github.com/flipperdevices/qFlipper"
        ),
        GuideResource(
            name: "Flipper Zero Tutorials",
            repo: "jamisonderek/flipper-zero-tutorials",
            blurb: "Community tutorials, example apps and wiki pages for learning Flipper Zero development.",
            tag: "Learn to build",
            icon: "graduationcap.fill",
            urlString: "https://github.com/jamisonderek/flipper-zero-tutorials"
        ),
        GuideResource(
            name: "Flipper Plugin Tutorial",
            repo: "DroomOne/Flipper-Plugin-Tutorial",
            blurb: "Step-by-step starter project for writing and building your first Flipper Zero plugin.",
            tag: "Developer starter",
            icon: "chevron.left.forwardslash.chevron.right",
            urlString: "https://github.com/DroomOne/Flipper-Plugin-Tutorial"
        ),
        GuideResource(
            name: "Flipper iOS App (official)",
            repo: "flipperdevices/Flipper-iOS-App",
            blurb: "Official open-source iOS companion app ? a useful reference for BLE pairing and file transfer.",
            tag: "Reference app",
            icon: "apps.iphone",
            urlString: "https://github.com/flipperdevices/Flipper-iOS-App"
        ),
        GuideResource(
            name: "Flipper Android App (official)",
            repo: "flipperdevices/Flipper-Android-App",
            blurb: "Official Android companion app source; reference for BLE protocols and device flows.",
            tag: "Reference app",
            icon: "apps.iphone.landscape",
            urlString: "https://github.com/flipperdevices/Flipper-Android-App"
        ),
        GuideResource(
            name: "FlipperHero for iOS",
            repo: "flipper-hero/ios-app",
            blurb: "MIT-licensed iPhone agent with a hardware-tested BLE/RPC transport ? the Bluetooth layer Vesper uses.",
            tag: "BLE transport",
            icon: "shippingbox.fill",
            urlString: "https://github.com/flipper-hero/ios-app"
        ),
    ]
}

private struct GuideFolder: Identifiable {
    let id = UUID()
    let path: String
    let detail: String

    static let all: [GuideFolder] = [
        GuideFolder(path: "/ext/subghz", detail: "Saved Sub-GHz captures (.sub) that Vesper can list, edit or transmit."),
        GuideFolder(path: "/ext/infrared", detail: "Infrared remote files (.ir) for sending or learning commands."),
        GuideFolder(path: "/ext/nfc", detail: "Saved NFC cards (.nfc) that can be emulated with approval."),
        GuideFolder(path: "/ext/rfid", detail: "125 kHz RFID captures (.rfid)."),
        GuideFolder(path: "/ext/ibutton", detail: "iButton / 1-Wire keys (.ibtn)."),
        GuideFolder(path: "/ext/apps", detail: "Installed Flipper applications and asset packs."),
        GuideFolder(path: "/ext/badusb", detail: "BadUSB keyboard scripts (.txt). Vesper can load one, but you must press OK on the Flipper to run it."),
        GuideFolder(path: "/ext/scripts", detail: "General scripts used by various Flipper apps."),
    ]
}

private struct GuideFAQ: Identifiable {
    let id = UUID()
    let question: String
    let answer: String

    static let all: [GuideFAQ] = [
        GuideFAQ(
            question: "My Flipper doesn't appear when I tap Scan",
            answer: "Turn Bluetooth ON on the Flipper (Settings → Bluetooth). Make sure it isn't still connected to another phone or to qFlipper, keep it within about a metre, and check that Bluetooth is enabled for Vesper in iPhone Settings → Privacy & Security → Bluetooth. Try toggling the iPhone's Bluetooth off and on."
        ),
        GuideFAQ(
            question: "Pairing fails or keeps asking for a PIN",
            answer: "Confirm the 6-digit PIN shown on the Flipper matches the one on the iPhone. If it keeps failing, run Forget All Paired Devices on the Flipper, remove any old Flipper entry from iPhone Settings → Bluetooth, then Scan again."
        ),
        GuideFAQ(
            question: "The AI says the Flipper isn't connected",
            answer: "Open the Device tab and reconnect. The Flipper sleeps or drops its BLE link when out of range; keep it awake on the Bluetooth screen during pairing. Tool calls cannot reach the device while offline."
        ),
        GuideFAQ(
            question: "OpenRouter errors (401, 402, 429)",
            answer: "401 means the API key is missing or wrong — paste it again in Settings. 402 means your OpenRouter credit is exhausted. 429 means rate-limited or out of quota — wait a moment or pick a different model."
        ),
        GuideFAQ(
            question: "The AI replies but never calls tools",
            answer: "Use a model that supports tool calling. Good defaults are anthropic/claude-sonnet-4, anthropic/claude-opus-4.6, nousresearch/hermes-4 and openai/gpt-4o. You can type any OpenRouter model ID in Settings."
        ),
        GuideFAQ(
            question: "Transmit or emulate keeps asking for approval",
            answer: "That is intentional. High-risk actions need a second confirmation in Chat. Make sure the signal file already exists under /ext and ask Vesper to list or read it first."
        ),
        GuideFAQ(
            question: "Screen mirror is blank or slow",
            answer: "Tap Start mirror in Device and keep the Flipper awake. Stop other apps using Bluetooth LE. If it still fails, reconnect the Flipper; some older firmware builds do not support screen streaming."
        ),
        GuideFAQ(
            question: "Voice commands don't start",
            answer: "Allow Microphone and Speech Recognition for Vesper in iPhone Settings → Privacy & Security. Voice recognition uses on-device processing when the language pack is available; the simulator cannot record audio."
        ),
    ]
}

private struct GuideLink: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let subtitle: String
    let urlString: String
    var url: URL? { URL(string: urlString) }

    static let all: [GuideLink] = [
        GuideLink(icon: "book.fill", title: "Flipper Zero documentation", subtitle: "Official docs for setup, firmware and apps", urlString: "https://docs.flipper.net/zero"),
        GuideLink(icon: "arrow.triangle.2.circlepath", title: "Update Flipper firmware", subtitle: "qFlipper or the official mobile app", urlString: "https://docs.flipper.net/zero/basics/firmware-update"),
        GuideLink(icon: "apps.iphone", title: "Flipper Mobile App pairing", subtitle: "Official Bluetooth pairing and troubleshooting", urlString: "https://docs.flipper.net/zero/mobile-app"),
        GuideLink(icon: "key.fill", title: "OpenRouter API keys", subtitle: "Create or manage your sk-or-… key", urlString: "https://openrouter.ai/keys"),
        GuideLink(icon: "cpu", title: "OpenRouter models", subtitle: "Browse tool-capable models and pricing", urlString: "https://openrouter.ai/models"),
        GuideLink(icon: "chevron.left.forwardslash.chevron.right", title: "V3SP3R on GitHub", subtitle: "Source code, issues and releases", urlString: "https://github.com/chasewyrick/V3SP3R"),
        GuideLink(icon: "shippingbox.fill", title: "FlipperHero iOS (MIT)", subtitle: "BLE transport and RPC credits", urlString: "https://github.com/flipper-hero/ios-app"),
    ]
}

// MARK: - Reusable pieces

private struct GuideSectionHeader: View {
    let title: String
    let icon: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(VesperTheme.accent)
            Text(title)
                .font(.title3.weight(.bold))
        }
    }
}

private struct GuideTaskRow: View {
    let title: String
    let subtitle: String
    let done: Bool
    let buttonTitle: String
    let action: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(done ? VesperTheme.success : Color.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 6)
            Button(buttonTitle, action: action)
                .font(.caption.weight(.semibold))
                .buttonStyle(.bordered)
                .controlSize(.small)
        }
        .padding(12)
    }
}

private struct WalkthroughCard: View {
    let page: WalkthroughPage
    let index: Int
    let total: Int
    let openTab: (AppTab) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: page.icon)
                    .font(.title2)
                    .foregroundStyle(VesperTheme.accent)
                    .frame(width: 42, height: 42)
                    .background(VesperTheme.accent.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                Spacer()
                Text("Step \(index + 1) of \(total)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Text(page.title)
                .font(.headline)

            Text(page.text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "lightbulb.fill")
                    .font(.caption)
                    .foregroundStyle(VesperTheme.warning)
                    .padding(.top, 1)
                Text(page.tip)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 12) {
                if let tab = page.tab, let buttonTitle = page.buttonTitle {
                    Button(buttonTitle) { openTab(tab) }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                }
                if let linkTitle = page.linkTitle, let linkURL = page.linkURL {
                    Link(destination: linkURL) {
                        HStack(spacing: 3) {
                            Text(linkTitle)
                            Image(systemName: "arrow.up.right")
                        }
                    }
                    .font(.caption.weight(.semibold))
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .vesperSurface(radius: 16)
    }
}

private struct GuideFeatureCard: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(VesperTheme.accent)
            Text(title)
                .font(.subheadline.weight(.semibold))
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(12)
        .vesperSurface(radius: 14)
    }
}

private struct GuideRiskBadge: View {
    let risk: RiskLevel

    var body: some View {
        Text(risk.label)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(badgeColor.opacity(0.16))
            .foregroundStyle(badgeColor)
            .clipShape(Capsule())
    }

    private var badgeColor: Color {
        switch risk {
        case .low: return .secondary
        case .medium: return .orange
        case .high: return .red
        }
    }
}

private struct GuideVideoCard: View {
    let video: GuideVideo

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [VesperTheme.accent.opacity(0.95), Color(red: 0.45, green: 0.18, blue: 0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(Color.white)
            }
            .frame(width: 92, height: 64)

            VStack(alignment: .leading, spacing: 3) {
                Text(video.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.primary)
                    .lineLimit(2)
                Text(video.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                Text("\(video.duration) · \(video.source)")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Image(systemName: "arrow.up.right.square")
                .foregroundStyle(Color.secondary)
        }
        .padding(10)
        .vesperSurface(radius: 14)
    }
}

private struct GuideResourceCard: View {
    let resource: GuideResource

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            Image(systemName: resource.icon)
                .font(.headline)
                .foregroundStyle(VesperTheme.accent)
                .frame(width: 30, height: 30)
                .background(VesperTheme.accent.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(resource.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.primary)
                Text(resource.repo)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(resource.blurb)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text(resource.tag)
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(VesperTheme.accent.opacity(0.14))
                    .foregroundStyle(VesperTheme.accent)
                    .clipShape(Capsule())
                    .padding(.top, 2)
            }
            Spacer(minLength: 4)
            Image(systemName: "arrow.up.right.square")
                .foregroundStyle(Color.secondary)
                .padding(.top, 3)
        }
        .padding(12)
        .vesperSurface(radius: 14)
    }
}
