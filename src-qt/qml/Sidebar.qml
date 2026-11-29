import QtQuick

Rectangle {
    id: sidebar
    function tr(key) {
        if (!brise)
            return ""
        var language = brise.language
        return brise.tr(key)
    }

    property var searchOverlay: null
    width: Theme.sidebarWidth
    height: parent ? parent.height : 0
    color: "transparent"
    z: 10

    Rectangle {
        anchors.fill: parent
        visible: brise.viewName !== "weather"
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.day ? "#d3fbfffe" : "#cc0e1f2b" }
            GradientStop { position: 1; color: Theme.day ? "#a0eef8f5" : "#a808121b" }
        }
    }
    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: parent.height * 0.06
        anchors.bottomMargin: parent.height * 0.06
        width: 2
        color: Theme.accent
        opacity: 0.35
        visible: brise.viewName !== "weather"
    }
    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 1
        color: Theme.line
        visible: brise.viewName !== "weather"
    }

    Item {
        id: inner
        anchors.fill: parent
        anchors.topMargin: Theme.compactHeight ? 12 : 20
        anchors.leftMargin: 16
        anchors.rightMargin: 16

        Rectangle {
            id: searchButton
            anchors.top: parent.top
            width: parent.width
            height: 38
            radius: 11
            color: Theme.day ? "#05ffffff" : "#05ffffff"
            border.width: 1
            border.color: Theme.lineStrong
            Row {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 9
                UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "search"; iconSize: 15 }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(0, searchButton.width - 70)
                    text: tr("Ort hinzufügen")
                    color: Theme.text3
                    font.pixelSize: 13
                    elide: Text.ElideRight
                }
            }
            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 9
                anchors.verticalCenter: parent.verticalCenter
                width: 17
                height: 17
                radius: 5
                color: Theme.panelSoft
                Text {
                    anchors.centerIn: parent
                    text: "+"
                    color: Theme.text3
                    font.pixelSize: 12
                }
            }
            MouseArea { anchors.fill: parent; onClicked: searchOverlay.open() }
        }

        Item {
            id: heading
            anchors.top: searchButton.bottom
            anchors.topMargin: 22
            anchors.left: parent.left
            anchors.leftMargin: 2
            anchors.right: parent.right
            anchors.rightMargin: 2
            height: 18
            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: tr("Deine Orte").toUpperCase()
                color: Theme.text3
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 1.1
            }
            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 20 + String(brise.favoriteList.length).length * 5
                height: 18
                radius: 99
                color: Theme.panelSoft
                Text {
                    anchors.centerIn: parent
                    text: brise.favoriteList.length
                    color: Theme.text3
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
            }
        }

        ListView {
            id: favorites
            anchors.top: heading.bottom
            anchors.topMargin: 10
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: bottomBlock.top
            anchors.bottomMargin: 10
            clip: true
            model: brise.favoriteList
            spacing: 5
            delegate: Rectangle {
                width: favorites.width
                height: 58
                radius: 13
                color: rowArea.containsMouse ? Theme.panelSoft : (selected ? Theme.accentSoft : "transparent")
                border.width: selected ? 1 : 0
                border.color: Theme.lineStrong
                property bool selected: brise.currentCity.id === modelData.id

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 3
                    radius: 2
                    color: Theme.accent
                    visible: selected
                }
                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 9
                    Rectangle {
                        width: 34
                        height: 34
                        radius: 10
                        color: Theme.panelSoft
                        WxIcon {
                            anchors.centerIn: parent
                            name: modelData.icon || "cloudy"
                            iconSize: 27
                        }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(128, Math.max(60, favorites.width - 95))
                        spacing: 2
                        Text {
                            text: modelData.name
                            color: Theme.text
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            width: parent.width
                        }
                        Text {
                            text: modelData.state
                            color: Theme.text3
                            font.pixelSize: 11
                            elide: Text.ElideRight
                            width: parent.width
                        }
                    }
                }
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.temperature === null || modelData.temperature === undefined ? "–" : modelData.temperature + "°"
                    color: Theme.text
                    font.family: Theme.fontDisplay
                    font.pixelSize: 17
                    font.weight: Font.Medium
                }
                Rectangle {
                    anchors.top: parent.top
                    anchors.topMargin: 5
                    anchors.right: parent.right
                    anchors.rightMargin: 5
                    width: 19
                    height: 19
                    radius: 6
                    visible: rowArea.containsMouse
                    color: Theme.day ? "#e0f8fcff" : "#b3070f17"
                    UiIcon { anchors.centerIn: parent; name: "x"; iconSize: 11 }
                    MouseArea { anchors.fill: parent; onClicked: brise.removeFavorite(modelData.id) }
                }
                MouseArea {
                    id: rowArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: brise.selectCity(modelData.id)
                }
            }

            Text {
                anchors.centerIn: parent
                visible: brise.favoriteList.length === 0
                text: tr("No places yet — search worldwide and tap the star.")
                color: Theme.text3
                font.pixelSize: 12
                width: Math.min(210, Math.max(120, favorites.width - 24))
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }

        Item {
            id: bottomBlock
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 15
            height: sourceCard.visible ? 214 : 84

            Column {
                anchors.fill: parent
                spacing: 10

                Rectangle {
                    width: parent.width
                    height: 62
                    radius: 13
                    color: Theme.panelSoft
                    border.width: 1
                    border.color: Theme.line
                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 13
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10
                        Rectangle {
                            width: 30
                            height: 30
                            radius: 9
                            color: Theme.skySoft
                            UiIcon { anchors.centerIn: parent; name: "mapPinned"; iconSize: 16; variant: "accent" }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            Text {
                                text: tr("Ganz Deutschland")
                                color: Theme.text
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: tr("21 Städte im Blick")
                                color: Theme.text3
                                font.pixelSize: 10
                            }
                        }
                    }
                    UiIcon {
                        anchors.right: parent.right
                        anchors.rightMargin: 13
                        anchors.verticalCenter: parent.verticalCenter
                        name: "arrowUpRight"
                        iconSize: 13
                    }
                    MouseArea { anchors.fill: parent; onClicked: brise.setView("germany") }
                }

                Rectangle {
                    id: sourceCard
                    width: parent.width
                    height: sourceColumn.implicitHeight + 22
                    visible: !Theme.compactHeight
                    radius: 13
                    color: Theme.day ? "#05ffffff" : "#05ffffff"
                    border.width: 1
                    border.color: Theme.line
                    Column {
                        id: sourceColumn
                        anchors.left: parent.left
                        anchors.leftMargin: 13
                        anchors.right: parent.right
                        anchors.rightMargin: 13
                        anchors.top: parent.top
                        anchors.topMargin: 11
                        spacing: 7
                        Row {
                            width: parent.width
                            spacing: 4
                            UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "shield"; iconSize: 14; variant: "accent" }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: brise.providerLabel
                                color: Theme.text2
                                font.family: Theme.fontDisplay
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 4
                                height: 4
                                radius: 2
                                color: Theme.success
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: tr("Offene Daten").toUpperCase()
                                color: Theme.text3
                                font.pixelSize: 10
                                font.letterSpacing: 0.3
                            }
                        }
                        Text {
                            width: parent.width
                            text: tr("Wetterdaten aus offenen Quellen – DWD und Open-Meteo.")
                            color: Theme.text3
                            font.pixelSize: 10
                            wrapMode: Text.WordWrap
                        }
                        Item {
                            width: parent.width
                            height: 14
                            Text { anchors.left: parent.left; text: tr("Kostenlos, ohne Anmeldung"); color: Theme.text4; font.pixelSize: 10 }
                            Text { anchors.right: parent.right; text: tr("Info"); color: Theme.text2; font.pixelSize: 10 }
                        }
                    }
                }

                Text {
                    visible: !Theme.compactHeight
                    text: tr("Brise") + " " + brise.appVersion
                    color: Theme.text4
                    font.pixelSize: 10
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }
}
