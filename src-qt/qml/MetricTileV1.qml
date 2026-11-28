import QtQuick

Rectangle {
    id: tile
    property string iconName: "info"
    property string labelText: ""
    property string valueText: "–"
    property string unitText: ""
    property string subText: ""
    property real barValue: -1
    property color barColor: Theme.accent

    color: Theme.day ? "#70ffffff" : "#8d09131c"
    clip: true

    Column {
        anchors.left: parent.left
        anchors.leftMargin: 11
        anchors.right: parent.right
        anchors.rightMargin: 11
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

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
                font.family: Theme.fontBody
                font.pixelSize: 8
                font.weight: Font.DemiBold
                font.letterSpacing: 0.08
            }
        }

        Item { height: 4 }

        Row {
            spacing: 3
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: tile.valueText
                color: Theme.text
                font.family: Theme.fontDisplay
                font.pixelSize: 15
                font.weight: Font.Medium
                font.letterSpacing: -0.45
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: tile.unitText !== ""
                text: tile.unitText
                color: Theme.text3
                font.family: Theme.fontBody
                font.pixelSize: 8
                font.weight: Font.DemiBold
            }
        }

        Item { height: 3 }

        Rectangle {
            visible: tile.barValue >= 0
            width: parent.width
            height: 3
            radius: 99
            color: Theme.day ? "#12114237" : "#0dffffff"
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, tile.barValue / 100))
                height: parent.height
                radius: 99
                color: tile.barColor
                opacity: 0.75
            }
        }

        Item { height: 3 }

        Text {
            width: parent.width
            text: tile.subText
            color: Theme.text3
            font.family: Theme.fontBody
            font.pixelSize: 8
            elide: Text.ElideRight
        }
    }
}
