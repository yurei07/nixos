import QtQuick
import qs.theme
import qs.config
import qs.services
import qs.components
import "Markdown.js" as Markdown

Item {
    id: root

    property bool shown: false

    readonly property bool confirming: Nilo.peekKind === "confirm"
    readonly property bool failed: Nilo.peekKind === "error"
    readonly property bool risky: confirming && (Nilo.peekFacts.danger ?? []).length > 0
    readonly property real maxAnswer: 280

    readonly property var voices: ({ ink: String(Tokens.ink), dim: String(Tokens.dim), code: String(Tokens.code),
                                     surface: String(Tokens.surface), mono: Tokens.fontMono, icons: Tokens.fontIcons })

    implicitHeight: content.implicitHeight + 40

    HoverHandler {
        onPointChanged: if (root.shown) Nilo.peekTouch()
    }

    Column {
        id: content
        x: 24
        y: 20
        width: root.width - 48
        spacing: 10

        Row {
            width: parent.width
            height: 18
            spacing: 10

            Eyes {
                anchors.verticalCenter: parent.verticalCenter
                eyeWidth: 4
                eyeHeight: 11
                gap: 5
                mood: root.confirming ? "alert" : root.failed ? "error" : "happy"
                live: Nilo.peeking
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 60
                text: (root.confirming ? Lang.niloPeekWaiting : root.failed ? Lang.niloPeekFailed : Lang.niloPeekDone)
                    + ((Nilo.peekFacts.model ?? "") !== "" ? " (" + Nilo.peekFacts.model + ")" : "")
                color: Tokens.dim
            }
        }

        Txt {
            width: parent.width
            visible: Nilo.peekQuestion !== ""
            text: "› " + Nilo.peekQuestion.replace(/\s+/g, " ")
            textFormat: Text.PlainText
            color: Tokens.muted
            font.pixelSize: Tokens.textSmall
        }

        Item {
            id: answerBox
            width: parent.width
            height: Math.min(answer.implicitHeight, root.maxAnswer)
            visible: !root.confirming && Nilo.peekText !== ""
            clip: true

            readonly property bool cut: answer.implicitHeight > root.maxAnswer

            // Cut, it fades out over its last 48 pixels.
            layer.enabled: answerBox.cut
            layer.effect: Fade {
                atBottom: 48
            }

            Text {
                id: answer
                width: parent.width
                text: Markdown.html(Nilo.peekText, root.voices)
                textFormat: Text.RichText
                wrapMode: Text.Wrap
                color: Tokens.ink
                font.family: Tokens.fontSans
                font.pixelSize: Tokens.textBody
                lineHeight: 1.25
            }
        }

        Surface {
            visible: root.confirming
            width: parent.width
            height: visible ? waiting.implicitHeight + 20 : 0
            radius: Tokens.radiusCard
            color: Tokens.surface
            border.width: 1
            border.color: root.risky ? Tokens.interrupt : Tokens.line

            Txt {
                id: waiting
                x: 12
                y: 10
                width: parent.width - 24
                text: Nilo.peekText
                textFormat: Text.PlainText
                color: Tokens.ink
                font.family: Tokens.fontMono
                font.pixelSize: Tokens.textCaption
                wrapMode: Text.WrapAnywhere
                elide: Text.ElideNone
                maximumLineCount: 6
            }
        }

        Label {
            topPadding: 2
            text: root.confirming ? Lang.niloPeekConfirm : answerBox.cut ? Lang.niloPeekMore : Lang.niloPeekOpen
            color: area.containsMouse ? Tokens.dim : Tokens.muted
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Nilo.open()
    }

    CircleButton {
        anchors.right: parent.right
        anchors.rightMargin: 11
        y: 15
        size: 28
        bare: true
        glyphSize: 14
        glyph: Icons.close
        label: Lang.niloPeekClose
        onClicked: Nilo.unpeek()
    }
}
