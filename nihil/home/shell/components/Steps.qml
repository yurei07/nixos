import QtQuick
import qs.theme

// Which of a flow's pages is shown: the one shown a pill, those done dim, those to come off. While
// clickable, one done takes a click back to it.
Row {
    id: root

    property int count: 0
    property int current: 0
    property bool clickable: false

    signal picked(int index)

    spacing: 6

    Repeater {
        model: root.count

        Rectangle {
            id: step

            required property int index
            readonly property bool done: index < root.current

            width: index === root.current ? 18 : 6
            height: 6
            radius: 3
            color: index === root.current ? Tokens.ink : step.done ? Tokens.dim : Tokens.off

            Behavior on width { NumberAnimation { duration: Tokens.animNormal; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Tokens.animNormal } }

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                enabled: root.clickable && step.done
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(step.index)
            }
        }
    }
}
