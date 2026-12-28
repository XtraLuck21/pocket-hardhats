import SwiftUI
import AppKit

private extension Color {
    init(rgb: Int) {
        self.init(.sRGB, red: Double((rgb >> 16) & 255) / 255,
                  green: Double((rgb >> 8) & 255) / 255, blue: Double(rgb & 255) / 255)
    }
}

private struct RowHover: ViewModifier {
    @State private var hovering = false

    func body(content: Content) -> some View {
        content
            .background(Color.primary.opacity(hovering ? 0.065 : 0), in: RoundedRectangle(cornerRadius: 9))
            .onHover { hovering = $0 }
    }
}

struct WorkerSprite: View {
    let activity: Activity
    let seed: Int
    let frame: Int
    let occupation: Occupation?
    let ready: Bool
    let animal: AnimalLook?
    @Environment(\.colorScheme) private var scheme

    init(activity: Activity, seed: Int, frame: Int, occupation: Occupation? = nil, ready: Bool = false,
         animal: AnimalLook? = nil) {
        self.activity = activity
        self.seed = seed
        self.frame = frame
        self.occupation = occupation
        self.ready = ready
        self.animal = animal
    }

    var body: some View {
        Image(decorative: CrewArt.characterImage(activity: activity, seed: seed, frame: frame, dark: scheme == .dark,
                                              occupation: occupation, ready: ready, animal: animal),
              scale: 1, orientation: .up)
            .interpolation(.none)
            .resizable()
            .frame(width: 56, height: 56)
            .accessibilityHidden(true)
    }
}

private struct AnimatedWorker: View {
    let worker: Worker
    let style: Int
    let animal: AnimalLook?
    let occupation: Occupation
    @ObservedObject var clock: AnimationClock
    var body: some View {
        let phase = clock.frame == 0 ? 0 : clock.frame + worker.seed % CrewArt.occupationFrames
        WorkerSprite(activity: worker.activity.working || (worker.activity == .unknown && worker.isRunning) ? .running : worker.activity,
                     seed: style, frame: phase, occupation: occupation, ready: worker.ready, animal: animal)
    }
}

private struct ElapsedLabel: View {
    let worker: Worker
    let language: CrewLanguage
    @ObservedObject var clock: TurnClock
    var waiting = false

    var body: some View {
        if waiting {
            if let elapsed = worker.waitingText(at: clock.now, in: language) {
                Text(language.text("Waiting \(elapsed)", "已等 \(elapsed)")).monospacedDigit()
            } else {
                Text(language.text("Reply in Codex", "请在 Codex 回复"))
            }
        } else if let elapsed = worker.durationText(at: worker.active ? clock.now : Date().timeIntervalSince1970, in: language) {
            Text(elapsed).monospacedDigit()
                .accessibilityLabel(language.text("Turn duration \(elapsed)", "本轮用时 \(elapsed)"))
                .help(language.text("Total turn duration, including waits", "本轮总用时，含等待时间"))
        }
    }
}

struct CrewView: View {
    @ObservedObject var store: CrewStore
    let clock: AnimationClock
    // ImageRenderer cannot draw native hit targets. Enable these only in the hosted popover.
    var enablesWorkerMenus = false
    var openSettings: () -> Void = {}
    @Environment(\.colorScheme) private var scheme
    private var language: CrewLanguage { store.language }
    private var note: String { store.snapshot.note(in: language) }
    private func text(_ en: String, _ zh: String) -> String { language.text(en, zh) }
    private var dark: Bool { scheme == .dark }
    private var amber: Color { Color(rgb: dark ? 0xffc670 : 0x954000) }
    private var highlight: Color { Color(rgb: dark ? 0x503825 : 0xffeed4) }
    private var active: Color { Color(rgb: dark ? 0x75dfc5 : 0x087160) }
    private var muted: Color { Color(rgb: dark ? 0xb5bac4 : 0x61696b) }
    private var danger: Color { Color(rgb: dark ? 0xff9b94 : 0xb33434) }
    private var rule: some View { Rectangle().fill(Color.primary.opacity(0.12)).frame(height: 1) }

    var body: some View {
        VStack(spacing: 0) {
            header.frame(height: 54).overlay(alignment: .bottom) { rule }
            if store.listHeight > store.visibleHeight {
                ScrollViewReader { scroll in
                    ScrollView { projects }.frame(height: store.visibleHeight)
                        .onChange(of: store.snapshot.waiting) { old, new in
                            if new > old, let first = store.visibleGroups.first {
                                scroll.scrollTo(first.id, anchor: .top)
                            }
                        }
                }
            } else {
                projects
            }
            footer.frame(height: 48).overlay(alignment: .top) { rule }
        }
        .padding(.horizontal, 14)
        .frame(width: store.size.width, height: store.size.height)
        .foregroundStyle(Color(rgb: dark ? 0xf0f1f4 : 0x242933))
        .background(Color(rgb: dark ? 0x262931 : 0xf8f8f4))
        .buttonStyle(.plain)
        .lineLimit(1)
        .environment(\.locale, Locale(identifier: language.rawValue))
        .alert(text("Couldn’t open Codex", "无法打开 Codex"), isPresented: $store.navigationFailed) {
            Button(text("OK", "好"), role: .cancel) {}
        } message: {
            Text(text("Check that the Codex desktop app is installed and try again.",
                      "请确认已安装 Codex 桌面应用，然后重试。"))
        }
    }

    private var header: some View {
        HStack(spacing: 5) {
            Image(decorative: CrewArt.hardhat, scale: 1).interpolation(.none).resizable().frame(width: 24, height: 12)
                .accessibilityHidden(true)
            Text(language.appName).font(.system(size: 17, weight: .bold)).fixedSize()
            Spacer(minLength: 2)
            let workers = store.snapshot.workers
            let working = workers.filter { $0.isRunning || $0.activity.working }.count
            VStack(alignment: .trailing, spacing: 1) {
                if working > 0 { Text(language.running(working)).foregroundStyle(muted) }
                if store.snapshot.waiting > 0 {
                    Text(language.waiting(store.snapshot.waiting)).fontWeight(.semibold)
                        .foregroundStyle(amber).padding(.horizontal, 8).padding(.vertical, 3)
                        .background(highlight, in: Capsule())
                } else if store.snapshot.readyCount > 0 {
                    Text(language.ready(store.snapshot.readyCount)).fontWeight(.semibold).foregroundStyle(active)
                } else if store.snapshot.health != .ready {
                    Text(text("Unavailable", "状态暂缺")).foregroundStyle(amber).help(note)
                } else if !workers.isEmpty && store.showingHistory {
                    Text(text("\(workers.count) total", "共 \(workers.count) 人")).foregroundStyle(muted)
                } else if working > 0 {
                    let count = store.visibleGroups.reduce(0) { $0 + $1.sessions.count }
                    Text(text("\(count) \(count == 1 ? "session" : "sessions")", "\(count) 个会话")).foregroundStyle(muted)
                }
            }
        }
        .font(.system(size: 12))
        .minimumScaleFactor(0.85)
        .padding(.horizontal, 6)
    }

    @ViewBuilder private var projects: some View {
        let groups = store.visibleGroups
        if groups.isEmpty {
            let hasRecords = !store.snapshot.workers.isEmpty
            let unavailable = store.snapshot.health != .ready
            let resting = hasRecords && !unavailable && store.snapshot.workers.allSatisfy { $0.activity == .idle }
            VStack(spacing: 7) {
                WorkerSprite(activity: resting ? .idle : .unknown, seed: 0, frame: 0,
                             animal: store.characterStyle == .animals ? AnimalLook(.cat) : nil)
                Text(unavailable || !hasRecords ? note :
                        text("No active sessions", "暂未检测到活跃会话")).fontWeight(.medium)
                if hasRecords && !unavailable, let latest = store.snapshot.primary {
                    HStack(spacing: 4) {
                        Text(text("Latest  ", "最近  ") + latest.displayName(in: language) + " · " + latest.label(in: language))
                        ElapsedLabel(worker: latest, language: language, clock: store.turnClock).fixedSize()
                    }.foregroundStyle(muted)
                        .font(.system(size: 12)).truncationMode(.middle).padding(.horizontal, 12)
                } else {
                    Text(text("Monitoring retries automatically.", "监控会自动重试")).foregroundStyle(muted).font(.system(size: 12))
                }
                if hasRecords && !unavailable {
                    Button(text("View recent sessions", "查看最近会话")) { store.toggleHistory() }.foregroundStyle(active)
                } else {
                    Button(text("Retry", "重新读取")) { store.refresh() }.foregroundStyle(active)
                }
            }.frame(maxWidth: .infinity).frame(height: store.listHeight)
        } else {
            LazyVStack(spacing: 0) {
                ForEach(groups) { group in
                    let closed = store.collapsed.contains(group.id)
                    let title = group.header(in: language, among: groups)
                    Button { store.toggle(group.id) } label: {
                        HStack(spacing: 7) {
                            Image(systemName: closed ? "chevron.right" : "chevron.down")
                                .font(.system(size: 10, weight: .bold)).frame(width: 10)
                            Text(title).fontWeight(.semibold).truncationMode(.middle)
                            Spacer()
                            if closed && group.waiting > 0 { Text(language.waiting(group.waiting)).foregroundStyle(amber) }
                            else if closed && group.readyCount > 0 { Text(language.ready(group.readyCount)).foregroundStyle(active) }
                            Text("\(group.workers.count)").monospacedDigit()
                        }
                        .font(.system(size: 12)).foregroundStyle(muted)
                        .padding(.horizontal, 9).frame(height: 34).contentShape(Rectangle())
                    }
                    .id(group.id)
                    .overlay(alignment: .top) { if group.id != groups.first?.id { rule } }
                    .accessibilityLabel(text("\(closed ? "Expand" : "Collapse") \(title), \(group.workers.count) \(group.workers.count == 1 ? "worker" : "workers")",
                                              "\(closed ? "展开" : "收起")\(title)，\(group.workers.count) 人"))
                    .help(group.directoryHelp)
                    if !closed {
                        ForEach(group.sessions) { session in
                            let compact = store.collapsedSessions.contains(session.id)
                            ForEach(compact ? Array(session.workers.prefix(1)) : session.workers) { worker in
                                sessionRow(worker, session: session, compact: compact)
                            }
                        }
                        Color.clear.frame(height: 6)
                    }
                }
            }
        }
    }

    private func sessionRow(_ worker: Worker, session: CrewSession, compact: Bool) -> some View {
        let name = worker.displayName(in: language)
        let location = worker.codexProject == nil ? "" : "\n" + worker.project
        let child = worker.id != session.id
        let parent = !child && session.workers.count > 1
        return HStack(spacing: 0) {
            let content = HStack(spacing: 9) {
                AnimatedWorker(worker: worker, style: store.appearance(for: worker),
                               animal: store.animalLook(for: worker),
                               occupation: store.occupation(for: worker), clock: clock)
                VStack(alignment: .leading, spacing: 5) {
                    Text(name).font(.system(size: 14, weight: .semibold))
                        .truncationMode(.middle)
                    HStack(spacing: 4) {
                        if worker.activity == .waiting && worker.waitingSince != nil {
                            ElapsedLabel(worker: worker, language: language, clock: store.turnClock, waiting: true)
                                .layoutPriority(1)
                        } else {
                            Text(subtitle(worker, session: session)).truncationMode(.tail)
                        }
                    }
                    .font(.system(size: 12)).minimumScaleFactor(0.85).foregroundStyle(muted)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 5) {
                    Text(worker.label(in: language))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(worker.ready ? active : statusColor(worker))
                    if worker.turnStartedAt != nil {
                        ElapsedLabel(worker: worker, language: language, clock: store.turnClock)
                            .font(.system(size: 11)).foregroundStyle(muted)
                    }
                }.fixedSize()
            }
            .padding(.leading, child ? 23 : 5).padding(.trailing, parent ? 2 : 11).frame(height: 64)
            .overlay(alignment: .leading) {
                if child {
                    Rectangle().fill(muted.opacity(0.26)).frame(width: 1).padding(.leading, 12)
                }
            }
            .contentShape(Rectangle()).accessibilityElement(children: .combine)
            if SessionLink.destination(for: session) != nil {
                let action = child ? text("Open main conversation in Codex", "在 Codex 中打开主会话")
                                   : text("Open in Codex", "在 Codex 中打开")
                Button {
                    if let link = SessionLink(session: session, clicked: worker.id) {
                        Task { await store.openSession(link) }
                    }
                } label: { content }
                .modifier(RowHover())
                .accessibilityHint(action)
                .help(name + " · " + action + text(" · Right-click to customize", " · 右键自定义工人") + location)
            } else {
                content.help(name + text(" · Right-click to customize", " · 右键自定义工人") + location)
            }
            if parent {
                Button { store.toggleSession(session.id) } label: {
                    Image(systemName: compact ? "chevron.right" : "chevron.down")
                        .font(.system(size: 10, weight: .bold)).foregroundStyle(muted)
                        .frame(width: 44, height: 64).contentShape(Rectangle())
                }
                .modifier(RowHover())
                .accessibilityLabel(compact ? text("Show subagents", "展开子代理") : text("Hide subagents", "收起子代理"))
            }
        }
        .overlay {
            if enablesWorkerMenus { WorkerMenu(store: store, worker: worker) }
        }
        .background(worker.activity == .waiting ? highlight : Color.clear,
                    in: RoundedRectangle(cornerRadius: 11))
    }

    private func subtitle(_ worker: Worker, session: CrewSession) -> String {
        if let role = worker.subagentSubtitle(in: language) { return role }
        if worker.ready { return text("Unread in Codex", "在 Codex 查看") }
        if worker.activity == .waiting { return text("Reply in Codex", "请回到 Codex 回复") }
        if session.workers.count > 1 {
            let n = session.workers.count - 1
            let count = text("\(n) \(n == 1 ? "subagent" : "subagents")", "\(n) 个子代理")
            return count + " · " + text("\(session.activeCount) of \(n + 1) active", "全组 \(session.activeCount) 人活跃")
        }
        return worker.activity == .running ? store.occupation(for: worker).label(in: language) : detail(worker)
    }

    private func statusColor(_ worker: Worker) -> Color {
        switch worker.activity {
        case .waiting: amber
        case .error: danger
        case .unknown, .idle: worker.isRunning ? active : muted
        default: active
        }
    }

    private func detail(_ worker: Worker) -> String {
        switch worker.activity {
        case .waiting: text("Confirm a choice", "需要你确认")
        case .researching: text("Searching the web", "正在搜索资料")
        case .implementing: text("Editing files", "正在修改文件")
        case .testing: text("Checking results", "正在检查结果")
        case .idle: text("Turn ended", "本轮工作已结束")
        case .running: text("Turn in progress", "本轮尚未结束")
        case .thinking: text("Working it out", "正在思考")
        case .generating: text("Drafting a reply", "正在生成回复")
        case .error: text("Last turn failed", "上一轮失败")
        case .unknown: worker.isRunning ? text("Activity unknown", "具体动作未知") : text("No reliable signal", "暂无可靠状态")
        }
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Button { store.toggleHistory() } label: {
                Label(store.showingHistory ? text("Active", "只看活跃") : text("Recent", "查看最近"),
                      systemImage: store.showingHistory ? "bolt" : "clock")
                    .frame(minHeight: 28).contentShape(Rectangle())
            }
            .help(store.showingHistory ? text("Show active and unread sessions with their subagents", "仅查看活跃、待查看会话及其子代理") : text("Include ended and unknown sessions", "包括已结束和状态未知的会话"))
            .disabled(store.snapshot.workers.isEmpty)
            Spacer(minLength: 0)
            settings
            Button {
                store.paused.toggle()
                store.onChange?()
            } label: {
                Image(systemName: store.moving ? "pause.fill" : "play.fill").frame(width: 24, height: 26).contentShape(Rectangle())
            }
            .disabled(store.reduced)
            .help(pauseLabel).accessibilityLabel(pauseLabel)
            Button { NSApp.terminate(nil) } label: {
                Image(systemName: "power").frame(width: 24, height: 26).contentShape(Rectangle())
            }.help(text("Quit ", "退出") + language.appName).accessibilityLabel(text("Quit ", "退出") + language.appName).keyboardShortcut("q")
        }
        .font(.system(size: 12, weight: .medium)).foregroundStyle(muted).padding(.horizontal, 6)
    }

    private var settings: some View {
        Button {
            openSettings()
        } label: {
            Image(systemName: "gearshape").frame(width: 24, height: 26).contentShape(Rectangle())
        }
        .accessibilityLabel(text("Settings", "设置"))
        .help(text("Settings", "设置")).keyboardShortcut(",")
    }

    private var pauseLabel: String {
        store.reduced ? text("Reduce Motion is on in macOS", "系统已启用减少动态效果") : store.paused ? text("Resume animation", "继续动画") : text("Pause animation", "暂停动画")
    }
}
