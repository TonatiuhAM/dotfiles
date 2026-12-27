import QtQuick

// Crossed bell in the bar, only while "do not disturb" is on. A click turns it off
Text {
  readonly property bool wanted: notificationModule.dndEnabled
  text: String.fromCodePoint(0xece9) // bell-off
  color: Theme.accent
  font { family: Theme.iconFontFamily; pixelSize: 14 * Config.pillScale }
}
