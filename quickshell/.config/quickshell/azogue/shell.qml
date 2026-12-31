//@ pragma UseQApplication
// Qt picks a single thread with NVIDIA, and that one animates at 60 frames per second on any
// screen. This follows the screen (120 here). Only read when the shell starts
//@ pragma Env QSG_RENDER_LOOP=threaded
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Networking
import QtQuick
import PillBackend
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
      function toggle(): void { box.controlCenter = false; box.cliphistOpen = !box.cliphistOpen; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = false; box.themePicker = false }
      function show(): void { box.controlCenter = false; box.cliphistOpen = true; box.powerMenu = false; }
      function hide(): void { box.cliphistOpen = false }
  }

  IpcHandler {
      target: "controlCenter"
      function toggle(): void { box.controlCenter = !box.controlCenter; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = false; box.themePicker = false }
      function show(): void { box.controlCenter = true; box.cliphistOpen = false; box.powerMenu = false; }
      function hide(): void { box.controlCenter = false }
  }

  IpcHandler {
      target: "notifications"
      function toggle(): void { box.notificationsOpen = !box.notificationsOpen }
      function show(): void { box.notificationsOpen = true }
      function hide(): void { box.notificationsOpen = false }
      function dnd(): void { notificationModule.dndEnabled = !notificationModule.dndEnabled }
  }

  // alias for spotlight
  IpcHandler {
    target: "appLauncher"
    function toggle(): void { box.controlCenter = false; box.cliphistOpen = false; box.spotlight = !box.spotlight; box.wallpaperSwitcherOpen = false; box.powerMenu = false; box.themePicker = false }
    function show(): void { box.controlCenter = false; box.cliphistOpen = false; box.spotlight = true; box.powerMenu = false; }
    function hide(): void { box.spotlight = false; box.wallpaperSwitcherOpen = false }
  }

  IpcHandler {
    target: "theme"
    function toggle(): void { box.themePicker = !box.themePicker; box.controlCenter = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = false }
    function show(): void { box.themePicker = true; box.controlCenter = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = false }
    function hide(): void { box.themePicker = false }
    function apply(name: string): void { Theme.applyTheme(name) }
  }

  IpcHandler {
    target: "spotlight"
    function toggle(): void { box.controlCenter = false; box.cliphistOpen = false; box.spotlight = !box.spotlight; box.wallpaperSwitcherOpen = false; box.powerMenu = false; box.themePicker = false }
    function show(): void { box.controlCenter = false; box.cliphistOpen = false; box.spotlight = true; box.powerMenu = false; }
    function hide(): void { box.spotlight = false; box.wallpaperSwitcherOpen = false }
  }

  IpcHandler {
    target: "wallpaperSwitcher"
    function toggle(): void { box.controlCenter = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = !box.wallpaperSwitcherOpen; box.powerMenu = false; box.themePicker = false }
    function show(): void { box.controlCenter = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = true; box.powerMenu = false; }
    function hide(): void { box.spotlight = false; box.wallpaperSwitcherOpen = false }
  }

  IpcHandler {
    target: "powerMenu"
    function toggle(): void { box.controlCenter = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = !box.powerMenu; if (!box.powerMenu) box.powerMenuInitialAction = ""; box.themePicker = false }
    function show(): void { box.controlCenter = false; box.cliphistOpen = false; box.spotlight = false; box.wallpaperSwitcherOpen = false; box.powerMenu = true }
    function hide(): void { box.powerMenu = false; box.powerMenuInitialAction = "" }
  }

  IpcHandler {
    target: "wifiState"
    function toggle(): void { box.togglePanel("wifi") }
    function show(): void { box.openFromBar("wifi") }
    function hide(): void { if (box.wifiPanelOpen) box.closeSubPanel() }
  }

  IpcHandler {
    target: "bluetoothState"
    function toggle(): void { box.togglePanel("bluetooth") }
    function show(): void { box.openFromBar("bluetooth") }
    function hide(): void { if (box.bluetoothPanelOpen) box.closeSubPanel() }
  }

  IpcHandler {
    target: "audioOutputState"
    function toggle(): void { box.togglePanel("audio") }
    function show(): void { box.openFromBar("audio") }
    function hide(): void { if (box.audioOutputPanelOpen) box.closeSubPanel() }
  }

  function capitalize(str) {
      return str.charAt(0).toUpperCase() + str.slice(1)
  }

  property bool pillHoverActive: false

  property string bg: Theme.bg
  property string fg: Theme.fg
  property string fontFamily: Theme.fontFamily

  // over a fullscreen window the pill is hidden: they show in their own card (fsNotif)
  readonly property bool notifFullscreenMode: fullscreenActive && notificationModule.active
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
    WlrLayershell.keyboardFocus: (box.wifiPanelOpen || box.bluetoothPanelOpen || box.audioOutputPanelOpen || box.cliphistOpen || box.spotlight || box.wallpaperSwitcherOpen || box.themePicker || box.powerMenu || box.notificationsOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None)
    // the whole screen: the drops of the windows go anywhere (WindowDrops.qml). It's click-through, see mask
    implicitHeight: screen ? screen.height - margins.top : 885 * scale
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
      // the countdown, too
      Region {
        intersection: Intersection.Combine
        x: Math.floor(timerDrop.dropLeft); y: Math.floor(box.y)
        width: timerDrop.out && box.visible ? Math.ceil(timerDrop.dropW) : 0
        height: timerDrop.out && box.visible ? Math.ceil(timerDrop.dropH) : 0
      }
      // the player hanging from the music
      Region {
        intersection: Intersection.Combine
        x: Math.floor(mediaPanel.panelLeft); y: Math.floor(mediaPanel.panelTop)
        width: mediaPanel.open && box.visible ? Math.ceil(mediaPanel.dropW) : 0
        height: mediaPanel.open && box.visible ? Math.ceil(mediaPanel.dropH) : 0
      }
      // the notifications
      Region {
        intersection: Intersection.Combine
        x: Math.floor(notifDrops.x + (notifDrops.width - notifDrops.pileWidth) / 2); y: Math.floor(notifDrops.pileTop)
        width: notifDrops.visible ? Math.ceil(notifDrops.pileWidth) : 0
        height: notifDrops.visible ? Math.ceil(notifDrops.pileHeight) : 0
      }
      // top band to catch the cursor while the pill is hidden in pillOnHover
      Region {
        intersection: Intersection.Combine
        x: 0; y: 0
        width: (Config.pillOnHover && !box.revealed) ? Math.ceil(panelWindow.width) : 0
        height: (Config.pillOnHover && !box.revealed) ? Math.ceil(hoverRevealAreaItem.height) : 0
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
      sideRight: box.rightPull * box.dpi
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
      // makes room for the pills on its right (music, countdown): all stay centered together. An open panel is
      // wider and more important, so then the bar goes back to the middle with it
      anchors.horizontalCenterOffset: -Math.round((mediaDrop.extent + timerDrop.extent) / 2 * (1 - melt))
      // how far its right end is stretched by the one that comes out of it
      readonly property real rightPull: mediaDrop.pull + (mediaDrop.out ? 0 : timerDrop.pull)
      readonly property bool revealed: !Config.pillOnHover
        || shellRoot.pillHoverActive
        || controlCenter
        || cliphistOpen
        || spotlight
        || wallpaperSwitcherOpen
        || powerMenu
        || themePicker
        || notificationsOpen
        || (notificationModule.active && !notifFullscreenMode)
        || (activeOsd !== "")
      opacity: revealed && (!fullscreenActive && !notifFullscreenMode) ? 1 : 0

      color: Theme.transparent
      border.width: 0

      Behavior on opacity {
        NumberAnimation { duration: 140; easing.type: Easing.OutExpo }
      }

      visible: opacity > 0
      clip: true

      property var volumeModule: null
      property var networkModule: null
      property var bluetoothModule: null
      property var clockModule: clock
      property Item barClock: null
      property Item barWorkspaces: null

      // changing workspace moves the pill too, as if it pushed the desktop: it's pulled down
      // when the new one comes from above, and squeezed up when it comes from below
      property real wsTug: 0
      property real wsTugTo: 0
      property int lastWs: 0
      readonly property int activeWs: Hyprland.focusedWorkspace?.id ?? 0
      onActiveWsChanged: {
        if (activeWs <= 0) return
        if (lastWs > 0 && lastWs !== activeWs && visible) {
          tug(activeWs > lastWs ? -3 : 4)
        }
        lastWs = activeWs
      }
      function tug(by) {
        wsTugTo = by
        wsTugAnim.restart()
      }
      SequentialAnimation {
        id: wsTugAnim
        NumberAnimation { target: box; property: "wsTug"; to: box.wsTugTo; duration: 80 / Config.animationSpeed; easing.type: Easing.OutQuad }
        NumberAnimation { target: box; property: "wsTug"; to: 0; duration: 320 / Config.animationSpeed; easing.type: Easing.OutElastic; easing.amplitude: 1; easing.period: 0.5 }
      }
      property var vpnModule: null
      property var dongleBatteryModule: null

      property bool tooltipVisible: false
      property string tooltipModule: ""
      property string customTooltipText: ""
      property real tooltipX: 0
      property real tooltipY: 0

      property bool spotlight: false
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

      // a network, bluetooth or sound panel opened from its icon in the bar: closing it goes
      // back to the bar, not to the control center
      property bool panelFromBar: false
      function openFromBar(name) {
        cliphistOpen = spotlight = wallpaperSwitcherOpen = powerMenu = themePicker = false
        wifiPanelOpen = name === "wifi"
        bluetoothPanelOpen = name === "bluetooth"
        audioOutputPanelOpen = name === "audio"
        panelFromBar = true
        controlCenter = true
      }
      function closePanels() {
        controlCenter = cliphistOpen = spotlight = false
        wallpaperSwitcherOpen = powerMenu = themePicker = notificationsOpen = false
      }
      // keyboard shortcuts: same panel as the bar icon, and pressing again closes it
      function togglePanel(name) {
        if (controlCenter && (name === "wifi" ? wifiPanelOpen : name === "audio" ? audioOutputPanelOpen : bluetoothPanelOpen)) controlCenter = false
        else openFromBar(name)
      }

      // another device asks to pair: open the panel, the request is answered there.
      // This also creates the pairing agent at startup instead of on first open
      readonly property bool pairingRequested: BluetoothPairingAgent.requestActive
      onPairingRequestedChanged: if (pairingRequested && !(controlCenter && bluetoothPanelOpen)) openFromBar("bluetooth")

      function closeSubPanel() {
        if (panelFromBar) controlCenter = false
        else wifiPanelOpen = bluetoothPanelOpen = audioOutputPanelOpen = false
      }

      property bool cliphistOpen: false
      property bool wallpaperSwitcherOpen: false
      property bool cliphistPreviewing: false
      property bool powerMenu: false
      property bool themePicker: false
      property string powerMenuInitialAction: ""

      // notification history. It and the other panels close each other from here
      property bool notificationsOpen: false
      readonly property bool otherPanel: controlCenter || cliphistOpen || spotlight
        || wallpaperSwitcherOpen || powerMenu || themePicker
      onOtherPanelChanged: if (otherPanel) notificationsOpen = false
      onNotificationsOpenChanged: if (notificationsOpen) {
        controlCenter = cliphistOpen = spotlight = false
        wallpaperSwitcherOpen = powerMenu = themePicker = false
      }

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
        if (!controlCenter) { panelFromBar = false; wifiPanelOpen = false; bluetoothPanelOpen = false; audioOutputPanelOpen = false }
      }

      onChargingChanged: {
        if (!box.controlCenter) box.activeOsd = "battery"
        osdHideTimer.interval = Config.osdDuration
        osdHideTimer.restart()
        console.log("charging:", box.charging, "level:", box.batteryLevel)
      }

      property string accent: Theme.accent

      // control center UI
      property int sliderHeight: 4
      property int sliderRadius: 4
      property string sliderColor: Theme.sliderBg
      // invisible extra clickable area above/below the thin slider bars
      // (proportional to the bar height, so it scales with sliderHeight)
      property int sliderHitSlop: sliderHeight * 2

      property string activeOsd: "" // volume, brightness, battery, wifi, mic, notice
      // the text of "notice", see Notices.qml
      property var osdNotice: ({ icon: 0, text: "", on: true })
      function showOsd(kind) {
        if (controlCenter) return // the menu already shows it
        activeOsd = kind
        osdHideTimer.interval = Config.osdDuration
        osdHideTimer.restart()
      }
      // keeps the drop's content while it goes back into the pill
      property string lastOsd: ""
      onActiveOsdChanged: if (activeOsd !== "") lastOsd = activeOsd

      Timer {
        id: osdHideTimer
        onTriggered: box.activeOsd = ""
      }

      // --- morph: size, melt and contents move together, as one single mass ---
      readonly property int meltTime: 360 / Config.animationSpeed
      readonly property int absorbTime: 270 / Config.animationSpeed

      // 0 = just the bar, 1 = panel hanging under it. Drives the liquid shape (PillBody), the
      // header and the contents
      property real melt: 0
      onPanelOpenChanged: {
        meltAnim.stop()
        meltAnim.to = panelOpen ? 1 : 0
        // caught halfway: only the time that's left
        meltAnim.duration = (panelOpen ? meltTime : absorbTime) * Math.max(0.4, Math.abs(meltAnim.to - melt))
        // answers at once when opening; closing, it gathers itself before going up
        meltAnim.easing.type = panelOpen ? Easing.OutSine : Easing.InOutSine
        meltAnim.start()
      }
      NumberAnimation { id: meltAnim; target: box; property: "melt" }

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
          anim.duration = Math.max(180, meltTime - elapsed)
          anim.easing.type = elapsed < meltTime * 0.4 ? Easing.InOutQuad : Easing.OutCubic
        } else {
          anim.duration = opening ? meltTime : absorbTime
          anim.easing.type = Easing.BezierSpline
          // opening goes a bit too far and settles, like something with weight
          anim.easing.bezierCurve = opening ? [0.3, 0, 0.15, 1.06, 1, 1] : [0.4, 0, 0.2, 1, 1, 1]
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

      // adjust pill shape conditionally (pill state)
      readonly property real dpi: Config.dpiScale

      // cc width, and the wider box the wifi/bluetooth panel takes over
      readonly property real ccBaseWidth: 634
      readonly property real wifiPanelBoxWidth: 340
      readonly property real wifiPanelHeight: 350
      readonly property real bluetoothPanelBoxWidth: 340
      readonly property real bluetoothPanelHeight: 350
      readonly property real audioOutputPanelBoxWidth: 370
      // fits what it has, up to a limit; then it scrolls
      readonly property real audioOutputPanelHeight: (audioOutputPanelLoader.item ? audioOutputPanelLoader.item.wantedHeight : 300) + 25

      // size of the open panel, 0 when there is none (then the pill is the bar)
      readonly property real openWidth: notificationsOpen ? 420
                     : powerMenu ? 350
                     : controlCenter ? (wifiPanelOpen ? wifiPanelBoxWidth : bluetoothPanelOpen ? bluetoothPanelBoxWidth : audioOutputPanelOpen ? audioOutputPanelBoxWidth : ccBaseWidth)
                     : spotlight ? 328
                     : themePicker ? 310
                     : (cliphistOpen && cliphistPreviewing) ? 400
                     : wallpaperSwitcherOpen ? 820
                     : cliphistOpen ? 440
                     : 0
      readonly property real baseWidth: openWidth > 0 ? openWidth
        : row.implicitWidth + (Config.pillOnHover || !hovered ? 30 : 38) * Config.pillScale

      // the bar stays above every panel, with workspaces and clock (see PanelHeader.qml)
      readonly property bool panelOpen: openWidth > 0
      readonly property real panelGap: 8 * Config.pillScale

      readonly property real barHeight: (row.implicitHeight * Config.pillScale) + 10
      // live height of the bar alone
      property real topHeight: barHeight
      Behavior on topHeight { NumberAnimation { duration: 140; easing.type: Easing.OutExpo } }
      readonly property real barRadius: 20 * Config.pillScale
      // the panel alone. Live, it's whatever is left under the bar
      readonly property real dropHeight: Math.max(0, height - topHeight - panelGap)
      readonly property real openHeight: notificationsOpen ? (notifHistoryLoader.item ? notifHistoryLoader.item.wantedHeight : 200) + 28
                  : powerMenu ? 102
                  : wifiPanelOpen ? wifiPanelHeight
                  : bluetoothPanelOpen ? bluetoothPanelHeight
                  : audioOutputPanelOpen ? audioOutputPanelHeight
                  : controlCenter ? ccPanel.wantedHeight + 25
                  : (cliphistOpen && cliphistPreviewing) ? 380
                  : themePicker ? 320
                  : spotlight
                      ? (spotlightLoader.item ? spotlightLoader.item.height + 15 : 250)
                  : wallpaperSwitcherOpen ? 250
                  : cliphistOpen ? 276
                  : 0

      // the contents keep the size of the last panel while the pill absorbs it
      property real panelWidth: 0
      property real panelHeight: 0
      onOpenWidthChanged: if (openWidth > 0) panelWidth = openWidth
      onOpenHeightChanged: if (openHeight > 0) panelHeight = openHeight

      readonly property real baseRadius: notificationsOpen ? 30
        : cliphistOpen && cliphistPreviewing ? 33
        : cliphistOpen ? 28
        : wifiPanelOpen ? 25
        : bluetoothPanelOpen ? 25
        : audioOutputPanelOpen ? 25
        : controlCenter ? 28
        : spotlight ? 29
        : themePicker ? 26
        : wallpaperSwitcherOpen ? 30
        : powerMenu ? 22
        : 20 * Config.pillScale

      implicitWidth: baseWidth
      implicitHeight: barHeight + (panelOpen ? panelGap + openHeight : 0)
      radius: baseRadius
      scale: dpi
      transformOrigin: Item.Top
      // gives way while the OSD drop hangs from it, and springs back (see OsdDrop.pull)
      transform: [
        Scale {
          id: osdDip
          readonly property real pull: osdDrop.pull + notifDrops.pull + box.wsTug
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
          xScale: 1 + box.rightPull / Math.max(1, box.width)
        }
      ]

      Behavior on radius {
          NumberAnimation { duration: 250; easing.type: Easing.InOutCubic }
      }

      readonly property color surface: bg // the same for the bar and every panel

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton

        onEntered: box.hovered = true
        onExited: box.hovered = false

        onClicked: (mouse) => {

          // the history: only a click on the bar closes it
          if (box.notificationsOpen) {
            if (mouse.y < box.barHeight) box.notificationsOpen = false
            return
          }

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

      PanelHeader {
        id: panelHeader
        anchors.fill: parent
        open: box.panelOpen
        melt: box.melt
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
          anchors.fill: parent
          opacity: box.wallpaperSwitcherOpen
                   && !box.controlCenter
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

        // notification history
        Item {
          anchors.centerIn: parent
          width: panels.width - 28
          height: panels.height - 28
          opacity: box.notificationsOpen ? 1 : 0
          visible: opacity > 0
          Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutExpo } }

          Loader {
            id: notifHistoryLoader
            anchors.fill: parent
            active: box.notificationsOpen || parent.opacity > 0
            asynchronous: true
            sourceComponent: NotificationHistoryPanel {
              module: notificationModule
              now: clock.date
              shown: box.notificationsOpen
              onCloseRequested: box.notificationsOpen = false
            }
            onLoaded: item.forceActiveFocus()
          }
        }

        // power menu
        Item {
            anchors.centerIn: parent
            width: panels.width - 25
            height: panels.height - 18
            opacity: box.powerMenu
                     && !box.controlCenter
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
          opacity: box.controlCenter && !box.powerMenu && !box.wifiPanelOpen && !box.bluetoothPanelOpen && !box.audioOutputPanelOpen ? 1 : 0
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
          opacity: box.wifiPanelOpen ? 1 : 0
          // not "opacity > 0": an invisible item cannot take focus, and the panel
          // needs it for the escape/arrow/enter handlers
          visible: box.wifiPanelOpen || opacity > 0
          clip: true

          Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutExpo } }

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
                onCloseRequested: box.closeSubPanel()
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
          opacity: box.bluetoothPanelOpen ? 1 : 0
          // not "opacity > 0": an invisible item cannot take focus, and the panel
          // needs it for the escape/arrow/enter handlers
          visible: box.bluetoothPanelOpen || opacity > 0
          clip: true

          Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutExpo } }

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
                onCloseRequested: box.closeSubPanel()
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
          opacity: box.audioOutputPanelOpen ? 1 : 0
          // not "opacity > 0": an invisible item cannot take focus, and the panel
          // needs it for the escape/arrow/enter handlers
          visible: box.audioOutputPanelOpen || opacity > 0
          clip: true

          Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutExpo } }

          Loader {
            id: audioOutputPanelLoader
            anchors.fill: parent
            active: box.audioOutputPanelLoaded
            asynchronous: true

            sourceComponent: Component {
              AudioOutputPanel {
                anchors.fill: parent
                shown: box.audioOutputPanelOpen
                volumeModule: box.volumeModule
                onCloseRequested: box.closeSubPanel()
              }
            }
          }
        }

        // theme picker pill state
        Item {
          id: themePickerItem
          anchors.centerIn: parent
          width: panels.width - 30
          height: panels.height - 30
          opacity: box.themePicker ? 1 : 0
          visible: opacity > 0

          Behavior on opacity {
            SequentialAnimation {
              PauseAnimation { duration: box.themePicker ? 1 : 0 }
              NumberAnimation { duration: 190; easing.type: Easing.OutExpo }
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
      // a device name can be long
      restWidth: box.lastOsd === "notice" ? Math.max(200, noticeOsd.contentWidth + 36) : 200
      // centered in the pill, wherever it is
      x: box.x + box.width / 2 - width / 2
      width: parent.width
      height: parent.height
      z: 1
      shown: box.activeOsd !== "" && !box.controlCenter
             && !fullscreenActive && !notifFullscreenMode
      unit: box.dpi
      surface: box.surface
      shadow: Config.showShadows

      // the bar's icon (volume, Wi-Fi) leaves it and becomes the OSD's icon. Only while the bar is
      // what the pill shows (not the launcher, a panel...)
      findIcon: () => {
        const module = moduleOf(box.activeOsd || box.lastOsd)
        return module && row.opacity > 0.9 ? module.iconItem : null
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

      leftPull: micDrop.pull
      rightPull: box.rightPull
      sourceWidth: box.width * box.dpi
      sourceHeight: (box.panelOpen ? box.dropHeight : box.height) * box.dpi
      sourceRadius: box.radius * box.dpi
      sourceBottom: box.y + box.height * box.dpi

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
          valueText: box.volumeModule ? (box.volumeModule.muted ? "Silencio" : box.volumeModule.intendedVol + "%") : ""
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

      // microphone level
      OsdBar {
        active: box.lastOsd === "mic"
        icon: String.fromCodePoint(notices.micMuted ? 0xed16 : 0xeaf0) // microphone, -off
        iconFont: Theme.iconFontFamily
        iconColor: notices.micMuted ? Theme.mutedFg : Theme.fg
        percent: Math.min(1, notices.micVolume)
        muted: notices.micMuted
        mutedFg: Theme.mutedFg
        barWidth: 80
        valueText: notices.micMuted ? "Silencio" : Math.round(notices.micVolume * 100) + "%"
      }

      // Bluetooth, warm light, power profile... just an icon and what happened
      OsdBar {
        id: noticeOsd
        active: box.lastOsd === "notice"
        icon: box.osdNotice.icon ? String.fromCodePoint(box.osdNotice.icon) : ""
        iconFont: Theme.iconFontFamily
        iconColor: box.osdNotice.on ? Theme.accent : Theme.fg4
        valueText: box.osdNotice.text
        barWidth: 0
        spacing: 5
      }

      // battery
      OsdBar {
        active: box.lastOsd === "battery"
        icon: box.batteryIcon
        iconColor: box.batteryIconColor
        valueText: box.charging ? "Cargando" : "Ya no carga"
        barWidth: 0
        spacing: 5 // gap between battery icon and text
      }
    }

    // microphone or camera in use: a drop on the left of the pill, see MicDrop.qml. Display only too
    MicDrop {
      id: micDrop
      anchors.fill: parent
      z: 1
      mic: Config.micIndicator && micUsage.active
      camera: Config.micIndicator && cameraUsage.active
      screen: Config.micIndicator && notices.sharing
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

    // every window that opens comes out of the pill, and goes back to it when closed
    WindowDrops {
      id: windowDrops
      anchors.fill: parent
      z: 1
      enabled: box.visible && box.opacity > 0.9 && !shellRoot.fullscreenActive && !box.panelOpen
      unit: box.dpi
      surface: box.surface
      sourceLeft: micDrop.sourceLeft
      sourceRight: mediaDrop.sourceRight
      sourceTop: box.y
      sourceHeight: micDrop.sourceHeight
      sourceRadius: micDrop.sourceRadius
    }

    Connections {
      target: Hyprland
      function onRawEvent(event) {
        // a special workspace falls from the pill, and goes back up to it
        if (event.name === "activespecial") box.tug(event.data.startsWith(",") ? -3 : 4)
        if (event.name !== "custom" || !event.data.startsWith("azogue-window,")) return
        const [, what, x, y, w, h, shown, fullscreen] = event.data.split(",")
        if (shown !== "1" || fullscreen === "1") return
        const left = x - panelWindow.screen.x, top = y - panelWindow.screen.y - panelWindow.margins.top
        if (what === "open") windowDrops.open(left, top, +w, +h)
        else windowDrops.close(left, top, +w, +h)
      }
    }

    // the whole player, falls from the pill below when its title is clicked
    MediaPanel {
      id: mediaPanel
      anchors.fill: parent
      z: 1
      opacity: box.opacity
      hasPlayer: mprisModule.hasPlayer
      blocked: box.panelOpen
      unit: box.dpi
      surface: box.surface
      shadow: Config.showShadows
      sourceLeft: mediaDrop.dropLeft
      sourceWidth: mediaDrop.dropW
      sourceTop: mediaDrop.centerY - mediaDrop.dropH / 2
      sourceHeight: mediaDrop.dropH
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
      held: mediaPanel.out
      onTitleClicked: {
        box.closePanels()
        mediaPanel.open = !mediaPanel.open
      }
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

    // the countdown: comes out of the music pill if it's there, or else of the main one
    TimerDrop {
      id: timerDrop
      anchors.fill: parent
      z: 1
      running: countdownModule.running
      total: countdownModule.totalSeconds
      remaining: countdownModule.remainingSeconds
      time: countdownModule.formatted()
      onToggleRequested: countdownModule.running ? countdownModule.pause() : countdownModule.resume()
      onCancelRequested: countdownModule.reset()
      opacity: box.opacity
      unit: box.dpi
      surface: box.surface
      shadow: Config.showShadows
      barHeight: box.barHeight
      sourceTop: box.y
      sourceRight: mediaDrop.sourceRight + mediaDrop.extent
      sourceHeight: mediaDrop.out ? box.barHeight * box.dpi : mediaDrop.sourceHeight
      sourceRadius: mediaDrop.out ? sourceHeight / 2 : mediaDrop.sourceRadius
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
        box.showOsd("wifi")
      }
    }

    // notifications: they drip out of the pill too and pile up under it
    NotificationDrops {
      id: notifDrops
      x: osdDrop.x
      width: parent.width
      height: parent.height
      opacity: box.opacity
      visible: opacity > 0
      module: notificationModule
      unit: box.dpi
      surface: Theme.bg
      shadow: Config.showShadows
      lifeTime: Config.notificationDisplayTime
      sourceBottom: osdDrop.sourceBottom
      sourceWidth: osdDrop.sourceWidth
      sourceHeight: osdDrop.sourceHeight
      sourceRadius: osdDrop.sourceRadius
      push: osdDrop.shown ? osdDrop.restHeight + osdDrop.restGap - 2 : 0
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
  NightLight { id: nightLight }

  CountdownModule { id: countdownModule; visible: false }

  TimerAlarm { id: timerAlarm }

  MicUsage { id: micUsage }
  CameraUsage { id: cameraUsage; enabled: Config.micIndicator }

  // screenshots and picked colors: already copied when they get here, this shows them
  Captures {
    id: captures
    onCaptured: (path, width, height) => announceCapture("Captura copiada", width + " × " + height, path, width, height, true)
    onSaved: (path, source, width, height) => announceCapture("Captura guardada", path.replace(/^\/home\/[^/]+/, "~"), source, width, height, false, path)
    onSaveFailed: { box.osdNotice = { icon: 0xeb62, text: "No se pudo guardar la captura", on: false }; box.showOsd("notice") }
    onColorPicked: (color) => notificationModule.announce({
      own: "color", summary: color, body: "Color copiado", swatch: color,
      actions: [{ identifier: "again", text: "Elegir otro", invoke: () => run(["color"]) }]
    })

    function announceCapture(title, text, path, width, height, canSave, savedAs): void {
      const actions = [{ identifier: "edit", text: "Editar", invoke: () => edit(path) }]
      if (canSave) actions.push({ identifier: "save", text: "Guardar", invoke: () => save(path, width, height) })
      if (savedAs) actions.push({ identifier: "folder", text: "Abrir carpeta",
        invoke: () => Quickshell.execDetached(["xdg-open", savedAs.replace(/\/[^/]*$/, "")]) })
      notificationModule.announce({
        own: "capture", summary: title, body: text, preview: path, previewSize: Qt.size(width, height),
        actions: actions, open: () => edit(path)
      })
    }
  }

  // the editor covers the whole screen, on top of the pill it comes from
  LazyLoader {
    active: captures.editing !== ""

    PanelWindow {
      id: editorWindow
      screen: panelWindow.screen
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      WlrLayershell.namespace: "azogue-editor"
      exclusionMode: ExclusionMode.Ignore
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"

      ScreenshotEditor {
        anchors.fill: parent
        // the pill's window starts lower, under its own margin
        readonly property real shift: panelWindow.margins.top
        path: captures.editing
        blurred: captures.blurred
        exportFile: captures.exportFile
        unit: box.dpi
        from: {
          const r = notificationModule.previewRect
          return Qt.rect(r.x, r.y + (r.width > 0 ? shift : 0), r.width, r.height)
        }
        home: Qt.point(box.x + box.width / 2, box.y + box.height * box.dpi + shift)
        onExported: (file, what, width, height) => {
          if (what === "save") captures.save(file, width, height)
          else {
            captures.run(["copy", file])
            captures.announceCapture("Edición copiada", width + " × " + height, file, width, height, true)
          }
        }
        onClosed: captures.endEdit()
        onCaptureAgain: captures.run(["region"])
      }
    }
  }

  Notices {
    id: notices
    warm: nightLight.on
    dnd: notificationModule.dndEnabled
    recording: micUsage.active
    onNotice: (icon, text, on) => { box.osdNotice = { icon: icon, text: text, on: on }; box.showOsd("notice") }
    onMicLevel: box.showOsd("mic")
  }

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
        text: fsVolume.volModule ? (fsVolume.volModule.muted ? "Silencio" : fsVolume.volModule.intendedVol + "%") : ""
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
