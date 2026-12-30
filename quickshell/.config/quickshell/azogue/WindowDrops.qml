import QtQuick

// Every window is born from the pill: a drop falls from it, flies to where the window goes and
// spreads into its shape while Hyprland fades the window in under it. Closing one is the same
// backwards. Hyprland tells where each window is (hypr/modules/azogue.lua) and its half of the
// timing is in hypr/modules/animations.lua: keep both in step.
//
// Same liquid and conventions as MediaPanel.qml: screen pixels, `unit` is box.dpi.
Item {
  id: root

  // the main pill, live
  property real sourceLeft: 0
  property real sourceRight: 0
  property real sourceTop: 0
  property real sourceHeight: 0
  property real sourceRadius: 0
  property real unit: 1
  property color surface: Theme.bg
  property real rounding: 10 // of the windows, as in hyprland.lua

  readonly property real tempo: 1 / Config.animationSpeed

  // several can be on their way at once; with all of them busy, the window just fades in
  function open(x, y, w, h) { play(x, y, w, h, true) }
  function close(x, y, w, h) { play(x, y, w, h, false) }
  function play(x, y, w, h, opening) {
    if (!enabled || w < 160 || h < 100) return // tooltips and the like
    if (x + w <= 0 || x >= width || y + h <= 0 || y >= height) return // a column out of view
    for (let i = 0; i < drops.count; i++) {
      const drop = drops.itemAt(i)
      if (drop.out) continue
      drop.target = Qt.rect(x, y, w, h)
      drop.play(opening)
      return
    }
  }

  Repeater {
    id: drops
    model: 3

    Item {
      id: item
      property rect target
      property bool out: false
      property real travel: 0 // 0 = inside the pill, 1 = hanging right under it
      property real spread: 0 // 0 = drop, 1 = the window
      property real bond: 0

      function play(opening) {
        out = true
        travel = opening ? 0 : 1
        spread = opening ? 0 : 1
        bond = 0
        if (opening) enterAnim.start()
        else exitAnim.start()
      }

      SequentialAnimation {
        id: enterAnim
        ParallelAnimation {
          NumberAnimation { target: item; property: "bond"; to: 1; duration: 50 * root.tempo; easing.type: Easing.OutQuad }
          NumberAnimation { target: item; property: "travel"; to: 1; duration: 110 * root.tempo; easing.type: Easing.OutSine }
        }
        ParallelAnimation {
          NumberAnimation { target: item; property: "bond"; to: 0; duration: 70 * root.tempo; easing.type: Easing.OutQuad }
          NumberAnimation { target: item; property: "spread"; to: 1; duration: 290 * root.tempo; easing.type: Easing.InOutQuad }
        }
        ScriptAction { script: item.out = false }
      }

      SequentialAnimation {
        id: exitAnim
        NumberAnimation { target: item; property: "spread"; to: 0; duration: 230 * root.tempo; easing.type: Easing.InOutQuad }
        ParallelAnimation {
          NumberAnimation { target: item; property: "bond"; to: 1; duration: 60 * root.tempo; easing.type: Easing.InOutSine }
          NumberAnimation { target: item; property: "travel"; to: 0; duration: 120 * root.tempo; easing.type: Easing.InOutSine }
        }
        NumberAnimation { target: item; property: "bond"; to: 0; duration: 80 * root.tempo }
        ScriptAction { script: item.out = false }
      }

      // --- geometry ---
      readonly property real blob: 26 * root.unit
      readonly property real sourceBottom: root.sourceTop + root.sourceHeight
      // leaves from the part of the pill that is closest to the window
      readonly property real homeX: Math.max(root.sourceLeft + blob * 1.4, Math.min(root.sourceRight - blob * 1.4, target.x + target.width / 2))
      readonly property real homeY: sourceBottom - blob / 2 + (blob + 5 * root.unit) * travel
      // it goes there first and opens up when it's about to arrive
      readonly property real going: 1 - Math.pow(1 - spread, 1.7)
      readonly property real opening: Math.pow(spread, 1.5)
      readonly property real centerX: homeX + (target.x + target.width / 2 - homeX) * going
      readonly property real centerY: homeY + (target.y + target.height / 2 - homeY) * going
      readonly property real dropW: blob + (target.width - blob) * opening
      readonly property real dropH: blob + (target.height - blob) * opening
      readonly property real dropR: Math.min(dropW, dropH) / 2 * (1 - opening) + root.rounding * opening

      ShaderEffect {
        visible: item.out
        // it thins out as it spreads, until only the window is left
        opacity: 1 - Math.max(0, Math.min(1, (item.spread - 0.6) / 0.4))
        // what the pill and the drop take, only the lower half of the pill
        x: Math.floor(Math.min(item.homeX - 60 * root.unit, item.centerX - item.dropW / 2 - 4))
        y: Math.round(root.sourceTop + root.sourceHeight / 2)
        width: Math.ceil(Math.max(item.homeX + 60 * root.unit, item.centerX + item.dropW / 2 + 4) - x)
        height: Math.ceil(Math.max(item.sourceBottom + 20 * root.unit, item.centerY + item.dropH / 2 + 4) - y)
        blending: true

        property vector2d size: Qt.vector2d(width, height)
        property vector4d source: Qt.vector4d((root.sourceLeft + root.sourceRight) / 2 - x, root.sourceTop + root.sourceHeight / 2 - y, (root.sourceRight - root.sourceLeft) / 2, root.sourceHeight / 2)
        property vector4d drop: Qt.vector4d(item.centerX - x, item.centerY - y, item.dropW / 2, item.dropH / 2)
        property real sourceR: root.sourceRadius
        property real dropR: item.dropR
        property real bond: 40 * root.unit * item.bond
        property real unit: root.unit
        property real rim: root.unit
        property real shadow: 0
        property color surface: root.surface
        property color edge: Qt.alpha(Theme.fg, 0.2)
        fragmentShader: Qt.resolvedUrl("share/shaders/liquid.frag.qsb")
      }
    }
  }
}
