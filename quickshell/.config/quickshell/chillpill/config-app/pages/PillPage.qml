import QtQuick
import "../components"
import ".."

Page {
    Heading { text: "PILL MODULES" }
    ModulesEditor {
        known: ["battery", "volume", "workspaces", "network", "clock", "brightness", "vpn", "notifications", "bluetooth", "audioOutput", "weather", "audioVisualizer", "dongleBattery", "dndIndicator"]
        value: ConfigStore.cfg.pillModules === undefined ? [] : ConfigStore.cfg.pillModules
        onEdited: (v) => ConfigStore.set("pillModules", v)
      }
    Heading { text: "BEHAVIOUR" }
    ToggleRow { label: "Show pill on hover"; hint: "Auto hide the Pill Bar"; value: ConfigStore.get("pillOnHover", false); onEdited: (v) => ConfigStore.set("pillOnHover", v) }
    TextRow { label: "Clock format"; hint: "Qt format string, e.g. hh:mm (10:00) or h:mm AP (10:15 AM)"; fieldWidth: 160; value: ConfigStore.get("clockFormat", "hh:mm"); onEdited: (v) => ConfigStore.set("clockFormat", v) }
    ToggleRow { label: "Show date"; hint: "Short date next to the time. Hovering the clock always shows it"; value: ConfigStore.get("clockShowDate", true); onEdited: (v) => ConfigStore.set("clockShowDate", v) }
    Heading { text: "PRIVACY" }
    ToggleRow { label: "Show sensitive info"; hint: "VPN module's information (City, IP Address etc.) in tooltip"; value: ConfigStore.get("showSensitiveInfo", true); onEdited: (v) => ConfigStore.set("showSensitiveInfo", v) }
}
