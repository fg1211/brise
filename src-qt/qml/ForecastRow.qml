import QtQuick

Item {
    id: row
    function tr(key) {
        if (!brise)
            return ""
        var language = brise.language
        return brise.tr(key)
    }

    property var day: ({})
    property int index: 0
    property real minValue: 0
    property real maxValue: 30
    height: 44

    Rectangle {
        anchors.left: parent.left
        anchors.leftMargin: 9
        anchors.right: parent.right
        anchors.rightMargin: 9
        anchors.top: parent.top
        height: 1
        color: Theme.line
        visible: row.index > 0
    }
    Rectangle {
        anchors.fill: parent
        radius: 10
        color: row.index === 0 ? Theme.accentSoft : (mouse.containsMouse ? Theme.panelSoft : "transparent")
        opacity: row.index === 0 ? 0.45 : 1
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 9
        anchors.right: parent.right
        anchors.rightMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        Column {
            width: 70
            anchors.verticalCenter: parent.verticalCenter
            Text {
                text: row.index === 0 ? tr("Heute") : row.index === 1 ? tr("Morgen") : brise.weekdayName(row.day.date, true)
                color: Theme.text
                font.pixelSize: 12
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                text: brise.shortDate(row.day.date)
                color: Theme.text3
                font.pixelSize: 8
            }
        }
        WxIcon {
            anchors.verticalCenter: parent.verticalCenter
            name: row.day.icon || "cloudy"
            iconSize: 30
        }
        Column {
            width: 130
            anchors.verticalCenter: parent.verticalCenter
            Text {
                text: brise.conditionText(row.day.condition, row.day.icon || "")
                color: Theme.text2
                font.pixelSize: 10
                elide: Text.ElideRight
            }
            Row {
                spacing: 3
                anchors.verticalCenter: parent.verticalCenter
                UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "droplet"; iconSize: 8 }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.day.probability ? Math.round(row.day.probability) + " %" : (row.day.precipitation > 0 ? brise.formatPrecip(row.day.precipitation) : tr("trocken"))
                    color: row.day.probability && row.day.probability >= 20 ? Theme.sky : Theme.text4
                    font.pixelSize: 8
                }
            }
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 90
            height: 4
            radius: 2
            color: Theme.day ? "#12114237" : "#0dffffff"
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: parent.width * Math.max(0, Math.min(1, ((row.day.low || row.minValue) - row.minValue) / Math.max(1, row.maxValue - row.minValue)))
                width: Math.max(8, parent.width * Math.max(0.08, Math.min(1, ((row.day.high || row.maxValue) - (row.day.low || row.minValue)) / Math.max(1, row.maxValue - row.minValue))))
                height: 4
                radius: 2
                color: Theme.sky
                opacity: 0.82
            }
        }
        Item { width: Math.max(0, parent.width - 510); height: 1 }
        Text {
            width: 44
            anchors.verticalCenter: parent.verticalCenter
            text: brise.formatTemp(row.day.low)
            color: Theme.text3
            font.pixelSize: 10
            horizontalAlignment: Text.AlignRight
        }
        Text {
            width: 45
            anchors.verticalCenter: parent.verticalCenter
            text: brise.formatTemp(row.day.high)
            color: Theme.text
            font.family: Theme.fontDisplay
            font.pixelSize: 13
            font.weight: Font.Medium
            horizontalAlignment: Text.AlignRight
        }
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true }
}
