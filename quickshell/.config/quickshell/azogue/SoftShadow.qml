import QtQuick
import QtQuick.Effects

// Floating look for a surface: fill its parent's footprint with this and put it
// right below the surface. Two layers, both pushed down so they show under it:
// a tight one that marks the edge, and a wide one that lifts it off the background.
Item {
  id: root

  property real radius: 0
  property real unit: 1 // pass the scale of the surface when it's scaled by hand

  component Layer: Rectangle {
    property real drop: 0
    property real blurSize: 0
    anchors.fill: parent
    anchors.topMargin: drop
    anchors.bottomMargin: -drop
    radius: root.radius

    layer.enabled: root.visible
    layer.smooth: true
    layer.mipmap: true
    layer.effect: MultiEffect {
      blurEnabled: true
      blur: 1.0
      blurMax: blurSize
      blurMultiplier: 1.6
    }
  }

  Layer {
    drop: 8 * root.unit
    blurSize: 26
    color: Theme.shadowPill
  }

  Layer {
    drop: 2 * root.unit
    blurSize: 10
    color: Theme.shadowContact
  }
}
