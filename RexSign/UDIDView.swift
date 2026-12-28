import SwiftUI
import UIKit

struct UDIDView: View {
    @State private var token: String? = nil
    @State private var status: String = "idle"
    @State private var device: UDIDDevice? = nil
    @State private var loading = false
    @State private var message: String? = nil
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Get your iPhone UDID")
                    .font(.system(size: 30, weight: .bold))
                Text("Download the profile, install it in Settings, then come back here. Your UDID will appear automatically.")
                    .foregroundStyle(.secondary)

                if let message {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.orange)
                }

                if status == "received", let udid = device?.udid {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("UDID Received", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(.headline)
                        Text(udid)
                            .font(.system(.body, design: .monospaced))
                            .textSelection(.enabled)
                        if let product = device?.product {
                            Text("Device: \(product)")
                                .foregroundStyle(.secondary)
                        }
                        if let version = device?.version {
                            Text("iOS: \(version)")
                                .foregroundStyle(.secondary)
                        }
                        Button("Copy UDID") {
                            UIPasteboard.general.string = udid
                            message = "UDID copied."
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard()
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Button {
                            Task { await start() }
                        } label: {
                            Label(loading ? "Please wait..." : "Get my UDID", systemImage: "iphone.badge.play")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(loading)

                        if let token {
                            Button {
                                openURL(API.udidProfileURL(token: token))
                            } label: {
                                Label("Download UDID Profile", systemImage: "arrow.down.doc")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.large)

                            HStack(spacing: 10) {
                                ProgressView()
                                Text("Waiting for UDID...")
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.top, 4)
                        }
                    }
                    .glassCard()
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Steps")
                        .font(.headline)
                    Text("1. Tap Get my UDID")
                    Text("2. Download and install the profile")
                    Text("3. Return here and your UDID will appear")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard()
            }
            .padding(20)
        }
        .navigationTitle("UDID")
        .rexBackground()
        .task {
            await pollIfNeeded()
        }
    }

    private func start() async {
        loading = true
        message = nil
        do {
            let res = try await APIClient.shared.createUDIDSession()
            token = res.token
            status = res.status
            device = res.device
            openURL(API.udidProfileURL(token: res.token))
            await pollIfNeeded()
        } catch {
            message = "Could not start UDID request. Please try again."
        }
        loading = false
    }

    private func pollIfNeeded() async {
        guard let token else { return }
        for _ in 0..<60 {
            do {
                let res = try await APIClient.shared.udidSession(token: token)
                status = res.status
                device = res.device
                if res.status == "received" { return }
            } catch { }
            try? await Task.sleep(nanoseconds: 3_000_000_000)
        }
    }
}
