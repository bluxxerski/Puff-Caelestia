import QtQuick
import qs.components

// BottomPopups is now the sole on-screen popup host. Keep this zero-size
// compatibility anchor so sidebar, utilities and drawer regions are unchanged.
Item {
    required property ScreenState screenState
    required property bool fullscreen
    required property Item sidebarPanel
    property Item osdPanel
    property Item sessionPanel
    property Item utilitiesPanel
    implicitWidth: 0
    implicitHeight: 0
    visible: false
}
