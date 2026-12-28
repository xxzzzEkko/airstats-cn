import SwiftUI
import AppKit
import AirStatKit

struct GeneralPane: View {
    let settings: SettingsStore
    /// Absent in the offscreen renderer, which has no running app to update.
    var updater: SoftwareUpdater?

    /// `LoginItem.synchronize` reports a real failure — a missing bundle, a
    /// revoked approval — and the toggle is worthless if that is swallowed.
    @State private var loginItemError: String?

    var body: some View {
        Form {
            Section {
                Toggle("登录时打开 AirStats",
                       isOn: settings.binding(\.general.launchAtLogin, onChange: applyLoginItem))
                if let loginItemError {
                    SettingsCaution(loginItemError)
                }
                Toggle("在 Dock 中显示图标",
                       isOn: settings.binding(\.general.showsDockIcon, onChange: applyDockIcon))
            } header: {
                Text("启动")
            }

            Section {
                Picker("刷新间隔", selection: settings.binding(\.general.updateInterval)) {
                    ForEach(GeneralSettings.allowedIntervals, id: \.self) { interval in
                        Text(SettingsLabels.interval(interval)).tag(interval)
                    }
                }
                Toggle("菜单栏隐藏时降低刷新频率",
                       isOn: settings.binding(\.general.throttlesWhenOccluded))
                Toggle("低电量模式下暂停采样",
                       isOn: settings.binding(\.general.pausesOnLowPower))
            } header: {
                Text("采样")
            }

            Section {
                Picker("温度", selection: settings.binding(\.general.temperatureUnit)) {
                    ForEach(TemperatureUnit.allCases, id: \.self) { unit in
                        Text(unit.label).tag(unit)
                    }
                }
                Picker("网速", selection: settings.binding(\.general.networkRateUnit)) {
                    ForEach(NetworkRateUnit.allCases, id: \.self) { unit in
                        Text(unit.label).tag(unit)
                    }
                }
                Toggle("菜单栏中简化网速显示",
                       isOn: settings.binding(\.general.shortensNetworkRates))
                Picker("存储容量", selection: settings.binding(\.general.byteUnitStyle)) {
                    ForEach(ByteUnitStyle.allCases, id: \.self) { style in
                        Text(style.label).tag(style)
                    }
                }
                Toggle("显示百分号", isOn: settings.binding(\.general.showsPercentSign))
            } header: {
                Text("单位")
            }

            // Every update control in one place. The two automatic-update toggles were
            // here and the button that performs a check was in About, so answering
            // "is this up to date, and will it stay that way" meant knowing to look in
            // two panes and finding no cross-reference in either.
            Section {
                // The answer to a check is drawn beside the button rather than in
                // Sparkle's alert. Only an update opens a window, and only when the
                // user asks to install it, because that window carries the release
                // notes and the Install button.
                HStack(spacing: Design.Space.l) {
                    if let pending = updater?.pending {
                        Button(pending.isReadyToInstall ? "重启" : "安装…") {
                            updater?.installPending()
                        }
                        .accessibilityHint(pending.isReadyToInstall
                                           ? "重启 AirStats 并进入新版本"
                                           : "打开更新器进行安装")
                    } else {
                        Button("立即检查") { updater?.checkQuietly() }
                            .disabled(updater?.canCheck != true)
                            .accessibilityHint("向 airstats.app 询问是否有新版本")
                    }
                    Spacer()
                    updateStatus
                }
                // Stored by Sparkle rather than in the settings file, so this reads and
                // writes the updater itself. Only the offscreen renderer has none.
                Toggle("自动检查更新", isOn: checksAutomatically)
                    .disabled(updater == nil)
                // Sparkle offers the same choice the first time it installs something,
                // and takes the answer as standing. Without this row the only way back
                // is to wait for another release and refuse it there.
                Toggle("自动安装更新", isOn: installsAutomatically)
                    .disabled(updater == nil || !(updater?.checksAutomatically ?? false))
            } header: {
                Text("更新")
            }

            Section {
                Toggle("查询我的公网 IP",
                       isOn: settings.binding(\.general.fetchesPublicIP))
            } header: {
                Text("隐私")
            } footer: {
                SettingsFootnote("关闭时，“网络”模块仅显示本机地址，"
                                 + "AirStats 不会连接任何服务器。")
            }
        }
        .settingsFormStyle()
    }

    // MARK: Side effects

    private var checksAutomatically: Binding<Bool> {
        Binding(get: { updater?.checksAutomatically ?? true },
                set: { updater?.setChecksAutomatically($0) })
    }

    private var installsAutomatically: Binding<Bool> {
        Binding(get: { updater?.installsAutomatically ?? false },
                set: { updater?.setInstallsAutomatically($0) })
    }

    /// The state of updates, beside the button that changes it. It also answers "is
    /// this thing actually running?": the automatic check is silent when it finds
    /// nothing, so without the checked time a user who never pressed anything would see
    /// no sign of it at all. A failure is named, because Sparkle stamps the check date
    /// on failure too and a feed unreachable for a month would otherwise read as fine.
    @ViewBuilder
    private var updateStatus: some View {
        if updater?.isChecking == true {
            HStack(spacing: Design.Space.s) {
                ProgressView().controlSize(.small)
                Text("正在检查…")
            }
            .foregroundStyle(.secondary)
        } else if let failure = updater?.lastCheckFailure {
            Text("无法检查")
                .foregroundStyle(.secondary)
                .help(failure)
                .accessibilityValue(failure)
        } else if updater?.pending != nil || updater?.lastCheck != nil {
            VStack(alignment: .trailing, spacing: Design.Space.xxs) {
                if let pending = updater?.pending {
                    Text(pending.isReadyToInstall ? "AirStats \(pending.version) 已可安装"
                                                  : "AirStats \(pending.version) 已发布")
                } else {
                    Text("已是最新版本")
                }
                if let checked = updater?.lastCheck {
                    Text("上次检查：\(Self.checkedPhrase(checked))")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .accessibilityElement(children: .combine)
        }
    }

    /// A check that has just finished is stamped a moment after the `Date()` it is
    /// drawn against, and the formatter reads that as "in 0 seconds".
    private static func checkedPhrase(_ checked: Date) -> String {
        let now = Date()
        guard now.timeIntervalSince(checked) >= 60 else { return "刚刚" }
        return relative.localizedString(for: checked, relativeTo: now)
    }

    private static let relative: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter
    }()

    /// Process-level state rather than a stored preference, so the store's value alone
    /// would change nothing until the next launch.
    private func applyDockIcon(_ shows: Bool) {
        NSApp.setActivationPolicy(shows ? .regular : .accessory)
        // Switching policy drops key window status; take it back so the settings
        // window the user is standing in does not slide behind everything.
        NSApp.activate(ignoringOtherApps: true)
    }

    private func applyLoginItem(_ enabled: Bool) {
        if let error = LoginItem.synchronize(enabled: enabled) {
            loginItemError = "macOS 拒绝\(enabled ? "注册" : "移除")登录项：\(error.localizedDescription)"
            // The stored preference must not claim something the system rejected.
            settings.update { $0.general.launchAtLogin = LoginItem.isEnabled }
        } else {
            loginItemError = nil
        }
    }
}
