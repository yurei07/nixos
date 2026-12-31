import QtQuick
import qs.theme
import qs.config
import qs.services
import qs.components

Item {
    id: root

    readonly property var pages: [
        { name: "you", title: Lang.cfgYou, file: "PageYou.qml" },
        { name: "region", title: Lang.cfgRegion, file: "PageRegion.qml" },
        { name: "look", title: Lang.cfgLook, file: "PageLook.qml" },
        { name: "apps", title: Lang.cfgApps, file: "PageApps.qml" },
        { name: "screens", title: Lang.cfgScreens, file: "PageScreens.qml" },
        { name: "keys", title: Lang.cfgKeys, file: "PageKeys.qml" },
        { name: "system", title: Lang.cfgSystem, file: "PageSystem.qml" },
        { name: "generations", title: Lang.cfgGenerations, file: "PageGenerations.qml" },
        { name: "devices", title: Lang.cfgDevices, file: "PageDevices.qml" }
    ]
    readonly property var current: pages.find(page => page.name === Machine.page) ?? pages[0]

    // Up and down go through the pages, from the list or from nowhere in particular; a control
    // with the focus keeps its arrows.
    function turn(by: int): void {
        const at = pages.indexOf(current);
        Machine.page = pages[Math.max(0, Math.min(pages.length - 1, at + by))].name;
    }

    focus: true
    Keys.onUpPressed: event => {
        if (root.activeFocus || side.activeFocus)
            root.turn(-1);
        else
            event.accepted = false;
    }
    Keys.onDownPressed: event => {
        if (root.activeFocus || side.activeFocus)
            root.turn(1);
        else
            event.accepted = false;
    }

    Column {
        id: side
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: 28
        width: 196
        spacing: 4
        activeFocusOnTab: true

        Accessible.role: Accessible.PageTabList
        Accessible.name: Lang.cfgTitle

        Logo {
            size: 30
        }

        Label {
            text: Lang.cfgTitle
            bottomPadding: 22
        }

        Repeater {
            model: root.pages

            ListRow {
                id: item

                required property var modelData

                x: -16
                width: side.width + 16
                title: item.modelData.title
                chosen: root.current.name === item.modelData.name
                activeFocusOnTab: false
                focused: side.activeFocus && item.chosen

                Accessible.role: Accessible.PageTab
                Accessible.selectable: true
                Accessible.selected: item.chosen

                onClicked: Machine.page = item.modelData.name
            }
        }
    }

    // Its middle on the line of the logo's and the title's, 43 from the top.
    CircleButton {
        id: closer
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 25
        anchors.rightMargin: 20
        glyph: Icons.close
        label: Lang.welClose
        onClicked: Machine.hide()
    }

    // The page and the bar end where the close button's column starts, the rows' lines with the
    // bar's, so what scrolls never goes under the button; the line beside it is in that column.
    Loader {
        id: sheet
        anchors.left: side.right
        anchors.leftMargin: 36
        anchors.right: parent.right
        anchors.rightMargin: 64
        anchors.top: parent.top
        anchors.topMargin: 30
        anchors.bottom: bar.top
        anchors.bottomMargin: 14
        source: Qt.resolvedUrl(root.current.file)
    }

    Scroller {
        target: sheet.item as Flickable
        anchors.horizontalCenter: closer.horizontalCenter
        anchors.top: closer.bottom
        anchors.topMargin: 12
        anchors.bottom: sheet.bottom
    }

    ApplyBar {
        id: bar
        anchors.left: side.right
        anchors.leftMargin: 36
        anchors.right: parent.right
        anchors.rightMargin: 64
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 18
    }
}
