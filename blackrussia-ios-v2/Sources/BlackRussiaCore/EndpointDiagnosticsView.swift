import SwiftUI

@MainActor
private final class EndpointDiagnosticsModel: ObservableObject {
    @Published private(set) var profile: ServerProfile?
    @Published private(set) var status = "Not checked"
    @Published private(set) var isChecking = false
    @Published var host = ""
    @Published var port = ""
    @Published var transport = ServerProfile.Transport.udp
    @Published var apiBaseURL = ""

    private let probe = EndpointProbe()
    private let store = ServerProfileStore()

    init() {
        do {
            let loaded = try store.load() ?? ServerProfileLoader.bundled()
            profile = loaded
            apply(loaded)
        } catch {
            status = "Profile error: \(error.localizedDescription)"
        }
    }

    func save() {
        guard let portValue = UInt16(port), portValue > 0 else {
            status = "Port must be a number from 1 to 65535."
            return
        }
        let normalizedHost = host.trimmingCharacters(in: .whitespacesAndNewlines)
        let apiValue = apiBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let apiURL: URL?
        if apiValue.isEmpty {
            apiURL = nil
        } else if let parsedURL = URL(string: apiValue) {
            apiURL = parsedURL
        } else {
            status = "API base URL is malformed."
            return
        }
        let candidate = ServerProfile(
            profile: "custom",
            label: "Black Russia game server",
            host: normalizedHost,
            port: portValue,
            transport: transport,
            apiBaseUrl: apiURL,
            endpoint: "\(normalizedHost):\(portValue)"
        )
        do {
            try store.save(candidate)
            profile = candidate
            status = "Server settings saved on this device."
        } catch {
            status = "Cannot save profile: \(error.localizedDescription)"
        }
    }

    func reset() {
        store.clear()
        do {
            let bundled = try ServerProfileLoader.bundled()
            profile = bundled
            apply(bundled)
            status = "Bundled server profile restored."
        } catch {
            status = "Profile error: \(error.localizedDescription)"
        }
    }

    func check() {
        guard let profile, !isChecking else { return }
        isChecking = true
        status = "Checking transport…"
        probe.check(profile: profile) { [weak self] result in
            guard let self else { return }
            self.isChecking = false
            switch result {
            case .success:
                self.status = profile.transport == .udp
                    ? "UDP probe completed. This does not confirm game login or protocol compatibility."
                    : profile.apiBaseUrl != nil
                        ? "TLS handshake succeeded with the API host. API authentication and game login are not verified."
                        : "TCP transport reachable. Game login is not verified."
            case .failure(let error):
                self.status = "Connection failed: \(error.localizedDescription)"
            }
        }
    }

    private func apply(_ profile: ServerProfile) {
        host = profile.host
        port = String(profile.port)
        transport = profile.transport
        apiBaseURL = profile.apiBaseUrl?.absoluteString ?? ""
    }
}

/// SwiftUI screen for configuring the game server and the separate HTTP API.
public struct EndpointDiagnosticsView: View {
    @StateObject private var model = EndpointDiagnosticsModel()

    public init() {}

    public var body: some View {
        NavigationView {
            Form {
                Section("Game server") {
                    TextField("Game server IP / host", text: $model.host)
#if os(iOS)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
#endif
                    TextField("Game server port", text: $model.port)
#if os(iOS)
                        .keyboardType(.numberPad)
#endif
                    Picker("Transport", selection: $model.transport) {
                        Text("UDP").tag(ServerProfile.Transport.udp)
                        Text("TCP").tag(ServerProfile.Transport.tcp)
                    }
                    Button("Save server settings", action: model.save)
                    Button("Restore GitHub defaults", role: .destructive, action: model.reset)
                }

                Section("Black Russia API (separate)") {
                    TextField("API base URL (HTTPS)", text: $model.apiBaseURL)
#if os(iOS)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
#endif
                }

                Section("Connection diagnostics") {
                    Text(model.status)
                        .textSelection(.enabled)
                    Button {
                        model.check()
                    } label: {
                        HStack {
                            Text("Check connection")
                            Spacer()
                            if model.isChecking {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(model.profile == nil || model.isChecking)
                }

                Section {
                    Text("The game server address comes from the bundled GitHub configuration. Device edits are stored locally and take priority until you restore GitHub defaults. A UDP probe does not prove that the game server accepts clients; authentication and the proprietary gameplay protocol are not implemented yet.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Black Russia")
        }
    }
}
