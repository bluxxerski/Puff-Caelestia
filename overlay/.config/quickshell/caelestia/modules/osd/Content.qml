pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import Caelestia
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.services
import qs.utils

Item {
    id: root

    required property Brightness.Monitor monitor
    required property ScreenState screenState
    required property real volume
    required property bool muted
    required property real sourceVolume
    required property bool sourceMuted
    required property real brightness
    readonly property bool useMic: Config.osd.enableMicrophone && (!Config.osd.enableBrightness || !root.screenState.session)
    readonly property bool useBrightness: Config.osd.enableBrightness
    readonly property int columns: 1 + Number(useMic) + Number(useBrightness)
    readonly property real panelWidth: Math.max(204, 38 + columns * 128 - 12)

    implicitWidth: panelWidth + 16
    implicitHeight: 458

    Rectangle {
        id: card
        x: 8
        y: 8
        width: root.panelWidth
        height: root.implicitHeight - 16
        radius: 30
        color: Colours.mode === ColoursImpl.Light ? Qt.alpha(Colours.palette.surfaceContainer, .88) : "#c7151515"
        border.width: 0
        clip: true

        Text {
            x: 20; y: 19
            text: "Quick controls"
            color: Colours.palette.onSurface
            font.family: Tokens.font.body.medium.family; font.pixelSize: 22; font.weight: Font.Medium
        }
        Text {
            id: closeButton
            anchors.right: parent.right
            anchors.rightMargin: 20
            y: 15
            text: "×"; font.family: Tokens.font.body.medium.family; font.pixelSize: 26; color: Colours.palette.onSurfaceVariant
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.screenState.osd = false }
        }
        Rectangle { x: 20; y: 54; width: parent.width - 40; height: 1; color: Colours.mode === ColoursImpl.Light ? "#c3c3c3" : "#484848" }
        Row {
            id: controlsRow
            anchors.horizontalCenter: parent.horizontalCenter
            y: 67
            spacing: 12

            ControlColumn {
                title: "Volume"
                icon: Icons.getVolumeIcon(root.volume, root.muted)
                value: root.volume
                maximum: GlobalConfig.services.maxVolume
                isMuted: root.muted
                canMute: true
                onRequested: value => Audio.setVolume(value)
                onScroll: direction => {
                    if (direction > 0) Audio.incrementVolume()
                    else Audio.decrementVolume()
                }
                onToggleMute: {
                    if (Audio.sink?.ready && Audio.sink?.audio)
                        Audio.sink.audio.muted = !Audio.muted
                }
            }

            ControlColumn {
                visible: root.useMic
                width: visible ? 116 : 0
                title: "Mic"
                icon: Icons.getMicVolumeIcon(root.sourceVolume, root.sourceMuted)
                value: root.sourceVolume
                maximum: GlobalConfig.services.maxVolume
                isMuted: root.sourceMuted
                canMute: true
                onRequested: value => Audio.setSourceVolume(value)
                onScroll: direction => {
                    if (direction > 0) Audio.incrementSourceVolume()
                    else Audio.decrementSourceVolume()
                }
                onToggleMute: {
                    if (Audio.source?.ready && Audio.source?.audio)
                        Audio.source.audio.muted = !Audio.sourceMuted
                }
            }

            ControlColumn {
                visible: root.useBrightness
                width: visible ? 116 : 0
                title: "Brightness"
                icon: "light_mode"
                value: root.brightness
                maximum: 1
                onRequested: value => root.monitor?.setBrightness(value)
                onScroll: direction => {
                    if (root.monitor)
                        root.monitor.setBrightness(root.monitor.brightness + Math.sign(direction) * GlobalConfig.services.brightnessIncrement)
                }
            }
        }
    }

    component ControlColumn: Item {
        id: control
        required property string title
        required property string icon
        required property real value
        property real maximum: 1
        property bool isMuted: false
        property bool canMute: false
        signal requested(real value)
        signal scroll(int direction)
        signal toggleMute()
        width: 116
        height: 342
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 0
            text: Math.round((control.isMuted ? 0 : control.value) * 100) + "%"
            color: Colours.palette.onSurface
            font.family: Tokens.font.body.medium.family
            font.pixelSize: 29
            font.weight: Font.Medium
        }
        CustomMouseArea {
            id: wheelArea
            x: 18; y: 49
            width: 80; height: 259
            acceptedButtons: Qt.NoButton
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            function onWheel(event: WheelEvent) { control.scroll(Math.sign(event.angleDelta.y)) }

            T.Slider {
                id: slider
                anchors.fill: parent
                orientation: Qt.Vertical
                from: 0
                to: Math.max(0.01, control.maximum)
                stepSize: 0.01
                value: control.value
                live: true
                wheelEnabled: false
                onMoved: control.requested(value)
                property real fraction: control.isMuted && !pressed ? 0 : Math.max(0, Math.min(1, value / to))
                Behavior on fraction {
                    enabled: !slider.pressed
                    NumberAnimation { duration: 175; easing.type: Easing.OutCubic }
                }
                background: Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Colours.mode === ColoursImpl.Light ? Colours.palette.surfaceContainerHighest : "#292929"
                    border.width: 0
                    Behavior on color { ColorAnimation { duration: 160 } }
                    clip: true
                    Rectangle {
                        id: fillBar
                        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                        anchors.margins: 2
                        height: Math.max(0, (parent.height - 4) * slider.fraction)
                        radius: Math.min(width / 2, height / 2)
                        color: Colours.scheme === "puff" && Colours.flavour !== "white" || Colours.mode === ColoursImpl.Light ? Colours.palette.primary : "#eeeeee"
                        visible: height > 0.5
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 11; width: 26; height: 4; radius: 2
                            color: Qt.alpha(Colours.palette.onPrimary, .42); visible: fillBar.height > 25
                        }
                    }
                }
                handle: Item {
                    implicitWidth: 1
                    implicitHeight: 1
                    x: slider.width / 2
                    y: slider.visualPosition * (slider.height - 1)
                    visible: false
                }
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                width: 43; height: 43; radius: 22
                color: slider.fraction > 0.22 ? Colours.palette.primaryContainer : Colours.palette.surfaceContainerHigh
                Behavior on color { ColorAnimation { duration: 170 } }
                MaterialIcon {
                    anchors.centerIn: parent
                    text: control.icon
                    color: slider.fraction > 0.22 ? Colours.palette.onPrimaryContainer : Colours.palette.onSurface
                    fontStyle: Tokens.font.icon.medium
                }
                TapHandler {
                    enabled: control.canMute
                    onTapped: control.toggleMute()
                }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 323
            text: control.title
            font.family: Tokens.font.body.medium.family; font.pixelSize: 16; color: Colours.palette.onSurfaceVariant
        }
    }
}
