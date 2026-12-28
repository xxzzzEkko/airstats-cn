import SwiftUI
import AppKit
import UniformTypeIdentifiers
import AirStatKit

struct AboutPane: View {
    let settings: SettingsStore
    let engine: MetricsEngine?
    /// Absent in the offscreen renderer, which has no running app to update.
    var updater: SoftwareUpdater?

    @State private var transferResult: String?
    @State private var transferFailed = false
    @State private var isConfirmingFullReset = false

    /// Live identity when the app is running; the render harness has no engine, so
    /// it shows the same fixture machine every other rendered surface shows.
    private var systemState: MetricState<SystemInfoSnapshot> {
        engine?.system ?? .value(SnapshotFixtures.system())
    }

    private var formatter: MetricFormatter {
        MetricFormatter(settings: settings.settings.general)
    }

    var body: some View {
        Form {
            Section {
                HStack(spacing: Design.Space.xl) {
                    LogoMark(size: 52)
                        .foregroundStyle(Design.Palette.primaryText)
                    VStack(alignment: .leading, spacing: Design.Space.xxs) {
                        Text("AirStats").font(.title2.weight(.medium))
                        Text(versionText).foregroundStyle(Design.Palette.secondaryText)
                    }
                    Spacer()
                }
                .padding(.vertical, Design.Space.xs)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("AirStats，\(versionText)")
            }

            Section {
                MetricContent(systemState) { system in
                    Group {
                        LabeledContent("电脑", value: system.computerName)
                        LabeledContent("型号", value: system.modelName)
                        LabeledContent("芯片", value: system.chipName)
                        LabeledContent("核心", value: coreText(system))
                        LabeledContent("内存", value: formatter.memory(system.totalMemoryBytes))
                        LabeledContent("系统", value: "\(system.osName) \(system.osVersion) (\(system.osBuild))")
                        LabeledContent("运行时间", value: formatter.compactUptime(system.uptime))
                    }
                }
            } header: {
                Text("本机")
            }

            Section {
                HStack(spacing: Design.Space.l) {
                    Button("导出…") { export() }
                        .accessibilityHint("将你的设置写入 JSON 文件")
                    Button("导入…") { importSettings() }
                        .accessibilityHint("用 JSON 文件替换你的设置")
                    Spacer()
                }
                if let transferResult {
                    if transferFailed {
                        SettingsCaution(transferResult)
                    } else {
                        SettingsFootnote(transferResult)
                    }
                }
                LabeledContent("位置", value: settings.settingsFileURL.path)
                    .font(.callout)
                    .foregroundStyle(Design.Palette.secondaryText)
                    .textSelection(.enabled)
                Button("在 Finder 中显示") {
                    NSWorkspace.shared.activateFileViewerSelecting([settings.settingsFileURL])
                }
            } header: {
                Text("设置文件")
            }

            // One section's defaults are restored from the bar under that section's
            // own pane, where the user can see what is about to change. This is the
            // only reset that reaches settings you are not looking at, so it is the
            // only one that belongs here.
            Section {
                Button("恢复全部设置…", role: .destructive) { isConfirmingFullReset = true }
                    .confirmationDialog("将所有设置恢复为默认值？",
                                        isPresented: $isConfirmingFullReset) {
                        Button("恢复全部设置", role: .destructive) {
                            settings.resetToDefaults()
                        }
                        Button("取消", role: .cancel) {}
                    } message: {
                        Text("你的菜单栏读数、桌面小组件、颜色、通知规则和快捷键都会恢复为 AirStats 的默认状态。")
                    }
            } header: {
                Text("重置")
            } footer: {
                if let diagnostic = settings.loadDiagnostic {
                    SettingsCaution(diagnostic)
                }
            }
        }
        .settingsFormStyle()
    }

    /// The marketing version alone. The build number beside it is what Sparkle
    /// compares releases by and means nothing to the person reading it.
    private var versionText: String {
        guard let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String else {
            // Running the bare SwiftPM binary rather than the assembled .app.
            return "开发版本"
        }
        return "版本 \(short)"
    }

    private func coreText(_ system: SystemInfoSnapshot) -> String {
        var text = "\(system.logicalCores)"
        if system.performanceCores > 0 || system.efficiencyCores > 0 {
            text += "（\(system.performanceCores) 个性能核心，\(system.efficiencyCores) 个能效核心）"
        }
        if let gpu = system.gpuCoreCount {
            text += " · \(gpu) 核 GPU"
        }
        return text
    }

    // MARK: Import / export

    private func export() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "AirStats Settings.json"
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try settings.exportJSON().write(to: url, options: .atomic)
            transferFailed = false
            transferResult = "已导出到 \(url.lastPathComponent)。"
        } catch {
            transferFailed = true
            transferResult = "无法导出：\(error.localizedDescription)"
        }
    }

    private func importSettings() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try settings.importJSON(Data(contentsOf: url))
            transferFailed = false
            transferResult = "已从 \(url.lastPathComponent) 导入。"
        } catch {
            transferFailed = true
            transferResult = "\(url.lastPathComponent) 不是 AirStats 可读取的设置文件。你的设置保持不变。"
        }
    }
}
