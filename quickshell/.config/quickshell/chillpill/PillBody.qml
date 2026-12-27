import QtQuick

// The substance of the main pill. The pill itself (box, in shell.qml) is see-through and
// only holds the contents; this draws its surface, edge and shadow right behind it.
//
// While `melt` goes from 0 (just the bar) to 1 (open panel), a drop swells under the bar,
// falls, hangs from a neck until it breaks, and spreads into the panel. The bar stays above
// and only changes its width. Backwards, the bar drinks the drop. See share/shaders/mass.frag.
//
// Every size is in screen pixels (already scaled by `unit`, which is box.dpi).
Item {
  id: root

  property real melt: 0
  property real centerX: 0
  property real y0: 0         // top edge
  property real bodyWidth: 0  // live size of everything: bar, gap and panel
  property real bodyHeight: 0
  property real barHeight: 35
  property real barRadius: 20
  property real panelRadius: 0
  property real gap: 10       // between the bar and the open panel
  property real stretch: 0    // extra height of the bar while an OSD drop hangs from it
  property real sideLeft: 0   // extra width of the bar for the mic drop
  property real sideRight: 0  // and for the media one
  property real unit: 1
  property color surface: "black"
  property color edge: "white"
  property bool shadow: true

  function ramp(from, to) {
    const t = Math.max(0, Math.min(1, (melt - from) / (to - from)))
    return t * t * (3 - 2 * t)
  }

  readonly property real barH: barHeight + stretch * (1 - Math.min(1, melt * 4))
  // it falls a bit too far, stretching the neck, and comes back once it's loose
  readonly property real dropTop: barHeight * 0.4 + (barHeight * 0.6 + gap) * ramp(0.2, 0.6)
    + gap * 1.6 * ramp(0.3, 0.58) * (1 - ramp(0.62, 1))
  readonly property real dropH: Math.max(barHeight * (0.6 + 0.8 * ramp(0.2, 0.5)), bodyHeight - dropTop)
  // low panels too: a drop until it's loose, never a flat strip
  readonly property real dropW: Math.min(bodyWidth * (0.14 + 0.86 * ramp(0.1, 0.84)), dropH * (1.8 + 18 * ramp(0.45, 1)))

  ShaderEffect {
    id: fx
    readonly property real pad: Math.ceil(40 * root.unit)
    x: Math.floor(root.centerX - root.bodyWidth / 2 - root.sideLeft) - pad
    y: Math.floor(root.y0) - pad
    width: Math.ceil(root.bodyWidth + root.sideLeft + root.sideRight) + pad * 2 + 1
    height: Math.ceil(Math.max(root.barH, root.melt > 0 ? root.dropTop + root.dropH : 0)) + pad * 2 + 1
    blending: true

    property vector2d size: Qt.vector2d(width, height)
    property vector4d bar: Qt.vector4d(root.centerX + (root.sideRight - root.sideLeft) / 2 - x, root.y0 - y + root.barH / 2, (root.bodyWidth + root.sideLeft + root.sideRight) / 2, root.barH / 2)
    property vector4d belly: root.melt > 0
      ? Qt.vector4d(root.centerX - x, root.y0 - y + root.dropTop + root.dropH / 2, root.dropW / 2, root.dropH / 2)
      : bar
    property real barR: root.barRadius
    // round like a drop until it has to fit the panel
    property real bellyR: root.melt > 0
      ? root.panelRadius + Math.max(0, Math.min(root.dropW, root.dropH) / 2 - root.panelRadius) * (1 - root.ramp(0.52, 0.92))
      : root.barRadius
    // sticky while it hangs, 0 once the neck breaks
    property real bond: 70 * root.unit * root.ramp(0, 0.25) * (1 - root.ramp(0.42, 0.68))
    property real unit: root.unit
    property real rim: root.shadow ? root.unit : 0
    property real shadow: root.shadow ? 1 : 0
    property color surface: root.surface
    property color edge: root.shadow ? root.edge : "transparent"
    fragmentShader: Qt.resolvedUrl("share/shaders/mass.frag.qsb")
  }
}
