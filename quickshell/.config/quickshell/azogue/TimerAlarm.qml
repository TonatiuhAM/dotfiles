import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Alarm for the countdown: loops a sound and keeps a card on screen (also over
// fullscreen windows) until the card is clicked.
Scope {
  id: root

  readonly property real dpi: Config.dpiScale
  property string sound: "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"
  property bool ringing: false

  function ring(): void { ringing = true }
  function dismiss(): void { ringing = false }

  onRingingChanged: {
    repeatTimer.stop()
    player.running = ringing
  }

  // separate process instead of QtMultimedia, see NotificationModule.qml
  Process {
    id: player
    command: ["pw-play", root.sound]
    onExited: if (root.ringing) repeatTimer.restart()
  }

  // short gap between repetitions
  Timer {
    id: repeatTimer
    interval: 600
    onTriggered: if (root.ringing) player.running = true
  }

  IpcHandler {
    target: "timerAlarm"
    function ring(): void { root.ring() }
    function dismiss(): void { root.dismiss() }
  }

  FullscreenOsd {
    id: osd
    active: root.ringing
    cardWidth: 260 * root.dpi
    cardHeight: 50 * root.dpi
    restMargin: 14 // sit just below the pill
    // the window spans the whole top edge: only the card takes input
    mask: Region { item: osd.card }
    onCardClicked: root.dismiss()

    RowLayout {
      spacing: 12 * root.dpi

      Text {
        text: String.fromCodePoint(0xf1ad1)
        color: Theme.timerFg
        font { family: Theme.nerdFontFamily; pixelSize: 18 * root.dpi }
      }

      ColumnLayout {
        spacing: 2 * root.dpi
        Text {
          text: "Se acabó el tiempo"
          color: Theme.fg
          font { family: Theme.fontFamily; pixelSize: 12 * root.dpi; weight: 700 }
        }
        Text {
          text: "Clic para apagar la alarma"
          color: Theme.fg4
          font { family: Theme.fontFamily; pixelSize: 10 * root.dpi }
        }
      }
    }
  }
}
