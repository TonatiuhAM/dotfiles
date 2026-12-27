import Quickshell
import QtQuick

// The bar's modules. The spacers around the clock stretch so both sides measure the same:
// the clock is always in the center, whatever each side holds.
Item {
  id: row
  // not centered in the pill: it has to stay up there when the pill grows into a panel
  anchors.horizontalCenter: parent.horizontalCenter
  y: (box.barHeight - height) / 2
  implicitWidth: modules.implicitWidth
  implicitHeight: modules.implicitHeight
  width: implicitWidth
  height: implicitHeight

  // system modules next to each other sit closer, as one group
  readonly property var systemModules: ["network", "bluetooth", "volume", "audioOutput"]
  function isSystem(name): bool { return systemModules.includes(name) }

  // the module items, in order. `children` is only here to notice when they are created
  readonly property var items: {
    modules.children.length
    const list = []
    for (let i = 0; i < repeater.count; i++) {
      const item = repeater.itemAt(i)
      if (item) list.push(item)
    }
    return list
  }

  // how much wider the right side is than the left one (negative: the left one is wider)
  readonly property real imbalance: {
    const clockAt = items.findIndex(i => i.name === "clock")
    if (clockAt < 0) return 0
    const sum = list => list.reduce((w, i) => w + (i.shown ? i.ownWidth : 0), 0)
    // the clock's own gap belongs to the left side
    return sum(items.slice(clockAt + 1)) - sum(items.slice(0, clockAt)) - items[clockAt].gap
  }
  function stretch(item): real {
    const clockAt = items.findIndex(i => i.name === "clock")
    const at = items.indexOf(item)
    if (item.name !== "spacer" || clockAt < 0 || at < 0) return 0
    // only the spacer closest to the clock on each side
    if (at < clockAt) return items.slice(at + 1, clockAt).some(i => i.name === "spacer") ? 0 : Math.max(0, imbalance)
    return items.slice(clockAt + 1, at).some(i => i.name === "spacer") ? 0 : Math.max(0, -imbalance)
  }

  // comes back when the panel is almost absorbed
  opacity: !box.panelOpen && box.melt < 0.35 ? 1 : 0
  visible: opacity > 0

  Behavior on opacity { NumberAnimation { duration: 100 } }

  // pillModules entries are normally loaded as Capitalize(name).qml, these are
  // the few that need a different file (the audio visualizer module is named
  // after the component it wraps, AudioVisualizer.qml)
  readonly property var moduleFiles: ({
    "audioVisualizer": "AudioVisualizerModule.qml"
  })

  function moduleFile(name) {
    return moduleFiles[String(name)] || capitalize(name) + ".qml"
  }

  // single hover source for the whole row, gaps included
  // for eating hover-able gaps between modules which expands the bar
  // width while hovering or sliding the cursor between bar's modules
  HoverHandler {
    id: rowHover
    target: row
    onHoveredChanged: box.hovered = hovered
  }

  Row {
    id: modules

    Repeater {
      id: repeater
      model: Config.pillModules
      delegate: Item {
        id: wrapper
        anchors.verticalCenter: parent.verticalCenter
        readonly property string name: moduleID
        readonly property bool system: row.isSystem(name)
        readonly property real gap: index === 0 ? 0
          : (system && row.isSystem(Config.pillModules[index - 1]) ? 8 : 13) * Config.pillScale
        readonly property real ownWidth: gap + moduleLoader.implicitWidth
        implicitWidth: ownWidth + row.stretch(wrapper)
        implicitHeight: moduleLoader.implicitHeight
        // these two are travelling, see PanelHeader.qml
        opacity: panelHeader.flying && (modelData === "workspaces" || modelData === "clock") ? 0 : 1

        // pillModules entries can be a module name ('clock') or a waybar-style
        // custom module object ({ "run": "...", ... }) handled by CustomBarModule.qml
        readonly property bool isCustom: typeof modelData === "object" && modelData !== null
        readonly property string moduleID: isCustom ? "custom" + index : String(modelData)

        // DndIndicator is only there when it has something to say
        readonly property bool shown: (!isCustom || !!modelData.run) && (!moduleLoader.item || moduleLoader.item.wanted !== false)
        visible: shown

        Loader {
          id: moduleLoader
          anchors { fill: parent; leftMargin: wrapper.gap }
          source: isCustom ? "CustomBarModule.qml" : moduleFile(modelData)
          // every bar module builds in parallel off the GUI thread, so the pill
          // shows up right away instead of after every module compiled
          asynchronous: true
          onLoaded: {
            if (isCustom) {
              item.spec = modelData
              item.moduleID = moduleID
              return
            }
            switch (modelData) {
              case "volume":
                // The Repeater rebuilds every module whenever Config.pillModules is
                // reassigned (config-app rewrites the JSON). A fresh volume module
                // emits volumeChanged while syncing its initial state, which is not
                // a user action, so ignore signals during a short grace period.
                box.volumeModule = item
                const volumeLoadedAt = Date.now()
                item.volumeChanged.connect(function() {
                  if (Date.now() - volumeLoadedAt < 1500) return
                  if (!box.controlCenter) box.activeOsd = "volume"
                  osdHideTimer.interval = Config.osdDuration
                  osdHideTimer.restart()
                })
                break
              case "network":   box.networkModule = item; break
              case "bluetooth": box.bluetoothModule = item; break
              case "audioOutput": item.panelToggleRequested.connect(() => box.togglePanel("audio")); break
              case "clock":     box.clockModule = item; box.barClock = item; break
              case "workspaces": box.barWorkspaces = item; break
              case "vpn":       box.vpnModule = item; break
              case "dongleBattery": box.dongleBatteryModule = item; break
            }
          }
        }
        // a MouseArea, so the click doesn't also reach the pill (which opens the control center)
        MouseArea {
          anchors { fill: parent; leftMargin: wrapper.gap / 2; rightMargin: -4 }
          enabled: ["volume", "network", "bluetooth", "dndIndicator"].includes(modelData)
          visible: enabled
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          onClicked: (mouse) => {
            const item = moduleLoader.item
            const right = mouse.button === Qt.RightButton
            box.tooltipVisible = false
            // left opens its panel, right turns it off and on
            switch (modelData) {
              case "volume":
                if (!right) box.openFromBar("audio")
                else if (item) item.toggleMute()
                break
              case "network":
                if (!right) box.openFromBar("wifi")
                else if (item) item.toggleWifi()
                break
              case "bluetooth":
                if (!right) box.openFromBar("bluetooth")
                else if (item) item.toggleBluetooth()
                break
              case "dndIndicator":
                notificationModule.dndEnabled = false
                break
            }
          }
        }
        HoverHandler {
          id: hoverHandler
          cursorShape: isCustom
            ? (modelData.click
               ? Qt.PointingHandCursor : Qt.ArrowCursor)
            : (modelData === "workspaces" || modelData === "dndIndicator" || modelData === "volume"
               || modelData === "network" || modelData === "bluetooth")
              ? Qt.PointingHandCursor : Qt.ArrowCursor
          onHoveredChanged: {
            if (hovered) {
              box.tooltipModule = moduleID
              if (isCustom) {
                // custom modules render their own tooltip (tooltip/{tooltip}); the
                // shared tooltip popup reads it through customTooltipText
                const moduleItem = moduleLoader.item
                box.customTooltipText = moduleItem && typeof moduleItem.tooltipText === "string"
                  ? moduleItem.tooltipText : ""
              }
              if (tooltipPopup.content === "") {
                box.tooltipVisible = false
                return
              }
              var xPos = wrapper.mapToGlobal((wrapper.gap + wrapper.width) / 2, 0).x
              var yPos = row.mapToGlobal(0, row.height).y
              box.tooltipX = xPos
              box.tooltipY = yPos
              box.tooltipVisible = true
            } else {
              box.tooltipVisible = false
              if (isCustom) box.customTooltipText = ""
            }
          }
        }
      }
    }
  }
}
