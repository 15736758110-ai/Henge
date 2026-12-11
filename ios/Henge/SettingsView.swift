import SwiftUI

struct SettingsView: View {
    @ObservedObject private var jit = JITCoordinator.shared
    @AppStorage(JITCoordinator.autoEnableKey) private var jitAtLaunch = false
    @AppStorage(HardwareMouse.speedKey) private var mouseSpeed = 1.0
    @AppStorage(HardwareMouse.reverseKey) private var reverseScrolling = false
    @AppStorage(HardwareMouse.scrollSpeedKey) private var scrollSpeed = 0.3
    @AppStorage(VolumeClicks.inputModeKey) private var inputMode = VolumeClicks.InputMode.touchscreen
    @AppStorage(VolumeClicks.modeKey) private var volumeMode = VolumeClicks.Mode.delayHold
    @AppStorage(VolumeClicks.swapKey) private var swapButtons = false
    @AppStorage(PhysicalMouseButtons.swapKey) private var swapMouseButtons = false
    @AppStorage(EngineTuning.refreshKey) private var refreshRate = 60
    @AppStorage(EngineTuning.fastFlushKey) private var fastFlush = true
    @AppStorage(EngineTuning.wfiSpinKey) private var wfiSpin = false
    @AppStorage(EngineTuning.superblocksKey) private var superblocks = false
    @AppStorage(JITBootstrap.codeCacheKey) private var codeCacheMB = JITBootstrap.defaultCodeCacheMB
    @AppStorage(DeskAppearance.key) private var appearance = DeskAppearance.system
    @AppStorage(InstantResume.key) private var instantResume = false
    @AppStorage(MacAppsFeature.key) private var macApps = false

    /// The second footer paragraph: how you click, given the selected input mode.
    private var inputDescription: String {
        if inputMode == .touchscreen {
            return "轻点＝单击。轻点后按住＝开始拖拽。双指快速轻点＝右键。"
        }
        switch volumeMode {
        case .delayHold:
            return "「长按延迟」会先判断你是按住还是只是按一下音量键，代价是所有点击都会拖到约 0.5 秒。"
        case .tapThenDrag:
            return "Tap then drag waits to see if you're holding or just clicking the volume button, but it unconditionally sends a single click regardless of whether you tap or hold, which results in shorter clicks at the cost of sending a click before holding."
        case .intercept:
            return "Activates the camera in order to intercept volume keys properly. This causes the volume keys to behave in the same way a mouse's buttons do, but it causes higher temperatures, as the camera is always on."
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("JIT") {
                    LabeledContent("状态", value: JITBootstrap.ready ? "On" : "Off")
                    Picker("方式", selection: $jit.method) {
                        ForEach(JITMethod.allCases) { Text($0.title).tag($0) }
                    }
                    Text(jit.method == .automatic ? jit.automaticDescription : "Henge uses \(jit.method.title).")
                        .font(.footnote).foregroundStyle(.secondary)
                    Button("设置 JIT") { jit.showSetup = true }
                    Toggle("打开 Henge 时自动开启 JIT", isOn: $jitAtLaunch)
                    if jitAtLaunch {
                        Text("LocalDevVPN 没开时，Henge 会先连上它再回来。")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    LabeledContent("代码区", value: "\(JITBootstrap.jitBytes >> 20) MB, claimed once per launch")
                }
                .listRowBackground(Desk.card)
                Section("内存") {
                    LabeledContent("额外内存", value: Entitlements.increasedMemory ? "On" : "Off")
                    LabeledContent("Henge 上限", value: ByteText.string(UInt64(Entitlements.memoryLimitAtLaunch)))
                    LabeledContent("Henge 专用", value: ByteText.string(UInt64(henge_available_memory())))
                    Text(Entitlements.increasedMemory
                         ? "开启 JIT 后，Mac 的内存不计入这个上限。如果 iOS 不允许，就改用可用存储空间。"
                         : "This install isn't signed with the increased memory limit entitlement. Reinstall Henge with a certificate that has it. Export your Mac first if the reinstall replaces the app's data.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .listRowBackground(Desk.card)
                if Device.isPad {
                    Section("鼠标与触控板") {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("指针速度")
                            Slider(value: $mouseSpeed, in: 0.5...3)
                        }
                        Toggle("反向滚动", isOn: $reverseScrolling)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("滚动速度")
                            Slider(value: $scrollSpeed, in: 0.1...1.5)
                        }
                        Toggle("交换实体鼠标的右键与中键", isOn: $swapMouseButtons)
                        Text("只有当实体鼠标的右键和中键在 Mac 里被反了，才需要打开这个。触控操作不受影响。重启 Mac 会话后生效。")
                            .font(.footnote).foregroundStyle(.secondary)
                        Text("妙控键盘或蓝牙鼠标可以移动 Mac 的指针。指针速度在下次启动 Mac 时生效；滚动速度立即生效。")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    .listRowBackground(Desk.card)
                }
                if !Device.isPad {
                    Section("触控板") {
                        Picker("输入方式", selection: $inputMode) {
                            Text("触屏").tag(VolumeClicks.InputMode.touchscreen)
                            Text("音量键").tag(VolumeClicks.InputMode.volumeButtons)
                        }
                        .pickerStyle(.menu)
                        if inputMode == .volumeButtons {
                            Picker("按键模式", selection: $volumeMode) {
                                Text("长按延迟").tag(VolumeClicks.Mode.delayHold)
                                Text("点按后拖动").tag(VolumeClicks.Mode.tapThenDrag)
                                Text("相机接管").tag(VolumeClicks.Mode.intercept)
                            }
                            .pickerStyle(.menu)
                            Toggle("交换按键", isOn: $swapButtons)
                        }
                        Text("Henge 可以模拟妙控触控板，让你用设备触屏做出 macOS 原生手势。\n\n\(inputDescription)")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    .listRowBackground(Desk.card)
                }
                Section("性能") {
                    Picker("Mac 刷新率", selection: $refreshRate) {
                        Text("30 Hz").tag(30)
                        Text("60 Hz").tag(60)
                        Text("120 Hz").tag(120)
                    }
                    .pickerStyle(.segmented)
                    Toggle("更快的磁盘写入", isOn: $fastFlush)
                    Toggle("从空闲更快唤醒", isOn: $wfiSpin)
                    Toggle("超级块（实验性）", isOn: $superblocks)
                    Picker("代码缓存", selection: $codeCacheMB) {
                        Text("512 MB").tag(512)
                        Text("1 GB").tag(1024)
                        Text("1.5 GB").tag(1536)
                    }
                    Text("更大的代码缓存更少被清空，但占用更多内存（约为其大小的 1.75 倍）；Henge 按内存上限自动选择：内存充足用 1.5 GB，内存紧张用 512 MB。下次打开 Henge 时生效。如果 JIT 打不开，或 Mac 在安装过程中把 Henge 关了，就换小一点的。")
                        .font(.footnote).foregroundStyle(.secondary)
                    Text("macOS draws a frame for every refresh: 30 Hz leaves the most of the emulated CPU to apps, at the cost of choppier animation; 60 Hz is smoother. Faster disk writes order them without waiting for a full sync; a sudden power loss could lose the last ones. Quicker wake keeps an idle CPU watching for work for 50 µs, at some battery cost. Superblocks let translated code run past conditional branches. Changes apply the next time a Mac starts.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .listRowBackground(Desk.card)
                Section("即时恢复") {
                    Toggle("从上次的位置继续", isOn: $instantResume)
                    Text("离开 Henge 时，正在运行的 Mac 会存到本地，下次打开几秒内就能接着用，即使 iOS 已经把 Henge 关掉。存档大小约等于 Mac 实际占用的内存（压缩后）。Henge 退到后台时 Mac 会暂停，声音也会停。实验性功能。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .listRowBackground(Desk.card)
                Section("Mac 应用") {
                    Toggle("无需 macOS 的 Mac 应用", isOn: $macApps)
                    Text("导入 .dmg 或 .app（首页的 + 按钮），不启动 Mac，用 Henge 自带的翻译层直接运行。目前只能跑无窗口的程序，带窗口的应用还不支持。实验性功能。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .listRowBackground(Desk.card)
                Section("外观") {
                    Picker("外观", selection: $appearance) {
                        ForEach(DeskAppearance.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Text("跟随\(Device.name)的浅色/深色设置。Mac 运行期间 Henge 保持深色。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .listRowBackground(Desk.card)
                Section("日志") {
                    ShareLink(item: HengeLog.logFileURL) { Label("分享 henge.log", systemImage: "square.and.arrow.up") }
                }
                .listRowBackground(Desk.card)
            }
            .scrollContentBackground(.hidden)
            .background(Desk.page)
            .navigationTitle("设置")
        }
    }
}
