// The first launch, apps first: four short steps in a sheet on the Lanes
// window. Which apps Lanes found, the first lane (a color for who, an app
// for which), what macOS will ask and why (only what's needed), and where
// Lanes lives. The Keychain and notification prompts wait for the third
// step, so they never show up unexplained.

import SwiftUI
import AppKit

// An app Lanes can run, and whether it's here.
struct WelcomeApp {
    let provider: any Provider
    let installed: Bool

    static func detect(_ providers: [any Provider] = Providers.all) -> [WelcomeApp] {
        providers.map { WelcomeApp(provider: $0, installed: $0.isInstalled) }
    }

    // The Keychain step is Claude's: only when Claude is here.
    static func needsKeychain(_ apps: [WelcomeApp]) -> Bool {
        apps.contains { $0.installed && $0.provider.keychainItem != nil }
    }
}

struct WelcomeSheet: View {
    @ObservedObject var store: ProfileStore
    @State private var step: Int
    @State private var apps: [WelcomeApp]
    // The first lane.
    @State private var laneName = ""
    @State private var laneColor = "blue"
    @State private var laneApp = Providers.defaultID
    @State private var laneCreated: String?
    @Environment(\.dismiss) private var dismiss

    private static let steps = 4

    init(store: ProfileStore, step: Int = 0, apps: [WelcomeApp]? = nil) {
        self.store = store
        let found = apps ?? WelcomeApp.detect()
        _step = State(initialValue: step)
        _apps = State(initialValue: found)
        _laneApp = State(initialValue: found.first { $0.installed }?.provider.id ?? Providers.defaultID)
    }

    private var installed: [any Provider] { apps.filter(\.installed).map(\.provider) }

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch step {
                case 0: yourApps
                case 1: firstLane
                case 2: permissions
                default: menuBar
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(28)

            HStack {
                HStack(spacing: 6) {
                    ForEach(0..<Self.steps, id: \.self) { i in
                        Circle().fill(i == step ? Brand.coral : Color.primary.opacity(0.15)).frame(width: 6, height: 6)
                    }
                }
                Spacer()
                buttons
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 16)
            .background(Color.primary.opacity(0.04))
            .overlay(alignment: .top) { Divider() }
        }
        .frame(width: 540)
        .tint(Brand.coral)
        // Closed early (Esc): still ask, so usage and alerts start working.
        .onDisappear { store.finishWelcome() }
    }

    // MARK: Steps

    // 1. Which apps are here, one check each.
    private var yourApps: some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 64, height: 64)
            Text("Welcome to Lanes").font(.system(size: 26, weight: .bold, design: .rounded))
            Text("Every AI account in its own lane: its own login, chats and colored icon, all running at once. Lanes keeps an eye on each one's limits and points you to the one with the most room.")
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 0) {
                ForEach(Array(apps.enumerated()), id: \.offset) { i, app in
                    if i > 0 { Divider().padding(.leading, 48) }
                    appRow(app)
                }
            }
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.04)))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.primary.opacity(0.08)))
            if installed.isEmpty {
                Text("Lanes runs the desktop apps you already use. Install one, then check again.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func appRow(_ app: WelcomeApp) -> some View {
        HStack(spacing: 12) {
            Image(nsImage: app.provider.icon).resizable().interpolation(.high).frame(width: 28, height: 28)
                .opacity(app.installed ? 1 : 0.45)
            Text(app.provider.name).fontWeight(.semibold)
            Spacer()
            if app.installed {
                Label("Found", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .font(.callout)
            } else {
                Text("Not installed").font(.callout).foregroundStyle(.secondary)
                Link("Download", destination: app.provider.downloadURL)
                    .font(.callout.weight(.medium))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    // 2. One lane per account: a color for who, an app for which.
    private var firstLane: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("One lane per account").font(.system(size: 22, weight: .bold, design: .rounded))
            Text(defaultLine)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 18) {
                point("paintpalette.fill", "Color is who", "Work, Personal, a client: the same color whatever app it runs.")
                point("app.badge.fill", "The icon is which app", "Each lane wears its app's icon, in its color.")
            }
            if let made = laneCreated {
                Label("“\(made)” is on its way: it opens empty, so sign in with that account.", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .fixedSize(horizontal: false, vertical: true)
            } else if !installed.isEmpty {
                laneMaker
            }
        }
    }

    private var defaultLine: LocalizedStringKey {
        Providers.claude.isInstalled
            ? "**Default** is the Claude you already have. Add a lane for each other account; it gets its own app in Spotlight and the Dock, in its own color."
            : "Add a lane for each account; it gets its own app in Spotlight and the Dock, in its own color."
    }

    private var laneProvider: any Provider { Providers.named(laneApp) }
    private var laneProblem: String? {
        laneName.trimmingCharacters(in: .whitespaces).isEmpty ? nil
            : AddSheet.problem(profileDisplayName(laneName), provider: laneProvider, existing: store.profiles)
    }
    private var canCreateLane: Bool { !profileDisplayName(laneName).isEmpty && laneProblem == nil }

    private var laneMaker: some View {
        let color = ProfileColor.named(laneColor)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Capsule().fill(color.swatch).frame(width: 4, height: 30)
                TintedClaudeIcon(color: color, size: 30, provider: laneProvider)
                TextField("Work, Personal, Client Acme…", text: $laneName)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(createLane)
            }
            if installed.count > 1 {
                Picker("App", selection: $laneApp) {
                    ForEach(installed, id: \.id) { Text($0.name).tag($0.id) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            ColorSwatches(selected: laneColor, size: 20) { laneColor = $0 }
            if let laneProblem {
                Text(laneProblem).font(.caption).foregroundStyle(.red)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 10).fill(color.swatch.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(color.swatch.opacity(0.25)))
        .animation(.easeOut(duration: 0.15), value: laneColor)
    }

    private func createLane() {
        guard canCreateLane else { return }
        let name = profileDisplayName(laneName)
        store.add(name, color: laneColor, provider: laneApp)
        laneCreated = name
    }

    // 3. What macOS will ask, and only what this setup needs.
    private var permissions: some View {
        let claude = Providers.claude, chatgpt = Providers.chatgpt
        let keychain: String = "To read usage, Lanes needs the key \(claude.name) uses to protect its sign-in. Choose **Always Allow** so macOS asks only once. Lanes only reads it, and your session is only ever sent to \(claude.usageService)."
        let asks = WelcomeApp.needsKeychain(apps) ? "Two things macOS will ask" : "One thing macOS will ask"
        return VStack(alignment: .leading, spacing: 14) {
            Text(asks).font(.system(size: 22, weight: .bold, design: .rounded))
            Text("Right after you continue. Here's what they are, so nothing is a surprise.")
                .foregroundStyle(.secondary)
            if WelcomeApp.needsKeychain(apps) {
                point("key.fill", "Access to “\(claude.keychainItem ?? "")”", LocalizedStringKey(keychain))
            }
            point("bell.badge.fill", "Notifications",
                  "For a heads-up when a limit is close or about to run out, and when it resets. You pick the levels in Settings.")
            if apps.contains(where: { $0.installed && $0.provider.id == chatgpt.id }) {
                point("lock.fill", "Nothing to ask for \(chatgpt.name)",
                      "For a \(chatgpt.name) lane's usage, Lanes reads the lane's own auth.json, never refreshes it, and only sends it to \(chatgpt.usageService).")
            }
        }
    }

    // 4. Where Lanes lives.
    private var menuBar: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Lanes lives in the menu bar").font(.system(size: 22, weight: .bold, design: .rounded))
            point("menubar.rectangle", "Every lane's usage, one click away",
                  "Click its icon, or press ⌥⌘P from any app. The icon fills up as your busiest lane does.")
            point("flag.checkered", "Most room, per app",
                  installed.count > 1
                    ? "At the top: the lane with the most room left for each app. ⌥⌘B opens Claude's."
                    : "At the top: the lane with the most room left. ⌥⌘B opens it.")
            point("stethoscope", "If something's off",
                  "Settings → Status checks everything Lanes depends on and fixes what it can. In the Terminal: lanes doctor.")
        }
    }

    @ViewBuilder private var buttons: some View {
        switch step {
        case 0:
            if installed.isEmpty {
                Button("Check Again") { apps = WelcomeApp.detect() }
            }
            Button("Continue") { next() }
                .keyboardShortcut(.defaultAction)
        case 1:
            if laneCreated == nil && !installed.isEmpty {
                Button("Skip") { next() }
                Button("Create Lane", action: createLane)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!canCreateLane)
            } else {
                Button("Continue") { next() }
                    .keyboardShortcut(.defaultAction)
            }
        case 2:
            Button("Continue") {
                store.finishWelcome()
                next()
            }
            .keyboardShortcut(.defaultAction)
        default:
            Button("Done") { dismiss() }
                .keyboardShortcut(.defaultAction)
        }
    }

    private func next() {
        if step == 0, let first = apps.first(where: \.installed) { laneApp = first.provider.id }
        if step == 0 {
            laneColor = ProfileColor.all.first { c in !store.profiles.contains { $0.colorName == c.name } }?.name ?? "blue"
        }
        withAnimation { step += 1 }
    }

    private func point(_ symbol: String, _ title: String, _ detail: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 16))
                .foregroundStyle(Brand.coral)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.semibold)
                Text(detail).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
