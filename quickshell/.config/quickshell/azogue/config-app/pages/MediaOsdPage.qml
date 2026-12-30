import QtQuick
import "../components"
import ".."

Page {
    ToggleRow { label: "Media pill"; hint: "Small pill on the right with basic controls and the title while something plays"; value: ConfigStore.get("iNeedMediaPlayingPopup", true); onEdited: (v) => ConfigStore.set("iNeedMediaPlayingPopup", v) }
    NumRow { label: "Media pill: stays after pausing"; from: 200; to: 30000; step: 100; suffix: "ms"; value: ConfigStore.get("mediaPopupDuration", 5000); onEdited: (v) => ConfigStore.set("mediaPopupDuration", v) }
    NumRow { label: "OSD duration"; hint: "On Screen Display"; from: 100; to: 10000; step: 100; suffix: "ms"; value: ConfigStore.get("osdDuration", 800); onEdited: (v) => ConfigStore.set("osdDuration", v) }
    ToggleRow { label: "Microphone indicator"; hint: "Drop beside the pill while an app uses the mic"; value: ConfigStore.get("micIndicator", true); onEdited: (v) => ConfigStore.set("micIndicator", v) }
    NumRow { label: "Max volume"; hint: "Above 100 enables software boost"; from: 50; to: 200; step: 5; suffix: "%"; value: ConfigStore.get("maxVolume", 100); onEdited: (v) => ConfigStore.set("maxVolume", v) }
    Heading { text: "TIMER PRESETS (MINUTES)" }
    NumChips { suffix: "m"; value: ConfigStore.get("timerPresets", []); onEdited: (v) => ConfigStore.set("timerPresets", v) }
}
