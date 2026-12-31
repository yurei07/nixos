import QtQuick
import QtQuick.Layouts
import qs.theme

// A row of a list that does one thing when pressed: a network, a device, a page, an option. Raised
// under the pointer; chosen, it stays raised and its title is lit; armed, it's ringed in red.
Surface {
    id: item

    property string glyph: ""
    property string title: ""
    property string detail: ""
    property int detailElide: Text.ElideRight
    // A mark at its end, drawn as an icon, with the words a screen reader says for it.
    property string detailGlyph: ""
    property string detailName: ""
    // A LED before the title instead of a glyph, lit while it's the current one.
    property bool led: false
    property bool current: false
    property bool chosen: false
    property bool danger: false
    property bool busy: false
    property bool focused: activeFocus
    readonly property bool hovered: hover.hovered
    readonly property bool lit: current || chosen

    signal clicked()

    function press(event: var): void {
        if (!event.isAutoRepeat)
            item.clicked();
    }

    Layout.fillWidth: true
    implicitHeight: 44
    radius: Tokens.radiusRow
    color: chosen || hover.hovered ? Tokens.raised : "transparent"
    border.width: danger ? 1 : 0
    border.color: Tokens.interrupt
    opacity: enabled ? 1 : 0.4
    activeFocusOnTab: true

    Accessible.role: Accessible.Button
    Accessible.name: item.title
    Accessible.description: item.detail || item.detailName
    Accessible.onPressAction: {
        if (item.enabled)
            item.clicked();
    }
    Keys.onReturnPressed: event => item.press(event)
    Keys.onEnterPressed: event => item.press(event)
    Keys.onSpacePressed: event => item.press(event)

    Behavior on color { ColorAnimation { duration: Tokens.animFast } }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: item.clicked()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Tokens.rowPadding
        anchors.rightMargin: Tokens.rowPadding
        spacing: 10

        Rectangle {
            visible: item.led
            Layout.preferredWidth: 10
            Layout.preferredHeight: 10
            radius: 5
            color: item.current ? Tokens.ink : Tokens.off
            border.width: item.current ? 0 : 1
            border.color: Tokens.line

            Behavior on color { ColorAnimation { duration: Tokens.animFast } }
        }

        Ico {
            visible: item.glyph !== ""
            glyph: item.glyph
            color: item.lit || item.danger ? Tokens.ink : Tokens.muted
        }

        Txt {
            Layout.fillWidth: true
            text: item.title
            color: item.lit || item.danger ? Tokens.ink : Tokens.dim
            font.weight: item.lit ? Font.Medium : Font.Normal
        }

        Label {
            visible: !item.busy && item.detail !== ""
            Layout.maximumWidth: Math.round(item.width * 0.55)
            horizontalAlignment: Text.AlignRight
            text: item.detail
            elide: item.detailElide
            color: item.danger ? Tokens.ink : Tokens.muted
        }

        Ico {
            visible: !item.busy && item.detailGlyph !== ""
            glyph: item.detailGlyph
            font.pixelSize: 14
            color: item.lit ? Tokens.ink : Tokens.muted
        }

        Rectangle {
            visible: item.busy
            Layout.preferredWidth: 6
            Layout.preferredHeight: 6
            radius: 3
            color: Tokens.ink

            SequentialAnimation on opacity {
                running: item.busy
                loops: Animation.Infinite
                NumberAnimation { from: 1; to: 0.2; duration: Tokens.animPulse; easing.type: Easing.InOutSine }
                NumberAnimation { from: 0.2; to: 1; duration: Tokens.animPulse; easing.type: Easing.InOutSine }
            }
        }
    }

    FocusRing {
        shown: item.focused
        round: item.radius
    }
}
