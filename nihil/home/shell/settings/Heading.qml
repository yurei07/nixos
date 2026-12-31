import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

Column {
    id: root

    property string title: ""
    property string sub: ""

    Layout.fillWidth: true
    spacing: 4

    Txt {
        width: root.width
        text: root.title
        font.pixelSize: Tokens.textHeading
    }

    Txt {
        visible: root.sub !== ""
        width: root.width
        text: root.sub
        color: Tokens.dim
        font.pixelSize: Tokens.textSmall
        wrapMode: Text.WordWrap
        elide: Text.ElideNone
    }
}
