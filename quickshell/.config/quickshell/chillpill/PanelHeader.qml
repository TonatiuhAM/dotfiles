import QtQuick

// Workspaces and clock while the pill is showing a panel (launcher, clipboard...). They
// travel from their place in the bar to the top corners of the panel, and back: the bar
// hides its own ones meanwhile, so they are never seen appearing or disappearing.
Item {
  id: root

  property bool open: false
  property real melt: 0           // 0 = bar, 1 = panel, see PillBody.qml
  property real barHeight: 0
  property real room: 0           // final width of the panel
  property real centerY: 16       // where they rest
  // the ones in the bar, null when the bar doesn't have that module
  property Item bar: null
  property Item barWorkspaces: null
  property Item barClock: null

  readonly property bool flying: open || melt > 0
  visible: flying

  // places in the bar, from its center (the bar is always centered in the pill)
  property real workspacesFrom: 0
  property real clockFrom: 0

  onOpenChanged: {
    if (barWorkspaces) workspacesFrom = barWorkspaces.mapToItem(bar, 0, 0).x - bar.width / 2
    if (barClock) clockFrom = barClock.mapToItem(bar, 0, 0).x - bar.width / 2
  }

  function mix(from, to) { return from + (to - from) * melt }
  readonly property real liveY: mix(barHeight / 2, centerY)

  Workspaces {
    id: workspaces
    compact: root.open
    // the pill narrows faster than they travel: never past its edge
    x: Math.max(12, root.mix(root.width / 2 + root.workspacesFrom, 18))
    y: root.liveY - height / 2
    opacity: root.barWorkspaces ? 1 : root.melt
  }

  Clock {
    id: time
    // without the date only when many workspaces leave no room for it
    showDate: !root.open || root.room - workspaces.implicitWidth > 180 * Config.pillScale
    x: Math.min(root.width - width - 12, root.mix(root.width / 2 + root.clockFrom, root.width - width - 20))
    y: root.liveY - height / 2
    opacity: root.barClock ? 1 : root.melt
  }
}
