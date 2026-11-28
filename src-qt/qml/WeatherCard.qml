import QtQuick

Rectangle {
    id: card
    default property alias content: contentItem.data
    property int cardRadius: Theme.radiusXl

    radius: cardRadius
    clip: true
    border.width: 1
    border.color: Theme.line
    color: Theme.day ? "#d1ffffff" : "#ad162735"

    Rectangle {
        anchors.fill: parent
        radius: card.cardRadius
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.day ? "#d1ffffff" : "#ad162735" }
            GradientStop { position: 0.5; color: Theme.day ? "#a8f9fdfc" : "#9e0c1924" }
            GradientStop { position: 1; color: Theme.day ? "#b7f0f9f6" : "#b309131c" }
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 1
        color: Theme.day ? "#ccffffff" : "#0effffff"
    }

    Item {
        id: contentItem
        anchors.fill: parent
    }
}
