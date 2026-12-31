import QtQuick
import Quickshell.Widgets
import qs.theme
import qs.config
import qs.services
import qs.components

Item {
    id: root

    property bool active: false
    property string before: ""
    property int index: 0
    // Chosen with Enter or a click: closed any other way (Esc, a click outside, another drawer),
    // the wallpaper goes back to the one it was.
    property bool kept: false
    readonly property var names: Config.wallpapers
    readonly property real cardW: 208
    readonly property real small: 0.86
    readonly property real gap: 14

    // The chosen card whole and the rest smaller, the gaps between them and the drawer's sides.
    implicitWidth: Math.max(0, names.length - 1) * (Math.round(cardW * small) + gap) + cardW + 2 * Tokens.drawerPadding

    // Shown once the arrows rest a moment: a key held down doesn't start a set for every step.
    function show(i: int): void {
        if (names.length === 0)
            return;
        index = (i + names.length) % names.length;
        apply.restart();
    }

    function choose(i: int): void {
        show(i);
        apply.stop();
        if (names.length > 0 && Machine.wallpaper !== names[index])
            Machine.liveWallpaper(names[index]);
        kept = true;
        Drawers.close();
    }

    onActiveChanged: {
        if (active) {
            kept = false;
            before = Machine.wallpaper;
            index = Math.max(0, names.indexOf(before));
            list.positionViewAtIndex(index, ListView.Center);
            Qt.callLater(() => { if (root.active) keys.forceActiveFocus(); });
        } else {
            apply.stop();
            if (!kept && before !== "" && Machine.wallpaper !== before)
                Machine.liveWallpaper(before);
        }
    }

    // Its key held: each press the next, with Shift the one before; let go, the one reached stays.
    Connections {
        target: Switcher.wallpapers
        function onStepped(delta: int): void {
            if (root.active)
                root.show(root.index + delta);
        }
        function onCommit(): void {
            if (root.active)
                root.choose(root.index);
        }
    }

    Timer {
        id: apply
        interval: 150
        onTriggered: if (root.names.length > 0 && Machine.wallpaper !== root.names[root.index]) Machine.liveWallpaper(root.names[root.index])
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: root.active
        Keys.onLeftPressed: root.show(root.index - 1)
        Keys.onRightPressed: root.show(root.index + 1)
        Keys.onReturnPressed: root.choose(root.index)
        Keys.onEnterPressed: root.choose(root.index)
        Keys.onEscapePressed: Drawers.close()
        Keys.onTabPressed: root.show(root.index + 1)
        Keys.onBacktabPressed: root.show(root.index - 1)
        Keys.onPressed: event => {
            if (Switcher.wallpapers.keyCode > 0 && event.key === Switcher.wallpapers.keyCode) {
                root.show(root.index + (event.modifiers & Qt.ShiftModifier ? -1 : 1));
                event.accepted = true;
            }
        }
    }

    KeyHints {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: 16
        text: Lang.wpHint.arg(Case.key(Switcher.wallpapers.keyName !== "" ? Switcher.wallpapers.keyName : "Tab"))
    }

    ListView {
        id: list
        anchors.fill: parent
        anchors.leftMargin: Tokens.drawerPadding
        anchors.rightMargin: Tokens.drawerPadding
        anchors.topMargin: Tokens.drawerPaddingTop
        anchors.bottomMargin: 48
        orientation: ListView.Horizontal
        spacing: root.gap
        clip: true
        model: root.names
        currentIndex: root.index
        highlightMoveDuration: Tokens.animFast
        boundsBehavior: Flickable.StopAtBounds
        // However many there are, the chosen one in the middle, where it can be; with too few to
        // fill the drawer, all of them.
        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: (width - root.cardW) / 2
        preferredHighlightEnd: (width + root.cardW) / 2
        leftMargin: Math.max(0, (width - contentWidth) / 2)

        delegate: Surface {
            id: card

            required property string modelData
            required property int index

            readonly property bool chosen: card.index === root.index
            // The chosen one as it is, the rest smaller: the card itself, not a picture of it, so
            // the gaps stay as they are and its name and its line keep their size.
            property real fraction: chosen ? 1 : root.small

            Behavior on fraction { NumberAnimation { duration: Tokens.animFast; easing.type: Easing.OutCubic } }

            width: Math.round(root.cardW * fraction)
            height: Math.round(ListView.view.height * fraction)
            y: Math.round((ListView.view.height - height) / 2)
            radius: Tokens.radiusCard
            color: Tokens.surface
            border.width: chosen ? 2 : 1
            border.color: chosen ? Tokens.ink : area.containsMouse ? Tokens.muted : Tokens.line

            // Rounded with the card, inside its line.
            ClippingRectangle {
                anchors.fill: parent
                anchors.margins: 3
                radius: card.radius - 3
                color: "transparent"

                Image {
                    anchors.fill: parent
                    source: "file://" + Config.wallpaperDir + "/" + card.modelData + "/" + Config.primaryOutput + ".png"
                    sourceSize.width: 416
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }

            Label {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.margins: 10
                text: Machine.wallpaperName(card.modelData)
                color: card.chosen ? Tokens.ink : Tokens.dim
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.choose(card.index)
            }
        }
    }
}
