import QtQuick
import QtQuick.Window

Rectangle {
    id: bar
    function tr(key) {
        if (!brise)
            return ""
        var language = brise.language
        return brise.tr(key)
    }

    property var windowRef: null
    property var searchOverlay: null
    property var settingsOverlay: null
    width: parent ? parent.width : 0
    height: Theme.titlebarHeight
    color: "transparent"
    z: 30

    Rectangle {
        anchors.fill: parent
        visible: brise.viewName !== "weather"
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.day ? "#f1f7fbef" : "#f0122a38" }
            GradientStop { position: 1; color: Theme.day ? "#e0eef5e1" : "#d108141e" }
        }
    }
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 2
        visible: brise.viewName !== "weather"
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.24; color: Theme.accent }
            GradientStop { position: 0.56; color: Theme.sky }
            GradientStop { position: 1; color: "transparent" }
        }
        opacity: 0.9
    }
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Theme.line
        visible: brise.viewName !== "weather"
    }

    MouseArea {
        anchors.fill: parent
        property real lastX: 0
        property real lastY: 0
        z: -1
        onPressed: {
            lastX = mouseX
            lastY = mouseY
        }
        onPositionChanged: {
            if (!pressed || !bar.windowRef)
                return
            bar.windowRef.x += mouseX - lastX
            bar.windowRef.y += mouseY - lastY
            lastX = mouseX
            lastY = mouseY
        }
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        spacing: 18

        Item {
            id: brandBox
            width: Math.max(126, 24 + 9 + brandName.implicitWidth + brandDegree.implicitWidth
                            + (brandTag.visible ? 9 + brandTag.width : 0))
            height: 30
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 9
                Image {
                    anchors.verticalCenter: parent.verticalCenter
                    source: Qt.resolvedUrl("../assets/logo.svg")
                    width: 24
                    height: 24
                    readonly property int rasterSize: Math.ceil(Math.max(2, Screen.devicePixelRatio || 1))
                    sourceSize.width: 24 * rasterSize
                    sourceSize.height: 24 * rasterSize
                }
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0
                    Text {
                        id: brandName
                        anchors.verticalCenter: parent.verticalCenter
                        text: "brise"
                        color: Theme.text
                        font.family: Theme.fontDisplay
                        font.pixelSize: 20
                        font.letterSpacing: -0.8
                        font.weight: Font.Medium
                    }
                    Text {
                        id: brandDegree
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 1
                        text: "°"
                        color: Theme.accent
                        font.family: Theme.fontDisplay
                        font.pixelSize: 20
                        font.letterSpacing: -0.8
                        font.weight: Font.Medium
                    }
                }
                Rectangle {
                    id: brandTag
                    anchors.verticalCenter: parent.verticalCenter
                    visible: bar.width > 1120
                    width: brandTagText.implicitWidth + 16
                    height: 17
                    radius: 5
                    border.width: 1
                    border.color: Theme.lineStrong
                    color: "transparent"
                    Text {
                        id: brandTagText
                        anchors.centerIn: parent
                        text: brise.providerLabel
                        color: Theme.text2
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        font.letterSpacing: 0.8
                    }
                }
            }
        }

        Rectangle {
            width: navRow.width + 8
            height: 38
            radius: 13
            color: Theme.day ? "#09103631" : "#07ffffff"
            border.width: 1
            border.color: Theme.day ? "#0d103631" : "#0bffffff"
            Row {
                id: navRow
                anchors.centerIn: parent
                spacing: 3
                Repeater {
                    model: [
                        { id: "weather", label: "Wetter", icon: "weather" },
                        { id: "radar", label: "Radar", icon: "radar" },
                        { id: "germany", label: "Deutschland", icon: "map" }
                    ]
                    delegate: Item {
                        width: navButton.implicitWidth
                        height: 30
                        Rectangle {
                            id: navButton
                            anchors.fill: parent
                            radius: 9
                            color: activeNav ? (Theme.day ? "#087a68" : Theme.accent) : (navArea.containsMouse ? Theme.panelSoft : "transparent")
                            border.width: activeNav ? 1 : 0
                            border.color: Theme.accentStrong
                            property bool activeNav: brise.viewName === modelData.id
                            implicitWidth: navContent.implicitWidth + 26
                            implicitHeight: 30
                            Row {
                                id: navContent
                                anchors.centerIn: parent
                                spacing: 7
                                UiIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: modelData.icon
                                    iconSize: 15
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: bar.width > 940
                                    text: tr(modelData.label)
                                    color: navButton.activeNav ? (Theme.day ? "#ffffff" : "#04231e") : Theme.text3
                                    font.family: Theme.fontBody
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                }
                            }
                            MouseArea {
                                id: navArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: brise.setView(modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        Rectangle {
            visible: bar.width > 1280
            width: liveText.implicitWidth + 30
            height: 24
            anchors.verticalCenter: parent.verticalCenter
            radius: 99
            color: Theme.day ? "#05ffffff" : "#05ffffff"
            border.width: 1
            border.color: Theme.line
            Row {
                anchors.centerIn: parent
                spacing: 6
                Rectangle {
                    width: 5
                    height: 5
                    radius: 3
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.success
                }
                Text {
                    id: liveText
                    anchors.verticalCenter: parent.verticalCenter
                    text: brise.providerLabel + " " + tr("Daten aktuell")
                    color: Theme.text2
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
            }
        }

        Item {
            visible: bar.width > 1120
            width: clockText.implicitWidth + dateText.implicitWidth + 19
            height: 30
            anchors.verticalCenter: parent.verticalCenter
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 7
                Text {
                    id: clockText
                    anchors.verticalCenter: parent.verticalCenter
                    text: brise.clockTime
                    color: Theme.text
                    font.family: Theme.fontDisplay
                    font.pixelSize: 14
                    font.weight: Font.Medium
                }
                Text {
                    id: dateText
                    anchors.verticalCenter: parent.verticalCenter
                    text: brise.clockDate
                    color: Theme.text3
                    font.pixelSize: 10
                }
            }
            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 1
                color: Theme.line
            }
        }

        Rectangle {
            id: commandTrigger
            width: searchLabel.visible ? 132 : 74
            height: 32
            anchors.verticalCenter: parent.verticalCenter
            radius: 9
            color: Theme.day ? "#07ffffff" : "#07ffffff"
            border.width: 1
            border.color: Theme.line
            Row {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "search"; iconSize: 14 }
                Text {
                    id: searchLabel
                    visible: bar.width > 1120
                    text: tr("Suche")
                    color: Theme.text3
                    font.pixelSize: 12
                }
                Rectangle {
                    width: Math.max(18, shortcutText.implicitWidth + 10)
                    height: 18
                    radius: 5
                    color: Theme.day ? "#0d0f3230" : "#0bffffff"
                    border.width: 1
                    border.color: Theme.day ? "#0d0f3230" : "#0fffffff"
                    Text {
                        id: shortcutText
                        anchors.centerIn: parent
                        text: tr("Strg K")
                        color: Theme.text3
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }
                }
            }
            MouseArea { anchors.fill: parent; onClicked: searchOverlay.open() }
        }

        Item {
            width: 32
            height: 32
            anchors.verticalCenter: parent.verticalCenter
            Rectangle {
                anchors.fill: parent
                radius: 9
                color: settingsHover.containsMouse ? Theme.panelSoft : "transparent"
                border.width: 1
                border.color: settingsHover.containsMouse ? Theme.line : "transparent"
                UiIcon { anchors.centerIn: parent; name: "sliders"; iconSize: 16 }
            }
            MouseArea {
                id: settingsHover
                anchors.fill: parent
                hoverEnabled: true
                onClicked: settingsOverlay.open()
            }
        }

        Row {
            spacing: 0
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: ["minimize", "maximize", "close"]
                delegate: Item {
                    width: bar.width > 940 ? 44 : 38
                    height: bar.height
                    Rectangle {
                        anchors.fill: parent
                        radius: 9
                        color: index === 2
                            ? (winArea.closeArea ? "#cf4b40" : "transparent")
                            : (winArea.containsMouse ? (Theme.day ? "#0f0a2d2d" : "#0fffffff") : "transparent")
                        UiIcon {
                            anchors.centerIn: parent
                            name: modelData
                            iconSize: 15
                        }
                    }
                    MouseArea {
                        id: winArea
                        anchors.fill: parent
                        hoverEnabled: true
                        property bool closeArea: index === 2 && containsMouse
                        onClicked: {
                            if (index === 0) bar.windowRef.showMinimized()
                            else if (index === 1) {
                                if (bar.windowRef.visibility === Window.Maximized) bar.windowRef.showNormal()
                                else bar.windowRef.showMaximized()
                            } else bar.windowRef.close()
                        }
                    }
                }
            }
        }
    }
}
