pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.Scheme
import Caelestia.Models
import Caelestia.Services
import qs.components
import qs.services
import qs.utils

Scope {
    id: root
    readonly property var targetScreen: Screens.screens.find(s => Hypr.monitorFor(s)?.focused) || Screens.screens[0]
    readonly property bool fullscreen: !!targetScreen && Hypr.hasFullscreenWindow(Hypr.monitorFor(targetScreen))
    readonly property var rawEntries: {
        const result = [];
        for (const group of popups.groups)
            for (const notif of group.notifs)
                result.push(notif);
        return result;
    }

    property var hiddenIds: []
    readonly property var entries: rawEntries.filter(n => hiddenIds.indexOf(String(n.id)) < 0)
    function hidePopup(n) {
        const id = String(n.id);
        if (hiddenIds.indexOf(id) < 0)
            hiddenIds = hiddenIds.concat([id]);
        popups.dismiss(n);
    }
    function hideOrdinary() {
        const pending = entries.filter(n => n.urgency !== NotifData.Critical);
        hiddenIds = hiddenIds.concat(pending.map(n => String(n.id)));
        for (const n of pending)
            popups.dismiss(n);
    }
    NotifPopups {
        id: popups
        store: Notifs.store
        fullscreen: root.fullscreen
    }

    IpcHandler {
        target: "pillNotifications"
        function status(): string {
            return JSON.stringify({screen:root.targetScreen?.name || "", fullscreen:root.fullscreen, locked:SessionManager.locked, sidebar:ShellState.anySidebarOpen(), store:Notifs.store.notifs.length, groups:popups.groups.length, entries:root.entries.length, count:view.count, visible:win.visible, expiry:popupExpiry.running, hidden:root.hiddenIds.length})
        }
    }
    property bool showWindow: false
    onEntriesChanged: {
        if (entries.length > 0) {
            retire.stop();
            showWindow = true;
            popupExpiry.restart();
        } else {
            popupExpiry.stop();
            retire.restart();
        }
    }
    Timer { id: retire; interval: 500; onTriggered: root.showWindow = false }
    Timer { id: popupExpiry; interval: 5000; onTriggered: root.hideOrdinary() }

    PanelWindow {
        id: win
        screen: root.targetScreen
        visible: root.showWindow && !SessionManager.locked
        color: "transparent"
        anchors.bottom: true
        margins.bottom: 14
        implicitWidth: 454
        implicitHeight: 348
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "caelestia-pill-notifications"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        contentItem.Config.screen: screen?.name ?? ""
        contentItem.Tokens.screen: screen?.name ?? ""

        mask: Region {
            x: 20
            y: Math.max(0, win.height - 24 - Math.min(4, view.count) * 80)
            width: win.width - 40
            height: Math.min(4, view.count) * 80
        }

        ListView {
            id: view
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            anchors.margins: 18
            height: 312
            model: ScriptModel { values: root.entries.slice(0, 4) }
            spacing: 8
            interactive: false
            clip: false
            verticalLayoutDirection: ListView.BottomToTop
            boundsBehavior: Flickable.StopAtBounds
            onCountChanged: {
                Qt.callLater(() => view.positionViewAtBeginning())
            }

            delegate: Item {
                id: toast
                required property NotifData modelData
                property real entryOffset: 0
                property bool held: hover.hovered
                width: view.width
                height: 70
                Component.onCompleted: modelData.ref(this)
                onHeldChanged: {
                    if (held) popups.hold(modelData)
                    else popups.release(modelData)
                }

                Item {
                    anchors.fill: parent
                    transform: Translate { y: toast.entryOffset }

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: Colours.mode === ColoursImpl.Light ? Qt.alpha(Colours.palette.surfaceContainer, .76) : "#b8171717"
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            shadowEnabled: true
                            shadowColor: "#db000000"
                            shadowOpacity: 0.83
                            shadowBlur: 0.9
                            shadowVerticalOffset: 7
                            blurMax: 32
                        }
                    }

                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.MiddleButton)
                                root.hidePopup(toast.modelData)
                            else if (GlobalConfig.notifs.actionOnClick)
                                toast.modelData.invokeDefaultAction()
                        }
                    }

                    Rectangle {
                        x: 13
                        anchors.verticalCenter: parent.verticalCenter
                        width: 44; height: 44; radius: 22
                        color: Colours.scheme === "puff" && Colours.flavour !== "white" ? Colours.palette.primaryContainer : (Colours.mode === ColoursImpl.Light ? Colours.palette.surfaceContainerHighest : "#cc3c3c3c")
                        Image {
                            id: appImage
                            anchors.centerIn: parent
                            width: 26; height: 26
                            fillMode: Image.PreserveAspectFit
                            source: {
                                const raw = toast.modelData.appIcon
                                if (!raw) return ""
                                return raw.startsWith("/") || raw.startsWith("file:") ? raw : Quickshell.iconPath(raw)
                            }
                            visible: status === Image.Ready
                        }
                        MaterialIcon {
                            anchors.centerIn: parent
                            visible: !appImage.visible
                            text: Icons.getNotifIcon(toast.modelData.summary, toast.modelData.urgency)
                            color: Colours.scheme === "puff" && Colours.flavour !== "white" ? Colours.palette.onPrimaryContainer : Colours.palette.onSurface
                            fontStyle: Tokens.font.icon.medium
                        }
                    }
                    Text {
                        x: 70
                        y: toast.modelData.body ? 13 : 25
                        width: parent.width - 118
                        text: toast.modelData.summary || "Notification"
                        textFormat: Text.PlainText
                        font.family: Tokens.font.body.medium.family
                        font.pixelSize: 18
                        font.weight: Font.Medium
                        color: Colours.palette.onSurface
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                    Text {
                        x: 70; y: 38
                        width: parent.width - 118
                        text: String(toast.modelData.body || "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ")
                        textFormat: Text.PlainText
                        font.family: Tokens.font.body.medium.family
                        font.pixelSize: 15
                        color: Colours.palette.onSurfaceVariant
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 33; height: 33; radius: 17
                        color: closeArea.containsMouse ? Colours.palette.surfaceContainerHighest : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            color: Colours.palette.onSurfaceVariant
                            font.family: Tokens.font.body.medium.family
                            font.pixelSize: 24
                        }
                        MouseArea {
                            id: closeArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.hidePopup(toast.modelData)
                        }
                    }
                }
            }

            add: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "entryOffset"; from: 86; to: 0; duration: 460; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 260 }
                }
            }
            populate: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "entryOffset"; from: 86; to: 0; duration: 460; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 260 }
                }
            }
            remove: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "entryOffset"; to: 84; duration: 330; easing.type: Easing.InCubic }
                    NumberAnimation { property: "opacity"; to: 0; duration: 300 }
                }
            }
            displaced: Transition {
                NumberAnimation { properties: "x,y"; duration: 360; easing.type: Easing.OutCubic }
            }
        }
    }
}
