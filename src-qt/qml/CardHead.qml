import QtQuick

Item {
    id: head
    property string kickerText: ""
    property string titleText: ""
    property string iconName: ""
    property string pillText: ""
    property string pillTone: "muted"
    height: 54

    Column {
        anchors.left: parent.left
        spacing: 5
        Row {
            spacing: 5
            UiIcon {
                visible: head.iconName !== ""
                anchors.verticalCenter: parent.verticalCenter
                name: head.iconName
                iconSize: 12
                variant: "accent"
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: head.kickerText
                color: Theme.text3
                font.family: Theme.fontBody
                font.pixelSize: 10
                font.weight: Font.DemiBold
                font.letterSpacing: 1.0
            }
        }
        Text {
            text: head.titleText
            color: Theme.text
            font.family: Theme.fontDisplay
            font.pixelSize: 16
            font.weight: Font.Medium
            font.letterSpacing: -0.4
        }
    }

    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        visible: head.pillText !== ""
        height: 22
        radius: 99
        color: head.pillTone === "alert" ? Theme.alertSoft : head.pillTone === "warm" ? Theme.warmSoft : Theme.panelSoft
        border.width: 1
        border.color: head.pillTone === "alert" ? Theme.alert
            : head.pillTone === "warm" ? Theme.warm : Theme.line
        Text {
            anchors.centerIn: parent
            text: head.pillText
            color: head.pillTone === "alert" ? Theme.alert : head.pillTone === "warm" ? Theme.warm : Theme.text3
            font.pixelSize: 10
            font.weight: Font.DemiBold
        }
        width: pillLabel.implicitWidth + 16
        Text {
            id: pillLabel
            visible: false
            text: head.pillText
            font.family: Theme.fontBody
            font.pixelSize: 10
            font.weight: Font.DemiBold
            font.letterSpacing: 0.18
        }
    }
}
