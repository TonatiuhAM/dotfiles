import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// The workspaces. The one in use is marked by a blob that flows from number to number, and the
// pill (shell.qml, wsTug) and the desktop (hypr/modules/animations.lua) move along with it.
Item {
  id: root
  Layout.fillWidth: false
  implicitWidth: wsRow.implicitWidth
  implicitHeight: wsRow.implicitHeight

  // only the workspaces with something in them, and the one being used (hyprland drops the
  // empty ones when you leave them). The rest shrink away, and the bar with them
  readonly property var shownIds: {
    const ids = Hyprland.workspaces.values.map(w => w.id)
    const focused = Hyprland.focusedWorkspace
    return focused ? ids.concat([focused.id]) : ids
  }

  RowLayout {
    id: wsRow
    spacing: 4 * Config.paddingScale

    Repeater {
      id: numbers
      // they may be built after the rest of the bar
      property int built: 0
      onItemAdded: built++
      onItemRemoved: built++
      // the ones with a shortcut are always there, hidden: changing the model rebuilds them all,
      // without animation
      model: Math.max(10, Hyprland.workspaces.values.reduce((max, w) => Math.max(max, w.id), 0))

      delegate: Rectangle {
        id: wsButton

        required property int index
        readonly property int wsId: index + 1
        readonly property string label: wsId
        readonly property string labelFont: Theme.fontFamily
        property var ws: Hyprland.workspaces.values.find(w => w.id === wsId)

        // square pill showing only the workspace number
        property real presence: root.shownIds.includes(wsId) ? 1 : 0
        Behavior on presence { NumberAnimation { duration: 160; easing.type: Easing.InOutCubic } }
        visible: presence > 0
        opacity: presence
        Layout.preferredWidth: 17.5 * Config.pillScale * presence
        Layout.preferredHeight: 17.5 * Config.pillScale
        Layout.rightMargin: -wsRow.spacing * (1 - presence) // takes its gap along
        radius: 8 * Config.pillScale
        color: ws ? Theme.wsInactiveBg : Theme.transparent // the blob marks the active one

        Behavior on color { ColorAnimation { duration: 120 } }

        Text {
          anchors.centerIn: parent
          text: wsButton.label
          scale: wsButton.presence
          color: Theme.wsInactiveFg
          font {
            family: Theme.fontFamily
            pixelSize: 12 * Config.pillScale
            weight: 700
          }
        }

        // clickable text buttons
        MouseArea {
          anchors.fill: parent
          onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + (wsButton.wsId + "})"))
          cursorShape: Qt.PointingHandCursor
        }
      }
    }

    // special workspaces (scratchpads like special:M) go after the numbered ones,
    // only while they hold windows (hyprland drops empty workspaces)
    Repeater {
      id: specials
      property int built: 0
      onItemAdded: built++
      onItemRemoved: built++
      // only the ones that change are rebuilt
      model: ScriptModel { values: Hyprland.workspaces.values.filter(w => w.name.startsWith("special:")) }

      delegate: Rectangle {
        id: specialButton

        required property var modelData
        readonly property string shortName: modelData.name.slice("special:".length)
        // M is the minimized-apps scratchpad, others show their first letter
        readonly property string label: shortName === "M" ? String.fromCodePoint(0xf05b0) // nf-md-window_minimize
          : shortName.charAt(0).toUpperCase()
        readonly property string labelFont: shortName === "M" ? Theme.nerdFontFamily : Theme.fontFamily
        readonly property real presence: 1

        Layout.preferredWidth: 17.5 * Config.pillScale
        Layout.preferredHeight: Layout.preferredWidth
        radius: 8 * Config.pillScale
        color: Theme.wsInactiveBg

        Text {
          anchors.centerIn: parent
          text: specialButton.label
          color: Theme.wsInactiveFg
          font {
            family: specialButton.labelFont
            pixelSize: 12 * Config.pillScale
            weight: 700
          }
        }

        MouseArea {
          anchors.fill: parent
          onClicked: Hyprland.dispatch("hl.dsp.workspace.toggle_special(\"" + specialButton.shortName + "\")")
          cursorShape: Qt.PointingHandCursor
        }
      }
    }
  }

  // --- the blob ---
  // it goes to the number in use, or to the special workspace while one is open over it
  readonly property int activeId: Hyprland.focusedWorkspace?.id ?? 0
  property Item target: null
  onActiveIdChanged: aim()
  onOpenSpecialChanged: aim()
  Connections { target: numbers; function onBuiltChanged() { root.aim() } }
  Connections { target: specials; function onBuiltChanged() { root.aim() } }

  function aim() {
    let next = null
    for (let i = 0; i < specials.count && openSpecial !== "" && !next; i++) {
      const button = specials.itemAt(i)
      if (button && button.modelData.name === openSpecial) next = button
    }
    if (!next && activeId > 0 && activeId <= numbers.count) next = numbers.itemAt(activeId - 1)
    if (!next || next === target) return
    // from wherever it is, so that several changes in a row are a single movement
    const left = seenLeft, right = seenRight, first = right <= left
    flowAnim.stop()
    flow = first ? 1 : 0
    fromLeft = left
    fromRight = right
    target = next
    if (!first) flowAnim.start()
  }

  property real fromLeft: 0
  property real fromRight: 0
  property real flow: 1 // 0 = where it was, 1 = on the active number
  readonly property real toLeft: target ? target.x : fromLeft
  readonly property real toRight: target ? target.x + target.width : fromRight
  // the front leaves first and goes slightly too far; the back lets go later
  readonly property real front: 1 + 2.2 * Math.pow(Math.min(1, flow * 1.35) - 1, 3) + 1.2 * Math.pow(Math.min(1, flow * 1.35) - 1, 2)
  readonly property real back: Math.pow(flow, 2) * (3 - 2 * flow)
  readonly property bool forward: toLeft >= fromLeft
  readonly property real blobLeft: fromLeft + (toLeft - fromLeft) * (forward ? back : front)
  readonly property real blobRight: fromRight + (toRight - fromRight) * (forward ? front : back)

  // what is on screen, remembered in case its number disappears
  property real seenLeft: 0
  property real seenRight: 0
  onBlobLeftChanged: if (target) seenLeft = blobLeft
  onBlobRightChanged: if (target) seenRight = blobRight

  NumberAnimation { id: flowAnim; target: root; property: "flow"; to: 1; duration: 300 / Config.animationSpeed }

  Rectangle {
    id: blob
    readonly property real full: 17.5 * Config.pillScale
    // the same matter: thinner the longer it gets
    readonly property real thin: Math.min(0.4, Math.max(0, width / full - 1) * 0.14)
    visible: root.target !== null
    x: root.blobLeft
    width: Math.max(0, root.blobRight - root.blobLeft)
    height: full * (1 - thin)
    anchors.verticalCenter: parent.verticalCenter
    radius: Math.min(8 * Config.pillScale, height / 2)
    color: Theme.wsActiveBg
    clip: true

    // the labels again, in the color they have on it: each one changes as it gets covered
    component Label: Text {
      property Item button
      visible: button !== null && button.visible
      x: button ? button.x + (button.width - width) / 2 - blob.x : 0
      y: (blob.height - height) / 2
      text: button ? button.label : ""
      scale: button ? button.presence : 0
      color: Theme.wsActiveFg
      font {
        family: button ? button.labelFont : Theme.fontFamily
        pixelSize: 12 * Config.pillScale
        weight: 700
      }
    }
    Repeater {
      model: numbers.count
      Label { required property int index; button: numbers.built > 0 ? numbers.itemAt(index) : null }
    }
    Repeater {
      model: specials.count
      Label { required property int index; button: specials.built > 0 ? specials.itemAt(index) : null }
    }
  }

  property string openSpecial: "" // name of the special shown right now, "" when none

  Connections {
    target: Hyprland
    // activespecial>>special:M,DP-2 when shown, >>,DP-2 when hidden
    function onRawEvent(event) {
      if (event.name === "activespecial")
        root.openSpecial = event.data.split(",")[0]
    }
  }

  // initial state, in case a special was already open when the shell started
  Process {
    running: true
    command: ["hyprctl", "monitors", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const mon = JSON.parse(this.text).find(m => m.focused)
          if (mon && mon.specialWorkspace) root.openSpecial = mon.specialWorkspace.name || ""
        } catch (e) {}
      }
    }
  }
}
