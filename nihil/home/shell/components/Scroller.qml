import QtQuick
import QtQuick.Controls as QQC
import qs.theme

// Beside a list or a page longer than what shows: a line of muted, there while there's more than
// fits, as long as the part that shows and as far down. What the keyboard moves to on it comes into
// sight, as in Nilo's settings.
QQC.ScrollIndicator {
    id: root

    property Flickable target: null
    readonly property Item focused: Window.activeFocusItem

    function keep(item: Item): void {
        const flick = root.target;
        if (flick === null || item === null)
            return;
        let inside = item.parent;
        while (inside !== null && inside !== flick.contentItem)
            inside = inside.parent;
        if (inside === null)
            return;
        const y = item.mapToItem(flick.contentItem, 0, 0).y;
        if (y < flick.contentY)
            flick.contentY = Math.max(0, y - 40);
        else if (y + item.height > flick.contentY + flick.height)
            flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, y + item.height - flick.height + 20));
    }

    onFocusedChanged: keep(focused)

    orientation: Qt.Vertical
    visible: target !== null && target.visible && size < 1
    size: target !== null ? target.visibleArea.heightRatio : 1
    position: target !== null ? target.visibleArea.yPosition : 0
    padding: 0

    contentItem: Rectangle {
        implicitWidth: 2
        radius: 1
        color: Tokens.muted
    }
}
