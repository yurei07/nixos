import QtQuick
import qs.services
import qs.components

Column {
    id: root

    property int current: -1

    readonly property string repo: Nilo.settings.repo ?? "~/nixos-config"
    readonly property var paths: {
        const found = Nilo.repos.slice(0, 6);
        return found.some(path => same(path, repo)) ? found : [repo].concat(found.slice(0, 5));
    }
    readonly property int count: paths.length

    spacing: 2

    function same(a: string, b: string): bool {
        return String(a ?? "").replace(/\/+$/, "") === String(b ?? "").replace(/\/+$/, "");
    }

    function choose(index: int): void {
        const path = paths[index];
        if (path && !same(path, repo)) Nilo.set("repo", path);
    }

    Repeater {
        model: root.paths

        ListRow {
            id: row

            required property string modelData
            required property int index

            width: root.width
            activeFocusOnTab: false
            led: true
            current: root.same(modelData, root.repo)
            chosen: root.current === index
            title: modelData.replace(/\/+$/, "").split("/").pop()
            detail: modelData
            detailElide: Text.ElideLeft
            onClicked: {
                root.current = row.index;
                root.choose(row.index);
            }
        }
    }
}
