//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Networking
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell.Widgets
import Quickshell.Services.UPower
import Quickshell.Services.Notifications

ShellRoot {
  id: shellRoot

  // Moves audio to Bluetooth headphones when they connect and back to the
  // previous output when they disconnect (see BluetoothAudioRouter.qml)
  BluetoothAudioRouter {}

  IpcHandler {
      target: "cliphist"
      function toggle(): void { box.controlCenter = false; box.miniDashboard = false; box.cliphistOpen = !box.cliphistOpen; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = false; box.themePicker = false }
      function show(): void { box.controlCenter = false; box.miniDashboard = false; box.cliphistOpen = true; box.powerMenu = false; }
      function hide(): void { box.cliphistOpen = false }
  }

  IpcHandler {
      target: "controlCenter"
      function toggle(): void { box.controlCenter = !box.controlCenter; box.miniDashboard = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = false; box.themePicker = false }
      function show(): void { box.controlCenter = true; box.miniDashboard = false; box.cliphistOpen = false; box.powerMenu = false; }
      function hide(): void { box.controlCenter = false }
  }

  IpcHandler {
      target: "miniDashboard"
      function toggle(): void { box.controlCenter = false; box.miniDashboard = !box.miniDashboard; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = false; box.themePicker = false }
      function show(): void { box.controlCenter = false; box.miniDashboard = true; box.cliphistOpen = false; box.wallpaperSwitcherOpen = false; box.powerMenu = false; }
      function hide(): void { box.miniDashboard = false }
  }

  // alias for spotlight
  IpcHandler {
    target: "appLauncher"
    function toggle(): void { box.controlCenter = false; box.miniDashboard = false; box.cliphistOpen = false; box.spotlight = !box.spotlight; box.wallpaperSwitcherOpen = false; box.powerMenu = false; box.themePicker = false }
    function show(): void { box.controlCenter = false; box.miniDashboard = false; box.cliphistOpen = false; box.spotlight = true; box.powerMenu = false; }
    function hide(): void { box.spotlight = false; box.wallpaperSwitcherOpen = false }
  }

  IpcHandler {
    target: "theme"
    function toggle(): void { box.themePicker = !box.themePicker; box.controlCenter = false; box.miniDashboard = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = false }
    function show(): void { box.themePicker = true; box.controlCenter = false; box.miniDashboard = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = false }
    function hide(): void { box.themePicker = false }
    function apply(name: string): void { Theme.applyTheme(name) }
  }

  IpcHandler {
    target: "spotlight"
    function toggle(): void { box.controlCenter = false; box.miniDashboard = false; box.cliphistOpen = false; box.spotlight = !box.spotlight; box.wallpaperSwitcherOpen = false; box.powerMenu = false; box.themePicker = false }
    function show(): void { box.controlCenter = false; box.miniDashboard = false; box.cliphistOpen = false; box.spotlight = true; box.powerMenu = false; }
    function hide(): void { box.spotlight = false; box.wallpaperSwitcherOpen = false }
  }

  IpcHandler {
    target: "wallpaperSwitcher"
    function toggle(): void { box.controlCenter = false; box.miniDashboard = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = !box.wallpaperSwitcherOpen; box.powerMenu = false; box.themePicker = false }
    function show(): void { box.controlCenter = false; box.miniDashboard = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = true; box.powerMenu = false; }
    function hide(): void { box.spotlight = false; box.wallpaperSwitcherOpen = false }
  }

  IpcHandler {
    target: "powerMenu"
    function toggle(): void { box.controlCenter = false; box.miniDashboard = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = !box.powerMenu; if (!box.powerMenu) box.powerMenuInitialAction = ""; box.themePicker = false }
    function show(): void { box.controlCenter = false; box.miniDashboard = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = true }
    function hide(): void { box.powerMenu = false; box.powerMenuInitialAction = "" }
  }

  IpcHandler {
    target: "wifiState"
    function toggle(): void { box.miniDashboard = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = false; box.audioOutputPanelOpen = false; box.bluetoothPanelOpen = false; box.wifiPanelOpen = !box.wifiPanelOpen; box.controlCenter = box.wifiPanelOpen; box.themePicker = false }
    function show(): void { box.controlCenter = true; box.miniDashboard = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = false; box.audioOutputPanelOpen = false; box.bluetoothPanelOpen = false; box.wifiPanelOpen = true }
    function hide(): void { box.powerMenu = false; box.wifiPanelOpen = false }
  }

  IpcHandler {
    target: "bluetoothState"
    function toggle(): void { box.miniDashboard = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = false; box.audioOutputPanelOpen = false; box.wifiPanelOpen = false; box.bluetoothPanelOpen = !box.bluetoothPanelOpen; box.controlCenter = box.bluetoothPanelOpen; box.themePicker = false }
    function show(): void { box.controlCenter = true; box.miniDashboard = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = false; box.audioOutputPanelOpen = false; box.wifiPanelOpen = false; box.bluetoothPanelOpen = true }
    function hide(): void { box.powerMenu = false; box.bluetoothPanelOpen = false }
  }

  IpcHandler {
    target: "audioOutputState"
    function toggle(): void { box.toggleAudioOutputPanel() }
    function hide(): void { box.audioOutputPanelOpen = false }
  }

  function capitalize(str) {
      return str.charAt(0).toUpperCase() + str.slice(1)
  }

  property bool pillHoverActive: false

  property string bg: Theme.bg
  property string fg: Theme.fg
  property string fontFamily: Theme.fontFamily
  property int avatarSize: 48
  property int buttonSize: 20
  property string buttonBg: Theme.bg5
  property string buttonHoverBg: Theme.focusFg1
  property int buttonHoverSpeed: 120
  property int buttonctlRadius: 6

  property bool notifFullscreenMode: false
  property bool fullscreenActive: ToplevelManager.activeToplevel && ToplevelManager.activeToplevel.fullscreen

  // osd ui
  property int osdInWidth: 120
  property real osdInHeight: 3.7
  property int osdBarRadius: 2
  property int osdSpeed: 60 // how fast bar fill/unfill

  readonly property int notifMaxHeight: 97

  property var visualizerValues: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
  property bool cavaAvailable: false
  // the pill bar's "audioVisualizer" module draws the same spectrum, so cava has
  // to run while the pill is revealed too (not just for the control center)
  readonly property bool pillHasVisualizer: (Config.pillModules || []).some(
    m => m === "audioVisualizer")

  Process {
    id: cavaCheckProc
    command: ["sh", "-c", "which cava"]
    running: true
    onExited: (exitCode) => { shellRoot.cavaAvailable = (exitCode === 0) }
  }

  PanelWindow {
    id: panelWindow
    WlrLayershell.layer: WlrLayershell.Top
    WlrLayershell.keyboardFocus: (box.wifiPanelOpen || box.bluetoothPanelOpen || box.audioOutputPanelOpen || box.cliphistOpen || box.spotlight || box.wallpaperSwitcherOpen || box.themePicker || box.powerMenu ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None)
    implicitHeight: Math.max(885 * scale, calendarLoader.item && calendarLoader.item.visible
            ? calendarLoader.y + calendarLoader.item.height : 0)
    onScreenChanged: console.log("dpi:", screen.devicePixelRatio)
    property real scale: screen ? screen.devicePixelRatio : 1.0

    anchors {
      top: true
      left: true
      right: true
    }

    // reserve top space only while the pill is shown
    margins.top: box.revealed ? Config.pillTopMargin : 0
    exclusiveZone: box.revealed ? Config.pillBottomMargin : 0
    color: Theme.transparent

    // Mask input to only the capsule
    mask: Region {
      Region {
        intersection: Intersection.Combine
        x: Math.floor(box.x - box.width * (box.dpi - 1) / 2); y: Math.floor(box.y)
        width: Math.ceil(box.width * box.dpi); height: Math.ceil(box.height * box.dpi)
      }
      // the media pill has buttons
      Region {
        intersection: Intersection.Combine
        x: Math.floor(mediaDrop.dropLeft); y: Math.floor(box.y)
        width: mediaDrop.out && box.visible ? Math.ceil(mediaDrop.dropW) : 0
        height: mediaDrop.out && box.visible ? Math.ceil(mediaDrop.dropH) : 0
      }
      // top band to catch the cursor while the pill is hidden in pillOnHover
      Region {
        intersection: Intersection.Combine
        x: 0; y: 0
        width: (Config.pillOnHover && !box.revealed) ? Math.ceil(panelWindow.width) : 0
        height: (Config.pillOnHover && !box.revealed) ? Math.ceil(hoverRevealAreaItem.height) : 0
      }
      Region {
        intersection: Intersection.Combine
        x: calendarLoader.item ? Math.floor(calendarLoader.x + calendarLoader.item.x) : 0
        y: calendarLoader.item ? Math.floor(calendarLoader.y + calendarLoader.item.y) : 0
        width: calendarLoader.item && calendarLoader.item.shown ? Math.ceil(calendarLoader.item.width) : 0
        height: calendarLoader.item && calendarLoader.item.shown ? Math.ceil(calendarLoader.item.height) : 0
      }
      Region {
          intersection: Intersection.Combine
          x: weatherPopupLoader.item ? Math.floor(weatherPopupLoader.item.x) : 0
          y: weatherPopupLoader.item ? Math.floor(weatherPopupLoader.item.y) : 0
          width: weatherPopupLoader.item && weatherPopupLoader.item.shown ? Math.ceil(weatherPopupLoader.item.width) : 0
          height: weatherPopupLoader.item && weatherPopupLoader.item.shown ? Math.ceil(weatherPopupLoader.item.height) : 0
      }
    }

    // reveal the pill when hovering the top edge in pillOnHover mode.
    // the band leaves the input mask once the pill is shown, so it cannot
    // stay stuck under the pill and block auto-hide
    Item {
      id: hoverRevealAreaItem
      anchors {
        top: parent.top
        topMargin: -Math.round(Config.pillTopMargin)
        left: parent.left
        right: parent.right
      }
      height: Math.max(box.implicitHeight + Config.pillTopMargin + 8, 48)

      HoverHandler {
        id: revealHover
        onHoveredChanged: {
          if (hovered) { shellRoot.pillHoverActive = true; hidePillTimer.stop() }
          else if (!pillHover.hovered) hidePillTimer.start()
        }
      }
    }

    Timer {
      id: hidePillTimer
      interval: 250
      onTriggered: shellRoot.pillHoverActive = false
    }

    // surface and shadow of the pill: the bar, and the drop that falls from it and
    // spreads into the open panel
    PillBody {
      anchors.fill: parent
      opacity: box.opacity
      visible: box.visible
      melt: box.melt
      unit: box.dpi
      // follows the pull of the drops that hang from the pill, like the box's own transform
      sideLeft: micDrop.pull * box.dpi
      sideRight: mediaDrop.pull * box.dpi
      stretch: osdDip.pull * box.dpi
      centerX: box.x + box.width / 2
      y0: box.y
      bodyWidth: (box.width - osdDip.pull * 1.5) * box.dpi
      bodyHeight: (box.height + osdDip.pull) * box.dpi
      barHeight: box.topHeight * box.dpi
      barRadius: box.barRadius * box.dpi
      panelRadius: box.radius * box.dpi
      gap: box.panelGap * box.dpi
      surface: box.surface
      edge: Qt.alpha(Theme.fg, 0.12) // a black shadow alone barely shows on a dark wallpaper
      shadow: Config.showShadows
    }

    // main dynamic pill bar. See-through: PillBody draws it, this holds the contents
    Rectangle {
      id: box
      anchors.top: parent.top
      anchors.horizontalCenter: parent.horizontalCenter
      // makes room for the media pill: both stay centered together. An open panel is
      // wider and more important, so then the bar goes back to the middle with it
      anchors.horizontalCenterOffset: -Math.round(mediaDrop.extent / 2 * (1 - melt))
      readonly property bool revealed: !Config.pillOnHover
        || shellRoot.pillHoverActive
        || controlCenter
        || miniDashboard
        || cliphistOpen
        || spotlight
        || wallpaperSwitcherOpen
        || powerMenu
        || themePicker
        || (notificationModule.active && !notifFullscreenMode)
        || (activeOsd !== "")
      opacity: revealed && (!fullscreenActive && !notifFullscreenMode) ? 1 : 0

      color: Theme.transparent
      border.width: 0

      Behavior on opacity {
        NumberAnimation { duration: 220; easing.type: Easing.OutExpo }
      }

      visible: opacity > 0
      clip: true

      property var volumeModule: null
      property var networkModule: null
      property var bluetoothModule: null
      property var clockModule: clock
      property Item barClock: null
      property Item barWorkspaces: null
      property var vpnModule: null
      property var dongleBatteryModule: null

      property bool tooltipVisible: false
      property string tooltipModule: ""
      property string customTooltipText: ""
      property real tooltipX: 0
      property real tooltipY: 0

      property bool spotlight: false
      // the calendar is only built while it is (or is fading out) visible
      property bool calendarShown: false
      // spotlight is heavy (app cache), so it is only built the first time it is
      // opened and dropped a while after it closes again
      readonly property int spotlightUnloadDelay: 60000
      property bool spotlightLoaded: false
      onSpotlightChanged: {
        if (spotlight) {
          spotlightLoaded = true
          spotlightUnloadTimer.stop()
        } else {
          spotlightUnloadTimer.restart()
        }
      }

      Timer {
        id: spotlightUnloadTimer
        interval: box.spotlightUnloadDelay
        onTriggered: box.spotlightLoaded = false
      }
      property bool hovered: false
      property bool miniDashboard: false
      property bool controlCenter: false
      property bool wifiPanelOpen: false
      // the panel is a Loader (see wifiPanelHost): built on first open, kept
      // alive just long enough for the close fade to render
      property bool wifiPanelLoaded: false
      onWifiPanelOpenChanged: {
        if (wifiPanelOpen) {
          wifiPanelLoaded = true
          wifiPanelUnloadTimer.stop()
        } else {
          wifiPanelUnloadTimer.restart()
        }
      }

      Timer {
        id: wifiPanelUnloadTimer
        // the panel's own reveal-out is 460ms
        interval: 520
        onTriggered: box.wifiPanelLoaded = false
      }
      property bool bluetoothPanelOpen: false
      // the panel is a Loader (see bluetoothPanelHost): built on first open,
      // kept alive just long enough for the close fade to render
      property bool bluetoothPanelLoaded: false
      onBluetoothPanelOpenChanged: {
        if (bluetoothPanelOpen) {
          bluetoothPanelLoaded = true
          bluetoothPanelUnloadTimer.stop()
        } else {
          bluetoothPanelUnloadTimer.restart()
        }
      }

      Timer {
        id: bluetoothPanelUnloadTimer
        // the panel's own reveal-out is 460ms
        interval: 520
        onTriggered: box.bluetoothPanelLoaded = false
      }
      property bool audioOutputPanelOpen: false
      // same Loader lifecycle as the bluetooth panel
      property bool audioOutputPanelLoaded: false
      onAudioOutputPanelOpenChanged: {
        if (audioOutputPanelOpen) {
          audioOutputPanelLoaded = true
          audioOutputPanelUnloadTimer.stop()
        } else {
          audioOutputPanelUnloadTimer.restart()
        }
      }

      Timer {
        id: audioOutputPanelUnloadTimer
        interval: 520
        onTriggered: box.audioOutputPanelLoaded = false
      }

      // opens the panel from outside the control center (IPC, or the optional pill module)
      function toggleAudioOutputPanel() {
        const open = !audioOutputPanelOpen
        miniDashboard = false
        cliphistOpen = false
        spotlight = false
        wallpaperSwitcherOpen = false
        powerMenu = false
        themePicker = false
        wifiPanelOpen = false
        bluetoothPanelOpen = false
        tooltipVisible = false
        audioOutputPanelOpen = open
        controlCenter = open
      }

      property bool cliphistOpen: false
      property bool wallpaperSwitcherOpen: false
      property bool cliphistPreviewing: false
      property bool powerMenu: false
      property bool themePicker: false
      property string powerMenuInitialAction: ""

      // the state is unloaded on close, so it never gets to emit previewToggled(false)
      // on its way out; reset here or the pill keeps the full preview shape
      onCliphistOpenChanged: if (!cliphistOpen) cliphistPreviewing = false

      property var battery: UPower.displayDevice
      property bool hasBattery: battery.isLaptopBattery && battery.isPresent
      property bool charging: hasBattery && battery.state === UPowerDeviceState.Charging
      readonly property string batteryIconColor: box.charging || box.batteryLevel > 30 ? Theme.ok : box.batteryLevel <= 15 ? Theme.danger : Theme.warnMed
      readonly property int batteryLevel: hasBattery ? Math.round(battery.percentage * 100) : 0
      // battery icon on laptops, plug icon on desktops
      readonly property string batteryIcon: {
        if (!hasBattery)
          return String.fromCodePoint(0xf06a5) + " " // nf-md-power_plug
        const icons = [0xf0083, 0xf007a, 0xf007d, 0xf007c, 0xf007d, 0xf007e, 0xf007f, 0xf0082, 0xf0081, 0xf0079]
        const base = String.fromCodePoint(icons[Math.min(Math.floor(batteryLevel / 10), 9)])
        return charging ? base + String.fromCodePoint(0xf140b) : base
      }

      onControlCenterChanged: {
        if (!controlCenter) { wifiPanelOpen = false; bluetoothPanelOpen = false; audioOutputPanelOpen = false }
      }

      onChargingChanged: {
        if (!box.controlCenter) box.activeOsd = "battery"
        osdHideTimer.interval = Config.osdDuration
        osdHideTimer.restart()
        console.log("charging:", box.charging, "level:", box.batteryLevel)
      }

      property string accent: Theme.accent

      // control center UI
      // 5 buttons + 4 gaps of 5 fill the cc row (356)
      property real ccButtonWidth: 67.2
      property int ccButtonHeight: 35
      property int ccButtonRadius: 10
      property string ccButtonBgOff: Theme.bg2
      property string ccButtonFgOff: Theme.fg2
      property int sliderHeight: 4
      property int sliderRadius: 4
      property string sliderColor: Theme.sliderBg
      // invisible extra clickable area above/below the thin slider bars
      // (proportional to the bar height, so it scales with sliderHeight)
      property int sliderHitSlop: sliderHeight * 2
      property int mprisControlsIconSize: 20

      property string activeOsd: "" // volume, brightness, battery, wifi
      // keeps the drop's content while it goes back into the pill
      property string lastOsd: ""
      onActiveOsdChanged: if (activeOsd !== "") lastOsd = activeOsd

      Timer {
        id: osdHideTimer
        onTriggered: box.activeOsd = ""
      }

      // --- morph: size, melt and contents move together, as one single mass ---
      readonly property int meltTime: 600
      readonly property int absorbTime: 480

      // 0 = just the bar, 1 = panel hanging under it. Drives the liquid shape (PillBody), the
      // header and the contents
      property real melt: 0
      onPanelOpenChanged: {
        meltAnim.stop()
        meltAnim.to = panelOpen ? 1 : 0
        // caught halfway: only the time that's left
        meltAnim.duration = (panelOpen ? meltTime : absorbTime) * Math.max(0.4, Math.abs(meltAnim.to - melt))
        meltAnim.start()
      }
      NumberAnimation { id: meltAnim; target: box; property: "melt"; easing.type: Easing.InOutSine }

      NumberAnimation { id: widthAnim; target: box; property: "width"; property real since: 0 }
      NumberAnimation { id: heightAnim; target: box; property: "height"; property real since: 0 }

      function reshape(anim, to) {
        const opening = openWidth > 0
        const elapsed = anim.running ? Date.now() - anim.since : 0
        const late = elapsed > 50 // sooner it's still the same change, arriving in pieces
        if (!late) anim.since = Date.now() - elapsed
        anim.stop()
        anim.to = to
        if (!opening && melt === 0) {
          // small changes of the bar itself (hover, a module that got wider)
          anim.duration = 225
          anim.easing.type = Easing.OutExpo
        } else if (late) {
          // already moving (contents that load late, a change of mind): finish on time
          anim.duration = Math.max(300, meltTime - elapsed)
          anim.easing.type = elapsed < meltTime * 0.4 ? Easing.InOutQuad : Easing.OutCubic
        } else {
          anim.duration = opening ? meltTime : absorbTime
          anim.easing.type = Easing.BezierSpline
          // opening goes a bit too far and settles, like something with weight
          anim.easing.bezierCurve = opening ? [0.5, 0, 0.15, 1.06, 1, 1] : [0.5, 0, 0.2, 1, 1, 1]
        }
        anim.start()
      }

      onImplicitWidthChanged: reshape(widthAnim, implicitWidth)
      onImplicitHeightChanged: {
        // follow spotlight live while typing (stacked height animations wobble)
        if (box.spotlight && melt === 1 && !heightAnim.running && Math.abs(implicitHeight - height) < 120)
          height = implicitHeight
        else
          reshape(heightAnim, implicitHeight)
      }

      // a notification normally takes over the pill, but never while the launcher is
      // open: the launcher stays usable and the toast shows in its own pill under it
      readonly property bool notifTakesPill: notificationModule.active && !spotlight
      readonly property bool notifUnderSpotlight: spotlight
        && notificationModule.active
        && !notifFullscreenMode
        && activeOsd === "" // the OSD drop uses the same spot
        && !fullscreenActive

      readonly property int notifBump: notificationModule.notifications.length > 0
        ? Math.min(ccPanel.notifBump, 130) : 0

      // adjust pill shape conditionally (pill state)
      readonly property real dpi: Config.dpiScale

      // cc width, and the wider box the wifi/bluetooth panel takes over
      readonly property real ccBaseWidth: 390
      readonly property real wifiPanelBoxWidth: 340
      readonly property real wifiPanelHeight: 350
      readonly property real bluetoothPanelBoxWidth: 340
      readonly property real bluetoothPanelHeight: 350
      readonly property real audioOutputPanelBoxWidth: 340
      // fits its rows (42 + 6 spacing), plus header and margins; scrolls past 5 outputs
      readonly property real audioOutputPanelHeight: 54 + 48 * Math.max(1, Math.min(5, AudioOutputs.sinks.length))

      // size of the open panel, 0 when there is none (then the pill is the bar)
      readonly property real openWidth: notifTakesPill ? 0
                     : powerMenu ? 350
                     : controlCenter ? (wifiPanelOpen ? wifiPanelBoxWidth : bluetoothPanelOpen ? bluetoothPanelBoxWidth : audioOutputPanelOpen ? audioOutputPanelBoxWidth : ccBaseWidth)
                     : spotlight ? 328
                     : miniDashboard ? 420
                     : themePicker ? 310
                     : (cliphistOpen && cliphistPreviewing) ? 400
                     : wallpaperSwitcherOpen ? 600
                     : cliphistOpen ? 440
                     : 0
      readonly property real baseWidth: (notifTakesPill && !notifFullscreenMode) ? 370
        : openWidth > 0 ? openWidth
        : row.implicitWidth + (12 * Config.pillScale) + (Config.pillOnHover || !hovered ? 56 : 68) * Config.pillScale

      // the bar stays above every panel, with workspaces and clock (see PanelHeader.qml)
      readonly property bool panelOpen: openWidth > 0
      readonly property real panelGap: 8 * Config.pillScale

      readonly property real barHeight: (row.implicitHeight * Config.pillScale) + 10
      // live height of the bar alone: a notification makes it taller
      property real topHeight: baseHeight
      Behavior on topHeight { NumberAnimation { duration: 225; easing.type: Easing.OutExpo } }
      readonly property real baseHeight: (notifTakesPill && !notifFullscreenMode) ? 60 : barHeight
      readonly property real barRadius: notifTakesPill ? 99 : 20 * Config.pillScale
      // the panel alone. Live, it's whatever is left under the bar
      readonly property real dropHeight: Math.max(0, height - topHeight - panelGap)
      readonly property real openHeight: powerMenu ? 102
                  : wifiPanelOpen ? wifiPanelHeight
                  : bluetoothPanelOpen ? bluetoothPanelHeight
                  : audioOutputPanelOpen ? audioOutputPanelHeight
                  : controlCenter
                      ? Math.max((mprisModule.hasPlayer ? 240 : 118) + notifBump + ccPanel.trayBump)
                  : (cliphistOpen && cliphistPreviewing) ? 380
                  : themePicker ? 320
                  : miniDashboard ? 155
                  : spotlight
                      ? (spotlightLoader.item ? spotlightLoader.item.height + 15 : 250)
                  : wallpaperSwitcherOpen ? 308
                  : cliphistOpen ? 276
                  : 0

      // the contents keep the size of the last panel while the pill absorbs it
      property real panelWidth: 0
      property real panelHeight: 0
      onOpenWidthChanged: if (openWidth > 0) panelWidth = openWidth
      onOpenHeightChanged: if (openHeight > 0) panelHeight = openHeight

      readonly property real baseRadius: notifTakesPill ? 99
        : cliphistOpen && cliphistPreviewing ? 33
        : cliphistOpen ? 28
        : wifiPanelOpen ? 25
        : bluetoothPanelOpen ? 25
        : audioOutputPanelOpen ? 25
        : controlCenter ? (notificationModule.notifications.length > 0
          ? (mprisModule.hasPlayer ? 27 : 25)
          : (mprisModule.hasPlayer ? 26 : 22))
        : spotlight ? 29
        : miniDashboard ? 20
        : themePicker ? 26
        : wallpaperSwitcherOpen ? 30
        : powerMenu ? 22
        : 20 * Config.pillScale

      implicitWidth: baseWidth
      implicitHeight: baseHeight + (panelOpen ? panelGap + openHeight : 0)
      radius: baseRadius
      scale: dpi
      transformOrigin: Item.Top
      // gives way while the OSD drop hangs from it, and springs back (see OsdDrop.pull)
      transform: [
        Scale {
          id: osdDip
          readonly property real pull: osdDrop.calendar ? 0 : osdDrop.pull
          origin.x: box.width / 2
          xScale: 1 - pull * 1.5 / Math.max(1, box.width)
          yScale: 1 + pull / Math.max(1, box.height)
        },
        // same for the mic drop, to the left: the right end (already scaled by dpi) stays put
        Scale {
          origin.x: box.width * (1 + box.dpi) / 2
          xScale: 1 + micDrop.pull / Math.max(1, box.width)
        },
        // and the media one, to the right
        Scale {
          origin.x: box.width * (1 - box.dpi) / 2
          xScale: 1 + mediaDrop.pull / Math.max(1, box.width)
        }
      ]

      Behavior on radius {
          NumberAnimation { duration: 400; easing.type: Easing.InOutCubic }
      }

      property color surface: wifiPanelOpen || bluetoothPanelOpen || audioOutputPanelOpen ? Theme.bgD : bg
      Behavior on surface { ColorAnimation { duration: 250 } }

      onCalendarShownChanged: if (calendarLoader.item) calendarLoader.item.shown = box.calendarShown

      onMiniDashboardChanged: {
          if (!box.miniDashboard) {
              box.calendarShown = false
              if (weatherPopupLoader.item) weatherPopupLoader.item.shown = false
          }
      }

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

        onEntered: box.hovered = true
        onExited: box.hovered = false

        onClicked: (mouse) => {

          // clicking outside power menu buttons closes it
          if (box.powerMenu) {
            box.powerMenu = false
            box.powerMenuInitialAction = ""
            return
          }

          // restrict control center to only accept left click
          if (box.controlCenter) {
            if (mouse.button === Qt.LeftButton) {
                box.controlCenter = false
                box.wifiPanelOpen = false
            }
            return
          }

          // same, cliphist accept middle
          if (box.cliphistOpen) {
            if (mouse.button === Qt.MiddleButton) {
              box.cliphistOpen = false
            }
            return
          }

          // mini dashboard accept only right
          if (box.miniDashboard) {
            if (mouse.button === Qt.RightButton) {
              box.miniDashboard = false
            }
            return
          }

          if (box.wallpaperSwitcherOpen) {
            if (mouse.button !== Qt.LeftButton) {
              return
            }
          }

          // theme picker is modal: clicking the pill area closes it
          // (theme cards handle their own click and apply + close)
          if (box.themePicker) {
            box.themePicker = false
            return
          }

          // left click on a notification showing in the pill opens it
          if (mouse.button === Qt.LeftButton
              && box.notifTakesPill && !notifFullscreenMode) {
            notificationModule.activate(notificationModule.current)
            return
          }

          if (mouse.button === Qt.LeftButton) {
            console.log("Left click detected, opening control center")
            box.controlCenter = !box.controlCenter
            box.spotlight = false
            box.wallpaperSwitcherOpen = false
            box.powerMenu = false
            box.powerMenuInitialAction = ""
          }

          if (mouse.button === Qt.MiddleButton) {
            console.log("Middle click detected, opening cliphist")
            box.spotlight = false
            box.wallpaperSwitcherOpen = false
            box.powerMenu = false
            box.powerMenuInitialAction = ""
            box.cliphistOpen = !box.cliphistOpen
          }

          if (mouse.button === Qt.RightButton) {
              console.log("Right click detected, opening mini dashboard")
              box.spotlight = false
              box.wallpaperSwitcherOpen = false
              box.powerMenu = false
              box.powerMenuInitialAction = ""
              box.miniDashboard = !box.miniDashboard
          }
        }
      }

      // keeps the pill shown while hovered and hides it when the cursor leaves
      HoverHandler {
        id: pillHover
        target: box
        onHoveredChanged: {
          if (hovered) { shellRoot.pillHoverActive = true; hidePillTimer.stop() }
          else if (!revealHover.hovered) hidePillTimer.start()
        }
      }

      Brightness {
          id: brightnessModule
          visible: false
          onBrightnessUpdated: {
              if (!box.controlCenter) box.activeOsd = "brightness"
              osdHideTimer.interval = Config.osdDuration
              osdHideTimer.restart()
          }
      }

      // bar modules and their tooltip
      PillBarModules { id: row }
      TooltipPopup { id: tooltipPopup }

      // notification
      NotificationPopup {
        active: box.notifTakesPill
                && !notifFullscreenMode
        notif: notificationModule.current
      }

      PanelHeader {
        id: panelHeader
        anchors.fill: parent
        open: box.panelOpen
        melt: box.notifTakesPill ? 0 : box.melt
        barHeight: box.barHeight
        room: box.panelWidth
        bar: row
        barWorkspaces: box.barWorkspaces
        barClock: box.barClock
      }

      // every panel goes in here, in the drop below the bar. It has its final size from the start
      // and doesn't move with the drop, which uncovers it as it spreads
      Item {
        id: panels
        readonly property real reveal: Math.max(0, Math.min(1, (box.melt - 0.8) / 0.2))
        anchors.horizontalCenter: parent.horizontalCenter
        y: box.barHeight + box.panelGap - 12 * (1 - reveal)
        width: box.panelWidth
        height: box.panelHeight
        opacity: reveal

        // cliphist opens on middle click
        Item {
          anchors.centerIn: parent
          width: panels.width - 16
          height: panels.height - 16
          opacity: box.cliphistOpen
                   && !notificationModule.active
                   && !box.controlCenter
                   && !box.powerMenu ? 1 : 0
          visible: opacity > 0

          Behavior on opacity {
            SequentialAnimation {
              PauseAnimation { duration: box.cliphistOpen ? 15 : 0 }
              NumberAnimation { duration: 150; easing.type: Easing.OutExpo }
            }
          }

          Loader {
            id: cliphistLoader
            anchors.fill: parent
            active: box.cliphistOpen || parent.opacity > 0
            asynchronous: true

            sourceComponent: Cliphist {
              id: cliphistPanel
              shown: box.cliphistOpen
              onCloseRequested: box.cliphistOpen = false
              onPreviewToggled: (active) => box.cliphistPreviewing = active
            }
          }
        }

        // wallpaper switcher
        Item {
          anchors.centerIn: parent
          width: panels.width - 28
          height: 280
          opacity: box.wallpaperSwitcherOpen
                   && !notificationModule.active
                   && !box.controlCenter
                   && !box.miniDashboard
                   && !box.cliphistOpen
                   && !box.spotlight
                   && !box.powerMenu ? 1 : 0
          visible: opacity > 0

          Behavior on opacity {
            SequentialAnimation {
              PauseAnimation { duration: box.wallpaperSwitcherOpen ? 15 : 0 }
              NumberAnimation { duration: 150; easing.type: Easing.OutExpo }
            }
          }
          Loader {
            id: wallpaperLoader
            anchors.fill: parent
            active: box.wallpaperSwitcherOpen || parent.opacity > 0
            asynchronous: true
            sourceComponent: WallpaperSwitcher {
              shown: box.wallpaperSwitcherOpen
              onCloseRequested: box.wallpaperSwitcherOpen = false
            }
            onLoaded: item.forceActiveFocus()
          }

          Connections {
            target: box
            function onWallpaperSwitcherOpenChanged() {
              if (box.wallpaperSwitcherOpen && wallpaperLoader.item)
                wallpaperLoader.item.forceActiveFocus()
            }
          }
        }

        // spotlight (formerly app launcher) opens through IPC
        Item {
            anchors.centerIn: parent
            width: panels.width - 14
            // height follows spotlight (shrinks with results)
            height: spotlightLoader.item ? spotlightLoader.item.height : 388
            opacity: box.spotlight
                     && !box.controlCenter
                     && !box.miniDashboard
                     && !box.cliphistOpen
                     && !box.powerMenu ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                SequentialAnimation {
                    PauseAnimation { duration: box.spotlight ? 15 : 0 }
                    NumberAnimation { duration: 150; easing.type: Easing.OutExpo }
                }
            }

            Loader {
                id: spotlightLoader
                width: parent.width
                anchors.horizontalCenter: parent.horizontalCenter
                // built on the first open, then kept alive so its app cache/height persist
                // between opens (avoids the open-time fallback -> empty -> full resize race)
                active: box.spotlightLoaded
                asynchronous: true

                sourceComponent: Spotlight {
                    shown: box.spotlight
                    onCloseRequested: box.spotlight = false
                }
            }
        }

        // power menu
        Item {
            anchors.centerIn: parent
            width: panels.width - 25
            height: panels.height - 18
            opacity: box.powerMenu
                     && !notificationModule.active
                     && !box.controlCenter
                     && !box.miniDashboard
                     && !box.cliphistOpen
                     && !box.spotlight
                     && !box.wallpaperSwitcherOpen ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                SequentialAnimation {
                    PauseAnimation { duration: box.powerMenu ? 15 : 0 }
                    NumberAnimation { duration: 150; easing.type: Easing.OutExpo }
                }
            }

            Loader {
                id: powerMenuLoader
                anchors.fill: parent
                active: box.powerMenu || parent.opacity > 0
                asynchronous: true

                sourceComponent: PowerMenu {
                    shown: box.powerMenu
                    initialAction: box.powerMenuInitialAction
                    onCloseRequested: {
                        box.powerMenu = false
                        box.powerMenuInitialAction = ""
                    }
                }
                onLoaded: item.forceActiveFocus()
            }

            Connections {
                target: box
                function onPowerMenuChanged() {
                    if (box.powerMenu && powerMenuLoader.item) {
                        powerMenuLoader.item.initialAction = box.powerMenuInitialAction
                        powerMenuLoader.item.forceActiveFocus()
                    } else if (!box.powerMenu) {
                        box.powerMenuInitialAction = ""
                    }
                }
            }
        }

        // control center opens on left click
        Item {
          anchors.centerIn: parent
          width: panels.width - 24
          opacity: box.controlCenter && !notificationModule.active && !box.powerMenu && !box.wifiPanelOpen && !box.bluetoothPanelOpen && !box.audioOutputPanelOpen ? 1 : 0
          visible: opacity > 0
          height: panels.height - 25

          Behavior on opacity {
            SequentialAnimation {
              PauseAnimation { duration: box.controlCenter ? 15 : 0 }
              NumberAnimation { duration: 150; easing.type: Easing.OutExpo }
            }
          }

          ControlCenterPanel {
            id: ccPanel
            anchors.fill: parent
          }
        }

        // wifi panel, takes over the cc content inside the box
        Item {
          id: wifiPanelHost
          anchors.centerIn: parent
          width: Math.max(0, panels.width - 35)
          height: Math.max(0, panels.height - 25)
          opacity: box.wifiPanelOpen
                   && !notificationModule.active ? 1 : 0
          // not "opacity > 0": an invisible item cannot take focus, and the panel
          // needs it for the escape/arrow/enter handlers
          visible: box.wifiPanelOpen || opacity > 0
          clip: true

          Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutExpo } }

          Loader {
            id: wifiPanelLoader
            anchors.fill: parent
            active: box.wifiPanelLoaded
            asynchronous: true

            sourceComponent: Component {
              WifiPanel {
                id: wifiPanel
                anchors.fill: parent
                shown: box.wifiPanelOpen
                onCloseRequested: box.wifiPanelOpen = false
              }
            }
          }
        }

        // bluetooth panel, takes over the cc content inside the box
        Item {
          id: bluetoothPanelHost
          anchors.centerIn: parent
          width: Math.max(0, panels.width - 35)
          height: Math.max(0, panels.height - 25)
          opacity: box.bluetoothPanelOpen
                   && !notificationModule.active ? 1 : 0
          // not "opacity > 0": an invisible item cannot take focus, and the panel
          // needs it for the escape/arrow/enter handlers
          visible: box.bluetoothPanelOpen || opacity > 0
          clip: true

          Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutExpo } }

          Loader {
            id: bluetoothPanelLoader
            anchors.fill: parent
            active: box.bluetoothPanelLoaded
            asynchronous: true

            sourceComponent: Component {
              BluetoothPanel {
                id: bluetoothPanel
                anchors.fill: parent
                shown: box.bluetoothPanelOpen
                onCloseRequested: box.bluetoothPanelOpen = false
              }
            }
          }
        }

        // audio output panel, takes over the cc content inside the box
        Item {
          id: audioOutputPanelHost
          anchors.centerIn: parent
          width: Math.max(0, panels.width - 35)
          height: Math.max(0, panels.height - 25)
          opacity: box.audioOutputPanelOpen
                   && !notificationModule.active ? 1 : 0
          // not "opacity > 0": an invisible item cannot take focus, and the panel
          // needs it for the escape/arrow/enter handlers
          visible: box.audioOutputPanelOpen || opacity > 0
          clip: true

          Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutExpo } }

          Loader {
            anchors.fill: parent
            active: box.audioOutputPanelLoaded
            asynchronous: true

            sourceComponent: Component {
              AudioOutputPanel {
                anchors.fill: parent
                shown: box.audioOutputPanelOpen
                onCloseRequested: box.audioOutputPanelOpen = false
              }
            }
          }
        }

        // mini dashboard opens on right click
        Item {
          anchors.centerIn: parent
          width: panels.width - 30
          height: panels.height - 30
          opacity: box.miniDashboard
                   && !notificationModule.active
                   && !box.cliphistOpen
                   && !box.powerMenu ? 1 : 0
          visible: opacity > 0

          Behavior on opacity {
            SequentialAnimation {
              PauseAnimation { duration: box.miniDashboard ? 1 : 0 }
              NumberAnimation { duration: 300; easing.type: Easing.OutExpo }
            }
          }

          MouseArea {
              anchors.fill: parent
              acceptedButtons: Qt.LeftButton | Qt.RightButton
              onClicked: (mouse) => {
                  if (mouse.button === Qt.RightButton)
                      box.miniDashboard = !box.miniDashboard
              }
          }

          // only exists while the mini dashboard is open
          Loader {
            id: miniDashboardLoader
            anchors.fill: parent
            active: box.miniDashboard || parent.opacity > 0
            asynchronous: true

            sourceComponent: MiniDashboard {}
          }
        }

        // theme picker pill state
        Item {
          id: themePickerItem
          anchors.centerIn: parent
          width: panels.width - 30
          height: panels.height - 30
          opacity: box.themePicker
                   && !notificationModule.active ? 1 : 0
          visible: opacity > 0

          Behavior on opacity {
            SequentialAnimation {
              PauseAnimation { duration: box.themePicker ? 1 : 0 }
              NumberAnimation { duration: 300; easing.type: Easing.OutExpo }
            }
          }

          Loader {
            id: themePickerLoader
            anchors.fill: parent
            active: box.themePicker || parent.opacity > 0
            asynchronous: true
            sourceComponent: ThemePicker {}
          }

          Connections {
            target: themePickerLoader.item
            function onCloseRequested() { box.themePicker = false }
            function onApplyRequested(name) { Theme.applyTheme(name); box.themePicker = false }
          }
        }
      }

      SystemClock {
        id: clock
        precision: SystemClock.Minutes
      }
    }

    // OSD (volume, brightness, battery): drips out of the pill, see OsdDrop.qml.
    // Outside the input mask on purpose: it is display only, clicks pass through
    OsdDrop {
      id: osdDrop
      // centered in the pill, wherever it is
      x: box.x + box.width / 2 - width / 2
      width: parent.width
      height: parent.height
      z: 1 // over the calendar, which is declared later
      shown: box.activeOsd !== "" && !box.controlCenter
             && !fullscreenActive && !notifFullscreenMode
      unit: box.dpi
      surface: box.surface
      shadow: Config.showShadows

      // the bar's icon (volume, Wi-Fi) leaves it and becomes the OSD's icon. Only while the bar is
      // what the pill shows (not the launcher, a panel...)
      findIcon: () => {
        const module = moduleOf(box.activeOsd || box.lastOsd)
        return module && !box.calendarShown && row.opacity > 0.9 ? module.iconItem : null
      }
      // the bar module that lends its icon
      function moduleOf(osd) {
        return osd === "volume" ? box.volumeModule : osd === "wifi" ? box.networkModule : null
      }
      // on a cable the bar's icon isn't the Wi-Fi one: it turns into it on the way
      homeText: wifiIcon && box.networkModule ? box.networkModule.icon : ""
      homeColor: Theme.netFg
      readonly property bool wifiIcon: box.lastOsd === "wifi"
      iconShown: moduleOf(box.lastOsd) !== null
      iconText: wifiIcon ? wifiOsd.icon : box.volumeModule ? box.volumeModule.icon : ""
      iconColor: wifiIcon ? wifiOsd.iconColor
        : box.volumeModule && box.volumeModule.muted ? box.volumeModule.mutedColor : Theme.fg
      iconOffset: wifiIcon ? wifiOsd.iconOffset : volumeOsd.iconOffset

      // the calendar hangs from the pill too: drip from it when it's open
      readonly property Item calendar: box.calendarShown ? calendarLoader.item : null
      leftPull: calendar ? 0 : micDrop.pull
      rightPull: calendar ? 0 : mediaDrop.pull
      sourceWidth: calendar ? calendar.width : box.width * box.dpi
      sourceHeight: calendar ? calendar.height : (box.panelOpen ? box.dropHeight : box.height) * box.dpi
      sourceRadius: calendar ? calendar.radius : box.radius * box.dpi
      sourceBottom: calendar ? calendarLoader.y + calendar.height : box.y + box.height * box.dpi

      // volume
      OsdBar {
          id: volumeOsd
          drawIcon: false // the drop brings it
          iconFont: Theme.iconFontFamily
          active: box.lastOsd === "volume"
          icon: box.volumeModule ? box.volumeModule.icon : ""
          iconColor: box.volumeModule && box.volumeModule.muted ? box.volumeModule.mutedColor : Theme.fg
          percent: box.volumeModule ? Math.min(box.volumeModule.intendedVol / Config.maxVolume, 1.0) : 0
          muted: box.volumeModule ? box.volumeModule.muted : false
          barWidth: box.volumeModule && box.volumeModule.mutedColor ? 80 : 90
          valueText: box.volumeModule ? (box.volumeModule.muted ? "muted" : box.volumeModule.intendedVol + "%") : ""
      }

      // brightness
      OsdBar {
          active: box.lastOsd === "brightness"
          icon: brightnessModule.icon
          percent: brightnessModule.percent
          valueText: Math.round(brightnessModule.percent * 100) + "%"
          barWidth: 100
      }

      // Wi-Fi turned on or off
      OsdBar {
        id: wifiOsd
        drawIcon: !osdDrop.iconShown // unless the drop brings it
        active: box.lastOsd === "wifi"
        icon: String.fromCodePoint(Networking.wifiEnabled ? 0xeb52 : 0xecfa) // wifi, wifi-off
        iconFont: Theme.iconFontFamily
        iconColor: Networking.wifiEnabled ? Theme.netFg : Theme.fg4
        valueText: Networking.wifiEnabled ? "Wi-Fi activado" : "Wi-Fi desactivado"
        barWidth: 0
        spacing: 5
      }

      // battery
      OsdBar {
        active: box.lastOsd === "battery"
        icon: box.batteryIcon
        iconColor: box.batteryIconColor
        valueText: box.charging ? "Charging" : "Charging stopped"
        barWidth: 0
        spacing: 5 // gap between battery icon and text
      }
    }

    // microphone in use: a drop on the left of the pill, see MicDrop.qml. Display only too
    MicDrop {
      id: micDrop
      anchors.fill: parent
      z: 1
      active: Config.micIndicator && micUsage.active
      opacity: box.opacity // hides along with the pill (fullscreen, pillOnHover)
      unit: box.dpi
      surface: box.surface
      shadow: Config.showShadows
      barHeight: box.barHeight
      sourceTop: box.y
      sourceLeft: box.x - box.width * (box.dpi - 1) / 2 + osdDip.pull * 0.75 * box.dpi
      sourceHeight: (box.topHeight + (box.panelOpen ? 0 : osdDip.pull)) * box.dpi
      sourceRadius: box.barRadius * box.dpi
    }

    // what's playing: a small pill on the right with basic controls, see MediaDrop.qml
    MediaDrop {
      id: mediaDrop
      anchors.fill: parent
      z: 1
      playing: Config.iNeedMediaPlayingPopup && mprisModule.playing
      hasPlayer: Config.iNeedMediaPlayingPopup && mprisModule.hasPlayer
      title: mprisModule.track
      canPrev: mprisModule.canPrev
      canNext: mprisModule.canNext
      seeks: mprisModule.seeks
      onPrevRequested: mprisModule.back()
      onToggleRequested: mprisModule.playPause()
      onNextRequested: mprisModule.forward()
      lingerTime: Config.mediaPopupDuration
      opacity: box.opacity
      unit: box.dpi
      surface: box.surface
      shadow: Config.showShadows
      barHeight: box.barHeight
      sourceTop: box.y
      sourceRight: box.x + box.width * (box.dpi + 1) / 2 - osdDip.pull * 0.75 * box.dpi
      sourceHeight: micDrop.sourceHeight
      sourceRadius: micDrop.sourceRadius
    }

    Binding {
      when: box.volumeModule !== null
      target: box.volumeModule
      property: "lent"
      value: osdDrop.carrying && box.lastOsd === "volume"
    }

    Binding {
      when: box.networkModule !== null
      target: box.networkModule
      property: "lent"
      value: osdDrop.carrying && box.lastOsd === "wifi"
    }

    Connections {
      target: Networking
      // it also changes while the shell learns the initial state
      readonly property double since: Date.now()
      function onWifiEnabledChanged() {
        if (Date.now() - since < 3000 || box.controlCenter) return
        box.activeOsd = "wifi"
        osdHideTimer.interval = Config.osdDuration
        osdHideTimer.restart()
      }
    }

    // secondary pill below the launcher for notifications that arrive while it is
    // open. Outside the input mask on purpose: it is display only, clicks pass through
    Item {
      id: spotlightNotifPill
      readonly property bool shown: box.notifUnderSpotlight
      // slides out from under the launcher
      property real slide: shown ? 0 : -10 * box.dpi
      Behavior on slide { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

      width: 328
      height: 52
      x: (parent.width - width) / 2
      y: box.y + box.height * box.dpi + 8 * box.dpi + slide // stays live while the launcher resizes
      scale: box.dpi
      transformOrigin: Item.Top
      opacity: shown ? 1 : 0
      visible: opacity > 0
      Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

      // the layer lives on the shadow alone so the surface and text stay sharp when scaled
      SoftShadow {
        anchors.fill: parent
        radius: height / 2
        visible: Config.showShadows
      }

      Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: box.surface
      }

      NotificationPopup {
        active: spotlightNotifPill.shown
        // keeps the last notification on screen during the fade out
        notif: fsNotif.displayNotif
      }
    }

    // built on the first open, then freed once it has faded out
    Loader {
      id: calendarLoader
      x: (parent.width - 225 * box.dpi) / 2      // centering lives here now
      y: box.y + box.height * box.dpi + 5 * box.dpi  // stays live while the pill animates
      active: box.calendarShown || (item && item.opacity > 0)
      asynchronous: true

      sourceComponent: CalendarBox {}
      onLoaded: item.shown = box.calendarShown
    }

    Loader {
        id: weatherPopupLoader
        active: false
        asynchronous: false

        sourceComponent: WeatherPopup {
            onShownChanged: if (!shown) closeTimer.start()
        }

        onLoaded: item.shown = true
        Timer {
            id: closeTimer
            interval: 250
            onTriggered: weatherPopupLoader.active = false
        }
    }

    // open calendar when click on date in mini dashboard
    Connections {
      target: miniDashboardLoader.item
      function onToggleCalendar() {
        box.calendarShown = !box.calendarShown
        if (box.calendarShown && calendarLoader.item) calendarLoader.item.resetView()
        if (weatherPopupLoader.item) weatherPopupLoader.item.shown = false
      }
    }

    // open weather when click on weather in mini dashboard
    Connections {
      target: miniDashboardLoader.item
      function onToggleWeather() {
        if (!weatherPopupLoader.active)
          weatherPopupLoader.active = true
        else
          weatherPopupLoader.item.shown = !weatherPopupLoader.item.shown
        box.calendarShown = false
      }
    }

    Connections {
      target: countdownModule
      function onTimerFinished() {
        timerAlarm.ring()
      }
      // starting another countdown also silences the alarm
      function onRunningChanged() {
        if (countdownModule.running) timerAlarm.dismiss()
      }
    }
  }

  MprisModule { id: mprisModule; visible: false }

  CountdownModule { id: countdownModule; visible: false }

  TimerAlarm { id: timerAlarm }

  MicUsage { id: micUsage }

  // only one process can own org.freedesktop.Notifications. Off = another daemon
  // (Noctalia) shows them. Turning it off needs a restart to release the name
  LazyLoader {
    active: Config.notificationServer

    NotificationServer {
      keepOnReload: false
      imageSupported: true
      actionsSupported: true
      actionIconsSupported: true
      bodySupported: true
      bodyMarkupSupported: true
      bodyHyperlinksSupported: true
      bodyImagesSupported: true
      persistenceSupported: true
      onNotification: notif => {
        notif.tracked = true
        notificationModule.enqueue(notif)
      }
    }
  }

  NotificationModule { id: notificationModule; visible: false }

  FullscreenOsd {
    id: fsNotif
    active: notificationModule.active && notifFullscreenMode
    cardWidth: 350 * box.dpi
    cardHeight: 60 * box.dpi

    property var displayNotif: null

    RowLayout {
      Layout.alignment: Qt.AlignVCenter
      spacing: 12 * box.dpi

      Text {
        text: String.fromCodePoint(0xf0f3)
        color: Theme.fg
        font { family: Theme.nerdFontFamily; pixelSize: 17 * box.dpi }
        visible: cardIcon.status !== Image.Ready
      }

      Image {
        id: cardIcon
        width: 23; height: 23
        fillMode: Image.PreserveAspectCrop
        source: {
          if (fsNotif.displayNotif && fsNotif.displayNotif.image) return fsNotif.displayNotif.image
          if (fsNotif.displayNotif && fsNotif.displayNotif.appIcon) {
            return fsNotif.displayNotif.appIcon.startsWith("/")
              ? "file://" + fsNotif.displayNotif.appIcon
              : "image://icon/" + fsNotif.displayNotif.appIcon
          }
          return ""
        }
        sourceSize: Qt.size(23 * box.dpi, 23 * box.dpi)
        visible: status === Image.Ready
      }

      ColumnLayout {
        spacing: 3 * box.dpi

        Text {
          text: fsNotif.displayNotif ? fsNotif.displayNotif.summary : ""
          textFormat: Text.PlainText
          color: Theme.fg
          font { family: Theme.fontFamily; pixelSize: 12 * box.dpi; weight: 700 }
          elide: Text.ElideRight
          Layout.maximumWidth: 240
        }

        Text {
          text: fsNotif.displayNotif ? fsNotif.displayNotif.body.replace(
            /\[([^\]]+)\]\(["']?([^)"']+)["']?\)/g,
            '<a href="$2">$1</a>'
          ) : ""
          textFormat: Text.StyledText
          linkColor: Theme.accent
          color: Theme.fg4
          font { family: Theme.fontFamily; pixelSize: 11 * box.dpi }
          elide: Text.ElideRight
          visible: text !== ""
          Layout.maximumWidth: 240
        }
      }
    }
  }

  Connections {
    target: notificationModule
    function onActiveChanged() {
        if (notificationModule.active) {
            notifFullscreenMode = fullscreenActive
            box.wifiPanelOpen = false
            box.bluetoothPanelOpen = false
            box.audioOutputPanelOpen = false
        } else {
            notifFullscreenMode = false
        }
    }
    function onCurrentChanged() {
      if (notificationModule.current) fsNotif.displayNotif = notificationModule.current
    }
  }

  // volume OSD over fullscreen windows
  FullscreenOsd {
    id: fsVolume
    active: box.activeOsd === "volume"
      && fullscreenActive
      && !notifFullscreenMode
    cardWidth: 220 * box.dpi
    cardHeight: 42 * box.dpi

    readonly property var volModule: box.volumeModule

    RowLayout {
      Layout.alignment: Qt.AlignVCenter
      spacing: 12 * box.dpi

      Text {
        text: fsVolume.volModule ? fsVolume.volModule.icon : ""
        color: fsVolume.volModule && fsVolume.volModule.muted ? fsVolume.volModule.mutedColor : Theme.fg
        font { family: Theme.iconFontFamily; pixelSize: 16 * box.dpi }
      }

      // same bar geometry and fill speed as the pill OSD
      Rectangle {
        width: 90 * box.dpi
        height: 4 * box.dpi
        radius: 2 * box.dpi
        color: Theme.bg1
        Layout.alignment: Qt.AlignVCenter

        Rectangle {
          width: parent.width * (fsVolume.volModule ? Math.min(fsVolume.volModule.intendedVol / Config.maxVolume, 1.0) : 0)
          height: parent.height
          radius: parent.radius
          color: fsVolume.volModule && fsVolume.volModule.muted ? fsVolume.volModule.mutedColor : Theme.fg
          Behavior on width { NumberAnimation { duration: osdSpeed; easing.type: Easing.OutCubic } }
        }
      }

      Text {
        text: fsVolume.volModule ? (fsVolume.volModule.muted ? "muted" : fsVolume.volModule.intendedVol + "%") : ""
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: 10 * box.dpi; weight: 600 }
        Layout.alignment: Qt.AlignVCenter
      }
    }
  }

  // brightness OSD over fullscreen windows
  FullscreenOsd {
    id: fsBrightness
    active: box.activeOsd === "brightness" && fullscreenActive && !notifFullscreenMode
    cardWidth: 220 * box.dpi
    cardHeight: 42 * box.dpi

    RowLayout {
      Layout.alignment: Qt.AlignVCenter
      spacing: 12 * box.dpi

      Text {
        text: brightnessModule.icon
        color: Theme.fg
        font { family: Theme.nerdFontFamily; pixelSize: 16 * box.dpi }
      }

      // same bar geometry and fill speed as the pill OSD
      Rectangle {
        width: 100 * box.dpi
        height: 4 * box.dpi
        radius: 2 * box.dpi
        color: Theme.bg1
        Layout.alignment: Qt.AlignVCenter

        Rectangle {
          width: parent.width * brightnessModule.percent
          height: parent.height
          radius: parent.radius
          color: Theme.fg
          Behavior on width { NumberAnimation { duration: osdSpeed; easing.type: Easing.OutCubic } }
        }
      }

      Text {
        text: Math.round(brightnessModule.percent * 100) + "%"
        color: Theme.fg
        font { family: Theme.fontFamily; pixelSize: 10 * box.dpi; weight: 600 }
        Layout.alignment: Qt.AlignVCenter
      }
    }
  }

  // audio visualizer spectrum process
  Process {
    id: cavaProc
    command: ["sh", "-c", "cava -p \"" + Quickshell.shellDir + "/scripts/cava.conf\""]
    running: shellRoot.cavaAvailable
             && ((Config.showAudioVisuals && box.controlCenter)
                 || (box.revealed && shellRoot.pillHasVisualizer))
    stdout: SplitParser {
      splitMarker: "\n"
      onRead: data => {
        let parts = data.trim().split(";")
        let vals = []
        for (let i = 0; i < 16; i++) {
          let v = Number(parts[i])
          vals.push(isNaN(v) ? 0 : Math.min(100, Math.max(0, v)))
        }
        shellRoot.visualizerValues = vals
      }
    }
  }
}
