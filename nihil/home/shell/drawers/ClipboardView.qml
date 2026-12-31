import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.theme
import qs.config
import qs.services
import qs.components

Item {
    id: root

    property bool active: false

    readonly property real rowHeight: 52
    readonly property real listTop: Tokens.drawerPaddingTop + 28

    implicitHeight: listTop + Math.max(1, Clipboard.items.length) * rowHeight + 48

    onActiveChanged: if (active) keys.forceActiveFocus()

    Item {
        id: keys
        anchors.fill: parent
        focus: root.active

        Keys.onPressed: event => {
            const back = (event.modifiers & Qt.ShiftModifier) !== 0;
            if (Clipboard.isOwn(event.key, event.modifiers))
                Clipboard.cancel();
            else if (event.key === Clipboard.keyCode || event.key === Qt.Key_Tab || event.key === Qt.Key_Down || event.key === Qt.Key_Right)
                Clipboard.step(back ? -1 : 1);
            else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Up || event.key === Qt.Key_Left)
                Clipboard.step(-1);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                Clipboard.paste();
            else if (event.key === Qt.Key_Escape)
                Clipboard.cancel();
            else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace)
                Clipboard.forgetChosen();
            else
                return;
            event.accepted = true;
        }

        Keys.onReleased: event => {
            if (Clipboard.isModifier(event.key)) {
                Clipboard.released("view");
                event.accepted = true;
            }
        }
    }

    Label {
        x: Tokens.drawerPadding
        y: Tokens.drawerPaddingTop
        text: Lang.clipTitle
    }

    Txt {
        x: Tokens.drawerPadding
        y: root.listTop
        height: root.rowHeight
        visible: Clipboard.items.length === 0
        text: Lang.clipEmpty
        color: Tokens.muted
        font.pixelSize: Tokens.textSmall
    }

    // An entry's words under the title: the list reaches out by the 16 its rows keep inside.
    ListView {
        id: list
        anchors.fill: parent
        anchors.topMargin: root.listTop
        anchors.leftMargin: Tokens.drawerPadding - 16
        anchors.rightMargin: Tokens.drawerPadding - 16
        anchors.bottomMargin: 48
        clip: true
        interactive: contentHeight > height
        model: Clipboard.items
        currentIndex: Clipboard.index
        highlightMoveDuration: 0
        boundsBehavior: Flickable.StopAtBounds
        onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)

        delegate: Item {
            id: row

            required property var modelData
            required property int index

            readonly property bool chosen: row.index === Clipboard.index
            readonly property string kind: modelData.kind
            readonly property bool hovered: area.containsMouse || forget.hovered

            width: ListView.view.width
            height: root.rowHeight

            Surface {
                anchors.fill: parent
                radius: Tokens.drawerRadius - 12
                color: row.chosen || row.hovered ? Tokens.raised : "transparent"
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Clipboard.pick(row.index)
                // Held, a touch chooses it without pasting: its forget shows, as under a pointer.
                onPressAndHold: Clipboard.index = row.index
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Tokens.rowPadding
                anchors.rightMargin: Tokens.rowPadding
                spacing: 14

                Rectangle {
                    Layout.preferredWidth: 6
                    Layout.preferredHeight: 6
                    radius: 3
                    color: row.chosen ? Tokens.ink : Tokens.off
                }

                Item {
                    visible: row.kind === "image"
                    Layout.preferredWidth: 58
                    Layout.preferredHeight: 36

                    Surface {
                        anchors.fill: parent
                        radius: Tokens.radiusSmall
                        color: Tokens.surface
                    }

                    Image {
                        id: picture
                        anchors.fill: parent
                        source: row.kind === "image" && row.modelData.file !== "" ? "file://" + row.modelData.file : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: false
                        sourceSize.width: 116
                        sourceSize.height: 72
                    }

                    MultiEffect {
                        anchors.fill: parent
                        source: picture
                        visible: picture.status === Image.Ready
                        saturation: row.chosen ? 0 : -1
                        opacity: row.chosen ? 1 : 0.55
                        maskEnabled: true
                        maskSource: corners

                        Behavior on saturation { NumberAnimation { duration: Tokens.animFast } }
                        Behavior on opacity { NumberAnimation { duration: Tokens.animFast } }
                    }

                    Rectangle {
                        id: corners
                        anchors.fill: parent
                        radius: Tokens.radiusSmall
                        visible: false
                        layer.enabled: true
                    }
                }

                Rectangle {
                    visible: row.kind === "colour"
                    Layout.preferredWidth: 14
                    Layout.preferredHeight: 14
                    radius: 7
                    color: row.kind === "colour" ? row.modelData.text.trim() : "transparent"
                }

                Txt {
                    Layout.fillWidth: true
                    text: row.kind !== "image" ? row.modelData.text
                        : row.modelData.width > 0 ? Lang.clipPictureSize.arg(row.modelData.width).arg(row.modelData.height)
                        : row.modelData.format.toUpperCase()
                    color: row.chosen ? Tokens.ink : row.kind === "image" ? Tokens.muted : Tokens.dim
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    lineHeight: 1.15
                    font.family: row.kind === "colour" || row.kind === "image" ? Tokens.fontMono : Tokens.fontSans
                    font.pixelSize: row.kind === "colour" || row.kind === "image" ? Tokens.textCaption : Tokens.textSmall
                }

                // Delete forgets the chosen one from the keyboard: Tab stays with the list.
                CircleButton {
                    id: forget
                    activeFocusOnTab: false
                    size: 28
                    bare: true
                    glyphSize: 14
                    glyph: Icons.close
                    label: Lang.clipForget
                    opacity: row.hovered || row.chosen ? 1 : 0
                    enabled: row.hovered || row.chosen
                    onClicked: Clipboard.forget(row.modelData.id)
                }
            }
        }
    }

    KeyHints {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: 16
        text: Lang.clipHint.arg(Case.key(Clipboard.keyName !== "" ? Clipboard.keyName : "Tab"))
    }
}
