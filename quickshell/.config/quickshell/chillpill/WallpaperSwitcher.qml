import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import QtQuick
import Qt.labs.folderlistmodel

// Wallpapers in a single row that goes round: the one in the middle is the one Enter puts.
// scripts/wallpaper.sh does the work, and takes the colors from it too
Item {
  id: root

  property bool shown: false
  signal closeRequested()

  // the wallpaper in use, remembered by the script
  property string current: ""
  // thumbnails: opening a dozen 4K images each time is slow
  property var thumbs: ({})
  property string problem: ""

  readonly property string script: Quickshell.shellDir + "/scripts/wallpaper.sh"
  readonly property string directory: Config.wallpapersDir.replace("~", Quickshell.env("HOME"))

  // --- the row ---
  readonly property int count: files.count
  readonly property real cardWidth: 304
  readonly property real cardHeight: 171
  readonly property real sideScale: 0.74
  readonly property real gap: 12
  // where the row is. It doesn't wrap, so that going from the last to the first keeps turning
  property int target: 0
  property real position: target
  readonly property int index: count > 0 ? ((target % count) + count) % count : 0
  property bool placed: false // starts at the current one, without travelling there
  Behavior on position { enabled: root.placed; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

  function step(by) { if (count > 1) target += by }
  function place() {
    if (placed || !currentFile.known || files.status !== FolderListModel.Ready || count === 0) return
    for (let i = 0; i < count; i++) if (files.get(i, "filePath") === current) target = i
    placed = true
  }
  onCountChanged: place()

  function prettyName(name) {
    const s = name.replace(/\.[^.]+$/, "").replace(/[-_]+/g, " ").trim()
    return s.charAt(0).toUpperCase() + s.slice(1)
  }

  function apply(path) {
    if (!path || problem !== "") return
    // detached: closing the panel unloads this item, and would kill a child Process
    const custom = Config.customWallpaperScript.trim()
    if (custom === "") {
      Quickshell.execDetached([script, "set", path])
    } else {
      const cmd = custom.includes("{path}") ? custom.replace(/["']?\{path\}["']?/g, "\"$1\"") : custom + " \"$1\""
      Quickshell.execDetached(["sh", "-c", cmd, "_", path])
    }
    current = path
    if (Config.wsCloseOnWallpaperSet) closeRequested()
  }

  clip: true // the row goes on past both ends
  focus: true
  Keys.onPressed: (event) => {
    switch (event.key) {
    case Qt.Key_Left: case Qt.Key_A: case Qt.Key_H:
      if (event.key === Qt.Key_H && (event.modifiers & Qt.ControlModifier)) files.showHidden = !files.showHidden
      else step(-1)
      break
    case Qt.Key_Right: case Qt.Key_D: case Qt.Key_L: step(1); break
    case Qt.Key_Tab: step(1); break
    case Qt.Key_Backtab: step(-1); break
    case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: apply(files.get(index, "filePath")); break
    case Qt.Key_Escape: closeRequested(); break
    default: return
    }
    event.accepted = true
  }

  FolderListModel {
    id: files
    folder: "file://" + root.directory
    nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
    showDirs: false
    caseSensitive: false
    sortField: FolderListModel.Name
    onStatusChanged: root.place()
    onCountChanged: thumbsProc.running = true // a new image in the folder
  }

  FileView {
    id: currentFile
    property bool known: false
    path: Quickshell.env("HOME") + "/.local/state/chillpill/last_wallpaper"
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: { root.current = text().trim(); known = true; root.place() }
    onLoadFailed: { known = true; root.place() }
  }

  Process {
    id: thumbsProc
    running: true
    command: [root.script, "thumbs", root.directory]
    stdout: SplitParser {
      onRead: (line) => {
        const [image, thumb] = line.split("\t")
        root.thumbs = Object.assign({}, root.thumbs, { [image]: thumb })
      }
    }
  }

  Process {
    running: Config.customWallpaperScript.trim() === ""
    command: ["sh", "-c", "PATH=$PATH:$HOME/.local/share/cargo/bin; for p in awww matugen; do command -v $p >/dev/null || echo $p; done"]
    stdout: StdioCollector {
      onStreamFinished: root.problem = text.trim() === "" ? "" : "Falta instalar " + text.trim().split("\n").join(" y ")
    }
  }

  // a notch of the wheel is one wallpaper; touchpads add up small amounts
  WheelHandler {
    property real pending: 0
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    orientation: Qt.Vertical
    onWheel: (event) => {
      pending += Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y) ? event.angleDelta.x : event.angleDelta.y
      const steps = Math.trunc(pending / 120)
      if (steps !== 0) { pending -= steps * 120; root.step(-steps) }
    }
  }

  MouseArea { anchors.fill: parent } // between cards a click does nothing: below is the pill

  Item {
    id: row
    width: parent.width
    height: root.cardHeight
    y: 16

    Repeater {
      model: files

      Item {
        id: card
        required property int index
        required property string filePath
        required property string fileName

        // how far from the middle, going round the short way
        readonly property real away: {
          const d = ((index - root.position) % root.count + root.count) % root.count
          return d > root.count / 2 ? d - root.count : d
        }
        readonly property real near: 1 - Math.min(1, Math.abs(away)) // 1 in the middle
        readonly property real size: root.sideScale + (1 - root.sideScale) * near
        readonly property bool inUse: filePath === root.current

        // the first neighbor clears the big one, the rest are evenly spaced
        readonly property real sideStep: root.cardWidth * root.sideScale + root.gap
        readonly property real firstStep: root.cardWidth * (1 + root.sideScale) / 2 + root.gap
        readonly property real shift: Math.sign(away) * (Math.min(1, Math.abs(away)) * firstStep + Math.max(0, Math.abs(away) - 1) * sideStep)

        // they come out of the middle one after another
        property real entry: Config.wsAnimation ? 0 : 1
        SequentialAnimation {
          running: root.placed && Config.wsAnimation
          PauseAnimation { duration: 90 + Math.min(3, Math.abs(card.away)) * 60 }
          NumberAnimation { target: card; property: "entry"; to: 1; duration: 260; easing.type: Easing.OutCubic }
        }

        width: root.cardWidth
        height: root.cardHeight
        x: (row.width - width) / 2 + shift * (0.55 + 0.45 * entry)
        z: near
        scale: size * (0.8 + 0.2 * entry) * (area.pressed ? 0.97 : 1)
        opacity: entry * (0.65 + 0.35 * near + (area.containsMouse ? 0.25 * (1 - near) : 0))
        visible: Math.abs(shift) < (row.width + width) / 2
        Behavior on scale { enabled: area.pressed; NumberAnimation { duration: 90 } }

        ClippingRectangle {
          anchors.fill: parent
          radius: 18
          color: Theme.bg3
          Image {
            anchors.fill: parent
            source: root.thumbs[card.filePath] ? "file://" + root.thumbs[card.filePath].split("/").map(encodeURIComponent).join("/") : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            mipmap: true
            sourceSize.width: 800
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
          }
        }

        // the ring marks the one Enter would put
        Rectangle {
          anchors { fill: parent; margins: -4 }
          radius: 22
          color: "transparent"
          border { width: 2; color: Theme.accent }
          opacity: Math.max(0, card.near * 2 - 1)
        }

        // the one in use
        Rectangle {
          anchors { right: parent.right; top: parent.top; margins: 10 }
          width: 24
          height: 24
          radius: 12
          color: Theme.accent
          scale: card.inUse ? 1 : 0
          Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
          Text {
            anchors.centerIn: parent
            text: String.fromCodePoint(0xea5e) // check
            color: Theme.wsActiveFg
            font { family: Theme.iconFontFamily; pixelSize: 15 }
          }
        }

        MouseArea {
          id: area
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          // the ones at the sides come to the middle; the middle one is put
          onClicked: {
            const d = Math.round(card.away)
            if (d === 0) root.apply(card.filePath)
            else root.step(d)
          }
        }
      }
    }
  }

  // the row fades into the panel at both ends
  component Edge: Rectangle {
    width: 70
    // as tall as the small ones, so it stays clear of the panel's round corners
    height: root.cardHeight * root.sideScale + 4
    y: row.y + (row.height - height) / 2
    z: 2
  }
  Edge {
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: Theme.bg }
      GradientStop { position: 1; color: Qt.alpha(Theme.bg, 0) }
    }
  }
  Edge {
    anchors.right: parent.right
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: Qt.alpha(Theme.bg, 0) }
      GradientStop { position: 1; color: Theme.bg }
    }
  }

  Column {
    anchors { horizontalCenter: parent.horizontalCenter; top: row.bottom; topMargin: 14 }
    width: parent.width - 60
    spacing: 3
    Text {
      width: parent.width
      horizontalAlignment: Text.AlignHCenter
      text: root.count > 0 ? root.prettyName(files.get(root.index, "fileName") || "") : "No hay fondos en " + Config.wallpapersDir
      textFormat: Text.PlainText
      elide: Text.ElideRight
      color: Theme.fg
      font { family: Theme.fontFamily; pixelSize: 12; weight: 700 }
    }
    Text {
      width: parent.width
      horizontalAlignment: Text.AlignHCenter
      text: root.problem !== "" ? root.problem
          : root.count === 0 ? ""
          : (files.get(root.index, "filePath") === root.current ? "En uso" : "Enter para ponerlo") + "  ·  " + (root.index + 1) + " de " + root.count
      color: root.problem !== "" ? Theme.warning : Theme.fg4
      font { family: Theme.fontFamily; pixelSize: 9 }
    }
  }
}
