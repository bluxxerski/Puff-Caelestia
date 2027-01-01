pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Multimedia
import Caelestia.Scheme
import Caelestia.Services
import qs.components
import qs.modules.dashboard.performance
import qs.utils

Item {
    id: root
    implicitWidth: 1150
    implicitHeight: content.implicitHeight
    readonly property bool gpuAvailable: Gpu.type !== GpuType.None
    ServiceRef { service: Cpu }
    ServiceRef { service: Gpu }
    ServiceRef { service: Memory }
    ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 12
        StyledRect {
            Layout.fillWidth: true
            implicitHeight: 146
            radius: Tokens.rounding.extraLarge
            color: Colours.tPalette.surfaceContainer
            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 18
                Rectangle {
                    Layout.preferredWidth: 110; Layout.preferredHeight: 110
                    radius: 20; color: "black"; clip: true
                    Image { anchors.fill: parent; source: `file://${Paths.home}/.local/share/heavenly-rice/lock-screen/Heavenly-avatar.png`; fillMode: Image.PreserveAspectFit; visible: true }
                    Visual { id: mascot; anchors.fill: parent; source: `${Paths.home}/.local/share/heavenly-rice/lock-screen/Heavenly-avatar.mp4`; playing: true }
                }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 4
                    StyledText { text: "SYSTEM MONITOR"; font: Tokens.font.headline.builders.large.scale(0.8).weight(Font.DemiBold).build(); color: Colours.palette.primary }
                    StyledText { text: "LIVE TELEMETRY  /  ARCH LINUX"; font: Tokens.font.body.medium; color: Colours.palette.onSurfaceVariant }
                }
                StyledText { text: "●  SYSTEM ONLINE"; font: Tokens.font.title.medium; color: Colours.palette.primary; Layout.rightMargin: 18 }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            visible: cpuCard.active || gpuCard.active || memoryCard.active
            Loader {
                id: cpuCard
                Layout.fillWidth: true; Layout.fillHeight: true; visible: active
                active: Config.dashboard.performance.showCpu
                sourceComponent: HeavenlyGraph {
                    title: "CPU"; subtitle: Cpu.name.replace(/ 6-.*/i, ""); icon: "memory"; usage: Cpu.percentage
                    detail: isFinite(Cpu.temperature) ? Math.round(Cpu.temperature) + " °C" : "— °C"
                }
            }
            Loader {
                id: gpuCard
                Layout.fillWidth: true; Layout.fillHeight: true; visible: active
                active: Config.dashboard.performance.showGpu && root.gpuAvailable
                sourceComponent: HeavenlyGraph {
                    title: "GPU"; subtitle: Gpu.name; icon: "desktop_windows"; usage: Gpu.percentage
                    detail: isFinite(Gpu.temperature) ? Math.round(Gpu.temperature) + " °C" : "— °C"
                }
            }
            Loader {
                id: memoryCard
                Layout.fillWidth: true; Layout.fillHeight: true; visible: active
                active: Config.dashboard.performance.showMemory
                sourceComponent: HeavenlyGraph {
                    title: "RAM"; subtitle: "System memory"; icon: "memory_alt"; usage: Memory.percentage
                    detail: Units.formatKibUsage(Memory.used, Memory.total)
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true; spacing: 12
            visible: storageCard.active || networkCard.active || batteryCard.active
            Loader {
                id: storageCard
                Layout.fillWidth: true; Layout.fillHeight: true; visible: active
                active: Config.dashboard.performance.showStorage
                sourceComponent: StorageCard {}
            }
            Loader {
                id: networkCard
                Layout.fillWidth: true; Layout.fillHeight: true; visible: active
                active: Config.dashboard.performance.showNetwork
                sourceComponent: NetworkCard { implicitHeight: 238 }
            }
            Loader {
                id: batteryCard
                Layout.fillHeight: true; visible: active
                active: UPower.displayDevice.isLaptopBattery && Config.dashboard.performance.showBattery
                sourceComponent: BatteryTank {}
            }
        }
    }
}
