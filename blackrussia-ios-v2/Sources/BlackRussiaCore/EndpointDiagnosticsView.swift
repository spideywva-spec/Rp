import SwiftUI

@MainActor
private final class EndpointDiagnosticsModel: ObservableObject {
    @Published private(set) var profile: ServerProfile?
    @Published private(set) var status = "Not checked"
    @Published private(set) var isChecking = false
    @Published var host = ""
    @Published var port = ""
    @Published var transport = ServerProfile.Transport.tcp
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
            label: "Black Russia API endpoint",
            host: normalizedHost,
            port: portValue,
            transport: transport,
            apiBaseUrl: apiURL,
            endpoint: "\(normalizedHost):\(portValue)"
        )
        do {
            try store.save(candidate)
            profile = candidate
            status = "Server profile saved."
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
                    ? "UDP endpoint configured. UDP readiness does not confirm a remote game server."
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

/// Drop-in SwiftUI server configuration and diagnostics screen.
public struct EndpointDiagnosticsView: View {
    @StateObject private var model = EndpointDiagnosticsModel()

    public init() {}

    public var body: some View {
        NavigationView {
            Form {
                Section("Server / API endpoint") {
                    TextField("API / server host or IP", text: $model.host)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                    TextField("Port", text: $model.port)
                        .keyboardType(.numberPad)
                    TextField("API base URL (HTTPS)", text: $model.apiBaseURL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                    Picker("Transport", selection: $model.transport) {
                        Text("TCP").tag(ServerProfile.Transport.tcp)
                        Text("UDP").tag(ServerProfile.Transport.udp)
                    }
                    Button("Save server settings", action: model.save)
                    Button("Restore bundled settings", role: .destructive, action: model.reset)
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
                    Text("A transport check does not implement Black Russia authentication, server discovery, or the proprietary gameplay protocol. UDP readiness does not prove that a remote server is listening.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Black Russia")
        }
    }
}
