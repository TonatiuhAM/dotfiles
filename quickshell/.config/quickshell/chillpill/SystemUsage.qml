import Quickshell.Io
import QtQuick

// CPU, memory and uptime, read only while `active`. No visuals, see CcInfo.qml
Item {
  id: root
  visible: false

  property bool active: false
  property real cpu: 0       // 0-1
  property real cpuTemp: 0   // °C, 0 = no sensor
  property real ramUsed: 0   // GiB
  property real ramTotal: 0
  property real uptime: 0    // seconds

  // previous /proc/stat totals, cpu is the delta between two reads
  property real lastTotal: 0
  property real lastIdle: 0

  onActiveChanged: if (active) { lastTotal = 0; tick.interval = 400 }

  Timer {
    id: tick
    interval: 400
    running: root.active
    repeat: true
    triggeredOnStart: true
    // the first two reads go together, to have a cpu figure right away
    onTriggered: { if (root.lastTotal > 0) interval = 2000; proc.running = true }
  }

  Process {
    id: proc
    command: ["sh", "-c", `
      head -1 /proc/stat
      grep -E '^(MemTotal|MemAvailable):' /proc/meminfo
      echo "Uptime: $(cut -d' ' -f1 /proc/uptime)"
      for h in /sys/class/hwmon/hwmon*; do
        case "$(cat "$h/name")" in
          k10temp|zenpower|coretemp) echo "Temp: $(cat "$h/temp1_input")"; break ;;
        esac
      done`]
    stdout: StdioCollector {
      onStreamFinished: {
        const read = {}
        for (const line of this.text.trim().split("\n")) {
          const f = line.trim().split(/[:\s]+/)
          read[f[0]] = f.slice(1).map(Number)
        }
        const cpu = read.cpu // user nice system idle iowait irq softirq steal
        if (cpu) {
          const idle = cpu[3] + (cpu[4] || 0)
          const total = cpu.slice(0, 8).reduce((a, b) => a + b, 0)
          if (root.lastTotal > 0 && total > root.lastTotal)
            root.cpu = Math.max(0, Math.min(1, 1 - (idle - root.lastIdle) / (total - root.lastTotal)))
          root.lastTotal = total
          root.lastIdle = idle
        }
        if (read.MemTotal && read.MemAvailable) {
          root.ramTotal = read.MemTotal[0] / 1048576
          root.ramUsed = (read.MemTotal[0] - read.MemAvailable[0]) / 1048576
        }
        if (read.Uptime) root.uptime = read.Uptime[0]
        root.cpuTemp = read.Temp ? read.Temp[0] / 1000 : 0
      }
    }
  }
}
