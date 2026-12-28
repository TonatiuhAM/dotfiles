import QtQuick

// The whole player (cover, progress, controls): a drop that falls from the music pill when its
// title is clicked, spreads into a panel under it, and is absorbed back. Same liquid and
// conventions as OsdDrop.qml and NotificationDrop.qml: screen pixels, `unit` is box.dpi.
Item {
  id: root

  property bool open: false
  property bool hasPlayer: false
  property bool blocked: false // another panel is open
  onBlockedChanged: if (blocked) open = false

  // the music pill, live
  property real sourceLeft: 0
  property real sourceWidth: 0
  property real sourceTop: 0
  property real sourceHeight: 0
  property real unit: 1
  property color surface: Theme.bg
  property bool shadow: true

  readonly property real panelWidth: 350
  readonly property real panelHeight: loader.item ? loader.item.cardHeight : 143
  readonly property real gap: 8
  readonly property real tempo: 0.37 / Config.animationSpeed // multiplies every duration

  // area that takes clicks
  readonly property real panelLeft: dropCenter - dropW / 2
  readonly property real panelTop: dropTop

  property bool out: false // some of it is outside the music pill
  visible: out

  // the player is gone, not just changing song
  onHasPlayerChanged: hasPlayer ? goneTimer.stop() : goneTimer.restart()
  Timer { id: goneTimer; interval: 900; onTriggered: root.open = false }

  onOpenChanged: {
    if (open) { exitAnim.stop(); out = true; enterAnim.restart() }
    else { enterAnim.stop(); exitAnim.restart() }
  }

  property real travel: 0 // 0 = inside the pill, 1 = in its place
  property real spread: 0 // 0 = drop, 1 = panel
  property real bond: 0

  SequentialAnimation {
    id: enterAnim
    ParallelAnimation {
      NumberAnimation { target: root; property: "bond"; to: 1; duration: 90 * root.tempo; easing.type: Easing.OutQuad }
      NumberAnimation { target: root; property: "travel"; to: 1.2; duration: 420 * root.tempo; easing.type: Easing.InOutSine }
    }
    ParallelAnimation {
      NumberAnimation { target: root; property: "bond"; to: 0; duration: 170 * root.tempo; easing.type: Easing.OutQuad }
      NumberAnimation { target: root; property: "travel"; to: 1; duration: 380 * root.tempo; easing.type: Easing.OutBack; easing.overshoot: 2 }
      SequentialAnimation {
        PauseAnimation { duration: 130 * root.tempo }
        NumberAnimation { target: root; property: "spread"; to: 1; duration: 560 * root.tempo; easing.type: Easing.OutBack; easing.overshoot: 0.6 }
      }
    }
  }

  SequentialAnimation {
    id: exitAnim
    ParallelAnimation {
      NumberAnimation { target: root; property: "spread"; to: 0; duration: 420 * root.tempo; easing.type: Easing.InOutCubic }
      NumberAnimation { target: root; property: "travel"; to: 1.1; duration: 420 * root.tempo; easing.type: Easing.OutSine }
    }
    ParallelAnimation {
      NumberAnimation { target: root; property: "bond"; to: 1; duration: 190 * root.tempo; easing.type: Easing.InOutSine }
      NumberAnimation { target: root; property: "travel"; to: 0; duration: 360 * root.tempo; easing.type: Easing.InOutSine }
    }
    NumberAnimation { target: root; property: "bond"; to: 0; duration: 120 * root.tempo }
    ScriptAction { script: root.out = false }
  }

  // --- geometry ---
  readonly property real blob: Math.min(27 * unit, sourceHeight)
  readonly property real stretch: bond * Math.max(0, Math.min(1, travel))
  readonly property real dropW: blob * (1 - 0.1 * stretch) + (panelWidth * unit - blob) * spread
  readonly property real dropH: blob * (1 + 0.22 * stretch) + (panelHeight * unit - blob) * spread
  readonly property real dropR: Math.min(dropH / 2, 24 * unit)
  readonly property real sourceBottom: sourceTop + sourceHeight
  readonly property real homeTop: sourceBottom - blob
  readonly property real dropTop: homeTop + (sourceBottom + gap * unit - homeTop) * travel
  readonly property real sourceCenter: sourceLeft + sourceWidth / 2
  readonly property real dropCenter: sourceCenter // always right under the pill

  ShaderEffect {
    x: Math.floor(Math.min(root.sourceLeft, root.dropCenter - root.dropW / 2) - 30 * root.unit)
    // only the lower half of the pill: they are about as tall, and it would bulge upwards too
    y: Math.round(root.sourceTop + root.sourceHeight / 2)
    width: Math.ceil(Math.max(root.sourceLeft + root.sourceWidth, root.dropCenter + root.dropW / 2) + 30 * root.unit - x)
    height: Math.ceil(Math.max(root.sourceBottom, root.dropTop + root.dropH) + 40 * root.unit - y)
    blending: true

    property vector2d size: Qt.vector2d(width, height)
    property vector4d source: Qt.vector4d(root.sourceCenter - x, root.sourceTop + root.sourceHeight / 2 - y, root.sourceWidth / 2, root.sourceHeight / 2)
    property vector4d drop: Qt.vector4d(root.dropCenter - x, root.dropTop + root.dropH / 2 - y, root.dropW / 2, root.dropH / 2)
    property real sourceR: root.sourceHeight / 2
    property real dropR: root.dropR
    property real bond: 46 * root.unit * root.bond
    property real unit: root.unit
    property real rim: root.shadow ? root.unit : 0
    property real shadow: root.shadow ? Math.max(0, Math.min(1, root.spread)) : 0
    property color surface: root.surface
    property color edge: root.shadow ? Qt.alpha(Theme.fg, 0.12) : "transparent"
    fragmentShader: Qt.resolvedUrl("share/shaders/liquid.frag.qsb")
  }

  // the panel at its final size, uncovered as the drop spreads
  Item {
    x: root.dropCenter - root.dropW / 2
    y: root.dropTop
    width: root.dropW
    height: root.dropH
    clip: true
    opacity: Math.max(0, Math.min(1, (root.spread - 0.55) / 0.35))

    MouseArea { anchors.fill: parent } // clicks stay here

    Item {
      x: (parent.width - width * scale) / 2
      width: root.panelWidth
      height: root.panelHeight
      scale: root.unit
      transformOrigin: Item.TopLeft
      Loader {
        id: loader
        anchors.fill: parent
        active: root.out
        sourceComponent: MediaPlayer {
          color: "transparent"
          border.width: 0
          backdrop: root.surface
          artSize: 72
          active: root.open
        }
      }
    }
  }
}
