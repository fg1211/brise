import QtQuick

Rectangle {
    id: tile
    property string iconName: "info"
    property string labelText: ""
    property string valueText: "–"
    property string subText: ""
    property real barValue: -1
    property color barColor: Theme.accent

    radius: 0
    color: Theme.day ? "#70ffffff" : "#8d09131c"
    Rectangle { anchors.fill: parent; color: Theme.line; opacity: 0.35 }

    Column {
        anchors.left: parent.left
        anchors.leftMargin: 11
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        Row {
            spacing: 5
            UiIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: tile.iconName
                iconSize: 11
                opacity: 0.8
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: tile.labelText
                color: Theme.text3
                font.pixelSize: 8
            }
        }
        Text {
            text: tile.valueText
            color: Theme.text
            font.family: Theme.fontDisplay
            font.pixelSize: 15
            font.weight: Font.Medium
            font.letterSpacing: -0.4
        }
        Text {
            text: tile.subText
            color: Theme.text4
            font.pixelSize: 8
            elide: Text.ElideRight
            width: 96
        }
        Rectangle {
            visible: tile.barValue >= 0
            width: 96
            height: 3
            radius: 2
            color: Theme.day ? "#12114237" : "#0dffffff"
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, tile.barValue / 100))
                height: parent.height
                radius: 2
                color: tile.barColor
                opacity: 0.75
            }
        }
    }
}
