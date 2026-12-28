import QtQuick

// What's playing: a drop that comes out of the right end of the main pill and stays beside
// it as a small pill (previous, pause, next and the title) while something plays. The main
// pill makes room for it by `extent`, so both stay centered together (see shell.qml).
//
// Mirror of MicDrop.qml, same liquid and conventions: sizes are screen pixels, `unit` is
// box.dpi.
Item {
  id: root

  property bool playing: false
  property bool hasPlayer: false
  property string title: ""
  property bool canPrev: true
  property bool canNext: true
  property bool seeks: false // the side buttons move 10 s instead of changing song
  signal prevRequested()
  signal toggleRequested()
  signal nextRequested()
  signal titleClicked()
  property bool held: false // its panel is out (MediaPanel.qml): stays until it comes back
  onHeldChanged: hold()

  property int lingerTime: 5000 // stays this long once paused, to be able to resume from it
  property real sourceRight: 0  // right edge of the main pill, live while it animates
  property real sourceHeight: 0
  property real sourceRadius: 0
  property real sourceTop: 0
  property real barHeight: 28   // height of the pill when it's just the bar, unscaled
  property real unit: 1
  property color surface: Theme.bg
  property bool shadow: true

  property real tempo: 0.36 / Config.animationSpeed     // multiplies every duration, see OsdDrop.qml
  property real restGap: 8
  property real maxTitle: 150

  // animated state, like MicDrop's
  property real travel: 0
  property real spread: 0
  property real bond: 0
  property real pull: 0 // how far the pill stretches to the right, unscaled px

  property bool out: false
  visible: out

  // set and cleared by hand: it has to outlive `playing` without a gap in between
  property bool active: false
  function hold() {
    if (playing) { lingerTimer.stop(); active = true }
    else if (active) lingerTimer.restart()
  }
  onPlayingChanged: hold()
  onHasPlayerChanged: hold()
  Component.onCompleted: hold()
  onActiveChanged: active ? enter() : leave()

  // keeps the last title while it's swallowed
  property string shownTitle: ""
  onTitleChanged: if (title !== "") shownTitle = title

  Timer {
    id: lingerTimer
    // the player itself is gone: nothing to resume, just long enough for a change of song
    interval: root.hasPlayer ? root.lingerTime : 700
    onTriggered: if (!root.held && (!hover.hovered || !root.hasPlayer)) root.active = false
  }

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
  Behavior on contentW { NumberAnimation { duration: 160; easing.type: Easing.InOutCubic } } // another song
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

  component Control: Item {
    id: control
    property string icon
    property bool usable: true
    signal clicked()
    width: 21
    height: 21
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined

    Rectangle {
      anchors.fill: parent
      radius: height / 2
      color: Theme.fg
      opacity: !control.usable ? 0 : area.pressed ? 0.22 : area.containsMouse ? 0.12 : 0
      Behavior on opacity { NumberAnimation { duration: 120 } }
    }
    Text {
      anchors.centerIn: parent
      text: control.icon
      color: Theme.fg
      opacity: control.usable ? 1 : 0.35
      font { family: Theme.iconFontFamily; pixelSize: 14 }
    }
    MouseArea {
      id: area
      anchors.fill: parent
      hoverEnabled: true
      enabled: control.usable
      cursorShape: Qt.PointingHandCursor
      onClicked: control.clicked()
    }
  }

  // uncovered from the left as the drop grows
  Item {
    x: root.dropLeft
    y: root.centerY - root.dropH / 2
    width: root.dropW
    height: root.dropH
    clip: true

    HoverHandler {
      id: hover
      // paused with the cursor on it: some more time after it leaves
      onHoveredChanged: if (!hovered) root.hold()
    }

    Row {
      id: content
      anchors.verticalCenter: parent.verticalCenter
      transformOrigin: Item.Left
      scale: root.unit
      leftPadding: 7
      rightPadding: 13
      spacing: 2
      opacity: Math.max(0, Math.min(1, (root.spread - 0.25) / 0.6))

      Control { icon: String.fromCodePoint(root.seeks ? 0xfaba : 0xed48); usable: root.canPrev || root.seeks; onClicked: root.prevRequested() }
      Control { icon: String.fromCodePoint(root.playing ? 0xed45 : 0xed46); onClicked: root.toggleRequested() }
      Control { icon: String.fromCodePoint(root.seeks ? 0xfac2 : 0xed49); usable: root.canNext || root.seeks; onClicked: root.nextRequested() }
      Item { width: 3; height: 1 }
      Text {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, root.maxTitle)
        text: root.shownTitle !== "" ? root.shownTitle : "Reproduciendo"
        textFormat: Text.PlainText
        elide: Text.ElideRight
        maximumLineCount: 1
        color: Theme.fg
        opacity: root.playing ? 1 : 0.6
        Behavior on opacity { NumberAnimation { duration: 150 } }
        font { family: Theme.fontFamily; pixelSize: 12; weight: 600 }

        Rectangle {
          z: -1
          anchors { fill: parent; leftMargin: -5; rightMargin: -8; topMargin: -3; bottomMargin: -3 }
          radius: height / 2
          color: Theme.fg
          opacity: titleArea.pressed ? 0.2 : titleArea.containsMouse || root.held ? 0.1 : 0
          Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        MouseArea {
          id: titleArea
          anchors { fill: parent; leftMargin: -5; rightMargin: -13; topMargin: -6; bottomMargin: -6 }
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.titleClicked()
        }
      }
    }
  }
}
