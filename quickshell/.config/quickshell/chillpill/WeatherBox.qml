import QtQuick

// The weather, as a block of the general menu: now and the next three days. A click asks again.
Rectangle {
  id: root

  implicitHeight: 131
  radius: 16
  color: area.containsMouse ? Theme.bg4 : Theme.bg2
  scale: area.pressed ? 0.97 : 1
  Behavior on color { ColorAnimation { duration: 150 } }
  Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutQuad } }

  // "2026-12-27" as a local day: new Date() would read it as UTC, the day before here
  function dayName(index, text): string {
    if (index === 0) return "Hoy"
    const p = text.split("-")
    return ["Dom", "Lun", "Mar", "Mié", "Jue", "Vie", "Sáb"][new Date(+p[0], p[1] - 1, +p[2]).getDay()]
  }

  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: if (!WeatherModule.loading) WeatherModule.refresh()
  }

  component Label: Text {
    color: Theme.fg4
    textFormat: Text.PlainText
    font { family: Theme.fontFamily; pixelSize: 9 }
  }

  Text {
    anchors.centerIn: parent
    visible: !WeatherModule.hasData
    text: WeatherModule.loading ? "Cargando el clima\u2026" : "Sin datos del clima"
    color: Theme.fg5
    font { family: Theme.fontFamily; pixelSize: 10 }
  }

  Column {
    anchors { left: parent.left; right: parent.right; margins: 14; verticalCenter: parent.verticalCenter }
    visible: WeatherModule.hasData
    opacity: WeatherModule.loading ? 0.5 : 1
    Behavior on opacity { NumberAnimation { duration: 150 } }
    spacing: 10

    Item {
      width: parent.width
      height: 44
      Text {
        id: sky
        width: 34
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        text: WeatherModule.iconGlyph
        color: WeatherModule.iconColor
        font { family: Theme.nerdFontFamily; pixelSize: 28 }
      }
      Column {
        anchors { left: sky.right; leftMargin: 12; right: details.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
        spacing: 1
        Text {
          text: Math.round(WeatherModule.temp) + WeatherModule.tempUnit
          color: Theme.fg
          font { family: Theme.fontFamily; pixelSize: 19; weight: 700 }
        }
        Label { width: parent.width; elide: Text.ElideRight; text: WeatherModule.summary }
      }
      Column {
        id: details
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 3
        Label { anchors.right: parent.right; text: "Sensación " + Math.round(WeatherModule.feelsLike) + "°" }
        Label { anchors.right: parent.right; text: "Humedad " + WeatherModule.humidity + "%" }
        Label { anchors.right: parent.right; text: "Viento " + Math.round(WeatherModule.windSpeed) + " " + WeatherModule.speedUnit }
      }
    }

    Rectangle { width: parent.width; height: 1; color: Theme.bg5 }

    Row {
      width: parent.width
      Repeater {
        model: WeatherModule.forecast
        Column {
          id: day
          required property var modelData
          required property int index
          width: parent.width / Math.max(1, WeatherModule.forecast.length)
          spacing: 3
          Label { anchors.horizontalCenter: parent.horizontalCenter; text: root.dayName(day.index, day.modelData.date) }
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: day.modelData.iconGlyph
            color: day.modelData.iconColor
            font { family: Theme.nerdFontFamily; pixelSize: 14 }
          }
          Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 4
            Label { text: Math.round(day.modelData.maxTemp) + "°"; color: Theme.fg; font.weight: 700 }
            Label { text: Math.round(day.modelData.minTemp) + "°" }
          }
        }
      }
    }
  }
}
