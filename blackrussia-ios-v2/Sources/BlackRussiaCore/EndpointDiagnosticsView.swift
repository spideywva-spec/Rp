import SwiftUI

@MainActor
private final class EndpointDiagnosticsModel: ObservableObject {
    @Published private(set) var profile: ServerProfile?
    @Published private(set) var status = "Not checked"
    @Published private(set) var isChecking = false

    private let probe = EndpointProbe()

    init() {
        do {
            profile = try ServerProfileLoader.bundled()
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
                self.status = "Transport reachable. Game login is not verified."
            case .failure(let error):
                self.status = "Connection failed: \(error.localizedDescription)"
            }
        }
    }

}

/// Drop-in SwiftUI diagnostics screen for a host iOS application.
public struct EndpointDiagnosticsView: View {
    @StateObject private var model = EndpointDiagnosticsModel()

    public init() {}

    public var body: some View {
        NavigationView {
            List {
                Section("Custom game endpoint") {
                    if let profile = model.profile {
                        profileRow("Profile", profile.label)
                        profileRow("Host", profile.host)
                        profileRow("Port", String(profile.port))
                        profileRow("Transport", profile.transport.rawValue.uppercased())
                    } else {
                        Text("The bundled server profile could not be loaded.")
                            .foregroundStyle(.red)
                    }
                }

                Section("Diagnostics") {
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
                    Text("A successful transport check does not implement Black Russia authentication, server discovery, or the proprietary gameplay protocol.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Black Russia")
        }
    }

    private func profileRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).foregroundStyle(.secondary).multilineTextAlignment(.trailing)
        }
    }
}
