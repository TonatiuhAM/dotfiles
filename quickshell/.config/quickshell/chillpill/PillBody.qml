import QtQuick

// The substance of the main pill. The pill itself (box, in shell.qml) is see-through and
// only holds the contents; this draws its surface, edge and shadow right behind it.
//
// It is always one single mass. While `melt` goes from 0 (bar) to 1 (open panel), a belly
// swells under the bar, runs down and drags the rest of the bar along until both are the
// same shape. Backwards, the panel is sucked up into the bar. See share/shaders/mass.frag.
//
// Every size is in screen pixels (already scaled by `unit`, which is box.dpi).
Item {
  id: root

  property real melt: 0
  property real centerX: 0
  property real y0: 0         // top edge
  property real bodyWidth: 0  // live size of the pill
  property real bodyHeight: 0
  property real bodyRadius: 0
  property real barHeight: 35 // height of the pill when it's just the bar
  property real unit: 1
  property color surface: "black"
  property color edge: "white"
  property bool shadow: true

  function ramp(from, to) {
    const t = Math.max(0, Math.min(1, (melt - from) / (to - from)))
    return t * t * (3 - 2 * t)
  }

  // the bar thickens into the whole panel at the end, once the belly is as wide as it
  readonly property real barH: Math.min(bodyHeight, barHeight + (bodyHeight - barHeight) * ramp(0.5, 1))
  readonly property real bellyW: bodyWidth * (0.16 + 0.84 * ramp(0.05, 0.75))
  readonly property real bellyTop: Math.min(barHeight, bodyHeight) * 0.5
  readonly property real bellyH: Math.max(1, bodyHeight - bellyTop)

  ShaderEffect {
    id: fx
    readonly property real pad: Math.ceil(40 * root.unit)
    x: Math.floor(root.centerX - root.bodyWidth / 2) - pad
    y: Math.floor(root.y0) - pad
    width: Math.ceil(root.bodyWidth) + pad * 2 + 1
    height: Math.ceil(root.bodyHeight) + pad * 2 + 1
    blending: true

    property vector2d size: Qt.vector2d(width, height)
    property vector4d bar: Qt.vector4d(root.centerX - x, root.y0 - y + root.barH / 2, root.bodyWidth / 2, root.barH / 2)
    property vector4d belly: Qt.vector4d(root.centerX - x, root.y0 - y + root.bellyTop + root.bellyH / 2, root.bellyW / 2, root.bellyH / 2)
    property real barR: root.bodyRadius
    // round like a drop until it has to fit the panel
    property real bellyR: root.bodyRadius + (Math.min(root.bellyW, root.bellyH) / 2) * (1 - root.ramp(0.35, 0.95))
    property real bond: 80 * root.unit * 4 * root.melt * (1 - root.melt)
    property real unit: root.unit
    property real rim: root.shadow ? root.unit : 0
    property real shadow: root.shadow ? 1 : 0
    property color surface: root.surface
    property color edge: root.shadow ? root.edge : "transparent"
    fragmentShader: Qt.resolvedUrl("share/shaders/mass.frag.qsb")
  }
}
