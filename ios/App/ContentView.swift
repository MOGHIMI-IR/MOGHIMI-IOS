import SwiftUI
import NetworkExtension
import UIKit

struct ContentView: View {
    @EnvironmentObject var store: ProfileStore

    var body: some View {
        TabView {
            HomeView().tabItem { Label("اتصال", systemImage: "bolt.fill") }
            ProfilesView().tabItem { Label("کانفیگ‌ها", systemImage: "list.bullet") }
            SubscriptionsView().tabItem { Label("اشتراک‌ها", systemImage: "arrow.triangle.2.circlepath") }
            SettingsView().tabItem { Label("تنظیمات", systemImage: "gearshape") }
        }
        // Reactive tint so theme changes apply live across all tabs.
        .tint((AppTheme(rawValue: store.settings.appTheme) ?? .cyber).accent)
    }
}

// ── Home ──────────────────────────────────────────────────────────────────────

struct HomeView: View {
    @EnvironmentObject var store: ProfileStore
    @EnvironmentObject var vpn: VPNManager
    @AppStorage("moghimi.privacy.accepted.v1") private var acceptedPrivacy = false
    @State private var errorText: String?
    @State private var showPrivacyDisclosure = false
    @State private var choosingServer = false
    @State private var pingMilliseconds: Int?
    @State private var testingPing = false
    @State    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.035, green: 0.04, blue: 0.075), Color(red: 0.075, green: 0.075, blue: 0.13), Color(red: 0.035, green: 0.04, blue: 0.075)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .trailing, spacing: 20) {
                        HStack(alignment: .center) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("MOGHIMI")
                                    .font(.system(size: 17, weight: .black, design: .rounded))
                                    .tracking(2.2)
                                    .foregroundColor(.white)
                                Text("PRIVATE NETWORK / iOS")
                                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                                    .tracking(1.3)
                                    .foregroundColor(Color.white.opacity(0.46))
                            }
                            Spacer()
                            HStack(spacing: 7) {
                                Circle().fill(vpn.isConnected ? Color(red: 0.51, green: 0.87, blue: 0.73) : (vpn.isBusy || choosingServer ? Color(red: 0.96, green: 0.73, blue: 0.43) : Color.white.opacity(0.38)))
                                    .frame(width: 7, height: 7)
                                Text(vpn.isConnected ? "LIVE" : (vpn.isBusy || choosingServer ? "CONNECTING" : "OFFLINE"))
                                    .font(.system(size: 9, weight: .black, design: .monospaced))
                                    .tracking(1)
                                    .foregroundColor(.white.opacity(0.82))
                            }
                            .padding(.horizontal, 12).padding(.vertical, 9)
                            .background(Color.white.opacity(0.055))
                            .overlay(Capsule().stroke(Color.white.opacity(0.10), lineWidth: 1))
                            .clipShape(Capsule())
                        }
                        .padding(.top, 14)

                        VStack(spacing: 15) {
                            Text("فضای اتصال تو")
                                .font(.system(size: 25, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                            ConnectionSignalOrb(
                                tint: signalTint,
                                symbol: protocolSymbol,
                                isActive: vpn.isConnected || vpn.isBusy || choosingServer,
                                size: 202
                            )
                            VStack(spacing: 6) {
                                Text(choosingServer ? "در حال انتخاب بهترین مسیر…" : statusText)
                                    .font(.system(size: 17, weight: .bold, design: .rounded))
                                    .foregroundColor(vpn.isConnected ? Color(red: 0.51, green: 0.87, blue: 0.73) : .white)
                                Text(store.activeProfile?.name ?? "هنوز کانفیگی انتخاب نشده")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(Color.white.opacity(0.68))
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Text(protocolName)
                                    .font(.system(size: 9, weight: .black, design: .monospaced))
                                    .tracking(1.4)
                                    .foregroundColor(signalTint)
                                    .padding(.horizontal, 10).padding(.vertical, 5)
                                    .background(signalTint.opacity(0.10))
                                    .clipShape(Capsule())
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(
                            LinearGradient(
                                colors: [Color(red: 0.13, green: 0.13, blue: 0.23), Color(red: 0.07, green: 0.09, blue: 0.16)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(RoundedRectangle(cornerRadius: 28).stroke(signalTint.opacity(0.24), lineWidth: 1))
                        .clipShape(RoundedRectangle(cornerRadius: 28))

                        Button(action: requestConnection) {
                            HStack(spacing: 13) {
                                ZStack {
                                    Circle().fill(Color.white.opacity(0.20)).frame(width: 47, height: 47)
                                    if vpn.isBusy || choosingServer {
                                        ProgressView().tint(Color(red: 0.12, green: 0.10, blue: 0.20))
                                    } else {
                                        Image(systemName: vpn.isConnected ? "stop.fill" : "bolt.fill")
                                            .font(.system(size: 19, weight: .black))
                                            .foregroundColor(vpn.isConnected ? Color(red: 0.40, green: 0.10, blue: 0.18) : Color(red: 0.12, green: 0.10, blue: 0.20))
                                    }
                                }
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text(vpn.isConnected ? "قطع اتصال" : (choosingServer ? "در حال یافتن مسیر…" : (vpn.isBusy ? "در حال برقراری تونل…" : "شروع اتصال امن")))
                                        .font(.system(size: 18, weight: .black, design: .rounded))
                                    Text(vpn.isConnected ? "تونل فعال است · برای توقف لمس کن" : "اتصال VPN واقعی با یک لمس")
                                        .font(.system(size: 10, weight: .semibold))
                                        .opacity(0.76)
                                }
                                Spacer(minLength: 0)
                                Text(vpn.isConnected ? "LIVE" : (choosingServer ? "SCAN" : "GO"))
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                    .tracking(1.1)
                            }
                            .foregroundColor(vpn.isConnected ? Color(red: 1, green: 0.84, blue: 0.87) : Color(red: 0.12, green: 0.10, blue: 0.20))
                            .padding(.horizontal, 17)
                            .frame(maxWidth: .infinity, minHeight: 82)
                            .background(
                                LinearGradient(
                                    colors: vpn.isConnected
                                        ? [Color(red: 0.37, green: 0.15, blue: 0.25), Color(red: 0.22, green: 0.12, blue: 0.23)]
                                        : (vpn.isBusy || choosingServer
                                            ? [Color(red: 0.43, green: 0.32, blue: 0.21), Color(red: 0.24, green: 0.19, blue: 0.29)]
                                            : [Color(red: 0.91, green: 0.87, blue: 1.0), Color(red: 0.72, green: 0.64, blue: 1.0), Color(red: 0.57, green: 0.49, blue: 0.93)]),
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.white.opacity(0.24), lineWidth: 1))
                            .clipShape(RoundedRectangle(cornerRadius: 22))
                            .shadow(color: signalTint.opacity(0.22), radius: 20, y: 7)
                        }
                        .disabled((vpn.isBusy && !vpn.isConnected) || choosingServer)
                        .accessibilityLabel(vpn.isConnected ? "قطع اتصال VPN" : "اتصال VPN")

                        Button {
                            Task { await refreshPing() }
                        } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .trailing, spacing: 5) {
                                    Text("پینگ واقعی / TCP RTT")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundColor(.white.opacity(0.8))
                                    Text(pingValueText)
                                        .font(.system(size: 24, weight: .black, design: .rounded))
                                        .foregroundColor(signalTint)
                                    Text(pingDetailText)
                                        .font(.system(size: 9, weight: .medium))
                                        .foregroundColor(.white.opacity(0.48))
                                }
                                Spacer()
                                ZStack {
                                    Circle().fill(signalTint.opacity(0.12)).frame(width: 48, height: 48)
                                    Circle().stroke(signalTint.opacity(0.38), lineWidth: 1).frame(width: 48, height: 48)
                                    Image(systemName: testingPing ? "hourglass" : "waveform.path")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundColor(signalTint)
                                }
                            }
                            .padding(.horizontal, 16).padding(.vertical, 13)
                            .background(LinearGradient(colors: [Color.white.opacity(0.09), Color.white.opacity(0.035)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .overlay(RoundedRectangle(cornerRadius: 18).stroke(signalTint.opacity(0.35), lineWidth: 1))
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                        .buttonStyle(PlainButtonStyle())
                        .disabled(!vpn.isConnected || testingPing || store.activeProfile?.proto == .wireguard)

                        VStack(alignment: .trailing, spacing: 7) {
                            Text("حریم خصوصی و دسترسی‌ها")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                            Text("این برنامه Apple ID، رمز عبور یا اطلاعات iCloud را درخواست یا دریافت نمی‌کند. برای همگام‌سازی فقط کانفیگ‌های فعال از سرویس مقیمی دریافت می‌شوند. هنگام اتصال، ترافیک اینترنت از سرور انتخاب‌شده عبور می‌کند.")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.white.opacity(0.55))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(14)
                        .background(Color.white.opacity(0.045))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
                        .clipShape(RoundedRectangle(cornerRadius: 16))

                        if let errorText {
                            Text(errorText)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(Color(red: 1, green: 0.48, blue: 0.50))
                                .multilineTextAlignment(.trailing)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                    }
                    .padding(.horizontal, 19)
                    .padding(.bottom, 30)
                    .frame(maxWidth: 620)
                    .frame(maxWidth: .infinity)
                }

                if showConnectedOverlay {
                    ConnectedFullScreenOverlay(
                        serverName: store.activeProfile?.name ?? "Moghimi V2Ray",
                        protocolName: protocolName,
                        pingText: pingValueText,
                        tint: signalTint,
                        onDismiss: { withAnimation(.easeOut(duration: 0.28)) { showConnectedOverlay = false } }
                    )
                    .transition(.opacity)
                    .zIndex(5)
                }
            }
            .navigationBarHidden(true)
        }
        .preferredColorScheme(.dark)
        .alert("پیش از اتصال VPN", isPresented: $showPrivacyDisclosure) {
            Button("تأیید و ادامه") { acceptedPrivacy = true; startConnection() }
            Button("انصراف", role: .cancel) { }
        } message: {
            Text("با تأیید تو، iOS فقط ورودی VPN اختصاصی MoghimiV2Ray را ثبت می‌کند. برنامه هیچ VPN دیگری، تنظیم Wi‑Fi یا DNS دائمی آیفون را ویرایش یا حذف نمی‌کند. مسیر و DNS تونل فقط هنگام اتصال فعال‌اند و پس از قطع، متوقف می‌شوند. برنامه به Apple ID یا iCloud دسترسی ندارد.")
        }
        .onChange(of: vpn.status) { newStatus in
            if newStatus == .connected {
                withAnimation(.easeOut(duration: 0.35)) { showConnectedOverlay = true }
                Task { await refreshPing() }
                Task {
                    try? await Task.sleep(nanoseconds: 4_200_000_000)
                    if vpn.isConnected {
                        withAnimation(.easeOut(duration: 0.35)) { showConnectedOverlay = false }
                    }
                }
            } else if newStatus == .disconnected || newStatus == .invalid {
                withAnimation(.easeOut(duration: 0.25)) { showConnectedOverlay = false }
                pingMilliseconds = nil
            }
        }
        .onChange(of: store.activeProfile?.id) { _ in
            pingMilliseconds = nil
            if vpn.isConnected { Task { await refreshPing() } }
        }
        .onAppear {
            if vpn.isConnected { Task { await refreshPing() } }
        }
    }

    private var protocolName: String {
        store.activeProfile?.proto.rawValue.uppercased() ?? "VPN"
    }

    private var protocolSymbol: String {
        switch store.activeProfile?.proto {
        case .vless: return "V"
        case .vmess: return "M"
        case .trojan: return "T"
        case .shadowsocks: return "S"
        case .wireguard: return "W"
        case .hysteria2: return "H"
        case .tuic: return "Q"
        case .anytls: return "A"
        case .socks5: return "S"
        case .http: return "H"
        case .none: return "↯"
        }
    }

    private var signalTint: Color {
        guard vpn.isConnected, let latency = pingMilliseconds, latency >= 0 else {
            return vpn.isBusy || choosingServer ? Color(red: 0.96, green: 0.73, blue: 0.43) : accent
        }
        if latency <= 90 { return Color(red: 0.51, green: 0.87, blue: 0.73) }
        if latency <= 180 { return Color(red: 0.56, green: 0.83, blue: 0.96) }
        if latency <= 260 { return Color(red: 0.96, green: 0.73, blue: 0.43) }
        return Color(red: 1, green: 0.46, blue: 0.48)
    }

    private var pingValueText: String {
        if testingPing { return "در حال سنجش…" }
        if store.activeProfile?.proto == .wireguard { return "—" }
        return pingMilliseconds.map { "\($0) ms" } ?? "—"
    }

    private var pingDetailText: String {
        if store.activeProfile?.proto == .wireguard { return "تست TCP برای WireGuard قابل استفاده نیست" }
        if !vpn.isConnected { return "پس از اتصال فعال می‌شود" }
        if testingPing { return "در حال اندازه‌گیری زمان پاسخ" }
        guard let latency = pingMilliseconds else { return "برای سنجش دوباره لمس کن" }
        if latency <= 90 { return "کیفیت عالی · مسیر سریع" }
        if latency <= 180 { return "کیفیت خوب · پایدار" }
        if latency <= 260 { return "تأخیر متوسط" }
        return "تأخیر بالا · مسیر کند"
    }

    @MainActor
    private func refreshPing() async {
        guard vpn.isConnected, let profile = store.activeProfile else { return }
        guard profile.proto != .wireguard else {
            pingMilliseconds = nil
            return
        }
        testingPing = true
        defer { testingPing = false }
        let measured = await Pinger.tcp(host: profile.address, port: profile.port, timeout: 3)
        guard vpn.isConnected, store.activeProfile?.id == profile.id else { return }
        pingMilliseconds = measured >= 0 ? measured : nil
    }
 نمی‌کند. مسیر و DNS تونل فقط هنگام اتصال فعال‌اند و پس از قطع، متوقف می‌شوند. برنامه به Apple ID یا iCloud دسترسی ندارد.")
        }
    }

    private var statusText: String {
        switch vpn.status {
        case .connected: return "متصل"
        case .connecting: return "در حال اتصال…"
        case .disconnecting: return "در حال قطع اتصال…"
        case .reasserting: return "در حال برقراری مجدد…"
        default: return "قطع"
        }
    }

    private func requestConnection() {
        guard !choosingServer && !vpn.isBusy else { return }
        errorText = nil
        if vpn.isConnected { vpn.disconnect(); return }
        guard !store.profiles.isEmpty else {
            errorText = "ابتدا از بخش کانفیگ‌ها، یک کانفیگ دریافت یا اضافه کن."
            return
        }
        if !acceptedPrivacy { showPrivacyDisclosure = true; return }
        startConnection()
    }

    private func startConnection() {
        guard !choosingServer else { return }
        choosingServer = true
        errorText = nil
        Task {
            defer { choosingServer = false }
            var bestId: String?
            if let selected = store.activeProfile, selected.proto == .wireguard {
                bestId = selected.id
            } else {
                let candidates = store.profiles.filter { $0.proto != .wireguard && !$0.address.isEmpty && $0.port > 0 }
                var measured: [(String, Int)] = []
                let batchSize = 8
                for start in stride(from: 0, to: candidates.count, by: batchSize) {
                    let batch = Array(candidates[start..<min(start + batchSize, candidates.count)])
                    let values = await withTaskGroup(of: (String, Int).self, returning: [(String, Int)].self) { group in
                        for profile in batch {
                            group.addTask { (profile.id, await Pinger.tcp(host: profile.address, port: profile.port, timeout: 3)) }
                        }
                        var results: [(String, Int)] = []
                        for await result in group { results.append(result) }
                        return results
                    }
                    measured.append(contentsOf: values)
                }
                bestId = measured.filter { $0.1 >= 0 }.min(by: { $0.1 < $1.1 })?.0
            }
            guard let id = bestId, let best = store.profiles.first(where: { $0.id == id }) else {
                errorText = "سرور پاسخ‌گو پیدا نشد. کانفیگ‌ها را بررسی کن یا یک سرور دیگر انتخاب کن."
                return
            }
            store.setActive(best)
            guard store.writeActiveConfig() else {
                errorText = "ساخت تنظیم اتصال ناموفق بود."
                return
            }
            do { try await vpn.connect() }
            catch { errorText = "اتصال برقرار نشد: \(error.localizedDescription)" }
        }
    }
}


private struct ConnectionSignalOrb: View {
    let tint: Color
    let symbol: String
    let isActive: Bool
    let size: CGFloat
    @State private var rotates = false
    @State private var breathes = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.12), lineWidth: 1)
                .frame(width: size + 42, height: size + 42)
                .scaleEffect(breathes ? 1.06 : 0.93)
                .animation(.easeInOut(duration: isActive ? 1.8 : 2.8).repeatForever(autoreverses: true), value: breathes)
            Circle()
                .trim(from: 0.05, to: 0.35)
                .stroke(
                    AngularGradient(colors: [tint.opacity(0.05), tint, Color.white.opacity(0.85)], center: .center),
                    style: StrokeStyle(lineWidth: 3, lineCap: .round)
                )
                .frame(width: size + 18, height: size + 18)
                .rotationEffect(.degrees(rotates ? 360 : 0))
                .animation(.linear(duration: isActive ? 5.0 : 9.0).repeatForever(autoreverses: false), value: rotates)
            Circle()
                .fill(
                    LinearGradient(
                        colors: [tint.opacity(0.29), Color(red: 0.09, green: 0.10, blue: 0.18)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size * 0.72, height: size * 0.72)
                .overlay(Circle().stroke(tint.opacity(0.66), lineWidth: 1.5))
                .shadow(color: tint.opacity(0.30), radius: 25)
            VStack(spacing: 5) {
                Text(symbol)
                    .font(.system(size: size * 0.22, weight: .black, design: .rounded))
                    .foregroundColor(tint)
                Text(isActive ? "SIGNAL ACTIVE" : "STANDBY")
                    .font(.system(size: 7, weight: .black, design: .monospaced))
                    .tracking(1.1)
                    .foregroundColor(Color.white.opacity(0.62))
            }
        }
        .frame(width: size + 42, height: size + 42)
        .onAppear {
            rotates = true
            breathes = true
        }
    }
}

private struct ConnectedFullScreenOverlay: View {
    let serverName: String
    let protocolName: String
    let pingText: String
    let tint: Color
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.025, green: 0.03, blue: 0.055), Color(red: 0.09, green: 0.075, blue: 0.15), Color(red: 0.025, green: 0.03, blue: 0.055)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            VStack(spacing: 22) {
                Spacer(minLength: 24)
                Text("MOGHIMI  /  PRIVATE NETWORK")
                    .font(.system(size: 9, weight: .black, design: .monospaced))
                    .tracking(1.7)
                    .foregroundColor(.white.opacity(0.42))
                ConnectionSignalOrb(tint: tint, symbol: protocolGlyphFromName(protocolName), isActive: true, size: 222)
                VStack(spacing: 9) {
                    Text("اتصال امن برقرار شد")
                        .font(.system(size: 27, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Text(serverName)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(tint)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                    HStack(spacing: 10) {
                        Text(protocolName)
                        Text("•")
                        Text(pingText)
                    }
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundColor(tint)
                    .padding(.horizontal, 14).padding(.vertical, 9)
                    .background(tint.opacity(0.10))
                    .overlay(Capsule().stroke(tint.opacity(0.30), lineWidth: 1))
                    .clipShape(Capsule())
                }
                Spacer(minLength: 15)
                Button(action: onDismiss) {
                    Text("ادامه به برنامه")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(LinearGradient(colors: [tint.opacity(0.28), Color.white.opacity(0.07)], startPoint: .leading, endPoint: .trailing))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(tint.opacity(0.55), lineWidth: 1))
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                }
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 28)
        }
    }

    private func protocolGlyphFromName(_ name: String) -> String {
        switch name.uppercased() {
        case "VLESS": return "V"
        case "VMESS": return "M"
        case "TROJAN": return "T"
        case "SHADOWSOCKS": return "S"
        case "WIREGUARD": return "W"
        case "HYSTERIA2": return "H"
        case "TUIC": return "Q"
        case "ANYTLS": return "A"
        case "SOCKS5": return "S"
        case "HTTP": return "H"
        default: return "↯"
        }
    }
}

// ── Profiles ──────────────────────────────────────────────────────────────────

enum ProfileSheet: Identifiable {
    case link, new, scan
    case edit(VpnProfile)
    var id: String {
        switch self {
        case .link: return "link"
        case .new: return "new"
        case .scan: return "scan"
        case .edit(let p): return "edit-\(p.id)"
        }
    }
}

struct ProfilesView: View {
    @EnvironmentObject var store: ProfileStore
    @State private var sheet: ProfileSheet?
    @State private var linkText = ""
    @State private var addError: String?


    var body: some View {
        NavigationView {
            List {
                // Manual profiles, then one section per subscription — so it's clear which
                // profile came from which sub (like the Android grouped list).
                if !manualProfiles.isEmpty {
                    Section("Manual") {
                        ForEach(manualProfiles) { profileRow($0) }
                    }
                }
                ForEach(subsWithProfiles) { sub in
                    Section("\(sub.name) · \(profiles(for: sub).count)") {
                        ForEach(profiles(for: sub)) { profileRow($0) }
                    }
                }
            }
            .overlay {
                if store.profiles.isEmpty {
                    Text("هنوز کانفیگی اضافه نشده.\nبرای افزودن، + را بزن.")
                        .multilineTextAlignment(.center).foregroundColor(.secondary)
                }
                if store.isCloudSyncing { ProgressView("در حال دریافت کانفیگ‌های سایت…") }
                if let message = store.cloudSyncMessage { Text(message).font(.footnote).foregroundColor(.secondary).padding(.horizontal) }
            }
            .navigationTitle("Profiles")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { pingAll() } label: { Image(systemName: "speedometer") }
                        .disabled(store.profiles.isEmpty)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button { sheet = .new } label: { Label("Add manually", systemImage: "square.and.pencil") }
                        Button { sheet = .link } label: { Label("Paste link", systemImage: "link") }
                        Button { sheet = .scan } label: { Label("Scan QR", systemImage: "qrcode.viewfinder") }
                        Button { Task { await store.syncMoghimiCloud() } } label: { Label("همگام‌سازی سایت مقیمی", systemImage: "icloud.and.arrow.down") }
                    } label: { Image(systemName: "plus") }
                }
            }
            .sheet(item: $sheet) { which in
                switch which {
                case .link: linkSheet
                case .new:  ProfileEditView(profile: VpnProfile(), isNew: true).environmentObject(store)
                case .edit(let p): ProfileEditView(profile: p, isNew: false).environmentObject(store)
                case .scan: scanSheet
                }
            }
        }
    }

    private var manualProfiles: [VpnProfile] { store.profiles.filter { $0.subscriptionId == nil } }
    private func profiles(for sub: Subscription) -> [VpnProfile] { store.profiles.filter { $0.subscriptionId == sub.id } }
    private var subsWithProfiles: [Subscription] { store.subscriptions.filter { !profiles(for: $0).isEmpty } }

    /// One profile row: tap to activate, with an always-visible "⋯" action menu.
    @ViewBuilder private func profileRow(_ p: VpnProfile) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(p.name).foregroundColor(.primary)
                Text("\(p.proto.rawValue) · \(p.address):\(p.port)")
                    .font(.caption2).foregroundColor(.secondary).lineLimit(1)
            }
            Spacer()
            if p.latencyMs >= 0 {
                Text("\(p.latencyMs)ms").font(.caption2)
                    .foregroundColor(p.latencyMs < 300 ? .green : .orange)
            }
            if store.activeId == p.id {
                Image(systemName: "checkmark.circle.fill").foregroundColor(.accentColor)
            }
            // Ping is its own visible button (WireGuard is UDP/local — no ping).
            if p.proto != .wireguard {
                Button { ping(p) } label: { Image(systemName: "speedometer").font(.title3) }
                    .buttonStyle(.borderless).foregroundColor(.secondary)
            }
            Menu {
                Button { sheet = .edit(p) } label: { Label("Edit", systemImage: "pencil") }
                Button { store.duplicate(p) } label: { Label("Duplicate", systemImage: "plus.square.on.square") }
                Button { UIPasteboard.general.string = ProfileCodec.encodeNative(p) } label: { Label("Copy link", systemImage: "doc.on.doc") }
                Button(role: .destructive) { store.remove(p) } label: { Label("Delete", systemImage: "trash") }
            } label: {
                Image(systemName: "ellipsis.circle").font(.title3).foregroundColor(.secondary)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { store.setActive(p) }
        .swipeActions {
            Button(role: .destructive) { store.remove(p) } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private var linkSheet: some View {
        NavigationView {
            Form {
                Section("Share link") {
                    TextField("vless:// vmess:// trojan:// …", text: $linkText)
                        .autocorrectionDisabled().textInputAutocapitalization(.never)
                }
                Button("Paste from clipboard") { if let s = UIPasteboard.general.string { linkText = s } }
                if let addError { Text(addError).foregroundColor(.red).font(.footnote) }
            }
            .navigationTitle("Add from Link")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { resetLink() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { addLink() }
                        .disabled(linkText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func addLink() {
        let link = linkText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let p = ProfileCodec.decode(link) else { addError = "Couldn't parse that link"; return }
        store.add(p); resetLink()
    }

    private func resetLink() { linkText = ""; addError = nil; sheet = nil }

    private var scanSheet: some View {
        NavigationView {
            QRScannerView { code in
                if let p = ProfileCodec.decode(code) { store.add(p) }
                sheet = nil
            }
            .ignoresSafeArea()
            .navigationTitle("Scan QR")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { sheet = nil } }
            }
        }
    }

    private func ping(_ p: VpnProfile) {
        Task {
            let ms = await Pinger.tcp(host: p.address, port: p.port)
            await MainActor.run { store.setLatency(p.id, ms) }
        }
    }

    private func pingAll() {
        for p in store.profiles where p.proto != .wireguard { ping(p) }
    }
}

// ── Subscriptions ──────────────────────────────────────────────────────────────

struct SubscriptionsView: View {
    @EnvironmentObject var store: ProfileStore
    @State private var showAdd = false
    @State private var name = ""
    @State private var url = ""
    @State private var busy = false

    var body: some View {
        NavigationView {
            List {
                ForEach(store.subscriptions) { sub in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(sub.name).font(.headline)
                            // Android-style chips.
                            HStack(spacing: 6) {
                                Chip("\(sub.profileCount) profiles", systemImage: "rectangle.stack", tint: .accentColor)
                                if sub.hasUsageInfo {
                                    Chip(usageText(sub), systemImage: "chart.bar.fill", tint: .purple)
                                }
                                if sub.hasExpiry {
                                    Chip(expiryText(sub), systemImage: "clock", tint: expiryTint(sub))
                                }
                            }
                        }
                        Spacer()
                        // Visible refresh button (not duplicated in the menu).
                        Button { refresh(sub) } label: { Image(systemName: "arrow.clockwise").font(.title3) }
                            .buttonStyle(.borderless).foregroundColor(.secondary)
                        Menu {
                            Button(role: .destructive) { store.removeSubscription(sub) } label: { Label("Delete", systemImage: "trash") }
                        } label: {
                            Image(systemName: "ellipsis.circle").font(.title3).foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                    .swipeActions {
                        Button(role: .destructive) { store.removeSubscription(sub) } label: { Label("Delete", systemImage: "trash") }
                    }
                }
            }
            .overlay {
                if store.subscriptions.isEmpty {
                    Text("هنوز اشتراکی اضافه نشده.\nبرای افزودن، + را بزن.")
                        .multilineTextAlignment(.center).foregroundColor(.secondary)
                }
                if busy { ProgressView("Updating…") }
            }
            .navigationTitle("Subscriptions")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { updateAll() } label: { Image(systemName: "arrow.clockwise") }
                        .disabled(store.subscriptions.isEmpty || busy)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showAdd = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showAdd) {
                NavigationView {
                    Form {
                        TextField("Name", text: $name)
                        TextField("https://…", text: $url)
                            .autocorrectionDisabled().textInputAutocapitalization(.never)
                    }
                    .navigationTitle("Add Subscription")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showAdd = false } }
                        ToolbarItem(placement: .confirmationAction) {
                            Button(busy ? "Adding…" : "Add") { addSub() }.disabled(url.isEmpty || busy)
                        }
                    }
                }
            }
        }
    }

    private func usageText(_ s: Subscription) -> String {
        var t = ByteFmt.string(s.usedBytes)
        if s.totalBytes > 0 { t += " / " + ByteFmt.string(s.totalBytes) }
        return t
    }

    private func expiryDays(_ s: Subscription) -> Int64 {
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        return (s.expireEpochSec * 1000 - nowMs) / 86_400_000
    }

    private func expiryText(_ s: Subscription) -> String {
        let days = expiryDays(s)
        return days < 0 ? "Expired" : "\(days)d left"
    }

    private func expiryTint(_ s: Subscription) -> Color {
        let days = expiryDays(s)
        if days < 0 { return .red }
        if days <= 7 { return .orange }
        return .secondary
    }

    private func refresh(_ sub: Subscription) {
        Task {
            if sub.id == MoghimiCloudSync.subscriptionId { await store.syncMoghimiCloud() }
            else { await store.refresh(sub) }
        }
    }

    private func updateAll() {
        busy = true
        Task { await store.updateAll(); await MainActor.run { busy = false } }
    }

    private func addSub() {
        busy = true
        var sub = Subscription(name: name.isEmpty ? "Subscription" : name, url: url)
        Task {
            let result = await SubscriptionService.fetch(sub, settings: store.settings)
            await MainActor.run {
                sub.profileCount = result.profiles.count
                sub.lastUpdated = Date().timeIntervalSince1970
                if let u = result.usage {
                    sub.uploadBytes = u.upload; sub.downloadBytes = u.download
                    sub.totalBytes = u.total; sub.expireEpochSec = u.expire
                }
                store.subscriptions.append(sub)
                store.profiles.append(contentsOf: result.profiles.map { var p = $0; p.subscriptionId = sub.id; return p })
                store.save()
                busy = false; showAdd = false; name = ""; url = ""
            }
        }
    }
}

// ── Settings ──────────────────────────────────────────────────────────────────

extension ProfileStore {
    func binding<T>(_ kp: WritableKeyPath<AppSettings, T>) -> Binding<T> {
        Binding(get: { self.settings[keyPath: kp] },
                set: { self.settings[keyPath: kp] = $0; self.save() })
    }
    /// Edits a [String] setting as a comma-separated text field.
    func listBinding(_ kp: WritableKeyPath<AppSettings, [String]>) -> Binding<String> {
        Binding(
            get: { self.settings[keyPath: kp].joined(separator: ", ") },
            set: {
                self.settings[keyPath: kp] = $0
                    .split(whereSeparator: { $0 == "," || $0 == "\n" })
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                self.save()
            }
        )
    }
}

struct SettingsView: View {
    var body: some View {
        NavigationView {
            List {
                NavigationLink { AppearanceSettings() } label: { Label("Appearance", systemImage: "paintbrush") }
                NavigationLink { RoutingSettings() } label: { Label("Routing & Privacy", systemImage: "arrow.triangle.branch") }
                NavigationLink { DnsSettings() } label: { Label("DNS", systemImage: "network") }
                NavigationLink { AntiDpiSettings() } label: { Label("Anti-DPI & Geo", systemImage: "shield.lefthalf.filled") }
                NavigationLink { SubscriptionSettings() } label: { Label("Subscriptions", systemImage: "arrow.triangle.2.circlepath") }
                NavigationLink { BackupSettings() } label: { Label("Backup", systemImage: "externaldrive") }
                NavigationLink { AboutSettings() } label: { Label("About", systemImage: "info.circle") }
            }
            .navigationTitle("Settings")
        }
    }
}

struct AppearanceSettings: View {
    @EnvironmentObject var store: ProfileStore
    var body: some View {
        Form {
            Section("Color theme") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(AppTheme.allCases) { t in
                            Button {
                                store.settings.appTheme = t.rawValue; store.save()
                            } label: {
                                VStack(spacing: 4) {
                                    Circle().fill(t.swatch).frame(width: 34, height: 34)
                                        .overlay(Circle().stroke(Color.primary,
                                                 lineWidth: store.settings.appTheme == t.rawValue ? 2.5 : 1)
                                                 .opacity(t == .amoled ? 1 : (store.settings.appTheme == t.rawValue ? 1 : 0)))
                                    Text(t.label).font(.caption2).foregroundColor(.secondary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            Section("Dark mode") {
                Picker("Dark mode", selection: store.binding(\.darkMode)) {
                    ForEach(DarkMode.allCases) { Text($0.label).tag($0.rawValue) }
                }
                .pickerStyle(.segmented)
            }
        }
        .navigationTitle("Appearance")
    }
}

struct RoutingSettings: View {
    @EnvironmentObject var store: ProfileStore
    var body: some View {
        Form {
            Picker("Mode", selection: store.binding(\.routingMode)) {
                Text("Rule-based").tag(RoutingMode.ruleBased)
                Text("Global").tag(RoutingMode.global)
                Text("Bypass LAN").tag(RoutingMode.bypassLan)
            }
            Picker("Domain strategy", selection: store.binding(\.domainStrategy)) {
                ForEach(DomainStrategy.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            Toggle("Block ads", isOn: store.binding(\.blockAds))
            Toggle("Bypass China", isOn: store.binding(\.bypassChina))
            Toggle("FakeDNS", isOn: store.binding(\.enableFakeDns))
            Toggle("Route IPv6", isOn: store.binding(\.enableIpv6))
            Section("Custom domains") {
                TextField("Direct (comma separated)", text: store.listBinding(\.customDirectDomains)).autocorrectionDisabled()
                TextField("Blocked (comma separated)", text: store.listBinding(\.customBlockedDomains)).autocorrectionDisabled()
            }
        }
        .navigationTitle("Routing & Privacy")
    }
}

struct DnsSettings: View {
    @EnvironmentObject var store: ProfileStore
    var body: some View {
        Form {
            TextField("Remote DNS", text: store.binding(\.remoteDns)).autocorrectionDisabled().textInputAutocapitalization(.never)
            TextField("Direct DNS", text: store.binding(\.directDns)).autocorrectionDisabled().textInputAutocapitalization(.never)
        }
        .navigationTitle("DNS")
    }
}

struct AntiDpiSettings: View {
    @EnvironmentObject var store: ProfileStore
    @State private var geoBusy = false
    @State private var geoMsg: String?

    var body: some View {
        Form {
            Section("TLS fragment") {
                TextField("Packets", text: store.binding(\.fragmentPackets)).autocorrectionDisabled()
                TextField("Length", text: store.binding(\.fragmentLength)).autocorrectionDisabled()
                TextField("Interval", text: store.binding(\.fragmentInterval)).autocorrectionDisabled()
            }
            Section(header: Text("Geo files"), footer: Text("Set both URLs to override the bundled geoip/geosite. Reconnect to apply.")) {
                TextField("geoip.dat URL", text: store.binding(\.geoipUrl)).autocorrectionDisabled().textInputAutocapitalization(.never)
                TextField("geosite.dat URL", text: store.binding(\.geositeUrl)).autocorrectionDisabled().textInputAutocapitalization(.never)
                Button { updateGeo() } label: {
                    HStack { Text("Update geo files"); if geoBusy { Spacer(); ProgressView() } }
                }
                .disabled(store.settings.geoipUrl.isEmpty || store.settings.geositeUrl.isEmpty || geoBusy)
                if let geoMsg { Text(geoMsg).font(.caption).foregroundColor(.secondary) }
            }
        }
        .navigationTitle("Anti-DPI & Geo")
    }

    private func updateGeo() {
        geoBusy = true; geoMsg = nil
        Task {
            let ok = await GeoManager.update(store.settings)
            await MainActor.run { geoBusy = false; geoMsg = ok ? "Updated — reconnect to apply" : "Download failed" }
        }
    }
}

struct BackupSettings: View {
    @EnvironmentObject var store: ProfileStore
    @State private var importText = ""
    @State private var msg: String?

    var body: some View {
        Form {
            Section(header: Text("Export"), footer: Text("Copies every profile as share links.")) {
                Button("Copy all profiles") {
                    UIPasteboard.general.string = store.profiles.map { ProfileCodec.encodeNative($0) }.joined(separator: "\n")
                    msg = "Copied \(store.profiles.count) profiles"
                }
                .disabled(store.profiles.isEmpty)
            }
            Section(header: Text("Import"), footer: Text("Paste share links, one per line.")) {
                TextEditor(text: $importText).frame(height: 120).autocorrectionDisabled()
                Button("Import") {
                    let parsed = ProfileCodec.decodeSubscriptionBody(importText)
                    parsed.forEach { store.add($0) }
                    msg = "Imported \(parsed.count)"; importText = ""
                }
                .disabled(importText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            if let msg { Text(msg).font(.caption).foregroundColor(.secondary) }
        }
        .navigationTitle("Backup")
    }
}

struct SubscriptionSettings: View {
    @EnvironmentObject var store: ProfileStore
    var body: some View {
        Form {
            TextField("User-Agent", text: store.binding(\.subscriptionUserAgent)).autocorrectionDisabled().textInputAutocapitalization(.never)
        }
        .navigationTitle("Subscriptions")
    }
}

struct AboutSettings: View {
    var body: some View {
        Form {
            HStack { Text("Version"); Spacer(); Text("1.0.0").foregroundColor(.secondary) }
            HStack { Text("Engine"); Spacer(); Text("Xray / SwiftyXrayKit").foregroundColor(.secondary) }
            HStack { Text("Author"); Spacer(); Text("Moghimi IR").foregroundColor(.secondary) }
        }
        .navigationTitle("About")
    }
}

/// Small rounded pill used for subscription stats (mirrors the Android chips).
struct Chip: View {
    let text: String
    var systemImage: String?
    var tint: Color

    init(_ text: String, systemImage: String? = nil, tint: Color = .secondary) {
        self.text = text; self.systemImage = systemImage; self.tint = tint
    }

    var body: some View {
        HStack(spacing: 3) {
            if let systemImage { Image(systemName: systemImage).font(.system(size: 9, weight: .semibold)) }
            Text(text).font(.caption2).fontWeight(.medium)
        }
        .padding(.horizontal, 8).padding(.vertical, 3)
        .background(tint.opacity(0.15))
        .foregroundColor(tint)
        .clipShape(Capsule())
    }
}

enum ByteFmt {
    static func string(_ bytes: Int64) -> String {
        let b = max(bytes, 0)
        if b < 1024 { return "\(b) B" }
        let units = ["KB", "MB", "GB", "TB"]
        var value = Double(b), i = -1
        while value >= 1024 && i < units.count - 1 { value /= 1024; i += 1 }
        return String(format: "%.1f %@", value, units[max(i, 0)])
    }
}
