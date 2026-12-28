import QtQuick

// Draws over a screenshot. The picture grows from the toast it was in, the tools drop from the
// pill, and both go back to it at the end. Everything drawn is kept in `items`, in pixels of
// the picture; two canvases paint them (what is done, and what the hand is drawing) and a third
// one makes the final image. Same tools and keys as Noctalia's editor.
Item {
  id: root

  property string path
  property string blurred: ""  // the whole picture blurred; the blur tool uncovers pieces of it
  property string exportFile   // where to leave the result
  property rect from: Qt.rect(0, 0, 0, 0) // where the picture was, in this item
  property point home          // bottom of the pill, in this item
  property real unit: 1
  signal exported(string file, string what, int width, int height) // what: "copy" or "save"
  signal closed()
  signal captureAgain()

  // --- tools ---
  readonly property var tools: [
    { id: "move", icon: 0xf22f, key: Qt.Key_M, hint: "Mover lo que dibujaste (M)" },
    { id: "brush", icon: 0xebb8, key: Qt.Key_B, hint: "Pincel (B)" },
    { id: "highlighter", icon: 0xef3f, key: Qt.Key_H, hint: "Subrayador (H)" },
    { id: "line", icon: 0xec40, key: Qt.Key_L, hint: "Línea (L) · con Shift, ángulos exactos" },
    { id: "arrow", icon: 0xea24, key: Qt.Key_A, hint: "Flecha (A) · con Shift, ángulos exactos" },
    { id: "rectangle", icon: 0xed37, key: Qt.Key_S, hint: "Rectángulo (S) · con Shift, cuadrado" },
    { id: "circle", icon: 0xea6b, key: Qt.Key_O, hint: "Elipse (O) · con Shift, círculo" },
    { id: "text", icon: 0xebc5, key: Qt.Key_T, hint: "Texto (T) · Shift + Enter para otra línea" },
    { id: "number", icon: 0xee35, key: Qt.Key_N, hint: "Números en orden (N)" },
    { id: "blur", icon: 0xef8c, key: Qt.Key_U, hint: "Difuminar una zona (U)" },
    { id: "eraser", icon: 0xeb8b, key: Qt.Key_E, hint: "Borrar lo que dibujaste (E)" },
    { id: "crop", icon: 0xea85, key: Qt.Key_C, hint: "Recortar (C) · un clic quita el recorte" }
  ]
  readonly property var colors: ["#ff4d4d", "#ffd23f", "#3ddc84", "#3d9bff", "#ff9330", "#b06bff", "#ffffff", "#111111"]
  readonly property var backdrops: [
    [String(Theme.accent), String(Theme.bg4)], ["#74b9ff", "#a29bfe"], ["#ff9a62", "#f0598b"],
    ["#7be8c1", "#3f9fd8"], ["#4a5060", "#1c1f28"], ["#f7f4ec", "#dcd6c8"]
  ]

  property string tool: "arrow"
  property int color: 0
  property real thick: 4
  property int fill: 0         // 0 none, 1 see-through, 2 opaque
  property bool backdropOn: false
  property int backdrop: 0
  property real backdropPad: 35    // both in percent, see padPx and cornerPx
  property real backdropCorner: 40
  property bool backdropShadow: true
  readonly property real padPx: backdropOn ? Math.round(160 * backdropPad / 100) : 0
  readonly property real cornerPx: backdropOn ? 40 * backdropCorner / 100 : 0
  property string hint: ""

  // --- what is drawn. The lists are replaced, never changed in place ---
  property var items: []
  property var crop: null      // { x, y, w, h }
  property var past: []
  property var future: []
  property var live: null      // what the hand is drawing
  property int hidden: -1      // the one being moved or rewritten: only its live copy is seen
  readonly property bool touched: past.length > 0 || backdropOn

  function commit(newItems, newCrop): void {
    past = past.concat([{ items: items, crop: crop }])
    future = []
    items = newItems
    crop = newCrop
  }
  function undo(): void {
    finishText()
    if (past.length === 0) return
    const last = past[past.length - 1]
    future = future.concat([{ items: items, crop: crop }])
    past = past.slice(0, -1)
    items = last.items
    crop = last.crop
  }
  function redo(): void {
    if (future.length === 0) return
    const next = future[future.length - 1]
    past = past.concat([{ items: items, crop: crop }])
    future = future.slice(0, -1)
    items = next.items
    crop = next.crop
  }
  onItemsChanged: done.requestPaint()
  onHiddenChanged: done.requestPaint()
  onLiveChanged: hand.requestPaint()

  // --- painting, in pixels of the picture ---
  readonly property int pw: Math.max(1, photo.implicitWidth)
  readonly property int ph: Math.max(1, photo.implicitHeight)
  readonly property rect area: crop ? Qt.rect(crop.x, crop.y, crop.w, crop.h) : Qt.rect(0, 0, pw, ph)

  FontMetrics { id: metrics; font { family: Theme.fontFamily; pixelSize: 100; weight: Font.Bold } }
  function textSize(w): real { return Math.round(12 + w * 3.5) }
  function numberRadius(w): real { return 10 + w * 1.8 }
  function bounds(it) { return { x: Math.min(it.x1, it.x2), y: Math.min(it.y1, it.y2), w: Math.abs(it.x2 - it.x1), h: Math.abs(it.y2 - it.y1) } }

  function paintItem(ctx, canvas, it): void {
    ctx.save()
    ctx.lineCap = "round"
    ctx.lineJoin = "round"
    ctx.lineWidth = it.w
    ctx.strokeStyle = it.c
    ctx.fillStyle = it.c
    if (it.t === "brush" || it.t === "highlighter") {
      if (it.t === "highlighter") { ctx.globalAlpha = 0.38; ctx.lineWidth = it.w * 5; ctx.lineCap = "butt" }
      ctx.beginPath()
      const p = it.pts
      ctx.moveTo(p[0], p[1])
      if (p.length === 2) ctx.lineTo(p[0] + 0.1, p[1])
      // through the middle of each pair, so that corners come out round
      for (let i = 2; i < p.length - 2; i += 2)
        ctx.quadraticCurveTo(p[i], p[i + 1], (p[i] + p[i + 2]) / 2, (p[i + 1] + p[i + 3]) / 2)
      if (p.length > 2) ctx.lineTo(p[p.length - 2], p[p.length - 1])
      ctx.stroke()
    } else if (it.t === "line" || it.t === "arrow") {
      let x = it.x2, y = it.y2
      if (it.t === "arrow") {
        const a = Math.atan2(it.y2 - it.y1, it.x2 - it.x1)
        const len = Math.min(10 + it.w * 3, Math.hypot(it.x2 - it.x1, it.y2 - it.y1))
        const half = len * 0.55
        const bx = it.x2 - len * Math.cos(a), by = it.y2 - len * Math.sin(a)
        ctx.beginPath()
        ctx.moveTo(it.x2, it.y2)
        ctx.lineTo(bx - half * Math.sin(a), by + half * Math.cos(a))
        ctx.lineTo(bx + half * Math.sin(a), by - half * Math.cos(a))
        ctx.closePath()
        ctx.fill()
        x = bx + Math.cos(a)
        y = by + Math.sin(a)
      }
      ctx.beginPath()
      ctx.moveTo(it.x1, it.y1)
      ctx.lineTo(x, y)
      ctx.stroke()
    } else if (it.t === "rectangle" || it.t === "circle") {
      const b = bounds(it)
      ctx.beginPath()
      if (it.t === "circle") ctx.ellipse(b.x, b.y, b.w, b.h)
      else ctx.roundedRect(b.x, b.y, b.w, b.h, Math.min(6, b.w / 2), Math.min(6, b.h / 2))
      if (it.f > 0) { ctx.globalAlpha = it.f === 1 ? 0.3 : 1; ctx.fill(); ctx.globalAlpha = 1 }
      ctx.stroke()
    } else if (it.t === "blur") {
      const b = bounds(it)
      const x = Math.max(0, Math.floor(b.x)), y = Math.max(0, Math.floor(b.y))
      const w = Math.min(pw, Math.ceil(b.x + b.w)) - x, h = Math.min(ph, Math.ceil(b.y + b.h)) - y
      if (w > 0 && h > 0) {
        const url = "file://" + blurred
        // never leave it in sight because the blurred copy isn't there
        if (blurred !== "" && canvas.isImageLoaded(url)) ctx.drawImage(url, x, y, w, h, x, y, w, h)
        else { ctx.fillStyle = "#808080"; ctx.fillRect(x, y, w, h) }
      }
    } else if (it.t === "text") {
      const size = textSize(it.w), k = size / 100
      ctx.font = 'bold ' + size + 'px "' + Theme.fontFamily + '"'
      it.s.split("\n").forEach((line, i) => ctx.fillText(line, it.x, it.y + (metrics.ascent + i * metrics.height) * k))
    } else if (it.t === "number") {
      const r = numberRadius(it.w)
      ctx.beginPath()
      ctx.ellipse(it.x - r, it.y - r, 2 * r, 2 * r)
      ctx.fill()
      ctx.font = 'bold ' + Math.round(r * 1.1) + 'px "' + Theme.fontFamily + '"'
      ctx.fillStyle = Qt.color(it.c).hslLightness > 0.6 ? "#111111" : "#ffffff"
      ctx.textAlign = "center"
      ctx.fillText(String(it.n), it.x, it.y + r * 0.4)
    }
    ctx.restore()
  }

  function backdropStyle(ctx, w, h) {
    const g = ctx.createLinearGradient(0, 0, w, h)
    g.addColorStop(0, backdrops[backdrop][0])
    g.addColorStop(1, backdrops[backdrop][1])
    return g
  }
  function roundPath(ctx, x, y, w, h): void {
    const r = Math.min(cornerPx, w / 2, h / 2)
    ctx.beginPath()
    ctx.roundedRect(x, y, w, h, r, r)
  }
  function paintBackdrop(ctx, w, h): void {
    ctx.fillStyle = backdropStyle(ctx, w, h)
    ctx.fillRect(0, 0, w, h)
    if (!backdropShadow) return
    ctx.save()
    // the canvas's own shadow takes seconds on a big picture: this piles up see-through sheets
    const steps = 16, far = Math.max(4, padPx * 0.45), low = padPx * 0.12
    ctx.fillStyle = "rgba(0,0,0,0.024)"
    for (let i = 1; i <= steps; i++) {
      const d = far * i / steps, r = cornerPx + d
      ctx.beginPath()
      ctx.roundedRect(padPx - d, padPx - d + low, w - 2 * padPx + 2 * d, h - 2 * padPx + 2 * d, r, r)
      ctx.fill()
    }
    ctx.restore()
  }

  // --- finding what is under the cursor, the last one drawn first ---
  function near(x, y, ax, ay, bx, by): real {
    const dx = bx - ax, dy = by - ay, d = dx * dx + dy * dy
    const t = d === 0 ? 0 : Math.max(0, Math.min(1, ((x - ax) * dx + (y - ay) * dy) / d))
    return Math.hypot(x - ax - t * dx, y - ay - t * dy)
  }
  function hits(it, x, y): bool {
    const m = Math.max(8, it.w)
    if (it.pts) {
      const reach = it.t === "highlighter" ? it.w * 2.5 + 4 : m
      for (let i = 0; i < it.pts.length; i += 2) {
        const j = Math.min(i + 2, it.pts.length - 2)
        if (near(x, y, it.pts[i], it.pts[i + 1], it.pts[j], it.pts[j + 1]) < reach) return true
      }
      return false
    }
    if (it.t === "line" || it.t === "arrow") return near(x, y, it.x1, it.y1, it.x2, it.y2) < m
    if (it.t === "number") return Math.hypot(x - it.x, y - it.y) < numberRadius(it.w) + 4
    const b = it.t === "text" ? { x: it.x, y: it.y, w: it.tw, h: it.th } : bounds(it)
    return x > b.x - m && x < b.x + b.w + m && y > b.y - m && y < b.y + b.h + m
  }
  function find(x, y): int {
    for (let i = items.length - 1; i >= 0; i--) if (hits(items[i], x, y)) return i
    return -1
  }
  function moved(it, dx, dy) {
    const out = Object.assign({}, it)
    if (it.pts) out.pts = it.pts.map((v, i) => v + (i % 2 ? dy : dx))
    else if (it.x1 !== undefined) { out.x1 += dx; out.x2 += dx; out.y1 += dy; out.y2 += dy }
    else { out.x += dx; out.y += dy }
    return out
  }

  // --- text ---
  property var writing: null // { x, y, index }
  function startText(x, y, index): void {
    const old = index >= 0 ? items[index] : null
    if (old) { color = Math.max(0, colors.indexOf(old.c)); thick = old.w }
    writing = { x: old ? old.x : x, y: old ? old.y : y - textSize(thick) / 2, index: index }
    hidden = index
    writer.text = old ? old.s : ""
    writer.cursorPosition = writer.text.length
    writer.forceActiveFocus()
  }
  function finishText(): void {
    if (!writing) return
    const w = writing
    writing = null
    hidden = -1
    root.forceActiveFocus()
    const s = writer.text.replace(/\s+$/, "")
    const it = { t: "text", x: w.x, y: w.y, s: s, c: colors[color], w: thick, tw: writer.contentWidth, th: writer.contentHeight }
    if (w.index >= 0) {
      const list = items.slice()
      if (s === "") list.splice(w.index, 1)
      else list[w.index] = it
      commit(list, crop)
    } else if (s !== "") commit(items.concat([it]), crop)
  }
  function choose(id): void { finishText(); tool = id; hint = "" }

  // --- the end ---
  property string pending: "" // what to do with the result once it's painted
  function finish(what): void {
    finishText()
    if (pending !== "" || leaving) return
    pending = what
    paper.start()
  }
  property bool leaving: false
  property bool again: false
  function leave(): void {
    if (leaving) return
    leaving = true
    from = Qt.rect(home.x - 30, home.y - 20, 60, 60 * ph / pw) // back into the pill
    exitAnim.start()
  }
  property bool sure: false
  Timer { id: sureTimer; interval: 2500; onTriggered: { root.sure = false; root.hint = "" } }
  function tryLeave(): void {
    if (!touched || sure) { leave(); return }
    sure = true
    hint = "Se perderá lo que dibujaste: Esc otra vez para salir"
    sureTimer.restart()
  }

  // --- motion ---
  property real appear: 0 // 0 = in the toast (or the pill), 1 = in place
  property real drop: 0   // the tools: 0 = in the pill, 1 = below it
  property real spread: 0 // and 0 = a drop, 1 = the whole bar
  ParallelAnimation {
    id: enterAnim
    NumberAnimation { target: root; property: "appear"; to: 1; duration: 340; easing.type: Easing.OutCubic }
    SequentialAnimation {
      NumberAnimation { target: root; property: "drop"; to: 1; duration: 230; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
      NumberAnimation { target: root; property: "spread"; to: 1; duration: 300; easing.type: Easing.OutBack; easing.overshoot: 0.6 }
    }
  }
  SequentialAnimation {
    id: exitAnim
    ParallelAnimation {
      NumberAnimation { target: root; property: "appear"; to: 0; duration: 300; easing.type: Easing.InOutCubic }
      SequentialAnimation {
        NumberAnimation { target: root; property: "spread"; to: 0; duration: 180; easing.type: Easing.InOutCubic }
        NumberAnimation { target: root; property: "drop"; to: 0; duration: 140; easing.type: Easing.InSine }
      }
    }
    ScriptAction { script: { root.closed(); if (root.again) root.captureAgain() } }
  }

  focus: true
  Component.onCompleted: forceActiveFocus()
  Keys.onPressed: (event) => {
    event.accepted = true
    const ctrl = event.modifiers & Qt.ControlModifier, shift = event.modifiers & Qt.ShiftModifier
    if (ctrl) {
      if (event.key === Qt.Key_Z) { if (shift) redo(); else undo() }
      else if (event.key === Qt.Key_Y) redo()
      else if (event.key === Qt.Key_C) finish("copy")
      else if (event.key === Qt.Key_S) finish("save")
      else if (event.key === Qt.Key_R) { again = true; leave() }
      else if (event.key === Qt.Key_0) { zoom = 1; pan = Qt.point(0, 0) }
      else if (event.key === Qt.Key_Plus || event.key === Qt.Key_Equal) zoomAt(1.25, width / 2, middle)
      else if (event.key === Qt.Key_Minus) zoomAt(0.8, width / 2, middle)
      return
    }
    if (event.key === Qt.Key_Escape) { tryLeave(); return }
    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { finish("copy"); return }
    if (event.key === Qt.Key_F) { fill = (fill + 1) % 3; return }
    if (event.text === "[") { thick = Math.max(1, thick - 1); return }
    if (event.text === "]") { thick = Math.min(24, thick + 1); return }
    if (event.key >= Qt.Key_1 && event.key <= Qt.Key_8) { color = event.key - Qt.Key_1; return }
    const found = tools.find(t => t.key === event.key)
    if (found) choose(found.id)
  }

  // --- the picture ---
  readonly property real under: home.y + 78 * unit + (backdropOn ? 60 * unit : 0) // below the tools
  readonly property real middle: (under + height - 30 * unit) / 2
  property real fit: Math.min(2, (width - 80 * unit) / (pw + 2 * padPx), (height - under - 40 * unit) / (ph + 2 * padPx))
  property real zoom: 1
  property point pan: Qt.point(0, 0)
  Behavior on zoom { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
  Behavior on fit { enabled: root.appear === 1; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
  function zoomAt(k, x, y): void {
    const to = Math.max(1, Math.min(8, zoom * k)), r = to / zoom
    const cx = width / 2 + pan.x, cy = middle + pan.y
    pan = to === 1 ? Qt.point(0, 0) : Qt.point(x - (x - cx) * r - width / 2, y - (y - cy) * r - middle)
    zoom = to
  }

  Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.72 * root.appear }

  Item {
    id: sheet
    readonly property real k: root.fit * root.zoom
    readonly property real startK: root.from.width > 0 ? root.from.width / root.pw : 60 / root.pw
    readonly property real startX: root.from.width > 0 ? root.from.x : root.home.x - 30
    readonly property real startY: root.from.width > 0 ? root.from.y : root.home.y - 20
    width: root.pw
    height: root.ph
    transformOrigin: Item.TopLeft
    scale: startK + (k - startK) * root.appear
    x: startX + (root.width / 2 + root.pan.x - width * k / 2 - startX) * root.appear
    y: startY + (root.middle + root.pan.y - height * k / 2 - startY) * root.appear
    opacity: root.leaving ? Math.min(1, root.appear * 3) : 1

    // with a backdrop, what the crop leaves out isn't there at all
    Item {
      id: cutter
      readonly property bool on: root.backdropOn && root.tool !== "crop"
      clip: on
      x: on ? root.area.x : 0
      y: on ? root.area.y : 0
      width: on ? root.area.width : root.pw
      height: on ? root.area.height : root.ph
      Item {
        x: -cutter.x
        y: -cutter.y
        Image {
          id: photo
          source: root.path ? "file://" + root.path : ""
          cache: false
          mipmap: true
          width: root.pw
          height: root.ph
          onStatusChanged: if (status === Image.Ready && !root.leaving) enterAnim.start()
            else if (status === Image.Error) root.closed()
        }
        Canvas {
          id: done
          width: root.pw
          height: root.ph
          onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            root.items.forEach((it, i) => { if (i !== root.hidden) root.paintItem(ctx, done, it) })
          }
          onImageLoaded: requestPaint()
        }
        Canvas {
          id: hand
          width: root.pw
          height: root.ph
          onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            if (root.live && root.live.t !== "crop") root.paintItem(ctx, hand, root.live)
          }
          onImageLoaded: requestPaint()
        }
      }
    }

    TextEdit {
      id: writer
      visible: root.writing !== null
      x: root.writing ? root.writing.x : 0
      y: root.writing ? root.writing.y : 0
      color: root.colors[root.color]
      selectionColor: Theme.accent
      font { family: Theme.fontFamily; pixelSize: root.textSize(root.thick); weight: Font.Bold }
      Rectangle {
        anchors { fill: parent; margins: -4 }
        z: -1
        color: "transparent"
        radius: 4
        border { width: Math.max(1, 1 / sheet.scale); color: Qt.alpha(Theme.accent, 0.8) }
      }
      Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Escape || ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !(event.modifiers & Qt.ShiftModifier))) {
          event.accepted = true
          root.finishText()
        } else if (event.modifiers & Qt.ControlModifier && event.key === Qt.Key_S) {
          event.accepted = true
          root.finish("save")
        }
      }
    }

    // what the crop leaves out
    readonly property rect kept: root.live && root.live.t === "crop"
      ? Qt.rect(root.bounds(root.live).x, root.bounds(root.live).y, root.bounds(root.live).w, root.bounds(root.live).h) : root.area
    readonly property bool cut: !cutter.on && (kept.width < width || kept.height < height)
    Repeater {
      model: sheet.cut ? 4 : 0
      Rectangle {
        required property int index
        readonly property rect k: sheet.kept
        color: "#000000"
        opacity: 0.6
        x: index === 3 ? k.x + k.width : 0
        y: index === 0 ? 0 : index === 1 ? k.y + k.height : k.y
        width: index < 2 ? sheet.width : index === 2 ? k.x : sheet.width - x
        height: index === 0 ? k.y : index === 1 ? sheet.height - y : k.height
      }
    }
    Rectangle {
      visible: sheet.cut
      x: sheet.kept.x; y: sheet.kept.y; width: sheet.kept.width; height: sheet.kept.height
      color: "transparent"
      border { width: Math.max(1, 1.5 / sheet.scale); color: Theme.accent }
    }

    // the backdrop, with a hole where the picture goes
    Canvas {
      id: frame
      visible: root.backdropOn && root.tool !== "crop"
      x: root.area.x - root.padPx
      y: root.area.y - root.padPx
      width: root.area.width + 2 * root.padPx
      height: root.area.height + 2 * root.padPx
      readonly property string look: [root.backdropOn, root.backdrop, root.padPx, root.cornerPx, root.backdropShadow, width, height].join()
      onLookChanged: requestPaint()
      onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        if (!root.backdropOn) return
        root.paintBackdrop(ctx, width, height)
        ctx.globalCompositeOperation = "destination-out"
        ctx.fillStyle = "#000000"
        root.roundPath(ctx, root.padPx, root.padPx, root.area.width, root.area.height)
        ctx.fill()
      }
    }
  }

  onBlurredChanged: if (blurred !== "") { done.loadImage("file://" + blurred); hand.loadImage("file://" + blurred) }

  MouseArea {
    id: mouse
    anchors.fill: parent
    z: -1 // under the text being written
    parent: root
    enabled: root.appear > 0.95 && !root.leaving
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    cursorShape: panning ? Qt.ClosedHandCursor : root.tool === "move" ? Qt.OpenHandCursor
      : root.tool === "text" ? Qt.IBeamCursor : root.tool === "eraser" ? Qt.PointingHandCursor : Qt.CrossCursor
    property bool panning: false
    property point last
    property point start
    property bool erased: false

    function spot(m) {
      const p = mapToItem(sheet, m.x, m.y)
      return Qt.point(Math.max(0, Math.min(root.pw, p.x)), Math.max(0, Math.min(root.ph, p.y)))
    }
    // with Shift: angles of 15°, or as wide as tall
    function end(p, m) {
      const it = root.live
      if (!(m.modifiers & Qt.ShiftModifier)) return p
      const dx = p.x - it.x1, dy = p.y - it.y1
      if (it.t === "line" || it.t === "arrow") {
        const step = Math.PI / 12, a = Math.round(Math.atan2(dy, dx) / step) * step, d = Math.hypot(dx, dy)
        return Qt.point(it.x1 + d * Math.cos(a), it.y1 + d * Math.sin(a))
      }
      const side = Math.min(Math.abs(dx), Math.abs(dy))
      return Qt.point(it.x1 + side * Math.sign(dx), it.y1 + side * Math.sign(dy))
    }
    function erase(p): void {
      const i = root.find(p.x, p.y)
      if (i < 0) return
      const list = root.items.filter((it, n) => n !== i)
      if (erased) root.items = list // one undo for the whole gesture
      else root.commit(list, root.crop)
      erased = true
    }

    onPressed: (m) => {
      last = Qt.point(m.x, m.y)
      if (m.button === Qt.MiddleButton || m.modifiers & Qt.ControlModifier) { panning = true; return }
      const writing = root.writing !== null
      root.finishText()
      root.forceActiveFocus()
      const p = spot(m), c = root.colors[root.color], w = root.thick
      start = p
      switch (root.tool) {
      case "brush": case "highlighter":
        root.live = { t: root.tool, pts: [p.x, p.y], c: c, w: w }; break
      case "text": {
        if (writing) break // that click only ended the one before
        const i = root.find(p.x, p.y)
        root.startText(p.x, p.y, i >= 0 && root.items[i].t === "text" ? i : -1)
        break
      }
      case "number": {
        const n = root.items.reduce((top, it) => it.t === "number" ? Math.max(top, it.n) : top, 0) + 1
        root.commit(root.items.concat([{ t: "number", x: p.x, y: p.y, n: n, c: c, w: w }]), root.crop)
        break
      }
      case "eraser": erased = false; erase(p); break
      case "move":
        root.hidden = root.find(p.x, p.y)
        if (root.hidden >= 0) root.live = root.items[root.hidden]
        break
      default:
        root.live = { t: root.tool, x1: p.x, y1: p.y, x2: p.x, y2: p.y, c: c, w: w, f: root.fill }
      }
    }
    onPositionChanged: (m) => {
      if (!pressed) return
      if (panning) {
        if (root.zoom > 1) root.pan = Qt.point(root.pan.x + m.x - last.x, root.pan.y + m.y - last.y)
        last = Qt.point(m.x, m.y)
        return
      }
      const p = spot(m)
      if (root.tool === "eraser") { erase(p); return }
      if (!root.live) return
      if (root.tool === "move") { root.live = root.moved(root.items[root.hidden], p.x - start.x, p.y - start.y); return }
      if (root.live.pts) { root.live = Object.assign({}, root.live, { pts: root.live.pts.concat([p.x, p.y]) }); return }
      const e = end(p, m)
      root.live = Object.assign({}, root.live, { x2: e.x, y2: e.y })
    }
    onReleased: finishGesture(true)
    onCanceled: finishGesture(false)
    function finishGesture(keep): void {
      panning = false
      const it = root.live, was = root.hidden
      if (!it) { if (!root.writing) root.hidden = -1; return }
      if (root.tool === "move") {
        const list = root.items.slice()
        const same = list[was] === it
        list[was] = it
        if (keep && !same) root.commit(list, root.crop)
        root.hidden = -1
      } else if (keep && it.t === "crop") {
        const b = root.bounds(it)
        const x = Math.round(b.x), y = Math.round(b.y)
        const c = b.w < 6 || b.h < 6 ? null : { x: x, y: y, w: Math.round(b.x + b.w) - x, h: Math.round(b.y + b.h) - y }
        if (c || root.crop) root.commit(root.items, c)
      } else if (keep && (it.pts || Math.hypot(it.x2 - it.x1, it.y2 - it.y1) > 3)) root.commit(root.items.concat([it]), root.crop)
      root.live = null
    }
    onWheel: (wheel) => {
      const up = wheel.angleDelta.y > 0
      if (wheel.modifiers & Qt.ControlModifier) root.zoomAt(up ? 1.2 : 1 / 1.2, wheel.x, wheel.y)
      else root.thick = Math.max(1, Math.min(24, root.thick + (up ? 1 : -1)))
    }
  }

  // --- the final image: painted at its real size, out of sight ---
  Canvas {
    id: paper
    property bool busy: false
    readonly property var needed: ["file://" + root.path].concat(root.blurred ? ["file://" + root.blurred] : [])
    x: -width - 100
    width: busy ? root.area.width + 2 * root.padPx : 1
    height: busy ? root.area.height + 2 * root.padPx : 1
    function start(): void {
      busy = true
      for (const url of needed) if (!isImageLoaded(url)) loadImage(url)
      requestPaint()
    }
    onImageLoaded: requestPaint()
    property bool good: false
    onPaint: {
      const ctx = getContext("2d")
      ctx.reset()
      good = busy && needed.every(url => isImageLoaded(url))
      if (!good) return
      const a = root.area, pad = root.padPx
      if (root.backdropOn) root.paintBackdrop(ctx, width, height)
      ctx.save()
      if (root.cornerPx > 0) root.roundPath(ctx, pad, pad, a.width, a.height)
      else { ctx.beginPath(); ctx.rect(pad, pad, a.width, a.height) }
      ctx.clip()
      ctx.drawImage(needed[0], a.x, a.y, a.width, a.height, pad, pad, a.width, a.height)
      ctx.translate(pad - a.x, pad - a.y)
      for (const it of root.items) root.paintItem(ctx, paper, it)
      ctx.restore()
    }
    onPainted: {
      if (!busy || !good || root.pending === "") return
      const what = root.pending, w = width, h = height
      good = false // once is enough
      const failed = () => {
        root.pending = ""
        busy = false
        root.hint = "No se pudo crear la imagen"
      }
      // not Canvas.save(): Quickshell rewrites file paths and it's left without one
      const asked = grabToImage((result) => {
        if (!result.saveToFile(root.exportFile)) { failed(); return }
        root.pending = ""
        root.exported(root.exportFile, what, w, h)
        root.leave()
      }, Qt.size(w, h))
      if (!asked) failed()
    }
  }

  // --- the tools ---
  component Tool: Rectangle {
    id: button
    property int icon
    property string hint
    property bool on: false
    property bool usable: true
    property color tint: on ? Theme.wsActiveFg : Theme.fg
    signal clicked()
    width: 30
    height: 30
    radius: 15
    color: on ? Theme.accent : area.containsMouse && usable ? Theme.bg4 : "transparent"
    border.width: 0
    opacity: usable ? 1 : 0.35
    scale: area.pressed ? 0.88 : 1
    Behavior on color { ColorAnimation { duration: 120 } }
    Behavior on scale { NumberAnimation { duration: 90 } }
    Text {
      anchors.centerIn: parent
      text: String.fromCodePoint(button.icon)
      color: button.tint
      font { family: Theme.iconFontFamily; pixelSize: 17 }
    }
    MouseArea {
      id: area
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onEntered: root.hint = button.hint
      onExited: if (root.hint === button.hint) root.hint = ""
      onClicked: if (button.usable) button.clicked()
    }
  }
  component Gap: Item { width: 13; height: 30; Rectangle { anchors.centerIn: parent; width: 1; height: 18; color: Theme.bg5 } }

  Rectangle {
    id: bar
    readonly property real fullWidth: buttons.implicitWidth + 20
    width: 40 + (fullWidth - 40) * root.spread
    height: 40
    radius: 20
    color: Theme.bg
    border { width: 1; color: Qt.alpha(Theme.fg, 0.12) }
    clip: true
    transformOrigin: Item.Top
    scale: Math.min(root.unit, (root.width - 40) / fullWidth)
    x: Math.max(0, Math.min(root.width - width, root.home.x - width / 2))
    y: root.home.y - 40 * root.unit + (52 * root.unit) * root.drop
    opacity: Math.min(1, root.drop * 3)
    MouseArea { anchors.fill: parent; onWheel: (wheel) => root.thick = Math.max(1, Math.min(24, root.thick + (wheel.angleDelta.y > 0 ? 1 : -1))) }

    Row {
      id: buttons
      anchors.centerIn: parent
      opacity: Math.max(0, (root.spread - 0.6) / 0.4)
      spacing: 2

      Repeater {
        model: root.tools
        Tool {
          required property var modelData
          icon: modelData.icon
          hint: modelData.hint
          on: root.tool === modelData.id
          onClicked: root.choose(modelData.id)
        }
      }
      Gap {}
      Repeater {
        model: root.colors
        Item {
          id: dot
          required property string modelData
          required property int index
          width: 22
          height: 30
          Rectangle {
            anchors.centerIn: parent
            width: root.color === dot.index ? 18 : 14
            height: width
            radius: width / 2
            color: dot.modelData
            border { width: root.color === dot.index ? 2 : 1; color: root.color === dot.index ? Theme.accent : Qt.alpha(Theme.fg, 0.3) }
            Behavior on width { NumberAnimation { duration: 130; easing.type: Easing.OutBack } }
          }
          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: root.hint = "Color (" + (dot.index + 1) + ")"
            onExited: root.hint = ""
            onClicked: root.color = dot.index
          }
        }
      }
      Gap {}
      Tool { icon: 0xeaf2; hint: "Más delgado ( [ ) o rueda del mouse"; onClicked: root.thick = Math.max(1, root.thick - 1) }
      Item {
        width: 24
        height: 30
        Rectangle {
          anchors.centerIn: parent
          width: Math.max(2, Math.min(24, root.thick))
          height: width
          radius: width / 2
          color: root.colors[root.color]
          border { width: root.color === 7 ? 1 : 0; color: Theme.fg5 }
        }
      }
      Tool { icon: 0xeb0b; hint: "Más grueso ( ] ) o rueda del mouse"; onClicked: root.thick = Math.min(24, root.thick + 1) }
      Tool {
        icon: root.fill === 0 ? 0xeb2c : root.fill === 1 ? 0xeffb : 0xfc40
        hint: ["Figuras sin relleno (F)", "Relleno transparente (F)", "Relleno completo (F)"][root.fill]
        onClicked: root.fill = (root.fill + 1) % 3
      }
      Tool { icon: 0xfd2c; hint: "Poner un fondo alrededor"; on: root.backdropOn; onClicked: root.backdropOn = !root.backdropOn }
      Gap {}
      Tool { icon: 0xeb77; hint: "Deshacer (Ctrl + Z)"; usable: root.past.length > 0; onClicked: root.undo() }
      Tool { icon: 0xeb78; hint: "Rehacer (Ctrl + Shift + Z)"; usable: root.future.length > 0; onClicked: root.redo() }
      Tool { icon: 0xf201; hint: "Tomar otra captura (Ctrl + R)"; onClicked: { root.again = true; root.leave() } }
      Gap {}
      Tool { icon: 0xeb62; hint: "Guardar en Capturas (Ctrl + S)"; onClicked: root.finish("save") }
      Tool { icon: 0xea7a; hint: "Copiar y cerrar (Enter)"; tint: Theme.accent; onClicked: root.finish("copy") }
      Tool { icon: 0xeb55; hint: "Cerrar sin copiar (Esc)"; onClicked: root.tryLeave() }
    }
  }

  // options of the backdrop, or what the button under the cursor does
  Rectangle {
    id: options
    visible: opacity > 0
    opacity: root.backdropOn && root.spread > 0.9 ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 160 } }
    width: optionRow.implicitWidth + 28
    height: 46
    radius: 23
    color: Theme.bg
    border { width: 1; color: Qt.alpha(Theme.fg, 0.12) }
    transformOrigin: Item.Top
    scale: root.unit
    x: root.home.x - width / 2
    y: bar.y + (root.backdropOn ? 48 : 20) * root.unit
    Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
    MouseArea { anchors.fill: parent }
    Row {
      id: optionRow
      anchors.centerIn: parent
      spacing: 14
      Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        Repeater {
          model: root.backdrops
          Rectangle {
            id: look
            required property var modelData
            required property int index
            width: 24
            height: 24
            radius: 12
            gradient: Gradient {
              GradientStop { position: 0; color: look.modelData[0] }
              GradientStop { position: 1; color: look.modelData[1] }
            }
            border { width: root.backdrop === index ? 2 : 0; color: Theme.fg }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.backdrop = look.index }
          }
        }
      }
      Repeater {
        model: [{ name: "Margen", key: "backdropPad" }, { name: "Esquinas", key: "backdropCorner" }]
        Row {
          id: option
          required property var modelData
          anchors.verticalCenter: parent.verticalCenter
          spacing: 8
          Text { anchors.verticalCenter: parent.verticalCenter; text: option.modelData.name; color: Theme.fg4; font { family: Theme.fontFamily; pixelSize: 10 } }
          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 110
            height: 8
            radius: 4
            color: Theme.bg5
            Rectangle { width: Math.max(8, parent.width * root[option.modelData.key] / 100); height: 8; radius: 4; color: Theme.accent }
            MouseArea {
              anchors { fill: parent; margins: -9 }
              cursorShape: Qt.PointingHandCursor
              function set(x) { root[option.modelData.key] = Math.round(Math.max(0, Math.min(1, (x - 9) / 110)) * 100) }
              onPressed: (m) => set(m.x)
              onPositionChanged: (m) => { if (pressed) set(m.x) }
            }
          }
        }
      }
      Tool { icon: 0xeed8; hint: "Sombra"; on: root.backdropShadow; onClicked: root.backdropShadow = !root.backdropShadow }
    }
  }

  Text {
    anchors.horizontalCenter: bar.horizontalCenter
    y: bar.y + (root.backdropOn ? 100 : 46) * root.unit
    opacity: Math.max(0, root.spread * 2 - 1)
    text: root.hint || root.tools.find(t => t.id === root.tool).hint
    color: root.sure ? Theme.warning : "#e8e8e8"
    font { family: Theme.fontFamily; pixelSize: 11 * root.unit; weight: 500 }
  }
}
