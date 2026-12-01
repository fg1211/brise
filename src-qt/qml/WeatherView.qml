import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

Item {
    id: view

    property var wx: brise.weatherData || ({})
    property var current: wx.current || ({})
    property var sun: wx.sun || ({})
    property var moon: wx.moon || ({})
    property var alerts: wx.alerts || []
    property var tip: wx.tip || ({ title: "", text: "", icon: "sparkles", tone: "neutral" })
    property bool loading: !current || !current.temp
    property string trendRange: "48h"
    property var chart: (wx.charts && wx.charts[trendRange]) || ({})
    readonly property int chromeFactor: (Screen.devicePixelRatio || 1) > 1.01 ? 2 : 1

    property int gap: 16
    property int contentWidth: Math.max(0, Math.min(1560, view.width - 52))
    property int contentX: Math.round((view.width - Math.min(1560, view.width - 52)) / 2)
    property int columnWidth: Math.max(0, (contentWidth - 11 * gap) / 12)
    property int span8: Math.round(columnWidth * 8 + 7 * gap)
    property int span4: Math.max(0, contentWidth - span8 - gap)
    property bool stacked: view.width <= 1140 || contentWidth <= 800
    property bool compactTiles: contentWidth < 700
    property real bannerHeight: alerts.length && !stacked ? 48 : 0
    property real row1Y: bannerHeight ? bannerHeight + gap : 0
    property real row1Height: stacked ? 430 : 442
    property real row2Y: row1Y + row1Height + gap
    property real row2Height: stacked ? 442 : 475
    property real row3Y: row2Y + row2Height + gap
    property real row3Height: stacked ? 473 : 473
    property real row4Y: row3Y + row3Height + gap
    property real row4Height: 473
    property real row5Y: row4Y + row4Height + gap
    property real row5Height: 418
    property real row6Y: row5Y + row5Height + gap
    property real row6Height: 418
    property real dashboardHeight: stacked ? row6Y + row6Height : row3Y + 418

    Component.onCompleted: Theme.stackedCards = stacked
    onStackedChanged: Theme.stackedCards = stacked

    function value(object, key, fallback) {
        if (!object || object[key] === undefined || object[key] === null)
            return fallback;
        return object[key];
    }
    function text(object, key, fallback) {
        const item = value(object, key, fallback);
        return item === undefined || item === null ? "" : String(item);
    }
    function family() {
        const icon = text(current, "icon", "cloudy");
        if (icon.indexOf("clear") === 0) return "clear";
        if (icon.indexOf("partly") === 0) return "partly";
        if (["rain", "sleet", "snow", "hail", "thunderstorm", "fog", "wind"].indexOf(icon) !== -1) return icon;
        return "cloudy";
    }
    function artSource(icon, night) {
        if (night) {
            if (icon.indexOf("clear") === 0) return Qt.resolvedUrl("../assets/art/clear-night.svg");
            if (icon.indexOf("partly") === 0) return Qt.resolvedUrl("../assets/art/partly-cloudy-night.svg");
            const knownNight = ["cloudy", "fog", "rain", "sleet", "snow", "thunderstorm", "wind"];
            return Qt.resolvedUrl("../assets/art/" + (knownNight.indexOf(icon) !== -1 ? icon : "cloudy") + "-night.svg");
        }
        const known = ["clear-day", "clear-night", "partly-cloudy-day", "partly-cloudy-night", "cloudy", "fog", "rain", "sleet", "snow", "thunderstorm", "wind"];
        return Qt.resolvedUrl("../assets/art/" + (known.indexOf(icon) !== -1 ? icon : "cloudy") + ".svg");
    }
    function heroGradient(fam) {
        if (fam === "rain" || fam === "thunderstorm")
            return Theme.day ? ["#dde8ec", "#e5eff1", "#edf5f4"] : ["#15303d", "#102735", "#0a1928"];
        if (fam === "snow" || fam === "sleet" || fam === "hail")
            return Theme.day ? ["#e2edf1", "#e9f2f3", "#f0f8f6"] : ["#15303d", "#0f2534", "#0a1a28"];
        if (fam === "fog")
            return Theme.day ? ["#e9eff1", "#edf2f1", "#f2f7f5"] : ["#182d37", "#11222e", "#0b1924"];
        if (fam === "clear")
            return Theme.day ? ["#f0e7d4", "#edf1e7", "#ecf6f2"] : ["#14333c", "#102a34", "#0a1b26"];
        return Theme.day ? ["#edf1ea", "#edf3ee", "#ecf6f2"] : ["#132c39", "#0e2230", "#0a1925"];
    }
    function heroRadial(fam) {
        if (fam === "clear") return Theme.day ? "rgba(255,203,128,0.45)" : "rgba(255,192,116,0.2)";
        if (fam === "rain" || fam === "thunderstorm") return Theme.day ? "rgba(148,178,203,0.36)" : "rgba(88,134,176,0.25)";
        if (fam === "snow" || fam === "sleet" || fam === "hail") return Theme.day ? "rgba(187,216,236,0.4)" : "rgba(159,200,229,0.2)";
        if (fam === "fog") return Theme.day ? "rgba(196,207,210,0.36)" : "rgba(160,177,181,0.17)";
        return Theme.day ? "rgba(156,214,201,0.32)" : "rgba(93,169,168,0.2)";
    }

    Flickable {
        id: flick
        anchors.fill: parent
        clip: true
        contentWidth: view.width
        contentHeight: inner.y + inner.height + 38
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds

        Item {
            id: inner
            y: 22
            width: view.width
            height: toolbar.height + 13 + dashboard.height

            Item {
                id: weatherChrome
                x: 0
                y: -22
                width: view.width * chromeFactor
                height: Math.max(1546, flick.contentHeight) * chromeFactor
                z: -1
                scale: 1 / chromeFactor
                transformOrigin: Item.TopLeft
                visible: !view.stacked

                property url chromeSource: chromeFactor === 2
                    ? (Theme.day ? Qt.resolvedUrl("../assets/weather-chrome-ref-day@2x.png")
                                 : Qt.resolvedUrl("../assets/weather-chrome-ref@2x.png"))
                    : (Theme.day ? Qt.resolvedUrl("../assets/weather-chrome-ref-day.png")
                                 : Qt.resolvedUrl("../assets/weather-chrome-ref.png"))

                BorderImage {
                    anchors.fill: parent
                    source: weatherChrome.chromeSource
                    border.left: 28 * chromeFactor
                    border.top: 28 * chromeFactor
                    border.right: 28 * chromeFactor
                    border.bottom: 28 * chromeFactor
                    horizontalTileMode: BorderImage.Stretch
                    verticalTileMode: BorderImage.Stretch
                    smooth: true
                    cache: true
                }

                // The alert banner pushes the cards down. The raster chrome has
                // its glow bands aligned to the card rows, so draw a second,
                // shifted copy over the static toolbar area while the cards are
                // offset. This keeps the panel backgrounds behind the cards.
                BorderImage {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    y: view.row1Y * chromeFactor
                    height: parent.height
                    visible: view.row1Y > 0
                    source: weatherChrome.chromeSource
                    border.left: 28 * chromeFactor
                    border.top: 28 * chromeFactor
                    border.right: 28 * chromeFactor
                    border.bottom: 28 * chromeFactor
                    horizontalTileMode: BorderImage.Stretch
                    verticalTileMode: BorderImage.Stretch
                    smooth: true
                    cache: true
                }
            }

            // ---------- toolbar ----------
            Item {
                id: toolbar
                x: view.contentX
                y: 0
                width: view.contentWidth
                height: 34

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 7
                    UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "pin"; iconSize: 12 }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: brise.currentCity.country === "DE" ? "Deutschland" : brise.currentCity.country
                        color: Theme.text3
                        font.family: Theme.fontBody
                        font.pixelSize: 10
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "/"
                        color: Theme.text4
                        font.pixelSize: 10
                        opacity: 0.5
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: brise.currentCity.name
                        color: Theme.text2
                        font.family: Theme.fontBody
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: brise.currentCity.state
                        color: Theme.text4
                        font.pixelSize: 10
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 4
                            height: 4
                            radius: 2
                            color: view.value(wx, "stale", false) ? Theme.warm : Theme.accent
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: view.value(wx, "stale", false) ? "Offline-Daten" : ("Aktualisiert " + view.text(wx, "fetched_text", "gerade eben"))
                            color: view.value(wx, "stale", false) ? Theme.warm : Theme.text3
                            font.family: Theme.fontBody
                            font.pixelSize: 9
                        }
                    }
                    Rectangle {
                        width: 30
                        height: 30
                        radius: 9
                        color: Theme.panelSoft
                        border.width: 1
                        border.color: Theme.line
                        UiIcon {
                            anchors.centerIn: parent
                            name: "refresh"
                            iconSize: 14
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: brise.loadWeather(true)
                        }
                    }
                }
            }

            Item {
                id: dashboard
                x: view.contentX
                y: toolbar.height + 13
                width: view.contentWidth
                height: view.dashboardHeight

                // ---------- alert banner ----------
                Rectangle {
                    visible: view.alerts.length > 0 && !view.stacked
                    width: parent.width
                    height: view.bannerHeight
                    radius: 14
                    border.width: 1
                    border.color: Theme.day ? "#33c14e37" : "#33ff9a86"
                    color: Theme.day ? "#fff4f1f0" : "#1cff9a86"
                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 11
                        Rectangle {
                            width: 28
                            height: 28
                            radius: 8
                            color: Theme.alertSoft
                            UiIcon { anchors.centerIn: parent; name: "warning"; iconSize: 15; variant: "alert" }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Text {
                                text: view.alerts.length === 1 ? "Amtliche Wetterwarnung" : (view.alerts.length + " amtliche Wetterwarnungen")
                                color: Theme.alert
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: view.alerts.length ? (view.text(view.alerts[0], "event", "") + ": " + view.text(view.alerts[0], "headline", "")) : ""
                                color: Theme.text2
                                font.pixelSize: 11
                                wrapMode: Text.WordWrap
                                width: Math.min(700, dashboard.width - 220)
                            }
                        }
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 7
                        UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "clock"; iconSize: 12 }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: view.alerts.length ? view.text(view.alerts[0], "expiry_text", "") : ""
                            color: Theme.text2
                            font.pixelSize: 10
                        }
                        UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "chevronRight"; iconSize: 12 }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: alertsOverlay.open()
                    }
                }

                // ---------- loading / error ----------
                Item {
                    visible: view.loading
                    anchors.top: parent.top
                    anchors.topMargin: view.bannerHeight ? view.bannerHeight + view.gap : 0
                    width: parent.width
                    height: 300
                    Column {
                        anchors.centerIn: parent
                        spacing: 14
                        Rectangle {
                            width: 26
                            height: 26
                            radius: 13
                            color: "transparent"
                            border.width: 1
                            border.color: Theme.lineStrong
                        }
                        Text {
                            text: "Der Himmel über " + brise.currentCity.name + " wird geladen …"
                            color: Theme.text3
                            font.pixelSize: 12
                        }
                    }
                }

                // ---------- hero ----------
                WeatherCard {
                    id: hero
                    visible: !view.loading
                    x: 0
                    y: view.row1Y
                    width: view.stacked ? dashboard.width : view.span8
                    height: view.row1Height
                    radius: Theme.radiusXl
                    heroStyle: true


                    Canvas {
                        anchors.fill: parent
                        antialiasing: true
                        visible: view.stacked
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        onVisibleChanged: requestPaint()

                        onPaint: {
                            const ctx = getContext("2d");
                            const sw = width - 2;
                            const sh = height - 2;
                            const radius = parent.cardRadius || Theme.radiusXl;
                            ctx.clearRect(0, 0, width, height);
                            ctx.save();
                            ctx.beginPath();
                            ctx.moveTo(radius, 0);
                            ctx.arcTo(width, 0, width, height, radius);
                            ctx.arcTo(width, height, 0, height, radius);
                            ctx.arcTo(0, height, 0, 0, radius);
                            ctx.arcTo(0, 0, width, 0, radius);
                            ctx.closePath();
                            ctx.clip();
                            ctx.translate(1, 1);
                            CssGradient.ellipse(ctx, sw, sh, 0.8, 0.26, 0.55, 0.8, [
                                [0, "rgba(255,255,255,0.05)"], [0.7, "rgba(255,255,255,0)"]
                            ]);
                            CssGradient.ellipse(ctx, sw, sh, 1, 1, 0.7, 0.7, [
                                [0, "rgba(50,116,126,0.13)"], [0.6, "rgba(50,116,126,0)"]
                            ]);
                            ctx.restore();
                        }
                    }

                    Image {
                        anchors.right: parent.right
                        anchors.rightMargin: -parent.width * 0.055
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width * (view.stacked ? 0.58 : 0.64)
                        height: parent.height * 1.12
                        source: view.artSource(view.text(view.current, "icon", "cloudy"), view.value(wx, "night_now", false) === true)
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        cache: true
                    }

                    Canvas {
                        anchors.fill: parent
                        antialiasing: true
                        visible: view.stacked
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        onVisibleChanged: requestPaint()

                        onPaint: {
                            const ctx = getContext("2d");
                            const radius = parent.cardRadius || Theme.radiusXl;
                            ctx.clearRect(0, 0, width, height);
                            ctx.save();
                            ctx.beginPath();
                            ctx.moveTo(radius, 0);
                            ctx.arcTo(width, 0, width, height, radius);
                            ctx.arcTo(width, height, 0, height, radius);
                            ctx.arcTo(0, height, 0, 0, radius);
                            ctx.arcTo(0, 0, width, 0, radius);
                            ctx.closePath();
                            ctx.clip();
                            ctx.fillStyle = CssGradient.linearGradient(ctx, width, height, 90, Theme.day ? [
                                [0, "rgba(242,249,246,0.9)"], [0.38, "rgba(242,249,246,0.65)"],
                                [0.72, "rgba(242,249,246,0.08)"], [1, "rgba(242,249,246,0)"]
                            ] : [
                                [0, "rgba(8,18,27,0.88)"], [0.35, "rgba(9,20,30,0.68)"],
                                [0.68, "rgba(9,20,30,0.12)"], [1, "rgba(9,20,30,0)"]
                            ]);
                            ctx.fillRect(0, 0, width, height);
                            ctx.fillStyle = CssGradient.linearGradient(ctx, width, height, 0, Theme.day ? [
                                [0, "rgba(238,247,243,0.62)"], [0.4, "rgba(238,247,243,0)"]
                            ] : [
                                [0, "rgba(6,14,22,0.76)"], [0.42, "rgba(6,14,22,0)"]
                            ]);
                            ctx.fillRect(0, 0, width, height);
                            ctx.restore();
                        }
                    }

                    Item {
                        anchors.left: parent.left
                        anchors.leftMargin: view.stacked ? 18 : 25
                        anchors.right: parent.right
                        anchors.rightMargin: view.stacked ? 18 : 24
                        anchors.top: parent.top
                        anchors.topMargin: view.stacked ? 18 : 23
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 21

                        Row {
                            id: heroTop
                            width: parent.width
                            height: 28
                            spacing: 8
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 89
                                height: 22
                                radius: 99
                                color: Theme.accentSoft
                                border.width: 1
                                border.color: Theme.day ? "#330d9f86" : "#337deed3"
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 5
                                    UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "sparkles"; iconSize: 11; variant: "accent" }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: view.value(wx, "stale", false) ? "Offline-Daten" : ("DWD aktuell")
                                        color: Theme.accent
                                        font.pixelSize: 9
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }
                            Text {
                                id: heroDate
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.min(implicitWidth, Math.max(0, parent.width - 151
                                    - (alertBadge.visible ? alertBadge.width + 8 : 0)))
                                text: view.text(wx, "observed_date", "")
                                color: Theme.text2
                                font.family: Theme.fontBody
                                font.pixelSize: 11
                                font.letterSpacing: 0.2
                                elide: Text.ElideRight
                            }
                            Rectangle {
                                id: alertBadge
                                anchors.verticalCenter: parent.verticalCenter
                                visible: view.alerts.length > 0
                                height: 22
                                radius: 99
                                color: Theme.alertSoft
                                border.width: 1
                                border.color: Theme.day ? "#33c14e37" : "#33ff9a86"
                                Text {
                                    id: alertBadgeText
                                    anchors.centerIn: parent
                                    text: view.alerts.length === 1 ? "1 Warnung" : (view.alerts.length + " Warnungen")
                                    color: Theme.alert
                                    font.pixelSize: 9
                                    font.weight: Font.DemiBold
                                }
                                width: alertBadgeText.implicitWidth + 16
                                MouseArea { anchors.fill: parent; onClicked: alertsOverlay.open() }
                            }
                            Item {
                                width: Math.max(10, parent.width - 141 - heroDate.width
                                    - (alertBadge.visible ? alertBadge.width + 8 : 0))
                            }
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 28
                                height: 28
                                radius: 8
                                color: Theme.day ? "#0dffffff" : "#08181238"
                                border.width: 1
                                border.color: Theme.line
                                UiIcon {
                                    anchors.centerIn: parent
                                    name: brise.favoriteIds.indexOf(brise.currentCity.id) !== -1 ? "starFilled" : "star"
                                    iconSize: 14
                                    variant: "warm"
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: brise.toggleFavorite(brise.currentCity.id)
                                }
                            }
                        }

                        Row {
                            id: heroPlace
                            anchors.top: heroTop.bottom
                            anchors.topMargin: 18
                            spacing: 9
                            UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "pin"; iconSize: 15; variant: "accent" }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                height: 31
                                verticalAlignment: Text.AlignVCenter
                                text: brise.currentCity.name
                                color: Theme.text
                                font.family: Theme.fontDisplay
                                font.pixelSize: 31
                                font.weight: Font.Medium
                                font.letterSpacing: -1.395
                                lineHeight: 31
                                lineHeightMode: Text.FixedHeight
                            }
                            Item {
                                width: Math.min(160, Math.max(80, heroPlace.width - 200))
                                height: 12
                                anchors.verticalCenter: parent.verticalCenter
                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 1
                                    height: 12
                                    color: Theme.day ? "#2e2a5852" : "#2ec4e4df"
                                }
                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 9
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: brise.currentCity.state
                                    color: Theme.text2
                                    font.pixelSize: 11
                                    width: parent.width - 9
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        Row {
                            id: heroReading
                            anchors.bottom: heroFooter.top
                            anchors.bottomMargin: 17
                            height: 109
                            spacing: view.stacked ? 12 : 19
                            Item {
                                width: view.stacked ? 110 : 91
                                height: 83
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.verticalCenterOffset: 13
                                property string tempText: view.text(view.current, "temp", "–")
                                property real tempSize: Math.round(view.stacked
                                    ? Math.min(76, Math.max(58, (view.width + 264) * 0.075))
                                    : Math.min(104, Math.max(68, (view.width + 264) * 0.073)))
                                Row {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 9
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.verticalCenterOffset: -3
                                    spacing: 6
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        opacity: 0.75
                                        text: parent.parent.tempText.endsWith("°") ? parent.parent.tempText.slice(0, -1) : parent.parent.tempText
                                        color: Theme.text
                                        font.family: Theme.fontDisplay
                                        font.pixelSize: parent.parent.tempSize - 6
                                        font.weight: Font.Light
                                        lineHeight: Math.min(83, Math.max(62, parent.parent.tempSize + 10))
                                        lineHeightMode: Text.FixedHeight
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: parent.parent.tempText.endsWith("°")
                                        opacity: 0.75
                                        text: "°"
                                        color: Theme.text
                                        font.family: Theme.fontDisplay
                                        font.pixelSize: parent.parent.tempSize - 4
                                        font.weight: Font.Light
                                        lineHeight: Math.min(83, Math.max(62, parent.parent.tempSize + 10))
                                        lineHeightMode: Text.FixedHeight
                                    }
                                }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.verticalCenterOffset: 11
                                spacing: 7
                                Row {
                                    spacing: 7
                                    WxIcon { anchors.verticalCenter: parent.verticalCenter; name: view.text(view.current, "icon", "cloudy"); iconSize: 30 }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: view.text(view.current, "label", "Bewölkt")
                                        color: Theme.text
                                        font.family: Theme.fontDisplay
                                        font.pixelSize: 17
                                        font.weight: Font.Medium
                                        font.letterSpacing: -0.4
                                    }
                                }
                                Row {
                                    spacing: 7
                                    visible: dashboard.width >= 400
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Gefühlt " + view.text(view.current, "apparent", "–")
                                        color: Theme.text2
                                        font.pixelSize: 11
                                    }
                                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 3; height: 3; radius: 2; color: Theme.text4 }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Luftfeuchte " + view.text(view.current, "humidity_text", "–")
                                        color: Theme.text2
                                        font.pixelSize: 11
                                    }
                                }
                                Row {
                                    spacing: 10
                                    Row {
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 3
                                        Text { anchors.verticalCenter: parent.verticalCenter; text: "↑"; color: Theme.warm; font.pixelSize: 10 }
                                        Text { anchors.verticalCenter: parent.verticalCenter; text: view.text(wx, "today_high", "–"); color: Theme.text; font.pixelSize: 11 }
                                    }
                                    Row {
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 3
                                        Text { anchors.verticalCenter: parent.verticalCenter; text: "↓"; color: Theme.sky; font.pixelSize: 10 }
                                        Text { anchors.verticalCenter: parent.verticalCenter; text: view.text(wx, "today_low", "–"); color: Theme.text; font.pixelSize: 11 }
                                    }
                                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 3; height: 3; radius: 2; color: Theme.text4 }
                                    Text { anchors.verticalCenter: parent.verticalCenter; text: view.text(view.current, "wind_text", "–"); color: Theme.text; font.pixelSize: 11 }
                                }
                            }
                        }

                        Row {
                            id: heroFooter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 0
                            width: parent.width
                            height: 48
                            spacing: 16
                            Rectangle {
                                id: outlookRect
                                width: Math.min(308, parent.width - 150)
                                height: 48
                                radius: 11
                                color: Theme.day ? "#08ffffff" : "#05121a47"
                                border.width: 1
                                border.color: Theme.line
                                Row {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 9
                                    Rectangle {
                                        width: 28
                                        height: 28
                                        radius: 8
                                        color: Theme.skySoft
                                        UiIcon {
                                            anchors.centerIn: parent
                                            name: view.value(wx, "rain_start", false) ? "umbrella" : "sun"
                                            iconSize: 14
                                            variant: "sky"
                                        }
                                    }
                                    Column {
                                        width: Math.max(0, outlookRect.width - 56)
                                        spacing: 2
                                        Text {
                                            width: parent.width
                                            text: view.value(wx, "rain_start", false) ? "Regen im Blick" : "NÄCHSTE STUNDEN"
                                            color: Theme.text2
                                            font.pixelSize: 10
                                            font.weight: Font.DemiBold
                                            font.letterSpacing: 0.5
                                            elide: Text.ElideRight
                                        }
                                        Text {
                                            text: view.text(wx, "hero_outlook", "Voraussichtlich trocken — ruhiges Wetter in Sicht.")
                                            color: Theme.text
                                            font.pixelSize: 11
                                            lineHeight: 1.4
                                            width: parent.width
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                            }
                            Rectangle { width: Math.max(8, parent.width - outlookRect.width - stationColumn.width - 32); height: 1; color: "transparent" }
                            Column {
                                id: stationColumn
                                anchors.bottom: parent.bottom
                                width: Math.min(260, Math.max(120, parent.width - outlookRect.width - 40))
                                spacing: 0
                                Text {
                                    width: parent.width
                                    height: 14
                                    verticalAlignment: Text.AlignBottom
                                    text: view.text(wx, "station_name", "Wetterstation")
                                    color: Theme.text2
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                }
                                Text {
                                    width: parent.width
                                    height: 14
                                    verticalAlignment: Text.AlignTop
                                    text: view.text(view.current, "observation_text", "") + " · " + (view.value(wx, "stale", false) ? "Offline-Daten" : ("Aktualisiert " + view.text(wx, "fetched_text", "gerade eben")))
                                    color: Theme.text3
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }

                // ---------- now card ----------
                WeatherCard {
                    id: nowCard
                    visible: !view.loading

                    x: view.stacked ? 0 : view.span8 + view.gap
                    y: view.stacked ? view.row2Y : view.row1Y
                    width: view.stacked ? dashboard.width : view.span4
                    height: view.stacked ? view.row2Height : view.row1Height

                    Item {
                        anchors.left: parent.left
                        anchors.leftMargin: 20
                        anchors.right: parent.right
                        anchors.rightMargin: 20
                        anchors.top: parent.top
                        anchors.topMargin: 19
                        height: 65
                        Column {
                            spacing: 4
                            Text {
                                text: "GERADE GEMESSEN"
                                color: Theme.text3
                                font.pixelSize: 9
                                font.weight: Font.DemiBold
                                font.letterSpacing: 1.26
                            }
                            Text {
                                text: "Jetzt"
                                color: Theme.text
                                font.family: Theme.fontDisplay
                                font.pixelSize: 16
                                font.weight: Font.Medium
                                font.letterSpacing: -0.4
                            }
                        }
                        Row {
                            anchors.right: parent.right
                            anchors.rightMargin: 0
                            anchors.top: parent.top
                            anchors.topMargin: 0
                            spacing: 5
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 4; height: 4; radius: 2; color: Theme.success }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: view.text(view.current, "observation_text", "")
                                color: Theme.text3
                                font.pixelSize: Math.round(8.5)
                                font.letterSpacing: 0.34
                            }
                        }
                    }

                    Rectangle {
                        x: 21
                        y: 66
                        width: parent.width - 42
                        height: 1
                        color: Theme.line
                        enabled: false
                    }
                    Rectangle {
                        x: 21
                        y: 174
                        width: parent.width - 42
                        height: 1
                        color: Theme.line
                        enabled: false
                    }
                    Row {
                        x: 21
                        y: 66
                        width: parent.width - 42
                        height: 109
                        spacing: 16
                        WindCompass { anchors.verticalCenter: parent.verticalCenter; degrees: Number(view.value(view.current, "wind_direction", 0)) || 0 }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.verticalCenterOffset: -4
                            spacing: 0
                            Row {
                                spacing: 5
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: 27
                                    lineHeight: 27
                                    lineHeightMode: Text.FixedHeight
                                    text: view.text(view.current, "wind_num", "–")
                                    color: Theme.text
                                    font.family: Theme.fontDisplay
                                    font.pixelSize: 27
                                    font.weight: Font.Normal
                                    font.letterSpacing: -1.35
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.verticalCenterOffset: 8
                                    text: view.text(view.current, "wind_unit", "km/h")
                                    color: Theme.text3
                                    font.pixelSize: Math.round(9.5)
                                }
                            }
                            Rectangle { width: parent.width; height: 4; color: "transparent" }
                            Row {
                                spacing: 5
                                UiIcon { anchors.verticalCenter: parent.verticalCenter; name: view.value(view.current, "wind_direction", null) !== null ? "navigation" : "compass"; iconSize: 11; variant: "sky" }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: view.text(view.current, "wind_dir", "Richtung unbekannt")
                                    color: Theme.text2
                                    font.pixelSize: 10
                                }
                            }
                            Rectangle { width: parent.width; height: 8; color: "transparent" }
                            Row {
                                spacing: 5
                                Rectangle {
                                    width:gustRow.implicitWidth + 10
                                    height:17
                                    radius:5
                                    color:"#09ffffff"
                                    border.width:1
                                    border.color:Theme.line
                                    Row {
                                        id: gustRow
                                        anchors.centerIn:parent
                                        spacing:3
                                        Text { anchors.verticalCenter:parent.verticalCenter; text:"Böen"; color:Theme.text3; font.pixelSize: Math.round(8.5) }
                                        Text { anchors.verticalCenter:parent.verticalCenter; text:view.text(view.current, "gust_text", "–"); color:Theme.text2; font.pixelSize: Math.round(8.5); font.weight:Font.Medium }
                                    }
                                }
                                Rectangle {
                                    width:beaufortRow.implicitWidth + 10
                                    height:17
                                    radius:5
                                    color:"#09ffffff"
                                    border.width:1
                                    border.color:Theme.line
                                    Row {
                                        id: beaufortRow
                                        anchors.centerIn:parent
                                        spacing:3
                                        Text { anchors.verticalCenter:parent.verticalCenter; text:"Beaufort"; color:Theme.text3; font.pixelSize: Math.round(8.5) }
                                        Text { anchors.verticalCenter:parent.verticalCenter; text:view.text(view.current, "beaufort", "–"); color:Theme.text2; font.pixelSize: Math.round(8.5); font.weight:Font.Medium }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        x: 13
                        y: 187
                        width: parent.width - 26
                        height: 244
                        radius: 12
                        color: Theme.line
                        border.width: 1
                        border.color: Theme.line
                        clip: true

                        Grid {
                            anchors.fill: parent
                            anchors.margins: 1
                            columns: view.compactTiles ? 2 : (view.stacked ? 3 : 2)
                            columnSpacing: 1
                            rowSpacing: 1

                            MetricTileV1 {
                                width: (parent.width - (parent.columns - 1)) / parent.columns
                                height: (parent.height - (view.compactTiles ? 2 : (view.stacked ? 1 : 2))) / (view.compactTiles ? 3 : (view.stacked ? 2 : 3))
                                iconName: "droplets"; labelText: "Luftfeuchtigkeit"; valueText: view.text(view.current, "humidity_text", "–"); unitText: "%"; subText: "Wie feucht die Luft ist"; barValue: Number(view.value(view.current, "humidity", -1)); barColor: Theme.sky
                            }
                            MetricTileV1 {
                                width: (parent.width - (parent.columns - 1)) / parent.columns
                                height: (parent.height - (view.compactTiles ? 2 : (view.stacked ? 1 : 2))) / (view.compactTiles ? 3 : (view.stacked ? 2 : 3))
                                iconName: "gauge"; labelText: "Luftdruck"; valueText: view.text(view.current, "pressure_text", "–"); unitText: "hPa"; subText: "Tendenz " + view.text(view.current, "pressure_trend_label", "stabil")
                            }
                            MetricTileV1 {
                                width: (parent.width - (parent.columns - 1)) / parent.columns
                                height: (parent.height - (view.compactTiles ? 2 : (view.stacked ? 1 : 2))) / (view.compactTiles ? 3 : (view.stacked ? 2 : 3))
                                iconName: "eye"; labelText: "Sichtweite"; valueText: view.text(view.current, "visibility_text", "–"); unitText: ""; subText: "Von der Messstation"
                            }
                            MetricTileV1 {
                                width: (parent.width - (parent.columns - 1)) / parent.columns
                                height: (parent.height - (view.compactTiles ? 2 : (view.stacked ? 1 : 2))) / (view.compactTiles ? 3 : (view.stacked ? 2 : 3))
                                iconName: "thermometer"; labelText: "Taupunkt"; valueText: view.text(view.current, "dew_point_text", "–"); unitText: ""; subText: "Wann der Tau kommt"
                            }
                            MetricTileV1 {
                                visible: true
                                width: (parent.width - (parent.columns - 1)) / parent.columns
                                height: (parent.height - (view.compactTiles ? 2 : (view.stacked ? 1 : 2))) / (view.compactTiles ? 3 : (view.stacked ? 2 : 3))
                                iconName: "cloud"; labelText: "Wolken"; valueText: view.text(view.current, "cloud_text", "–"); unitText: "%"; subText: "Wie viel vom Himmel bedeckt ist"; barValue: Number(view.value(view.current, "cloud_cover", -1)); barColor: Theme.violet
                            }
                            MetricTileV1 {
                                visible: true
                                width: (parent.width - (parent.columns - 1)) / parent.columns
                                height: (parent.height - (view.compactTiles ? 2 : (view.stacked ? 1 : 2))) / (view.compactTiles ? 3 : (view.stacked ? 2 : 3))
                                iconName: "sun"; labelText: "Sonnenschein"; valueText: view.text(view.current, "sunshine_text", "–"); unitText: ""; subText: view.text(wx, "daylight_caption", "Tageslicht"); barValue: Number(view.value(wx, "sunshine_bar", -1)); barColor: Theme.warm
                            }
                        }
                    }
                }

                // ---------- trend ----------
                WeatherCard {
                    id: trendCard
                    visible: !view.loading

                    x: 0
                    y: view.stacked ? view.row3Y : view.row2Y
                    width: view.stacked ? dashboard.width : view.span8
                    height: view.row2Height

                    Item {
                        anchors.left: parent.left
                        anchors.leftMargin: 20
                        anchors.right: parent.right
                        anchors.rightMargin: 20
                        anchors.top: parent.top
                        anchors.topMargin: 19
                        height: 68
                        Column {
                            spacing: 5
                            Row {
                                spacing: 5
                                UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "calendar"; iconSize: 11; variant: "accent" }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 145
                                    height: 23
                                    text: "VORHERSAGE"
                                    color: Theme.text3
                                    font.pixelSize: 9
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: 1.26
                                }
                            }
                            Text {
                                text: "Temperatur & Regen"
                                color: Theme.text
                                font.family: Theme.fontDisplay
                                font.pixelSize: 16
                                font.weight: Font.Medium
                                font.letterSpacing: -0.4
                            }
                        }
                        Rectangle {
                            anchors.right: parent.right
                            anchors.rightMargin: 21
                            anchors.top: parent.top
                            anchors.topMargin: 7
                            width: 162
                            height: 32
                            radius: 9
                            color: Theme.panelSoft
                            border.width: 1
                            border.color: Theme.line
                            Row {
                                anchors.centerIn: parent
                                spacing: 2
                                Repeater {
                                    model: ["24 Std.", "48 Std.", "7 Tage"]
                                    Rectangle {
                                        width: index === 0 ? 50.7 : index === 1 ? 51 : 48.4
                                        height: 24
                                        radius: 6
                                        color: view.trendRange === ["24h", "48h", "7d"][index] ? Theme.accentSoft : "transparent"
                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData
                                            color: view.trendRange === ["24h", "48h", "7d"][index] ? Theme.text : Theme.text3
                                            font.pixelSize: Math.round(9.5)
                                            font.weight: Font.Medium
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            onClicked: view.trendRange = ["24h", "48h", "7d"][index]
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Item {
                        x: 1
                        y: 69
                        width: parent.width - 2
                        height: 269
                        Item {
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            anchors.right: parent.right
                            anchors.rightMargin: 13
                            anchors.top: parent.top
                            height: 245
                            clip: true
                            TrendChart {
                                anchors.fill: parent
                                chartData: view.chart
                                width: parent.width
                                height: parent.height
                            }
                        }
                        Row {
                            anchors.left: parent.left
                            anchors.leftMargin: 28
                            anchors.right: parent.right
                            anchors.rightMargin: 33
                            anchors.top: parent.top
                            anchors.topMargin: 240
                            height: 25
                            spacing: 15
                            Row {
                                y: 7
                                width: 67
                                height: 12
                                spacing: 5
                                Rectangle { width: 12; height: 2; anchors.verticalCenter: parent.verticalCenter; color: Theme.day ? "#0f9b83" : "#89f4d9" }
                                Text { anchors.verticalCenter: parent.verticalCenter; text: "Temperatur"; color: Theme.text3; font.pixelSize: 9 }
                            }
                            Row {
                                y: 7
                                width: 117
                                height: 12
                                visible: parent.width >= 300
                                spacing: 5
                                Rectangle { width: 3; height: 9; anchors.verticalCenter: parent.verticalCenter; radius: 2; color: Theme.day ? "#378fd2" : "#65baff" }
                                Text { anchors.verticalCenter: parent.verticalCenter; text: "Regenwahrscheinlichkeit"; color: Theme.text3; font.pixelSize: 9 }
                            }
                            Item { width: Math.max(0, parent.width - 301); height: 1 }
                            Text {
                                width: 72
                                anchors.verticalCenter: parent.verticalCenter
                                visible: parent.width >= 300
                                horizontalAlignment: Text.AlignRight
                                text: view.text(view.chart, "hint_text", "trocken")
                                color: Theme.text4
                                font.pixelSize: 9
                            }
                        }
                    }

                    Item {
                        x: 1
                        y: 339
                        width: parent.width - 2
                        height: 135
                        Row {
                            anchors.left: parent.left
                            anchors.leftMargin: 18
                            anchors.top: parent.top
                            anchors.topMargin: 10
                            spacing: 8
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "STÜNDLICH"
                                color: Theme.text3
                                font.pixelSize: 8
                                font.weight: Font.DemiBold
                                font.letterSpacing: 1
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Regenwahrscheinlichkeit in %"
                                color: Theme.text4
                                font.pixelSize: 8
                            }
                        }
                        Rectangle {
                            anchors.left: parent.left
                            anchors.leftMargin: 18
                            anchors.right: parent.right
                            anchors.rightMargin: 18
                            anchors.top: parent.top
                            anchors.topMargin: 23
                            height: 1
                            color: Theme.line
                        }
                        Flickable {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.topMargin: 27
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 11
                            contentWidth: Math.max(width, railItems.count * 59)
                            contentHeight: height
                            clip: true
                            flickableDirection: Flickable.HorizontalFlick
                            Row {
                                id: railRow
                                anchors.left: parent.left
                                anchors.leftMargin: 0
                                spacing: 2
                                Repeater {
                                    id: railItems
                                    model: view.wx.hourly_rail || []
                                    Rectangle {
                                        width: 57
                                        height: 91
                                        radius: 9
                                        color: index === 0 ? Theme.accentSoft : "transparent"
                                        border.width: index === 0 ? 1 : 0
                                        border.color: Theme.lineStrong
                                        Column {
                                            anchors.centerIn: parent
                                            spacing: 4
                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: index === 0 ? "Jetzt" : view.text(modelData, "time", "")
                                                color: index === 0 ? Theme.accent : Theme.text3
                                                font.pixelSize: Math.round(8.5)
                                                font.weight: Font.DemiBold
                                            }
                                            WxIcon { anchors.horizontalCenter: parent.horizontalCenter; name: view.text(modelData, "icon", "cloudy"); iconSize: 28 }
                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: view.text(modelData, "temp", "–")
                                                color: Theme.text
                                                font.family: Theme.fontDisplay
                                                font.pixelSize: 13
                                                font.weight: Font.Medium
                                                font.letterSpacing: -0.4
                                            }
                                            Row {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                spacing: 2
                                                UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "droplet"; iconSize: 8; opacity: 0.7 }
                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: view.text(modelData, "prob_text", "–")
                                                    color: view.value(modelData, "prob", null) !== null && view.value(modelData, "prob", 0) >= 20 ? Theme.sky : Theme.text4
                                                    font.pixelSize: Math.round(7.5)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        Rectangle {
                            x: 10
                            y: 129
                            width: Math.max(0, Math.min(721, parent.width - 20))
                            height: 6
                            radius: 3
                            color: Theme.day ? "#f4fff9" : "#f9fffd"
                            opacity: 0.98
                        }
                    }
                }

                // ---------- sun ----------
                WeatherCard {
                    id: sunCard
                    visible: !view.loading

                    x: view.stacked ? 0 : view.span8 + view.gap
                    y: view.stacked ? view.row4Y : view.row2Y
                    width: view.stacked ? dashboard.width : view.span4
                    height: view.row2Height
                    border.color: Theme.day ? "#386c7ab7" : "#29bedcff"

                    Canvas {
                        anchors.fill: parent
                        antialiasing: true
                        visible: false
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        onVisibleChanged: requestPaint()

                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.clearRect(0, 0, width, height);
                            ctx.fillStyle = CssGradient.linearGradient(ctx, width, height, 160, Theme.day ? [
                                [0, "rgba(232,236,255,0.86)"], [1, "rgba(238,243,255,0.76)"]
                            ] : [
                                [0, "rgba(28,36,62,0.74)"], [1, "rgba(11,18,33,0.72)"]
                            ]);
                            ctx.fillRect(0, 0, width, height);
                        }
                    }

                    Item {
                        anchors.left: parent.left
                        anchors.leftMargin: 20
                        anchors.right: parent.right
                        anchors.rightMargin: 20
                        anchors.top: parent.top
                        anchors.topMargin: 19
                        height: 53
                        Column {
                            spacing: 4
                            Text { text: "TAGESLICHT"; color: Theme.text3; font.pixelSize: 9; font.weight: Font.DemiBold; font.letterSpacing: 1.26 }
                            Text { text: "Sonne & Mond"; color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 16; font.weight: Font.Medium; font.letterSpacing: -0.4 }
                        }
                        Rectangle {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: 22
                            radius: 99
                            color: Theme.panelSoft
                            border.width: 1
                            border.color: Theme.line
                            Text {
                                id: daylightBadgeText
                                anchors.centerIn: parent
                                text: view.sun.phase === "before" ? "Vor Sonnenaufgang" : view.sun.phase === "after" ? "Sonne ist untergegangen" : (view.text(view.sun, "progress_percent", "0") + " % des Tages")
                                color: Theme.text3
                                font.pixelSize: 8
                                font.weight: Font.DemiBold
                            }
                            width: daylightBadgeText.implicitWidth + 16
                        }
                    }

                    Item {
                        x: 1
                        y: 54
                        width: parent.width - 2
                        height: 147
                        SunArc {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: 4
                            width: 330
                            height: width * 140 / 320
                            progress: Number(view.value(view.sun, "progress", 0)) || 0
                            moonProgress: Number(view.value(view.sun, "moon_progress", 0)) || 0
                            night: view.value(view.sun, "is_night", false) === true
                        }
                    }

                    Row {
                        x: 20
                        y: 205
                        width: parent.width - 40
                        height: 52
                        Repeater {
                            model: [
                                { icon: "sunrise", label: "SONNENAUFGANG", value: view.text(view.sun, "sunrise_text", "–") },
                                { icon: "sunset", label: "SONNENUNTERGANG", value: view.text(view.sun, "sunset_text", "–") },
                            ]
                            Row {
                                width: parent.width / 2
                                spacing: 6
                                Rectangle { width: index === 1 ? 8 : 0; height: 1; color: "transparent" }
                                Rectangle {
                                    width: 28
                                    height: 28
                                    radius: 8
                                    color: index === 1 ? Theme.violetSoft : Theme.warmSoft
                                    UiIcon { anchors.centerIn: parent; name: modelData.icon; iconSize: 14; variant: "warm" }
                                }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.verticalCenterOffset: 10
                                    spacing: 2
                                    Text { text: modelData.label; color: Theme.text3; font.pixelSize: 8; font.weight: Font.DemiBold; font.letterSpacing: 0.8 }
                                    Text { text: modelData.value; color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 15; font.weight: Font.Medium }
                                }
                            }
                        }
                    }

                    Item {
                        x: 1
                        y: 300
                        width: parent.width - 2
                        height: 57
                        Item {
                            anchors.left: parent.left
                            anchors.leftMargin: 20
                            anchors.right: parent.right
                            anchors.rightMargin: 20
                            anchors.top: parent.top
                            anchors.topMargin: 12
                            height: 12
                            Text { anchors.left: parent.left; text: "Tageslicht"; color: Theme.text3; font.pixelSize: 9 }
                            Text { anchors.right: parent.right; text: view.text(view.sun, "day_length", "–"); color: Theme.text; font.pixelSize: 9; font.weight: Font.DemiBold }
                        }
                        Rectangle {
                            anchors.left: parent.left
                            anchors.leftMargin: 20
                            anchors.right: parent.right
                            anchors.rightMargin: 20
                            anchors.top: parent.top
                            anchors.topMargin: 29
                            height: 3
                            radius: 99
                            color: Theme.day ? "#12114237" : "#0dffffff"
                            Rectangle {
                                width: parent.width * Math.max(0.02, Math.min(1, Number(view.value(view.sun, "progress", 0)) || 0))
                                height: parent.height
                                radius: 99
                                color: Theme.accent
                                opacity: 0.75
                            }
                        }
                        Item {
                            anchors.left: parent.left
                            anchors.leftMargin: 20
                            anchors.right: parent.right
                            anchors.rightMargin: 20
                            anchors.top: parent.top
                            anchors.topMargin: 37
                            height: 12
                            Text { anchors.left: parent.left; text: view.text(view.sun, "sunrise_text", "–"); color: Theme.text4; font.pixelSize: 9 }
                            Text { anchors.right: parent.right; text: view.text(view.sun, "sunset_text", "–"); color: Theme.text4; font.pixelSize: 9 }
                        }
                    }

                    Row {
                        x: 21
                        y: 357
                        width: parent.width - 42
                        height: 115
                        spacing: 16
                        Item {
                            width: 84
                            height: 84
                            anchors.verticalCenter: parent.verticalCenter
                            MoonPhase {
                                anchors.centerIn: parent
                                width: 76
                                height: 76
                                illumination: Number(view.value(view.moon, "illumination", 0.5)) || 0
                                waxing: view.value(view.moon, "waxing", false) === true
                            }
                        }
                        Column {
                            width: Math.max(0, parent.width - 100)
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.verticalCenterOffset: -3
                            spacing: 0
                            Text { width: parent.width; height: 10; verticalAlignment: Text.AlignVCenter; text: "MONDPHASE"; color: Theme.violet; font.pixelSize: 8; font.weight: Font.DemiBold; font.letterSpacing: 0.88 }
                            Rectangle { width: parent.width; height: 3; color: "transparent" }
                            Text { width: parent.width; height: 18; verticalAlignment: Text.AlignVCenter; text: view.text(view.moon, "name", "Neumond"); color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 14; font.weight: Font.Medium; elide: Text.ElideRight }
                            Rectangle { width: parent.width; height: 3; color: "transparent" }
                            Text { width: parent.width; height: 11; verticalAlignment: Text.AlignVCenter; text: view.text(view.moon, "detail", "zunehmend") + " · " + Math.round(Number(view.value(view.moon, "age", 0)) || 0) + " Tage alt"; color: Theme.text3; font.pixelSize: 9 }
                            Rectangle { width: parent.width; height: 6; color: "transparent" }
                            Rectangle {
                                width: parent.width
                                height: 3
                                radius: 99
                                color: Theme.day ? "#12114237" : "#0dffffff"
                                Rectangle {
                                    width: parent.width * ((Number(view.value(view.moon, "percent", 0)) || 0) / 100)
                                    height: parent.height
                                    radius: 99
                                    gradient: Gradient {
                                        GradientStop { position: 0; color: Theme.violet }
                                        GradientStop { position: 1; color: "#dfe8ff" }
                                    }
                                }
                            }
                            Rectangle { width: parent.width; height: 2; color: "transparent" }
                            Text { width: parent.width; height: 10; verticalAlignment: Text.AlignVCenter; text: Math.round(Number(view.value(view.moon, "percent", 0)) || 0) + " % beleuchtet"; color: Theme.text4; font.pixelSize: Math.round(8.5) }
                        }
                    }
                }

                // ---------- forecast ----------
                WeatherCard {
                    id: forecastCard
                    visible: !view.loading

                    x: 0
                    y: view.stacked ? view.row5Y : view.row3Y
                    width: view.stacked ? dashboard.width : view.span8
                    height: 418

                    Item {
                        anchors.left: parent.left
                        anchors.leftMargin: 20
                        anchors.right: parent.right
                        anchors.rightMargin: 20
                        anchors.top: parent.top
                        anchors.topMargin: 19
                        height: 59
                        Column {
                            spacing: 5
                            Text { text: "AUSBLICK"; color: Theme.text3; font.pixelSize: 9; font.weight: Font.DemiBold; font.letterSpacing: 1.26 }
                            Text { text: "Die nächsten 7 Tage"; color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 16; font.weight: Font.Medium; font.letterSpacing: -0.4 }
                        }
                        Rectangle {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: 22
                            radius: 99
                            color: Theme.panelSoft
                            border.width: 1
                            border.color: Theme.line
                            Text { id: outlookCityText; anchors.centerIn: parent; text: brise.currentCity.name; color: Theme.text3; font.pixelSize: 9 }
                            width: outlookCityText.implicitWidth + 16
                        }
                    }

                    Column {
                        x: 12
                        y: 60
                        width: parent.width - 24
                        Repeater {
                            model: (view.wx.daily || []).slice(0, 7)
                            Rectangle {
                                property bool compactDaily: width < 720
                                property real rowWidth: width - 20
                                property real dayWidth: compactDaily ? 58 : 73
                                property real iconWidth: compactDaily ? 28 : 35
                                property real lowWidth: compactDaily ? 38 : 44
                                property real highWidth: compactDaily ? 39 : 45
                                property real descWidth: compactDaily
                                    ? Math.max(60, rowWidth - dayWidth - iconWidth - lowWidth - highWidth - 40 - 50)
                                    : 197
                                property real barWidth: compactDaily
                                    ? Math.max(50, rowWidth - dayWidth - iconWidth - descWidth - lowWidth - highWidth - 40)
                                    : 266
                                width: parent.width
                                height: 46
                                radius: 10
                                color: modelData.is_today ? Theme.accentSoft : "transparent"
                                border.width: modelData.is_today ? 1 : 0
                                border.color: Theme.lineStrong
                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    height: 1
                                    color: index > 0 ? Theme.line : "transparent"
                                    enabled: false
                                }
                                Row {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.leftMargin: 10
                                    width: parent.width - 20
                                    spacing: 8
                                    Column {
                                        width: dayWidth
                                        spacing: 2
                                        Text { width: parent.width; text: modelData.day_label; color: Theme.text; font.pixelSize: Math.round(11.5); font.weight: Font.Medium; elide: Text.ElideRight }
                                        Text { width: parent.width; text: modelData.short_date; color: Theme.text4; font.pixelSize: 9; elide: Text.ElideRight }
                                    }
                                    WxIcon { anchors.verticalCenter: parent.verticalCenter; name: view.text(modelData, "icon", "cloudy"); iconSize: 30; width: iconWidth; height: 30 }
                                    Column {
                                        width: descWidth
                                        anchors.verticalCenterOffset: 3
                                        spacing: 2
                                        Text { width: parent.width; text: modelData.label; color: Theme.text2; font.pixelSize: 10; elide: Text.ElideRight }
                                        Row {
                                            spacing: 3
                                            UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "droplet"; iconSize: 8; opacity: 0.7 }
                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: modelData.rain_text
                                                color: view.value(modelData, "prob_max", null) !== null && view.value(modelData, "prob_max", 0) >= 20 ? Theme.sky : Theme.text4
                                                font.pixelSize: 8
                                            }
                                        }
                                    }
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: barWidth
                                        height: 4
                                        radius: 99
                                        color: Theme.day ? "#12114237" : "#0dffffff"
                                        Rectangle {
                                            x: parent.width * (Number(view.value(modelData, "bar_start", 0)) || 0) / 100
                                            width: parent.width * (Number(view.value(modelData, "bar_width", 0)) || 0) / 100
                                            height: parent.height
                                            radius: 99
                                            opacity: 0.82
                                            gradient: Gradient {
                                                GradientStop { position: 0; color: Theme.sky }
                                                GradientStop { position: 0.48; color: Theme.accent }
                                                GradientStop { position: 1; color: Theme.warm }
                                            }
                                        }
                                    }
                                    Text { width: lowWidth; anchors.verticalCenter: parent.verticalCenter; text: modelData.low; color: Theme.text3; font.pixelSize: Math.round(10.5) }
                                    Text { width: highWidth; anchors.verticalCenter: parent.verticalCenter; text: modelData.high; color: Theme.text; font.pixelSize: 13; font.weight: Font.Medium }
                                }
                                MouseArea { anchors.fill: parent; onClicked: dayOverlay.open(view.text(modelData, "key", "")) }
                            }
                        }
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 20
                        y: 299
                        spacing: 6
                        UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "info"; iconSize: 10 }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: "Wähle einen Tag für die Stundenübersicht und Details aus."; color: Theme.text4; font.pixelSize: 8 }
                    }
                }

                // ---------- side stack ----------
                Item {
                    id: sideStack
                    x: view.stacked ? 0 : view.span8 + view.gap
                    y: view.stacked ? view.row6Y : view.row3Y
                    width: view.stacked ? dashboard.width : view.span4
                    height: 418

                    WeatherCard {
                        id: tipCard

                        x: 0
                        y: 0
                        width: parent.width
                        height: 125
                        Canvas {
                            anchors.fill: parent
                            antialiasing: true
                            visible: false
                            onWidthChanged: requestPaint()
                            onHeightChanged: requestPaint()
                            onVisibleChanged: requestPaint()

                            onPaint: {
                                const ctx = getContext("2d");
                                const w = width;
                                const h = height;
                                const tone = view.tip.tone;
                                ctx.clearRect(0, 0, w, h);
                                ctx.save();
                                ctx.beginPath();
                                ctx.moveTo(Theme.radiusXl, 0);
                                ctx.arcTo(w, 0, w, h, Theme.radiusXl);
                                ctx.arcTo(w, h, 0, h, Theme.radiusXl);
                                ctx.arcTo(0, h, 0, 0, Theme.radiusXl);
                                ctx.arcTo(0, 0, w, 0, Theme.radiusXl);
                                ctx.closePath();
                                ctx.clip();
                                let radial = "rgba(125,238,211,0.08)";
                                let first = "rgba(21,40,52,0.68)";
                                let second = "rgba(11,24,34,0.66)";
                                if (tone === "warning") {
                                    radial = "rgba(255,154,134,0.12)";
                                    first = "rgba(30,36,44,0.7)";
                                    second = "rgba(15,23,32,0.67)";
                                } else if (tone === "warm") {
                                    radial = "rgba(255,208,139,0.11)";
                                    first = "rgba(29,38,48,0.68)";
                                    second = "rgba(12,24,34,0.66)";
                                } else if (Theme.day) {
                                    radial = "rgba(31,156,130,0.09)";
                                    first = "rgba(255,255,255,0.82)";
                                    second = "rgba(245,252,249,0.7)";
                                }
                                CssGradient.ellipse(ctx, w, h, 1, 0, 1.1, 1.3, [
                                    [0, radial], [0.65, "rgba(0,0,0,0)"]
                                ]);
                                ctx.fillStyle = CssGradient.linearGradient(ctx, w, h, 155, [
                                    [0, first], [1, second]
                                ]);
                                ctx.fillRect(0, 0, w, h);
                                ctx.restore();
                            }
                        }
                        Column {
                            anchors.left: parent.left
                            anchors.leftMargin: 18
                            anchors.right: parent.right
                            anchors.rightMargin: 18
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.verticalCenterOffset: 3
                            Row {
                                spacing: 8
                                Rectangle {
                                    width: 27
                                    height: 27
                                    radius: 8
                                    color: view.tip.tone === "warning" ? Theme.alertSoft : view.tip.tone === "warm" ? Theme.warmSoft : view.tip.tone === "rain" ? Theme.skySoft : Theme.accentSoft
                                    UiIcon {
                                        anchors.centerIn: parent
                                        name: view.text(view.tip, "icon", "sparkles")
                                        iconSize: 14
                                        variant: view.tip.tone === "warning" ? "alert"
                                            : view.tip.tone === "warm" ? "warm"
                                            : view.tip.tone === "rain" ? "sky"
                                            : view.tip.tone === "breeze" ? "violet" : "accent"
                                    }
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "BRISE-TIPP"
                                    color: Theme.text3
                                    font.pixelSize: 8
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: 0.96
                                }
                            }
                            Rectangle { width: parent.width; height: 8; color: "transparent" }
                            Text {
                                text: view.text(view.tip, "title", "")
                                color: Theme.text
                                font.family: Theme.fontDisplay
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                font.letterSpacing: -0.35
                            }
                            Rectangle { width: parent.width; height: 5; color: "transparent" }
                            Text {
                                width: parent.width
                                text: view.text(view.tip, "text", "")
                                color: Theme.text3
                                font.pixelSize: Math.round(10.5)
                                lineHeight: 1.5508
                                wrapMode: Text.WordWrap
                            }
                        }
                    }

                    WeatherCard {
                        id: alertsCard

                        x: 0
                        y: 141
                        width: parent.width
                        height: 136
                        Item {
                            anchors.left: parent.left
                            anchors.leftMargin: 20
                            anchors.right: parent.right
                            anchors.rightMargin: 20
                            anchors.top: parent.top
                            anchors.topMargin: 19
                            height: 65
                            Column {
                                spacing: 5
                                Row {
                                    spacing: 5
                                    UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "bell"; iconSize: 11; variant: "accent" }
                                    Text { anchors.verticalCenter: parent.verticalCenter; width: 146; height: 23; text: "WARNLAGE"; color: Theme.text3; font.pixelSize: 9; font.weight: Font.DemiBold; font.letterSpacing: 1.26 }
                                }
                                Text { text: "Amtliche Warnungen"; color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 16; font.weight: Font.Medium; font.letterSpacing: -0.4 }
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                visible: view.alerts.length > 0
                                text: "Alle " + view.alerts.length + "  ›"
                                color: Theme.accent
                                font.pixelSize: 9
                                MouseArea { anchors.fill: parent; onClicked: alertsOverlay.open() }
                            }
                        }
                        Rectangle {
                            anchors.left: parent.left
                            anchors.leftMargin: 1
                            anchors.right: parent.right
                            anchors.rightMargin: 1
                            anchors.top: parent.top
                            anchors.topMargin: 65
                            height: 68
                            radius: 8
                            color: "transparent"
                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.verticalCenterOffset: -12
                                spacing: 9
                                Rectangle {
                                    width: 28
                                    height: 28
                                    radius: 8
                                    color: "#148ce7b8"
                                    UiIcon { anchors.centerIn: parent; name: "info"; iconSize: 14; variant: "success" }
                                }
                                Text {
                                    width: Math.min(240, parent.width - 60)
                                    text: "Keine aktiven Warnungen"
                                    color: Theme.text2
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                    font.weight: Font.Medium
                                    lineHeight: 14.5
                                    lineHeightMode: Text.FixedHeight
                                }
                            }
                            Column {
                                anchors.left: parent.left
                                anchors.leftMargin: 52
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.verticalCenterOffset: 12
                                Text {
                                    width: parent.width
                                    text: view.value(wx, "alerts_available", true) ? "Der DWD meldet für diese Region derzeit keine amtliche Wetterwarnung." : "Die Warnlage konnte gerade nicht abgerufen werden."
                                    color: Theme.text3
                                    font.pixelSize: 11
                                    lineHeight: 14.5
                                    lineHeightMode: Text.FixedHeight
                                    wrapMode: Text.WordWrap
                                }
                            }
                            MouseArea { anchors.fill: parent; onClicked: alertsOverlay.open() }
                        }
                    }

                    RadarTeaser {
                        x: 0
                        y: 293
                        width: parent.width
                        height: 125
                        text: view.value(wx, "rain_start", false)
                            ? ("Die nächsten Tropfen erreichen " + brise.currentCity.name + " gegen " + view.text(wx, "rain_start_time", "") + " Uhr.")
                            : ("Behalte Regen und Schnee über " + brise.currentCity.name + " im animierten 90-Minuten-Radar im Blick.")
                    }
                }
            }
        }
    }

    Popup {
        id: alertsOverlay
        anchors.centerIn: parent
        width: Math.min(620, view.width - 40)
        height: Math.min(700, view.height - 60)
        modal: true
        dim: true
        padding: 0
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        WeatherCard {
            anchors.fill: parent
            Column {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 12
                Row {
                    width: parent.width
                    height: 22
                    Text {
                        id: alertsTitle
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, parent.width - 30)
                        text: view.alerts.length ? (view.alerts.length + " amtliche Warnungen") : "Keine Warnungen"
                        color: Theme.text
                        font.family: Theme.fontDisplay
                        font.pixelSize: 18
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                    Item { width: Math.max(0, parent.width - alertsTitle.width - 20); height: 1 }
                    Text {
                        id: alertsClose
                        anchors.verticalCenter: parent.verticalCenter
                        text: "✕"
                        color: Theme.text3
                        font.pixelSize: 14
                        MouseArea { anchors.fill: parent; onClicked: alertsOverlay.close() }
                    }
                }
                Flickable {
                    id: alertsFlick
                    objectName: "alertsFlick"
                    width: parent.width
                    height: Math.max(0, parent.height - 34)
                    clip: true
                    contentWidth: width
                    contentHeight: alertsList.implicitHeight + 4
                    Column {
                        id: alertsList
                        objectName: "alertsList"
                        width: parent.width
                        spacing: 12
                        Repeater {
                            model: view.alerts
                            Rectangle {
                                width: parent.width
                                height: Math.max(110, alertContent.implicitHeight + 24)
                                radius: 12
                                color: Theme.panelSoft
                                border.width: 1
                                border.color: Theme.line
                                Column {
                                    id: alertContent
                                    objectName: "alertContent"
                                    anchors.margins: 12
                                    anchors.fill: parent
                                    spacing: 4
                                    Text { width: parent.width; text: view.text(modelData, "event", "") + ": " + view.text(modelData, "headline", ""); color: Theme.text; font.pixelSize: 11; font.weight: Font.DemiBold; wrapMode: Text.WordWrap }
                                    Text { width: parent.width; text: view.text(modelData, "period_text", ""); color: Theme.text3; font.pixelSize: 10 }
                                    Text { width: parent.width; text: view.text(modelData, "description", ""); color: Theme.text2; font.pixelSize: 11; wrapMode: Text.WordWrap }
                                    Text { width: parent.width; text: view.text(modelData, "instruction", ""); color: Theme.text2; font.pixelSize: 11; wrapMode: Text.WordWrap }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Popup {
        id: dayOverlay
        property string dayKey: ""
        anchors.centerIn: parent
        width: Math.min(640, view.width - 40)
        height: Math.min(720, view.height - 60)
        modal: true
        dim: true
        padding: 0
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        function currentDay() {
            const days = view.wx.daily || [];
            for (let i = 0; i < days.length; i += 1)
                if (days[i].key === dayOverlay.dayKey) return days[i];
            return {};
        }

        WeatherCard {
            anchors.fill: parent
            Column {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 10
                Row {
                    width: parent.width
                    height: 22
                    Text {
                        id: dayTitle
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, parent.width - 30)
                        text: dayOverlay.currentDay().day_label || "Tag"
                        color: Theme.text
                        font.family: Theme.fontDisplay
                        font.pixelSize: 18
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                    Item { width: Math.max(0, parent.width - dayTitle.width - 20); height: 1 }
                    Text { text: "✕"; color: Theme.text3; font.pixelSize: 14; MouseArea { anchors.fill: parent; onClicked: dayOverlay.close() } }
                }
                Row {
                    width: parent.width
                    spacing: 12
                    Text { text: "Höchstwert " + dayOverlay.currentDay().high; color: Theme.text2; font.pixelSize: 10 }
                    Text { text: "Tiefstwert " + dayOverlay.currentDay().low; color: Theme.text3; font.pixelSize: 10 }
                    Text { text: "Niederschlag " + dayOverlay.currentDay().rain_text; color: Theme.text3; font.pixelSize: 10 }
                }
                Flickable {
                    width: parent.width
                    height: Math.max(200, parent.height - 80)
                    clip: true
                    contentHeight: dayItems.count * 34
                    Column {
                        id: dayColumn
                        width: parent.width
                        Repeater {
                            id: dayItems
                            model: dayOverlay.currentDay().hours || []
                            Row {
                                width: parent.width
                                height: 34
                                spacing: 10
                                Text { width: 42; anchors.verticalCenter: parent.verticalCenter; text: view.text(modelData, "time", ""); color: Theme.text3; font.pixelSize: 9 }
                                WxIcon { anchors.verticalCenter: parent.verticalCenter; name: view.text(modelData, "icon", "cloudy"); iconSize: 22 }
                                Text { width: 120; anchors.verticalCenter: parent.verticalCenter; text: view.text(modelData, "label", ""); color: Theme.text2; font.pixelSize: 9 }
                                Text { width: 60; anchors.verticalCenter: parent.verticalCenter; text: view.text(modelData, "prob_text", "–"); color: Theme.text4; font.pixelSize: 9 }
                                Text { anchors.verticalCenter: parent.verticalCenter; text: view.text(modelData, "temp", "–"); color: Theme.text; font.pixelSize: 11; font.weight: Font.DemiBold }
                            }
                        }
                    }
                }
            }
        }
    }
}
