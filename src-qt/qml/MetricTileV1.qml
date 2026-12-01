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

    radius: Theme.radiusSm
    color: Theme.day ? "#70ffffff" : "#8d09141d"
    clip: true

    Column {
        anchors.left: parent.left
        anchors.leftMargin: 11
        anchors.right: parent.right
        anchors.rightMargin: 11
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 1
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
                font.pixelSize: Math.round(8.5)
                font.weight: Font.Medium
                font.letterSpacing: 0.085
            }
        }

        Rectangle { width: parent.width; height: 4; color: "transparent" }

        Row {
            spacing: 3
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: tile.valueText
                color: Theme.text
                font.family: Theme.fontDisplay
                font.pixelSize: Math.round(15.5)
                font.weight: Font.Medium
                font.letterSpacing: -0.465
                lineHeight: 17.05
                lineHeightMode: Text.FixedHeight
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: tile.unitText !== ""
                text: tile.unitText
                color: Theme.text3
                font.family: Theme.fontBody
                font.pixelSize: Math.round(8.5)
                font.weight: Font.Normal
            }
        }

        Rectangle { width: parent.width; height: tile.barValue >= 0 ? 5 : 0; color: "transparent" }

        Rectangle {
            visible: tile.barValue >= 0
            width: parent.width
            height: tile.barValue >= 0 ? 3 : 0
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

        Rectangle { width: parent.width; height: tile.barValue >= 0 ? 3 : 7; color: "transparent" }

        Text {
            width: parent.width
            text: tile.subText
            color: Theme.text3
            font.family: Theme.fontBody
            font.pixelSize: 10
            elide: Text.ElideRight
        }
    }
}
