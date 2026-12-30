import QtQuick

// A drop that comes out of the right end of the main pill (or of the drop that is already
// there) and stays beside it as a small pill while `active`. What it shows are its children,
// in a row. The main pill makes room for it by `extent`, so they all stay centered together
// (see shell.qml). MediaDrop.qml and TimerDrop.qml are made of this.
//
// Mirror of MicDrop.qml, same liquid and conventions: sizes are screen pixels, `unit` is
// box.dpi.
Item {
  id: root

  property bool active: false
  default property alias contents: content.data
  property alias leftPadding: content.leftPadding
  property alias rightPadding: content.rightPadding
  readonly property alias hovered: hover.hovered

  property real sourceRight: 0  // right edge of what it comes out of, live while it animates
  property real sourceHeight: 0
  property real sourceRadius: 0
  property real sourceTop: 0
  property real barHeight: 28   // height of the pill when it's just the bar, unscaled
  property real unit: 1
  property color surface: Theme.bg
  property bool shadow: true

  property real tempo: 0.36 / Config.animationSpeed     // multiplies every duration, see OsdDrop.qml
  property real restGap: 8

  // animated state, like MicDrop's
  property real travel: 0
  property real spread: 0
  property real bond: 0
  property real pull: 0 // how far the pill stretches to the right, unscaled px

  property bool out: false
  visible: out

  onActiveChanged: active ? enter() : leave()

  function enter() {
    if (enterAnim.running) return
    const loose = out && travel > 0.8 && bond < 0.3
    exitAnim.stop()
    out = true
    if (loose) { travel = 1; bond = 0; pull = 0; spreadAnim.start() }
    else enterAnim.start()
  }

  function leave() {
    if (!out) return
    enterAnim.stop()
    spreadAnim.stop()
    exitAnim.start()
  }

  NumberAnimation {
    id: spreadAnim
    target: root
    property: "spread"
    to: 1
    duration: 560 * root.tempo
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
        ScriptAction { script: spreadAnim.start() }
      }
    }
  }

  SequentialAnimation {
    id: exitAnim
    ParallelAnimation {
      NumberAnimation { target: root; property: "spread"; to: 0; duration: 420 * root.tempo; easing.type: Easing.InOutCubic }
      NumberAnimation { target: root; property: "travel"; to: 1.15; duration: 420 * root.tempo; easing.type: Easing.InOutSine }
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

  // drop geometry: round at first, as tall as the bar. It grows to the right
  readonly property real settled: Math.max(0, Math.min(1, travel))
  readonly property real stretch: bond * settled
  readonly property real size: barHeight * unit * (0.8 + 0.2 * settled * (1 - bond))
  property real contentW: content.implicitWidth * unit
  Behavior on contentW { NumberAnimation { duration: 160; easing.type: Easing.InOutCubic } }
  readonly property real dropH: size * (1 - 0.1 * stretch)
  readonly property real dropW: size * (1 + 0.22 * stretch) + Math.max(0, contentW - size) * spread
  readonly property real offset: (size + restGap * unit) * travel - size // of its left edge, from the pill
  readonly property real dropLeft: sourceRight + offset
  readonly property real dropRight: dropLeft + dropW
  readonly property real centerY: sourceTop + barHeight * unit / 2
  // room it takes beside the pill. Doesn't depend on where the pill is
  readonly property real extent: out ? Math.max(0, offset + dropW) : 0

  ShaderEffect {
    // from a bit inside the pill, enough to repaint its right end, to the drop
    x: Math.floor(root.sourceRight - 90 * root.unit)
    y: Math.floor(root.sourceTop - 10 * root.unit)
    width: Math.ceil(root.dropRight + 30 * root.unit - x)
    height: Math.ceil(root.sourceHeight + 50 * root.unit)
    blending: true

    readonly property real pillRight: root.sourceRight - x + root.pull * root.unit
    property vector2d size: Qt.vector2d(width, height)
    // the pill goes on past the left side of this item, so that end is never drawn
    property vector4d source: Qt.vector4d(pillRight - 1000, root.sourceTop - y + root.sourceHeight / 2, 1000, root.sourceHeight / 2)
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

  // uncovered from the left as the drop grows
  Item {
    x: root.dropLeft
    y: root.centerY - root.dropH / 2
    width: root.dropW
    height: root.dropH
    clip: true

    HoverHandler { id: hover }

    Row {
      id: content
      anchors.verticalCenter: parent.verticalCenter
      transformOrigin: Item.Left
      scale: root.unit
      leftPadding: 7
      rightPadding: 13
      spacing: 2
      opacity: Math.max(0, Math.min(1, (root.spread - 0.25) / 0.6))
    }
  }
}
