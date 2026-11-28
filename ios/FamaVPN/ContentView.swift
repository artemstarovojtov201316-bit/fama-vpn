import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var tunnel: TunnelManager

    @State private var page = 0
    @State private var showImport = false
    @State private var importText = ""
    @State private var importMessage: String?
    @State private var importing = false

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                header

                Group {
                    switch page {
                    case 0: connectPage
                    case 1: serversPage
                    default: settingsPage
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                navBar
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showImport) { importSheet }
    }

    // MARK: - Шапка

    private var header: some View {
        HStack {
            HStack(spacing: 2) {
                Text("fama").foregroundStyle(Theme.text)
                Text("vpn").foregroundStyle(Theme.accent)
            }
            .font(.system(size: 22, weight: .bold, design: .rounded))

            Text("BETA")
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(Theme.accent)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(Theme.accent.opacity(0.15), in: Capsule())

            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    // MARK: - Подключение

    private var connectPage: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 8)

            powerButton

            Text(statusTitle)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Theme.text)

            Text(statusSubtitle)
                .font(.system(size: 11))
                .foregroundStyle(Theme.muted)

            Spacer(minLength: 10)

            currentServerCard

            HStack(spacing: 8) {
                actionButton("Добавить", system: "plus") { showImport = true }
                actionButton("Вставить", system: "doc.on.clipboard") { pasteFromClipboard() }
                actionButton("Пинг", system: "dot.radiowaves.left.and.right") { pingCurrent() }
            }
            .padding(.horizontal, 20)

            Spacer(minLength: 8)
        }
    }

    private var powerButton: some View {
        Button {
            toggleConnection()
        } label: {
            ZStack {
                Circle()
                    .stroke(tunnel.isConnected ? Theme.accent.opacity(0.9) : Theme.border, lineWidth: 3)
                    .frame(width: 190, height: 190)

                Circle()
                    .fill(
                        LinearGradient(
                            colors: tunnel.isConnected
                                ? [Theme.accentDark, Theme.bgSoft]
                                : [Theme.card, Theme.bgSoft],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 164, height: 164)

                Image(systemName: "power")
                    .font(.system(size: 62, weight: .light))
                    .foregroundStyle(tunnel.isConnected ? .white : Theme.muted)
            }
            .shadow(color: tunnel.isConnected ? Theme.accent.opacity(0.35) : .clear, radius: 24)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.25), value: tunnel.isConnected)
    }

    private var statusTitle: String {
        switch tunnel.state {
        case .connected: return "Подключено"
        case .connecting: return "Подключение…"
        case .disconnected: return "Не подключено"
        case .error(let message): return message
        }
    }

    private var statusSubtitle: String {
        tunnel.isConnected
            ? "Нажмите, чтобы отключиться"
            : "Нажмите для подключения"
    }

    private var currentServerCard: some View {
        Button {
            page = 1
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("ТЕКУЩИЙ СЕРВЕР")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(Theme.muted)

                    Text(store.selectedServer?.displayName ?? "Нет серверов")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.text)
                        .lineLimit(1)

                    Text(store.selectedServer.map { "\($0.address):\($0.port)" } ?? "Добавьте сервер или вставьте подписку")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                }

                Spacer()

                if let server = store.selectedServer {
                    pingBadge(for: server)
                }
            }
            .padding(16)
            .cardStyle()
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 20)
    }

    private func pingBadge(for server: VlessServer) -> some View {
        let value = store.pingByServer[server.id]
        let text = store.pingInProgress.contains(server.id)
            ? "…"
            : value.map { "\($0) мс" } ?? "—"

        return Text(text)
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(Theme.pingColor(value))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Theme.pingColor(value).opacity(0.15), in: Capsule())
    }

    private func actionButton(_ title: String, system: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: system).font(.system(size: 11, weight: .bold))
                Text(title).font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(Theme.text)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .cardStyle(radius: 12)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Сервера

    private var serversPage: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Серверы")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Theme.text)

                Spacer()

                Button("Пинг всех") { pingAll() }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .cardStyle(radius: 10)
                    .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)

            if store.servers.isEmpty {
                Spacer()
                Text("Нет серверов\n\nВставьте ссылку на провайдера\nили добавьте сервер вручную")
                    .multilineTextAlignment(.center)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(Array(store.servers.enumerated()), id: \.element.id) { index, server in
                            serverRow(server, index: index)
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }

            HStack(spacing: 8) {
                actionButton("Импорт", system: "square.and.arrow.down") { showImport = true }
                actionButton("Пинг всех", system: "bolt") { pingAll() }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
    }

    private func serverRow(_ server: VlessServer, index: Int) -> some View {
        let selected = index == store.selectedIndex

        return Button {
            store.select(index)
        } label: {
            HStack(spacing: 10) {
                if selected {
                    Circle().fill(Theme.accent).frame(width: 7, height: 7)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(server.displayName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.text)
                        .lineLimit(1)

                    Text("\(server.address):\(server.port) · \(server.transport.uppercased())")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                }

                Spacer()

                pingBadge(for: server)
            }
            .padding(14)
            .cardStyle(fill: selected ? Theme.cardActive : Theme.card,
                       border: selected ? Theme.accent.opacity(0.45) : Theme.border,
                       radius: 14)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive) {
                store.delete(id: server.id)
            } label: {
                Label("Удалить", systemImage: "trash")
            }
        }
    }

    // MARK: - Настройки

    private var settingsPage: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Настройки")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Theme.text)

            VStack(alignment: .leading, spacing: 10) {
                Text("ТУННЕЛЬ")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(Theme.muted)

                Text(tunnel.isConnected ? "VPN активен" : "VPN выключен")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tunnel.isConnected ? Theme.accent : Theme.text)

                Text("Бета: интерфейс, подписки и пинг готовы.\nДля реального туннеля нужно расширение Packet Tunnel с движком VLESS/Reality.")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.muted)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()

            VStack(alignment: .leading, spacing: 6) {
                Text("fama vpn · бета 1.0")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Text("iOS-клиент подписок VLESS + Reality.\nТранспорты: TCP, WS, gRPC, XHTTP.")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.muted)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()

            Spacer()
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Нижняя навигация

    private var navBar: some View {
        HStack {
            navItem("Подключение", system: "power", index: 0)
            navItem("Сервера", system: "list.bullet", index: 1)
            navItem("Настройки", system: "gearshape", index: 2)
        }
        .padding(.top, 8)
        .padding(.bottom, 2)
        .background(Theme.bgSoft)
        .overlay(alignment: .top) {
            Rectangle().fill(Theme.border).frame(height: 0.5)
        }
    }

    private func navItem(_ title: String, system: String, index: Int) -> some View {
        let active = page == index
        return Button {
            page = index
        } label: {
            VStack(spacing: 3) {
                Image(systemName: system)
                    .font(.system(size: 16))
                Text(title)
                    .font(.system(size: 9))
                Rectangle()
                    .fill(active ? Theme.accent : .clear)
                    .frame(width: 22, height: 2)
                    .clipShape(Capsule())
            }
            .foregroundStyle(active ? Theme.accent : Theme.muted)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Действия

    private func toggleConnection() {
        guard let server = store.selectedServer else {
            showImport = true
            return
        }

        if tunnel.isConnected {
            tunnel.disconnect()
        } else {
            Task { await tunnel.connect(server: server) }
        }
    }

    private func pingCurrent() {
        guard let server = store.selectedServer else { return }
        Task {
            store.pingInProgress.insert(server.id)
            let ms = await PingService.ping(host: server.address, port: server.port)
            store.pingInProgress.remove(server.id)
            if let ms { store.pingByServer[server.id] = ms }
        }
    }

    private func pingAll() {
        let all = store.servers
        Task {
            for server in all { store.pingInProgress.insert(server.id) }
            await withTaskGroup(of: (UUID, Int?).self) { group in
                for server in all {
                    group.addTask {
                        let ms = await PingService.ping(host: server.address, port: server.port, timeout: 2.5)
                        return (server.id, ms)
                    }
                }
                for await (id, ms) in group {
                    store.pingInProgress.remove(id)
                    if let ms { store.pingByServer[id] = ms }
                }
            }
        }
    }

    private func pasteFromClipboard() {
        if let text = UIPasteboard.general.string, !text.isEmpty {
            importText = text
        }
        showImport = true
    }

    // MARK: - Импорт

    private var importSheet: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()

                VStack(alignment: .leading, spacing: 12) {
                    Text("Вставьте ссылку подписки (https://…) или VLESS-конфиг (vless://…). Поддерживается несколько ссылок — по одной в строке.")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)

                    TextEditor(text: $importText)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(Theme.text)
                        .scrollContentBackground(.hidden)
                        .frame(height: 200)
                        .padding(8)
                        .cardStyle(radius: 12)

                    if let importMessage {
                        Text(importMessage)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Theme.accent)
                    }

                    Button {
                        Task { await runImport() }
                    } label: {
                        Text(importing ? "Загрузка…" : "Импортировать")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(Theme.accentDark, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(importing)

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("Импорт подписки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") { showImport = false }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func runImport() async {
        importing = true
        importMessage = nil
        defer { importing = false }

        let text = importText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            importMessage = "Вставьте ссылку или конфигурацию."
            return
        }

        do {
            let servers: [VlessServer]
            if text.lowercased().hasPrefix("http://") || text.lowercased().hasPrefix("https://") {
                servers = try await SubManager.fetchSubscription(url: text)
            } else {
                servers = SubManager.parseSubscription(text)
            }

            let added = store.add(servers)
            if added > 0 {
                importMessage = "✓ Добавлено серверов: \(added)"
                importText = ""
                showImport = false
            } else if !servers.isEmpty {
                importMessage = "Такие серверы уже есть."
            } else {
                importMessage = "Не удалось распознать VLESS-ссылки."
            }
        } catch {
            importMessage = "Ошибка: \(error.localizedDescription)"
        }
    }
}