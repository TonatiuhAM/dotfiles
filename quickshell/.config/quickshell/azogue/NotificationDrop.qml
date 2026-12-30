import QtQuick
import Quickshell.Widgets

// One toast. Same liquid as OsdDrop.qml: a drop swells under the pill, snaps off and spreads
// into a small pill with the notification. The line at the bottom is the time left; with the
// cursor on it the time stops, and it opens to show the whole text and the app's buttons.
// Then the pill (or the toast above it) absorbs it.
Item {
  id: root

  required property int index
  required property int eid
  required property bool leaving
  required property Item pile // NotificationDrops
  readonly property var module: pile.module
  readonly property real unit: pile.unit

  anchors.fill: parent

  // the entry is changed in place, so everything read from it goes through `rev`
  property var entry: null
  property int rev: 0
  function load(): void {
    const e = module.entryOf(eid)
    if (e) entry = e // once dismissed, keep the last one while it leaves
    rev++
  }
  function read(key, fallback) { rev; return entry && entry[key] !== undefined ? entry[key] : fallback }

  readonly property string summary: read("summary", "")
  readonly property string body: read("body", "")
  readonly property real progress: read("progress", -1)
  readonly property bool critical: read("critical", false)
  readonly property string icon: module.iconSource(read("image", ""), read("appIcon", ""))
  // the shell's own news: a picture big enough to see it, or a color, and its buttons in sight
  readonly property string preview: read("preview", "")
  readonly property string swatch: read("swatch", "")
  readonly property bool rich: preview !== ""
  readonly property size pictureSize: {
    if (!rich) return Qt.size(32, 32)
    const s = read("previewSize", Qt.size(16, 9))
    const k = Math.min(150 / s.width, 92 / s.height, 1)
    return Qt.size(Math.max(44, s.width * k), Math.max(44, s.height * k))
  }
  function markPreview(): void {
    module.previewRect = rich ? picture.mapToItem(null, 0, 0, picture.width, picture.height) : Qt.rect(0, 0, 0, 0)
  }
  readonly property var buttons: {
    rev
    const n = entry ? entry.notif : null
    const list = []
    if (n && n.actions)
      for (let i = 0; i < n.actions.length; i++)
        if (n.actions[i].identifier !== "default" && n.actions[i].text.trim() !== "") list.push(n.actions[i])
    return list.slice(0, 3)
  }

  Component.onCompleted: { load(); enterAnim.start() }

  Connections {
    target: root.module
    function onRefreshed(eid) {
      if (eid !== root.eid) return
      root.load()
      if (root.settled) root.startLife(1)
    }
  }

  // --- time left ---
  property real life: 1
  property bool settled: false // it has come out and isn't leaving
  readonly property bool open: settled && hover.hovered
  readonly property bool unfolded: open && !rich // a rich one is always whole

  function startLife(from): void {
    lifeTimer.stop()
    life = from
    if (critical || pile.hovered) return // critical ones wait for a click
    lifeTimer.since = Date.now() - pile.lifeTime * (1 - from)
    lifeTimer.start()
  }

  // not an animation: that would redraw everything at the screen's full rate for seconds, only
  // to shorten a thin line
  Timer {
    id: lifeTimer
    property double since: 0
    interval: 40
    repeat: true
    onTriggered: {
      root.life = Math.max(0, 1 - (Date.now() - since) / root.pile.lifeTime)
      if (root.life > 0) return
      stop()
      root.module.leave(root.eid)
    }
  }

  Connections {
    target: root.pile
    function onHoveredChanged() {
      if (!root.settled) return
      if (root.pile.hovered) lifeTimer.stop()
      else root.startLife(Math.max(root.life, 0.5)) // some more time to look away
    }
  }

  // --- motion, see OsdDrop.qml ---
  readonly property real tempo: 0.37 / Config.animationSpeed
  readonly property real blobSize: 27
  property real travel: 0
  property real spread: 0
  property real bond: 0
  property real pull: 0
  property bool toBar: true // comes from, or goes back to, the pill
  readonly property real barPull: toBar ? pull : 0
  property Item absorber: null

  onLeavingChanged: if (leaving) {
    settled = false
    lifeTimer.stop()
    enterAnim.stop()
    absorber = pile.above(index)
    toBar = absorber === null
    if (toBar) pile.puller = root
    pile.relayout()
    exitAnim.start()
  }

  SequentialAnimation {
    id: enterAnim
    ScriptAction { script: root.pile.puller = root }
    ParallelAnimation {
      NumberAnimation { target: root; property: "bond"; to: 1; duration: 90 * root.tempo; easing.type: Easing.OutQuad }
      NumberAnimation { target: root; property: "travel"; to: 1.22; duration: 420 * root.tempo; easing.type: Easing.InOutSine }
      NumberAnimation { target: root; property: "pull"; to: 4; duration: 360 * root.tempo; easing.type: Easing.InOutSine }
    }
    ParallelAnimation {
      NumberAnimation { target: root; property: "bond"; to: 0; duration: 170 * root.tempo; easing.type: Easing.OutQuad }
      NumberAnimation { target: root; property: "travel"; to: 1; duration: 380 * root.tempo; easing.type: Easing.OutBack; easing.overshoot: 2 }
      NumberAnimation { target: root; property: "pull"; to: 0; duration: 620 * root.tempo; easing.type: Easing.OutElastic; easing.amplitude: 1; easing.period: 0.45 }
      SequentialAnimation {
        PauseAnimation { duration: 170 * root.tempo }
        NumberAnimation { target: root; property: "spread"; to: 1; duration: 460 * root.tempo; easing.type: Easing.OutBack; easing.overshoot: 0.8 }
      }
    }
    ScriptAction { script: { root.settled = true; root.startLife(1) } }
  }

  SequentialAnimation {
    id: exitAnim
    ParallelAnimation {
      NumberAnimation { target: root; property: "spread"; to: 0; duration: 330 * root.tempo; easing.type: Easing.InOutCubic }
      NumberAnimation { target: root; property: "travel"; to: 1.1; duration: 330 * root.tempo; easing.type: Easing.OutSine }
    }
    ParallelAnimation {
      NumberAnimation { target: root; property: "bond"; to: 1; duration: 190 * root.tempo; easing.type: Easing.InOutSine }
      NumberAnimation { target: root; property: "travel"; to: 0; duration: 360 * root.tempo; easing.type: Easing.InOutSine }
      SequentialAnimation {
        NumberAnimation { target: root; property: "pull"; to: 4; duration: 160 * root.tempo; easing.type: Easing.OutSine }
        NumberAnimation { target: root; property: "pull"; to: -1.5; duration: 200 * root.tempo; easing.type: Easing.InOutSine }
      }
    }
    ParallelAnimation {
      NumberAnimation { target: root; property: "bond"; to: 0; duration: 120 * root.tempo }
      NumberAnimation { target: root; property: "pull"; to: 0; duration: 420 * root.tempo; easing.type: Easing.OutElastic; easing.amplitude: 1; easing.period: 0.5 }
    }
    ScriptAction { script: Qt.callLater(root.module.gone, root.eid) }
  }

  // --- geometry: u* and rest* are unscaled, the others are screen pixels ---
  property real offset: 0 // place in the pile
  Behavior on offset { enabled: root.settled; NumberAnimation { duration: 150; easing.type: Easing.InOutCubic } }
  readonly property real targetWidth: rich ? texts.x + Math.max(120, texts.naturalWidth, buttonRow.implicitWidth) + 28
    : Math.max(190, Math.min(370, 62 + (open ? 308 : texts.naturalWidth + 28)))
  property real restWidth: targetWidth
  Behavior on restWidth { enabled: root.settled; NumberAnimation { duration: 150; easing.type: Easing.InOutCubic } }
  readonly property real targetHeight: Math.max(60, rich ? pictureSize.height + 30 : 0, texts.implicitHeight + (unfolded ? 30 : 24))
  property real restHeight: targetHeight
  Behavior on restHeight { enabled: root.settled; NumberAnimation { duration: 150; easing.type: Easing.InOutCubic } }
  // the final sizes: the ones below move at the same time as this one grows
  onTargetHeightChanged: pile.relayout()
  onTargetWidthChanged: pile.relayout()

  readonly property real stretch: bond * Math.max(0, Math.min(1, travel))
  readonly property real blobW: blobSize * unit * (1 - 0.1 * stretch)
  readonly property real blobH: blobSize * unit * (1 + 0.22 * stretch)
  readonly property real dropW: blobW + (restWidth * unit - blobW) * spread
  readonly property real dropH: blobH + (restHeight * unit - blobH) * spread
  readonly property real dropR: Math.min(dropH / 2, 30 * unit)

  readonly property real sourceBottom: absorber ? absorber.dropTop + absorber.dropH : pile.sourceBottom
  readonly property real sourceW: absorber ? absorber.dropW : pile.sourceWidth
  readonly property real sourceH: absorber ? absorber.dropH : pile.sourceHeight
  readonly property real sourceR: absorber ? absorber.dropR : pile.sourceRadius
  readonly property real homeTop: sourceBottom - blobSize * unit
  readonly property real restTop: pile.pileTop + offset * unit
  readonly property real dropTop: homeTop + (restTop - homeTop) * travel

  ShaderEffect {
    // loose, it only needs to draw itself
    readonly property bool fused: root.bond > 0 || root.travel < 0.95
    readonly property real pullPx: root.pull * root.unit
    readonly property real topEdge: fused ? Math.min(root.sourceBottom - root.sourceH, root.dropTop) : root.dropTop - 20 * root.unit
    width: Math.ceil((fused ? Math.max(root.sourceW, root.dropW) : root.dropW) + 60 * root.unit)
    height: Math.ceil(root.dropTop + root.dropH + 40 * root.unit - y)
    x: Math.round((root.width - width) / 2)
    y: Math.floor(topEdge)
    blending: true

    property vector2d size: Qt.vector2d(width, height)
    property vector4d source: fused ? Qt.vector4d(root.width / 2 - x,
        root.sourceBottom - y - root.sourceH / 2 + pullPx / 2,
        root.sourceW / 2 - pullPx * 0.75, root.sourceH / 2 + pullPx / 2)
      : Qt.vector4d(0, -5000, 1, 1)
    property vector4d drop: Qt.vector4d(root.width / 2 - x, root.dropTop - y + root.dropH / 2, root.dropW / 2, root.dropH / 2)
    property real sourceR: root.sourceR
    property real dropR: root.dropR
    property real bond: 46 * root.unit * root.bond
    property real unit: root.unit
    property real rim: root.pile.shadow ? root.unit : 0
    property real shadow: root.pile.shadow ? Math.max(0, Math.min(1, root.spread)) : 0
    property color surface: root.pile.surface
    property color edge: root.pile.shadow ? Qt.alpha(Theme.fg, 0.12) : "transparent"
    fragmentShader: Qt.resolvedUrl("share/shaders/liquid.frag.qsb")
  }

  Item {
    id: card
    width: root.dropW / root.unit
    height: root.dropH / root.unit
    x: (root.width - width) / 2
    y: root.dropTop
    transformOrigin: Item.Top
    scale: root.unit
    clip: true
    opacity: Math.max(0, Math.min(1, (root.spread - 0.7) / 0.3))

    HoverHandler {
      id: hover
      enabled: root.settled
      onHoveredChanged: root.pile.hoverCount += hovered ? 1 : -1
    }
    Component.onDestruction: if (hover.hovered) root.pile.hoverCount--

    MouseArea {
      anchors.fill: parent
      enabled: root.settled
      acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
      cursorShape: Qt.PointingHandCursor
      onClicked: (mouse) => {
        root.markPreview()
        if (mouse.button === Qt.LeftButton) root.module.activate(root.eid)
        else root.module.dismiss(root.eid)
      }
    }

    Item {
      id: picture
      x: 18
      y: root.unfolded ? 14 : (root.targetHeight - height) / 2
      width: root.pictureSize.width
      height: root.pictureSize.height
      Behavior on y { enabled: root.settled; NumberAnimation { duration: 150; easing.type: Easing.InOutCubic } }

      Image {
        id: pictureImage
        anchors.fill: parent
        source: root.icon
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(32 * root.unit, 32 * root.unit)
        mipmap: true
        visible: status === Image.Ready
        // a contact's photo is gone with the notification: the history needs its own copy.
        // Once it's on screen, or there is nothing to copy
        readonly property bool copyable: root.settled && visible && !root.module.history.lasting(root.read("image", "")) && root.read("image", "") !== ""
        onCopyableChanged: if (copyable && !root.entry.temporary) root.module.history.keepImage(root.entry.hid, pictureImage)
      }
      Text {
        anchors.centerIn: parent
        visible: !pictureImage.visible && !root.rich && root.swatch === ""
        text: String.fromCodePoint(0xea35) // bell
        color: root.critical ? Theme.danger : Theme.fg
        font { family: Theme.iconFontFamily; pixelSize: 21 }
      }
      Rectangle {
        anchors.fill: parent
        visible: root.swatch !== ""
        radius: 10
        color: root.swatch || "transparent"
        border { width: 1; color: Qt.alpha(Theme.fg, 0.25) }
      }
      ClippingRectangle {
        anchors.fill: parent
        visible: root.rich
        radius: 10
        color: Theme.bg3
        border { width: 1; color: Qt.alpha(Theme.fg, 0.18) }
        Image {
          anchors.fill: parent
          source: root.preview ? "file://" + root.preview : ""
          sourceSize.width: Math.ceil(root.pictureSize.width * root.unit * 1.5)
          fillMode: Image.PreserveAspectFit
          asynchronous: true
          mipmap: true
        }
      }
    }

    Column {
      id: texts
      // width it would like to have in one line
      readonly property real naturalWidth: Math.max(title.implicitWidth, bodyMeasure.implicitWidth)
      x: 30 + root.pictureSize.width
      y: root.unfolded ? 13 : (root.targetHeight - height) / 2
      width: Math.max(0, root.restWidth - x - 26)
      spacing: 3

      Text {
        id: title
        width: parent.width - (root.unfolded ? 14 : 0)
        text: root.summary
        textFormat: Text.PlainText
        color: Theme.fg
        elide: Text.ElideRight
        maximumLineCount: 1
        font { family: Theme.fontFamily; pixelSize: 12; weight: 700 }
      }

      Text {
        width: parent.width
        visible: root.body !== ""
        text: root.module.bodyText(root.body, !root.open)
        textFormat: Text.StyledText
        linkColor: Theme.accent
        color: Theme.notificationFg
        elide: Text.ElideRight
        wrapMode: root.open ? Text.Wrap : Text.NoWrap
        maximumLineCount: root.open ? 6 : 1
        font { family: Theme.fontFamily; pixelSize: 11 }
      }

      // the app's own progress (a download...)
      Rectangle {
        visible: root.progress >= 0
        width: parent.width
        height: 4
        radius: 2
        color: Theme.osdBarBg
        Rectangle {
          width: parent.width * Math.max(0, root.progress)
          height: parent.height
          radius: 2
          color: Theme.accent
          Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }
      }

      Row {
        id: buttonRow
        visible: (root.open || root.rich) && root.buttons.length > 0
        topPadding: root.rich ? 8 : 5
        spacing: 6
        Repeater {
          model: root.buttons
          Rectangle {
            required property var modelData
            width: Math.min(110, label.implicitWidth + 20)
            height: 22
            radius: 11
            color: area.containsMouse ? Theme.focusBg : Theme.bg3
            Behavior on color { ColorAnimation { duration: 100 } }
            Text {
              id: label
              anchors.centerIn: parent
              width: Math.min(implicitWidth, 90)
              text: parent.modelData ? parent.modelData.text : ""
              textFormat: Text.PlainText
              elide: Text.ElideRight
              color: Theme.fg
              font { family: Theme.fontFamily; pixelSize: 10; weight: 600 }
            }
            MouseArea {
              id: area
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: { root.markPreview(); root.module.run(root.eid, parent.modelData) }
            }
          }
        }
      }
    }

    // measures the body without the width limit
    Text {
      id: bodyMeasure
      visible: false
      text: root.module.bodyText(root.body, true)
      textFormat: Text.StyledText
      font { family: Theme.fontFamily; pixelSize: 11 }
    }

    Text {
      anchors { right: parent.right; top: parent.top; rightMargin: 16; topMargin: 12 }
      opacity: root.open ? (closeArea.containsMouse ? 1 : 0.5) : 0
      visible: opacity > 0
      Behavior on opacity { NumberAnimation { duration: 120 } }
      text: String.fromCodePoint(0xeb55) // x
      color: Theme.fg
      font { family: Theme.iconFontFamily; pixelSize: 14 }
      MouseArea {
        id: closeArea
        anchors { fill: parent; margins: -5 }
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.module.dismiss(root.eid)
      }
    }

    // time left
    Rectangle {
      visible: !root.critical
      anchors { bottom: parent.bottom; bottomMargin: 5; horizontalCenter: parent.horizontalCenter }
      width: Math.max(0, root.restWidth - 60) * root.life
      height: 2
      radius: 1
      color: Theme.accent
      opacity: root.pile.hovered ? 0.35 : 0.8
      Behavior on opacity { NumberAnimation { duration: 150 } }
    }
  }
}
