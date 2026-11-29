import QtQuick
import QtQuick.Controls
import QtQuick.Window

ApplicationWindow {
    id: win
    visible: true
    title: "Brise"
    minimumWidth: 640
    minimumHeight: 480
    color: Theme.bgDeep
    flags: Qt.Window | Qt.FramelessWindowHint

    function syncTheme() {
        Theme.day = brise.isDay
        Theme.themeName = brise.themeName
        Theme.accentName = brise.accentName
    }

    function syncResponsive() {
        Theme.titlebarHeight = win.height <= 780 ? 46 : 54
        Theme.sidebarWidth = win.width <= 940 ? 216 : win.width <= 1280 ? 242 : 264
        Theme.compactHeight = win.height <= 780
        Theme.veryCompactHeight = win.height <= 640
    }

    Component.onCompleted: {
        syncTheme()
        syncResponsive()
    }
    onWidthChanged: syncResponsive()
    onHeightChanged: syncResponsive()

    Connections {
        target: brise
        function onSettingsChanged() { win.syncTheme() }
        function onOverlayClosed() {
            searchOverlay.close()
            settingsOverlay.close()
        }
    }

    Image {
        id: ambient
        anchors.fill: parent
        z: 0
        source: Theme.day ? Qt.resolvedUrl("../assets/ambient-ref-day.png")
                          : Qt.resolvedUrl("../assets/ambient-ref.png")
        fillMode: Image.Stretch
        smooth: true
        cache: true
    }

    BorderImage {
        id: shellChrome
        anchors.fill: parent
        z: 0
        visible: brise.viewName === "weather"
        source: Theme.day ? Qt.resolvedUrl("../assets/shell-chrome-ref-day.png")
                          : Qt.resolvedUrl("../assets/shell-chrome-ref.png")
        border.left: Theme.sidebarWidth
        border.top: Theme.titlebarHeight
        border.right: 0
        border.bottom: 0
        horizontalTileMode: BorderImage.Stretch
        verticalTileMode: BorderImage.Stretch
        smooth: true
        cache: true
    }

    Column {
        id: shell
        anchors.fill: parent
        z: 1

        TitleBar {
            id: titleBar
            width: win.width
            height: Theme.titlebarHeight
            windowRef: win
            searchOverlay: searchOverlay
            settingsOverlay: settingsOverlay
        }

        Item {
            id: workspace
            width: win.width
            height: win.height - titleBar.height

            Sidebar {
                id: sidebar
                width: win.width > 860 ? Theme.sidebarWidth : 0
                visible: width > 0
                height: workspace.height
                searchOverlay: searchOverlay
            }

            Item {
                id: mainArea
                anchors.left: sidebar.right
                anchors.right: workspace.right
                anchors.top: workspace.top
                anchors.bottom: workspace.bottom
                clip: true

                Loader {
                    id: viewLoader
                    anchors.fill: parent
                    source: brise.viewName === "radar" ? "RadarView.qml"
                        : brise.viewName === "germany" ? "GermanyView.qml"
                        : "WeatherView.qml"
                }
            }
        }
    }

    Rectangle {
        id: toast
        z: 60
        anchors.right: parent.right
        anchors.rightMargin: 22
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 20
        width: Math.min(370, 70 + brise.statusText.length * 6)
        height: 40
        radius: 12
        visible: brise.statusText !== ""
        color: Theme.day ? "#f2ffffff" : "#ed0d1c27"
        border.width: 1
        border.color: Theme.lineStrong
        opacity: visible ? 1 : 0
        Behavior on opacity {
            NumberAnimation { duration: brise.motionEnabled ? 180 : 0 }
        }
        Row {
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 9
            UiIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "info"
                iconSize: 15
                variant: "accent"
            }
            Text {
                id: toastText
                anchors.verticalCenter: parent.verticalCenter
                text: brise.statusText
                color: Theme.text2
                font.family: Theme.fontBody
                font.pixelSize: 12
                elide: Text.ElideRight
                width: Math.min(300, toast.width - 52)
            }
        }
    }

    SearchOverlay {
        id: searchOverlay
        z: 100
    }

    SettingsOverlay {
        id: settingsOverlay
        z: 110
    }

    Shortcut {
        sequence: "Ctrl+K"
        onActivated: searchOverlay.open()
    }
    Shortcut {
        sequence: "Ctrl+,"
        onActivated: settingsOverlay.open()
    }
    Shortcut {
        sequence: "Ctrl+R"
        onActivated: brise.loadWeather(true)
    }
    Shortcut {
        sequence: "1"
        onActivated: brise.setView("weather")
    }
    Shortcut {
        sequence: "2"
        onActivated: brise.setView("radar")
    }
    Shortcut {
        sequence: "3"
        onActivated: brise.setView("germany")
    }
    Shortcut {
        sequence: "Esc"
        onActivated: brise.closeOverlay()
    }
}
