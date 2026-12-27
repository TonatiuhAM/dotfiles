import Quickshell
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property var playersList: Mpris.players.values !== undefined ? Mpris.players.values : Mpris.players
    property var activePlayer: resolveActivePlayer()
    property string lastActivePlayerDbusName: ""

    readonly property string track: activePlayer ? (activePlayer.trackTitle || activePlayer.title || "") : ""
    readonly property string artist: {
        if (!activePlayer) return ""
        let a = activePlayer.artist
        if (!a && activePlayer.metadata) a = activePlayer.metadata["xesam:artist"]
        if (a) return Array.isArray(a) ? a.join(", ") : String(a)
        return ""
    }
    readonly property string artUrl: activePlayer ? (activePlayer.trackArtUrl || activePlayer.artUrl || "") : ""
    readonly property bool playing: activePlayer ? activePlayer.playbackState === MprisPlaybackState.Playing : false

    readonly property bool hasPlayer: activePlayer !== null && (
        activePlayer.playbackState === MprisPlaybackState.Playing ||
        activePlayer.playbackState === MprisPlaybackState.Paused
    )

    property real polledPosition: 0
    property real polledLength: 0
    readonly property real progress: polledLength > 0 ? Math.min(polledPosition / polledLength, 1) : 0

    function pollProgress() {
        if (!activePlayer) {
            polledPosition = 0
            polledLength = 0
            return
        }

        root.polledPosition = Number(activePlayer.position) || 0

        // live streams can report a sentinel/garbage duration instead of omitting it
        let totalLen = activePlayer.lengthSupported ? Number(activePlayer.length) || 0 : 0
        root.polledLength = totalLen > 0 && totalLen <= 86400 ? totalLen : 0
    }

    Timer {
        id: positionTimer
        interval: 500
        running: root.hasPlayer
        repeat: true
        triggeredOnStart: true
        onTriggered: root.pollProgress()
    }

    Connections {
        target: root.activePlayer
        function onPositionChanged() { root.pollProgress() }
        function onLengthChanged() { root.pollProgress() }
      }

    function resolveActivePlayer() {
        if (!playersList || playersList.length === 0) return null
        for (let i = 0; i < playersList.length; i++)
            if (playersList[i].playbackState === MprisPlaybackState.Playing)
                return playersList[i]
        const remembered = findByDbus(lastActivePlayerDbusName)
        if (remembered) return remembered
        for (let i = 0; i < playersList.length; i++)
            if (playersList[i].playbackState === MprisPlaybackState.Paused)
                return playersList[i]
        return playersList.length > 0 ? playersList[0] : null
    }

    function findByDbus(name) {
        if (!playersList || !name) return null
        for (let i = 0; i < playersList.length; i++)
            if (playersList[i].dbusName === name) return playersList[i]
        return null
    }

    function playPause() { if (activePlayer && activePlayer.canTogglePlaying) activePlayer.togglePlaying() }
    function next() { if (activePlayer && activePlayer.canGoNext) activePlayer.next() }
    function prev() { if (activePlayer && activePlayer.canGoPrevious) activePlayer.previous() }

    // a lone video has no previous or next: there, back and forward move inside it
    readonly property bool canPrev: activePlayer ? activePlayer.canGoPrevious : false
    readonly property bool canNext: activePlayer ? activePlayer.canGoNext : false
    readonly property bool seeks: activePlayer !== null && !canPrev && !canNext && activePlayer.canSeek
    function back() { if (seeks) activePlayer.seek(-10); else prev() }
    function forward() { if (seeks) activePlayer.seek(10); else next() }

    onActivePlayerChanged: {
        if (activePlayer && activePlayer.dbusName)
            lastActivePlayerDbusName = activePlayer.dbusName
    }
}
