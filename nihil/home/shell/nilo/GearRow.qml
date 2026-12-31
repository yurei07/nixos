import QtQuick
import qs.theme
import qs.components

Item {
    id: root

    property string title: ""
    property string sub: ""
    default property alias control: holder.data

    implicitHeight: Math.max(56, words.implicitHeight + 24, holder.height + 24)

    Column {
        id: words
        anchors.left: parent.left
        anchors.leftMargin: Tokens.rowPadding
        anchors.right: holder.left
        anchors.rightMargin: Tokens.rowPadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Txt {
            width: parent.width
            text: root.title
            color: Tokens.dim
            font.pixelSize: Tokens.textLarge
        }

        Txt {
            width: parent.width
            visible: text !== ""
            text: root.sub
            color: Tokens.muted
            wrapMode: Text.WordWrap
            elide: Text.ElideNone
            font.pixelSize: Tokens.textCaption
        }
    }

    Item {
        id: holder
        anchors.right: parent.right
        anchors.rightMargin: Tokens.rowPadding
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }
}
