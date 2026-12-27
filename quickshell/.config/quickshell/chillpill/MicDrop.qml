import QtQuick

// Microphone in use or screen being shared: a drop that comes out of the left end of the main
// pill, spreads to tell so, and folds back into a round icon that stays there meanwhile.
// When it ends it spreads again to say so, and the pill drinks it back.
//
// Same liquid and conventions as OsdDrop.qml: sizes are screen pixels, `unit` is box.dpi.
Item {
  id: root

  property bool mic: false
  property bool screen: false
  readonly property bool active: mic || screen
  // the last one to change is what the text is about
  property bool aboutScreen: false
  onMicChanged: { aboutScreen = false; Qt.callLater(regrow) }
  onScreenChanged: { aboutScreen = true; Qt.callLater(regrow) }
  // one joins or leaves while the other goes on. The first and the last go through activeChanged
  function regrow() { if (active && wasActive && out && !enterAnim.running) grow(); wasActive = active }
  property bool wasActive: false
  // what's drawn: the ones in use, and the one that just ended while the text says so
  readonly property bool showMic: mic || (!aboutScreen && (!active || spread > 0.02))
  readonly property bool showScreen: screen || (aboutScreen && (!active || spread > 0.02))
  property real second: showMic && showScreen ? 1 : 0 // room for the second icon
  Behavior on second { NumberAnimation { duration: 220; easing.type: Easing.InOutCubic } }
  property real sourceLeft: 0   // left edge of the main pill, live while it animates
  property real sourceHeight: 0
  property real sourceRadius: 0
  property real sourceTop: 0
  property real barHeight: 28   // height of the pill when it's just the bar, unscaled
  property real unit: 1
  property color surface: Theme.bg
  property bool shadow: true

  property int labelTime: 2000  // how long the text stays before folding
  property real tempo: 0.55     // multiplies every duration, see OsdDrop.qml
  property real restGap: 8

  // animated state
  property real travel: 0 // 0 = inside the pill, 1 = resting beside it
  property real spread: 0 // 0 = only the icon, 1 = icon and text
  property real bond: 0   // how much both surfaces stick together
  property real pull: 0   // how far the pill stretches to the left, unscaled px

  property bool out: false
  visible: out

  onActiveChanged: {
    if (active) {
      const loose = out && travel > 0.8 && bond < 0.3
      exitAnim.stop()
      if (loose) { travel = 1; bond = 0; pull = 0; grow() }
      else if (!enterAnim.running) { foldTimer.stop(); spreadAnim.stop(); out = true; enterAnim.start() }
    } else if (out && !enterAnim.running) {
      grow() // still coming out? then it grows by itself, already saying it's off
    }
  }

  function grow() {
    spreadAnim.stop()
    spreadAnim.to = 1
    spreadAnim.start()
    foldTimer.restart()
  }

  Timer {
    id: foldTimer
    interval: root.labelTime
    onTriggered: {
      if (!root.active) { exitAnim.start(); return }
      spreadAnim.stop()
      spreadAnim.to = 0
      spreadAnim.start()
    }
  }

  NumberAnimation {
    id: spreadAnim
    target: root
    property: "spread"
    duration: 480 * root.tempo
    easing.type: Easing.InOutCubic
  }

  SequentialAnimation {
    id: enterAnim
    ParallelAnimation {
      NumberAnimation { target: root; property: "spread"; to: 0; duration: 120 * root.tempo }
      NumberAnimation { target: root; property: "bond"; to: 1; duration: 90 * root.tempo; easing.type: Easing.OutQuad }
      NumberAnimation { target: root; property: "travel"; to: 1.25; duration: 400 * root.tempo; easing.type: Easing.InOutSine }
      NumberAnimation { target: root; property: "pull"; to: 5; duration: 340 * root.tempo; easing.type: Easing.InOutSine }
    }
    ParallelAnimation {
      NumberAnimation { target: root; property: "bond"; to: 0; duration: 170 * root.tempo; easing.type: Easing.OutQuad }
      NumberAnimation { target: root; property: "travel"; to: 1; duration: 380 * root.tempo; easing.type: Easing.OutBack; easing.overshoot: 2 }
      NumberAnimation { target: root; property: "pull"; to: 0; duration: 620 * root.tempo; easing.type: Easing.OutElastic; easing.amplitude: 1; easing.period: 0.45 }
      SequentialAnimation {
        PauseAnimation { duration: 180 * root.tempo }
        ScriptAction { script: root.grow() }
      }
    }
  }

  SequentialAnimation {
    id: exitAnim
    ParallelAnimation {
      NumberAnimation { target: root; property: "spread"; to: 0; duration: 300 * root.tempo; easing.type: Easing.InOutCubic }
      NumberAnimation { target: root; property: "travel"; to: 1.15; duration: 300 * root.tempo; easing.type: Easing.InOutSine }
    }
    ParallelAnimation {
      NumberAnimation { target: root; property: "bond"; to: 1; duration: 190 * root.tempo; easing.type: Easing.InOutSine }
      NumberAnimation { target: root; property: "travel"; to: 0; duration: 340 * root.tempo; easing.type: Easing.InOutSine }
      SequentialAnimation {
        NumberAnimation { target: root; property: "pull"; to: 5; duration: 150 * root.tempo; easing.type: Easing.OutSine }
        NumberAnimation { target: root; property: "pull"; to: -2; duration: 190 * root.tempo; easing.type: Easing.InOutSine }
      }
    }
    ParallelAnimation {
      NumberAnimation { target: root; property: "bond"; to: 0; duration: 120 * root.tempo }
      NumberAnimation { target: root; property: "pull"; to: 0; duration: 420 * root.tempo; easing.type: Easing.OutElastic; easing.amplitude: 1; easing.period: 0.5 }
    }
    ScriptAction { script: root.out = false }
  }

  // drop geometry: round when folded, as tall as the bar. It grows to the left
  readonly property real settled: Math.max(0, Math.min(1, travel))
  readonly property real stretch: bond * settled
  readonly property real size: barHeight * unit * (0.8 + 0.2 * settled * (1 - bond))
  property real labelW: label.implicitWidth + 14 * unit
  Behavior on labelW { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } } // the two texts differ
  readonly property real dropH: size * (1 - 0.1 * stretch)
  readonly property real secondW: 21 * unit * second
  readonly property real dropW: size * (1 + 0.22 * stretch) + secondW + labelW * spread
  readonly property real dropRight: sourceLeft + size - (size + restGap * unit) * travel
  readonly property real dropLeft: dropRight - dropW
  readonly property real centerY: sourceTop + barHeight * unit / 2

  ShaderEffect {
    // from the drop to a bit inside the pill, enough to repaint its left end
    x: Math.floor(root.dropLeft - 30 * root.unit)
    y: Math.floor(root.sourceTop - 10 * root.unit)
    width: Math.ceil(root.sourceLeft + 90 * root.unit - x)
    height: Math.ceil(root.sourceHeight + 50 * root.unit)
    blending: true

    readonly property real pillLeft: root.sourceLeft - x - root.pull * root.unit
    property vector2d size: Qt.vector2d(width, height)
    // the pill goes on past the right side of this item, so that end is never drawn
    property vector4d source: Qt.vector4d(pillLeft + 1000, root.sourceTop - y + root.sourceHeight / 2, 1000, root.sourceHeight / 2)
    property vector4d drop: Qt.vector4d((root.dropLeft + root.dropRight) / 2 - x, root.centerY - y, root.dropW / 2, root.dropH / 2)
    property real sourceR: root.sourceRadius
    property real dropR: root.dropH / 2
    property real bond: 40 * root.unit * root.bond
    property real unit: root.unit
    property real rim: root.shadow ? root.unit : 0
    property real shadow: root.shadow ? root.settled * (1 - root.bond) : 0
    property color surface: root.surface
    property color edge: root.shadow ? Qt.alpha(Theme.fg, 0.12) : "transparent"
    fragmentShader: Qt.resolvedUrl("share/shaders/liquid.frag.qsb")
  }

  // the icon leads on the left and uncovers the text as the drop grows
  Item {
    x: root.dropLeft
    y: root.centerY - root.dropH / 2
    width: root.dropW
    height: root.dropH
    clip: true

    // middle of the first icon; the second goes to its right
    readonly property real iconX: (root.dropW - root.labelW * root.spread - root.secondW) / 2

    Text {
      x: parent.iconX - width / 2
      anchors.verticalCenter: parent.verticalCenter
      opacity: root.showMic ? Math.min(1, root.settled * 2.5) : 0
      text: String.fromCodePoint(root.mic ? 0xf036c : 0xf036d) // nf-md-microphone / -off
      color: root.mic ? Theme.ok : Theme.mutedFg
      font { family: Theme.nerdFontFamily; pixelSize: 15 * root.unit }
      Behavior on color { ColorAnimation { duration: 150 } }
      Behavior on opacity { enabled: root.active; NumberAnimation { duration: 150 } }
    }

    Text {
      x: parent.iconX + root.secondW - width / 2
      anchors.verticalCenter: parent.verticalCenter
      opacity: root.showScreen ? Math.min(1, root.settled * 2.5) : 0
      text: String.fromCodePoint(root.screen ? 0xed18 : 0xed17) // screen-share / -off
      color: root.screen ? Theme.ok : Theme.mutedFg
      font { family: Theme.iconFontFamily; pixelSize: 15 * root.unit }
      Behavior on color { ColorAnimation { duration: 150 } }
      Behavior on opacity { enabled: root.active; NumberAnimation { duration: 150 } }
    }

    Text {
      id: label
      x: root.size + root.secondW - 1 * root.unit
      anchors.verticalCenter: parent.verticalCenter
      opacity: Math.max(0, Math.min(1, (root.spread - 0.4) / 0.6))
      text: root.aboutScreen ? (root.screen ? "Compartiendo pantalla" : "Pantalla sin compartir")
          : root.mic ? "Micrófono activo" : "Micrófono desactivado"
      color: Theme.fg
      font { family: Theme.fontFamily; pixelSize: 10 * root.unit; weight: 600 }
    }
  }
}
