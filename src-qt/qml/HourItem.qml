import QtQuick

Item {
    id: hourItem
    property var hour: ({})
    property bool now: false
    width: 57
    height: 82

    Column {
        anchors.fill: parent
        anchors.topMargin: 6
        anchors.bottomMargin: 5
        spacing: 4
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: brise.shortTime(hour.timestamp)
            color: now ? Theme.accent : Theme.text3
            font.pixelSize: 8
            font.weight: now ? Font.DemiBold : Font.Normal
        }
        WxIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: hour.icon || "cloudy"
            iconSize: 28
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: brise.formatTemp(hour.temperature)
            color: Theme.text
            font.family: Theme.fontDisplay
            font.pixelSize: 13
            font.weight: Font.Medium
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 2
            UiIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "droplet"
                iconSize: 8
                opacity: hour.probability && hour.probability >= 20 ? 1 : 0.45
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: hour.probability ? Math.round(hour.probability) + " %" : ""
                color: hour.probability && hour.probability >= 20 ? Theme.sky : Theme.text4
                font.pixelSize: 8
            }
        }
    }
}
