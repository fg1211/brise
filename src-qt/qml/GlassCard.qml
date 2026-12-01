import QtQuick
import Qt5Compat.GraphicalEffects

Rectangle {
    id: card
    default property alias content: contentItem.data
    property int pad: 18
    property int cardRadius: Theme.radiusXl
    property bool glass: true
    radius: cardRadius
    clip: true
    layer.enabled: true
    layer.effect: OpacityMask {
        maskSource: Rectangle {
            width: card.width
            height: card.height
            radius: card.cardRadius
            color: "white"
        }
    }
    border.width: 1
    border.color: Theme.day ? "#430d9f86" : "#477deed3"
    color: Theme.day ? "#d9ffffff" : "#a6162936"

    Rectangle {
        anchors.fill: parent
        radius: card.cardRadius
        visible: card.glass
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.day ? "#e6ffffff" : "#b3162936" }
            GradientStop { position: 0.5; color: Theme.day ? "#c8f9fdfc" : "#a00c1924" }
            GradientStop { position: 1; color: Theme.day ? "#d8f0f9f6" : "#b309131c" }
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
