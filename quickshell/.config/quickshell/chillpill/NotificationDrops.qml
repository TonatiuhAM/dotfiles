import QtQuick

// Toasts under the pill: each one drips out of it (NotificationDrop.qml) and pushes down the
// ones that were there. This item is centered in the pill and keeps the pile in order.
Item {
  id: root

  required property var module // NotificationModule
  property real unit: 1
  property color surface: Theme.bg
  property bool shadow: true
  property int lifeTime: 5000

  // the surface they come out of, live (the bar, or the panel hanging from it)
  property real sourceBottom: 0
  property real sourceWidth: 0
  property real sourceHeight: 0
  property real sourceRadius: 0
  // room for something else that hangs right under the pill (the OSD), unscaled
  property real push: 0
  Behavior on push { NumberAnimation { duration: 160; easing.type: Easing.InOutCubic } }

  readonly property real gap: 8
  readonly property bool hovered: hoverCount > 0 // the time stops for all of them
  property int hoverCount: 0

  // the pill has to follow it, like OsdDrop.pull
  property Item puller: null
  readonly property real pull: puller ? puller.barPull : 0

  // area that takes clicks
  property real pileWidth: 0
  property real pileHeight: 0
  readonly property real pileTop: sourceBottom + (gap + push) * unit

  function relayout(): void {
    let y = 0, w = 0
    for (let i = 0; i < pile.count; i++) {
      const drop = pile.itemAt(i)
      if (!drop || drop.leaving) continue
      drop.offset = y
      y += drop.targetHeight + gap
      w = Math.max(w, drop.targetWidth)
    }
    pileWidth = w * unit
    pileHeight = Math.max(0, y - gap) * unit
  }

  // what absorbs a drop that leaves: the one above, or the pill
  function above(index): Item {
    for (let i = index - 1; i >= 0; i--) {
      const drop = pile.itemAt(i)
      if (drop && !drop.leaving) return drop
    }
    return null
  }

  Repeater {
    id: pile
    model: root.module.toasts
    onItemAdded: root.relayout()
    onItemRemoved: root.relayout()
    delegate: NotificationDrop {
      pile: root
      z: -index
    }
  }
}
