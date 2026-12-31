import QtQuick
import qs.theme

// What went wrong, in ink after a red LED; or, when nothing did, a note in its own grey. The same
// wherever it's said: Space Grotesk at 13.
Item {
    id: root

    property string text: ""
    property bool wrong: true
    property color color: Tokens.muted
    property alias font: words.font
    property alias horizontalAlignment: words.horizontalAlignment
    property alias wrapMode: words.wrapMode

    readonly property real indent: wrong ? 14 : 0

    implicitWidth: words.implicitWidth + indent
    implicitHeight: words.implicitHeight

    FontMetrics {
        id: line
        font: words.font
    }

    Rectangle {
        visible: root.wrong
        y: Math.round((line.height - height) / 2)
        width: 6
        height: 6
        radius: 3
        color: Tokens.interrupt
    }

    Txt {
        id: words
        x: root.indent
        width: root.width - root.indent
        text: root.text
        color: root.wrong ? Tokens.ink : root.color
        font.pixelSize: Tokens.textSmall
        elide: wrapMode === Text.NoWrap ? Text.ElideRight : Text.ElideNone
    }
}
