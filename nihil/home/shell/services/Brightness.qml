pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    property real value: 0
    property bool available: false
    property string device: ""

    function refresh(): void {
        if (!reader.running) reader.running = true;
    }

    function set(v: real): void {
        const percent = Math.round(Math.max(0.01, Math.min(1, v)) * 100);
        value = percent / 100;
        const args = device !== "" ? [Config.cmd.brightnessctl, "-d", device, "set", percent + "%"]
                                   : [Config.cmd.brightnessctl, "set", percent + "%"];
        Quickshell.execDetached(args);
    }

    // Backlights alone: with none, brightnessctl takes a keyboard LED, Caps Lock's or Num Lock's,
    // and the row would move it. A line each, as there may be more than one: the first is shown.
    Process {
        id: reader
        command: [Config.cmd.brightnessctl, "-l", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                let best = null;
                for (const line of lines) {
                    const f = line.trim().split(",");
                    if (f.length < 5 || f[1] !== "backlight") continue;
                    const max = parseInt(f[4]);
                    if (max <= 0) continue;
                    const cand = { name: f[0], cur: parseInt(f[2]), max: max };
                    if (!best || (cand.name.startsWith("amdgpu") && !best.name.startsWith("amdgpu"))) best = cand;
                }
                if (best) {
                    root.device = best.name;
                    root.value = best.cur / best.max;
                    root.available = true;
                }
            }
        }
    }

    // Read at start and as the panel opens, not every few seconds: the brightness keys tell the
    // OSD what they set (osd brightness), and a computer with no backlight would be asked forever.
    Component.onCompleted: root.refresh()
}
