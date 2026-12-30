import QtQuick

// OSD that drips out of the main pill like a liquid: a drop swells at the pill's bottom
// edge, stretches a neck, snaps off and spreads into its own small pill. When it's done
// it gathers into a drop again and the pill drinks it back.
//
// If the bar has an icon for it, the drop forms right under that icon, carries it away to
// the middle, and brings it back to its place at the end.
//
// The fused outline is drawn by share/shaders/liquid.frag, on top of the main pill but
// leaving its inside untouched. The main pill has to follow `pull` so both of them move.
//
// The main pill is scaled by hand (box.dpi) and this one isn't: every size here is
// already in screen pixels, and only the content is scaled.
Item {
  id: root

  default property alias content: contentHolder.data

  property bool shown: false
  // the surface it comes out of, centered in this item. Live while it animates
  property real sourceBottom: 0
  property real sourceWidth: 0
  property real sourceHeight: 0
  property real sourceRadius: 0
  property real leftPull: 0  // the mic drop stretches the pill to the left (MicDrop.pull)
  property real rightPull: 0 // and the media one to the right
  property real unit: 1 // box.dpi
  property color surface: Theme.bg
  property bool shadow: true

  // resting shape, before scaling
  property real restWidth: 200
  property real restHeight: 34
  property real restGap: 10
  property real blobSize: 27 // diameter of the loose drop

  // multiplies every duration: lower = faster, keeps the rhythm of the motion
  property real tempo: 0.36 / Config.animationSpeed

  // icon carried by the drop. findIcon returns the bar's icon item, or null if there is
  // none in sight; it's a function because it has to be read right when the OSD starts
  property var findIcon: () => null
  property string iconText: ""
  property string iconFont: Theme.iconFontFamily
  property color iconColor: Theme.fg
  // what the bar shows in its place, if it's another icon: one turns into the other on the way
  property string homeText: ""
  property color homeColor: Theme.fg
  property bool iconShown: false // whether the current OSD uses this icon
  property real iconOffset: 0    // resting place, from the center of the content
  property real iconSize: 15

  property bool carrying: false  // the bar has to hide its own icon meanwhile
  property real originX: 0       // where the drop comes out, from the center
  property real originY: 0       // height of the bar's icon over the tucked drop's center
  property real originScale: 1

  function locate() {
    const item = findIcon()
    if (!item) return false
    const p = item.mapToItem(root, item.width / 2, item.height / 2)
    originX = p.x - width / 2
    originY = p.y - (sourceBottom - blobSize * unit / 2)
    originScale = item.font.pixelSize / iconSize
    return true
  }

  // animated state
  property real travel: 0 // 0 = inside the pill, 1 = resting below it
  property real glide: 0  // 0 = under the bar's icon, 1 = centered
  property real spread: 0 // 0 = round drop, 1 = full pill
  property real bond: 0   // how much both surfaces stick together
  property real pull: 0   // how far the main pill gives way, unscaled px (+ = down)

  readonly property bool busy: enterAnim.running || settleAnim.running || exitAnim.running

  visible: shown || busy

  onShownChanged: {
    enterAnim.stop(); settleAnim.stop(); exitAnim.stop()
    if (shown && travel < 0.05) {
      carrying = locate()
      if (!carrying) originX = originY = 0
    } else if (!shown && carrying && !locate()) {
      carrying = false // the bar is showing something else now: go back to its middle
      if (glide > 0.95) originX = originY = 0
    }
    if (!shown) exitAnim.start()
    else if (travel > 0.8 && bond < 0.3) settleAnim.start() // caught on its way back, still loose
    else enterAnim.start()
  }

  SequentialAnimation {
    id: enterAnim
    // swell and stretch: the pill is dragged down by the weight of the drop
    ParallelAnimation {
      NumberAnimation { target: root; property: "bond"; to: 1; duration: 90 * root.tempo; easing.type: Easing.OutQuad }
      NumberAnimation { target: root; property: "spread"; to: 0; duration: 120 * root.tempo }
      NumberAnimation { target: root; property: "glide"; to: 0; duration: 120 * root.tempo }
      NumberAnimation { target: root; property: "travel"; to: 1.22; duration: 400 * root.tempo; easing.type: Easing.InOutSine }
      NumberAnimation { target: root; property: "pull"; to: 4; duration: 340 * root.tempo; easing.type: Easing.InOutSine }
    }
    // the neck snaps: the pill springs back while the drop spreads out
    ParallelAnimation {
      NumberAnimation { target: root; property: "bond"; to: 0; duration: 170 * root.tempo; easing.type: Easing.OutQuad }
      NumberAnimation { target: root; property: "travel"; to: 1; duration: 380 * root.tempo; easing.type: Easing.OutBack; easing.overshoot: 2 }
      NumberAnimation { target: root; property: "pull"; to: 0; duration: 620 * root.tempo; easing.type: Easing.OutElastic; easing.amplitude: 1; easing.period: 0.45 }
      SequentialAnimation {
        PauseAnimation { duration: 60 * root.tempo }
        NumberAnimation { target: root; property: "glide"; to: 1; duration: 340 * root.tempo; easing.type: Easing.InOutCubic }
      }
      SequentialAnimation {
        PauseAnimation { duration: 210 * root.tempo }
        NumberAnimation { target: root; property: "spread"; to: 1; duration: 360 * root.tempo; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
      }
    }
  }

  ParallelAnimation {
    id: settleAnim
    NumberAnimation { target: root; property: "bond"; to: 0; duration: 80 * root.tempo }
    NumberAnimation { target: root; property: "pull"; to: 0; duration: 200 * root.tempo; easing.type: Easing.OutCubic }
    NumberAnimation { target: root; property: "travel"; to: 1; duration: 200 * root.tempo; easing.type: Easing.OutCubic }
    NumberAnimation { target: root; property: "glide"; to: 1; duration: 240 * root.tempo; easing.type: Easing.OutCubic }
    NumberAnimation { target: root; property: "spread"; to: 1; duration: 240 * root.tempo; easing.type: Easing.OutCubic }
  }

  SequentialAnimation {
    id: exitAnim
    // gathers into a drop, falling back a little to take a run-up
    ParallelAnimation {
      NumberAnimation { target: root; property: "spread"; to: 0; duration: 230 * root.tempo; easing.type: Easing.InOutCubic }
      NumberAnimation { target: root; property: "travel"; to: 1.12; duration: 230 * root.tempo; easing.type: Easing.OutSine }
      SequentialAnimation {
        PauseAnimation { duration: 90 * root.tempo }
        NumberAnimation { target: root; property: "glide"; to: 0; duration: 300 * root.tempo; easing.type: Easing.InOutCubic }
      }
    }
    // the pill reaches for it, they touch, and it's swallowed
    ParallelAnimation {
      NumberAnimation { target: root; property: "bond"; to: 1; duration: 190 * root.tempo; easing.type: Easing.InOutSine }
      NumberAnimation { target: root; property: "travel"; to: 0; duration: 340 * root.tempo; easing.type: Easing.InOutSine }
      SequentialAnimation {
        NumberAnimation { target: root; property: "pull"; to: 4; duration: 150 * root.tempo; easing.type: Easing.OutSine }
        NumberAnimation { target: root; property: "pull"; to: -1.5; duration: 190 * root.tempo; easing.type: Easing.InOutSine }
      }
    }
    ScriptAction { script: root.carrying = false } // back in its slot: the bar draws it again
    ParallelAnimation {
      NumberAnimation { target: root; property: "bond"; to: 0; duration: 120 * root.tempo }
      NumberAnimation { target: root; property: "pull"; to: 0; duration: 420 * root.tempo; easing.type: Easing.OutElastic; easing.amplitude: 1; easing.period: 0.5 }
    }
  }

  // drop geometry
  readonly property real stretch: bond * Math.max(0, Math.min(1, travel)) // longer while it hangs
  readonly property real rush: 4 * glide * (1 - glide) * Math.min(1, Math.abs(originX) / (60 * unit)) // flattens sideways on the move
  readonly property real dropX: width / 2 + originX * (1 - glide)
  readonly property real blobW: blobSize * unit * (1 - 0.1 * stretch + 0.35 * rush)
  readonly property real blobH: blobSize * unit * (1 + 0.22 * stretch - 0.12 * rush)
  readonly property real dropW: blobW + (restWidth * unit - blobW) * spread
  readonly property real dropH: blobH + (restHeight * unit - blobH) * spread
  readonly property real dropY: sourceBottom - blobSize * unit + (blobSize + restGap) * unit * travel

  ShaderEffect {
    id: liquid
    // only the strip around both shapes, not the whole window
    width: Math.ceil(Math.max(root.sourceWidth, root.restWidth * root.unit * 1.15) + 60 * root.unit)
    height: Math.ceil(root.sourceHeight + (root.restHeight + root.restGap + 50) * root.unit)
    x: Math.round((root.width - width) / 2)
    y: Math.floor(root.sourceBottom - root.sourceHeight)
    blending: true

    readonly property real pullPx: root.pull * root.unit
    readonly property real leftPx: root.leftPull * root.unit
    readonly property real rightPx: root.rightPull * root.unit
    readonly property real midX: root.width / 2 - x
    property vector2d size: Qt.vector2d(width, height)
    property vector4d source: Qt.vector4d(midX + (rightPx - leftPx) / 2,
      root.sourceBottom - y - root.sourceHeight / 2 + pullPx / 2,
      root.sourceWidth / 2 - pullPx * 0.75 + (leftPx + rightPx) / 2,
      root.sourceHeight / 2 + pullPx / 2)
    property vector4d drop: Qt.vector4d(root.dropX - x, root.dropY - y + root.dropH / 2, root.dropW / 2, root.dropH / 2)
    property real sourceR: root.sourceRadius
    property real dropR: root.dropH / 2
    property real bond: 46 * root.unit * root.bond
    property real unit: root.unit
    property real rim: root.shadow ? root.unit : 0
    property real shadow: root.shadow ? Math.max(0, Math.min(1, root.spread)) : 0
    property color surface: root.surface
    property color edge: root.shadow ? Qt.alpha(Theme.fg, 0.12) : "transparent"
    fragmentShader: Qt.resolvedUrl("share/shaders/liquid.frag.qsb")
  }

  Item {
    id: contentHolder
    width: root.restWidth
    height: root.restHeight
    x: root.dropX - width / 2
    y: root.dropY + root.dropH / 2 - height / 2
    scale: root.unit * (0.75 + 0.25 * Math.max(0, Math.min(1, root.spread)))
    // shows up once the drop is wide enough to hold it
    opacity: Math.max(0, Math.min(1, (root.spread - 0.75) / 0.25))
  }

  Text {
    id: flyingIcon
    readonly property real landed: Math.max(0, Math.min(1, root.spread / 0.8)) // there before the bar shows up
    readonly property real inSlot: 1 - Math.max(0, Math.min(1, root.travel))
    visible: root.iconShown && opacity > 0
    opacity: root.carrying ? 1 : contentHolder.opacity
    // 0 = the bar's icon, 1 = the OSD's
    readonly property real turned: !root.carrying || root.homeText === "" || root.homeText === root.iconText
      ? 1 : Math.max(0, Math.min(1, root.glide))
    text: root.iconText
    color: Qt.alpha(root.iconColor, root.iconColor.a * turned)
    font { family: root.iconFont; pixelSize: root.iconSize * root.unit }
    x: root.dropX + root.iconOffset * contentHolder.scale * landed - width / 2
    y: root.dropY + root.dropH / 2 + root.originY * inSlot - height / 2
    scale: root.originScale + (1 - root.originScale) * (1 - inSlot)

    Text {
      anchors.centerIn: parent
      visible: flyingIcon.turned < 1
      opacity: 1 - flyingIcon.turned
      text: root.homeText
      color: root.homeColor
      font: flyingIcon.font
    }
  }
}
