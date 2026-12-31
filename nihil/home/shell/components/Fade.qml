import QtQuick
import QtQuick.Effects

// A layer's effect: what's in the layer thins out to nothing over its last pixels at the top or
// at the bottom, and what's behind it shows through there, black or glass.
MultiEffect {
    id: root

    // How far in from each edge it fades: 0, not at all.
    property real atTop: 0
    property real atBottom: 0

    // The mask's alpha, from 0 to 1, is how much shows, eased at both ends.
    maskEnabled: true
    maskSource: mask
    maskThresholdMin: 0.5
    maskSpreadAtMin: 1

    Rectangle {
        id: mask
        width: root.width
        height: root.height
        visible: false
        layer.enabled: true
        gradient: Gradient {
            GradientStop { position: 0; color: root.atTop > 0 ? "transparent" : "white" }
            GradientStop { position: Math.min(0.5, root.atTop / Math.max(1, root.height)); color: "white" }
            GradientStop { position: Math.max(0.5, 1 - root.atBottom / Math.max(1, root.height)); color: "white" }
            GradientStop { position: 1; color: root.atBottom > 0 ? "transparent" : "white" }
        }
    }
}
