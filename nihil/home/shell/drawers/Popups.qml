import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.theme
import qs.services

Item {
    id: root

    required property string output
    property bool suppressed: false

    readonly property bool shown: !suppressed && Notifs.popups.length > 0
                                  && (Hyprland.focusedMonitor?.name ?? output) === output

    width: shown ? 380 : 0
    height: shown ? list.contentHeight : 0

    // Its own model, so a new one comes in and the rest make room without being made again.
    ListView {
        id: list
        width: 380
        height: contentHeight
        spacing: 10
        interactive: false
        model: ScriptModel {
            values: root.shown ? Notifs.popups : []
        }

        delegate: NotifCard {
            required property var modelData

            width: 380
            notification: modelData
            popup: true
        }

        add: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Tokens.animNormal; easing.type: Easing.OutCubic }
            NumberAnimation { property: "x"; from: 40; to: 0; duration: Tokens.animNormal; easing.type: Easing.OutCubic }
        }

        remove: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: Tokens.animFast; easing.type: Easing.InCubic }
            NumberAnimation { property: "x"; to: 40; duration: Tokens.animFast; easing.type: Easing.InCubic }
        }

        // One shown halfway when the rest moves still ends whole and in place.
        displaced: Transition {
            NumberAnimation { property: "y"; duration: Tokens.animNormal; easing.type: Easing.OutCubic }
            NumberAnimation { properties: "opacity"; to: 1; duration: Tokens.animNormal; easing.type: Easing.OutCubic }
            NumberAnimation { properties: "x"; to: 0; duration: Tokens.animNormal; easing.type: Easing.OutCubic }
        }
    }
}
