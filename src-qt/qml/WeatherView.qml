import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: view
    width: parent ? parent.width : 0
    height: parent ? parent.height : 0

    property var wxData: brise.weatherData
    property var moon: brise.moonInfo()
    property bool loading: !wxData || !wxData.icon
    property string family: {
        const icon = wxData && wxData.icon ? wxData.icon : "cloudy";
        if (icon.indexOf("clear") === 0) return "clear";
        if (icon.indexOf("partly") === 0) return "partly";
        if (["rain", "thunderstorm", "sleet", "snow", "hail", "fog", "wind"].indexOf(icon) !== -1) return icon;
        return "cloudy";
    }
    property string artSource: {
        const icon = wxData && wxData.icon ? wxData.icon : "cloudy";
        const known = ["clear-day", "clear-night", "partly-cloudy-day", "partly-cloudy-night", "cloudy", "fog", "rain", "sleet", "snow", "thunderstorm", "wind"];
        return Qt.resolvedUrl("../assets/art/" + (known.indexOf(icon) !== -1 ? icon : "cloudy") + ".svg");
    }

    function hasValue(value) { return value !== undefined && value !== null && value !== ""; }
    function temp(value) { return hasValue(value) ? brise.formatTemp(value) : "–"; }
    function time(value) { return hasValue(value) ? brise.shortTime(value) : ""; }
    function date(value) { return hasValue(value) ? brise.shortDate(value) : ""; }
    function stamp(value) { return brise.tr("{time} Uhr").replace("{time}", view.time(value)); }

    ScrollView {
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: content.implicitHeight

        Item {
            id: content
            width: view.width
            implicitHeight: inner.implicitHeight + 44

            Column {
                id: inner
                anchors.top: parent.top
                anchors.topMargin: 22
                anchors.left: parent.left
                anchors.leftMargin: 26
                anchors.right: parent.right
                anchors.rightMargin: 26
                spacing: 13

                Row {
                    width: parent.width
                    height: 34
                    spacing: 7
                    UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "pin"; iconSize: 12 }
                    Text {
                        id: topCity
                        anchors.verticalCenter: parent.verticalCenter
                        text: brise.currentCity.state + " · " + brise.currentCity.name
                        color: Theme.text3
                        font.pixelSize: 10
                    }
                    Item {
                        width: Math.max(1, parent.width - topCity.implicitWidth - 4 - topStatus.implicitWidth - 30 - 13 - parent.spacing * 7)
                        height: 1
                    }
                    Rectangle { width: 4; height: 4; radius: 2; color: Theme.success; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        id: topStatus
                        anchors.verticalCenter: parent.verticalCenter
                        text: wxData && wxData.stale ? brise.tr("Offline-Daten")
                            : wxData && wxData.observed_at ? brise.tr("Aktualisiert {value}").replace("{value}", view.time(wxData.observed_at))
                            : brise.tr("Daten aktuell")
                        color: wxData && wxData.stale ? Theme.warm : Theme.text3
                        font.pixelSize: 10
                    }
                    Item { width: 1; height: 1 }
                    Rectangle {
                        width: 30; height: 30; radius: 9
                        color: refreshHover.containsMouse ? Theme.panelSoft : "transparent"
                        UiIcon { anchors.centerIn: parent; name: "refresh"; iconSize: 14 }
                        MouseArea { id: refreshHover; anchors.fill: parent; hoverEnabled: true; onClicked: brise.loadWeather(true) }
                    }
                }

                GridLayout {
                    id: grid
                    width: parent.width
                    columns: 12
                    rowSpacing: 16
                    columnSpacing: 16

                    Rectangle {
                        Layout.columnSpan: 12
                        Layout.fillWidth: true
                        visible: !!(wxData && Array.isArray(wxData.alerts) && wxData.alerts.length > 0)
                        height: 50
                        radius: 14
                        color: Theme.alertSoft
                        border.width: 1
                        border.color: Theme.alert
                        Row {
                            anchors.left: parent.left; anchors.leftMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 11
                            Rectangle {
                                width: 28; height: 28; radius: 8
                                color: Theme.alertSoft
                                UiIcon { anchors.centerIn: parent; name: "warning"; iconSize: 15; variant: "alert" }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                Text {
                                    text: wxData && wxData.alerts && wxData.alerts.length === 1
                                        ? brise.tr("Amtliche Wetterwarnung")
                                        : brise.tr("{count} amtliche Wetterwarnungen").replace("{count}", wxData && wxData.alerts ? wxData.alerts.length : 0)
                                    color: Theme.alert; font.pixelSize: 11; font.weight: Font.DemiBold
                                }
                                Text {
                                    text: wxData && wxData.alerts && wxData.alerts[0] ? wxData.alerts[0].event + ": " + wxData.alerts[0].headline : ""
                                    color: Theme.text2; font.pixelSize: 10
                                    elide: Text.ElideRight; width: 520
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: hero
                        Layout.columnSpan: 8
                        Layout.fillWidth: true
                        Layout.minimumHeight: 442
                        Layout.preferredHeight: 442
                        radius: Theme.radiusXl
                        clip: true
                        border.width: 1
                        border.color: Theme.accent
                        color: Theme.day ? "#dbece8" : "#0e2230"
                        gradient: Gradient {
                            GradientStop { position: 0; color: Theme.day ? "#dbece8" : "#132c39" }
                            GradientStop { position: Theme.day ? 0.48 : 0.42; color: Theme.day ? "#e7f2ef" : "#0e2230" }
                            GradientStop { position: 1; color: Theme.day ? "#eef7f4" : "#0a1925" }
                        }

                        Image {
                            anchors.right: parent.right
                            anchors.rightMargin: -parent.width * 0.055
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(parent.width * 0.64, 545)
                            height: parent.height * 1.12
                            source: view.artSource
                            fillMode: Image.PreserveAspectFit
                            opacity: Theme.day ? 0.9 : 1
                            sourceSize.width: 620
                            sourceSize.height: 440
                        }
                        Rectangle {
                            anchors.fill: parent
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: Theme.day ? "#e6f2f9f6" : "#e008121b" }
                                GradientStop { position: 0.35; color: Theme.day ? "#a6f2f9f6" : "#ad09141e" }
                                GradientStop { position: 0.68; color: Theme.day ? "#14f2f9f6" : "#1f09141e" }
                                GradientStop { position: 1; color: "transparent" }
                            }
                        }
                        Rectangle {
                            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                            height: 120
                            gradient: Gradient {
                                GradientStop { position: 0; color: "transparent" }
                                GradientStop { position: 1; color: Theme.day ? "#9eeef7f3" : "#c2060e16" }
                            }
                        }

                        Column {
                            id: heroContent
                            anchors.fill: parent
                            anchors.margins: 0
                            anchors.topMargin: 22
                            anchors.leftMargin: 24
                            anchors.rightMargin: 24
                            anchors.bottomMargin: 20

                            Row {
                                spacing: 8
                                Rectangle {
                                    id: providerPill
                                    height: 22; radius: 99
                                    color: Theme.accentSoft
                                    border.width: 1
                                    border.color: Theme.accent
                                    width: Math.max(130, providerPillText.implicitWidth + 26)
                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 5
                                        UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "sparkles"; iconSize: 11; variant: "accent" }
                                        Text {
                                            id: providerPillText
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: wxData && wxData.stale ? brise.tr("Offline-Daten")
                                                : (brise.providerLabel === "DWD" ? brise.tr("DWD aktuell") : brise.tr("Open-Meteo aktuell"))
                                            color: Theme.accent; font.pixelSize: 9; font.weight: Font.DemiBold
                                        }
                                    }
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: wxData && wxData.observed_at ? brise.longDate(wxData.observed_at) : ""
                                    color: Theme.day ? "#234d49" : "#cde4e4"
                                    opacity: 0.62
                                    font.pixelSize: 10
                                }
                                Item { width: 1; height: 1 }
                            }

                            Row {
                                width: parent.width
                                anchors.topMargin: 18
                                spacing: 9
                                UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "pin"; iconSize: 15; variant: "accent" }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.max(80, heroContent.width - 203)
                                    text: brise.currentCity.name
                                    color: Theme.text
                                    font.family: Theme.fontDisplay
                                    font.pixelSize: 29
                                    font.weight: Font.Medium
                                    font.letterSpacing: -1.3
                                    elide: Text.ElideRight
                                }
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 1; height: 20
                                    color: Theme.day ? "#2a5852" : "#c4e4df"
                                    opacity: 0.2
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: brise.currentCity.state
                                    color: Theme.day ? "#2a5852" : "#c7e1e0"
                                    opacity: 0.55
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                    width: Math.min(160, Math.max(40, heroContent.width - 123))
                                }
                            }

                            Item { height: 26 }

                            Row {
                                spacing: 19
                                Text {
                                    anchors.bottom: parent.bottom
                                    text: wxData ? view.temp(wxData.temperature) : "–"
                                    color: Theme.text
                                    font.family: Theme.fontDisplay
                                    font.pixelSize: 92
                                    font.weight: Font.Light
                                    font.letterSpacing: -8
                                    lineHeight: 0.8
                                }
                                Column {
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 4
                                    spacing: 7
                                    Row {
                                        spacing: 7
                                        WxIcon { anchors.verticalCenter: parent.verticalCenter; name: wxData && wxData.icon ? wxData.icon : "cloudy"; iconSize: 30 }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: wxData ? brise.conditionText(wxData.condition || "", wxData.icon || "") : ""
                                            color: Theme.text
                                            font.family: Theme.fontDisplay
                                            font.pixelSize: 17
                                            font.weight: Font.Medium
                                        }
                                    }
                                    Text {
                                        text: wxData && wxData.feels_like !== null && wxData.feels_like !== undefined
                                            ? brise.tr("Gefühlt") + " " + view.temp(wxData.feels_like) + "  ·  " + brise.tr("Luftfeuchte") + " " + Math.round(wxData.humidity || 0) + " %" : ""
                                        color: Theme.day ? "#2c5752" : "#d0e7e5"
                                        opacity: 0.65
                                        font.pixelSize: 10
                                    }
                                    Row {
                                        spacing: 10
                                        Text { text: wxData && wxData.days && wxData.days.length ? "↑ " + view.temp(wxData.days[0].high) : ""; color: Theme.warm; font.pixelSize: 11 }
                                        Text { text: wxData && wxData.days && wxData.days.length ? "↓ " + view.temp(wxData.days[0].low) : ""; color: Theme.sky; font.pixelSize: 11 }
                                        Text {
                                            text: wxData && wxData.wind_speed !== null && wxData.wind_speed !== undefined ? brise.formatWind(wxData.wind_speed) : ""
                                            color: Theme.day ? "#2c5752" : "#d0e7e5"
                                            opacity: 0.65; font.pixelSize: 11
                                        }
                                    }
                                }
                            }

                            Item { height: 17 }

                            Row {
                                width: parent.width
                                spacing: 16
                                Rectangle {
                                    id: outlookCard
                                    width: Math.max(180, Math.min(430, parent.width - 190))
                                    height: 52
                                    radius: 11
                                    color: Theme.day ? "#4dffffff" : "#47050e15"
                                    border.width: 1
                                    border.color: Theme.day ? "#1c266258" : "#1ab9e2dc"
                                    Row {
                                        anchors.left: parent.left; anchors.leftMargin: 9
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 9
                                        Rectangle {
                                            width: 28; height: 28; radius: 8
                                            color: Theme.skySoft
                                            UiIcon { anchors.centerIn: parent; name: "umbrella"; iconSize: 14; variant: "accent" }
                                        }
                                        Column {
                                            width: outlookCard.width - 46
                                            anchors.verticalCenter: parent.verticalCenter
                                            Text { text: brise.tr("Nächste Stunden"); color: Theme.text3; font.pixelSize: 8; font.weight: Font.DemiBold; font.letterSpacing: 0.8 }
                                            Text {
                                                width: parent.width
                                                text: brise.tr("Voraussichtlich trocken — ruhiges Wetter in Sicht.")
                                                color: Theme.text2; font.pixelSize: 10
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }
                                }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text {
                                        text: wxData && wxData.station ? wxData.station : brise.tr("Wetterstation")
                                        color: Theme.text3; font.pixelSize: 8; font.weight: Font.Medium
                                    }
                                    Text {
                                        text: wxData && wxData.observed_at ? view.stamp(wxData.observed_at) : ""
                                        color: Theme.text4; font.pixelSize: 8
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.columnSpan: 4
                        Layout.fillWidth: true
                        Layout.minimumHeight: 442
                        Layout.preferredHeight: 442
                        radius: Theme.radiusXl
                        color: Theme.day ? "#d9ffffff" : "#a6162936"
                        border.width: 1
                        border.color: Theme.lineStrong
                        Column {
                            anchors.fill: parent
                            anchors.margins: 20
                            spacing: 12
                            Text { text: brise.tr("Gerade gemessen"); color: Theme.text3; font.pixelSize: 9; font.weight: Font.DemiBold; font.letterSpacing: 1.4 }
                            Text { text: brise.tr("Jetzt"); color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 16; font.weight: Font.Medium }
                            Rectangle { width: parent.width; height: 1; color: Theme.line }
                            Row {
                                spacing: 12
                                Rectangle {
                                    width: 84; height: 84; radius: 42
                                    color: Theme.accentSoft
                                    border.width: 1; border.color: Theme.lineStrong
                                    Text { anchors.centerIn: parent; text: wxData && wxData.wind_dir !== null && wxData.wind_dir !== undefined ? brise.cardinal(wxData.wind_dir) : brise.tr("N"); color: Theme.accent; font.pixelSize: 20; font.family: Theme.fontDisplay }
                                    Text { anchors.centerIn: parent; anchors.verticalCenterOffset: 26; text: brise.tr("Wind"); color: Theme.text3; font.pixelSize: 7; font.letterSpacing: 1.2 }
                                }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text { text: wxData && view.hasValue(wxData.wind_speed) ? brise.formatWind(wxData.wind_speed) : "–"; color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 27; font.weight: Font.Light }
                                    Text { text: wxData && view.hasValue(wxData.wind_gust) ? brise.tr("Böen") + " " + brise.formatWind(wxData.wind_gust) : ""; color: Theme.text3; font.pixelSize: 10 }
                                }
                            }
                            Rectangle { width: parent.width; height: 1; color: Theme.line }
                            Grid {
                                width: parent.width
                                columns: 2
                                columnSpacing: 1; rowSpacing: 1
                                Repeater {
                                    model: wxData ? [
                                        { icon: "droplets", label: brise.tr("Luftfeuchtigkeit"), value: Math.round(wxData.humidity || 0) + " %", sub: brise.tr("Wie feucht die Luft ist") },
                                        { icon: "gauge", label: brise.tr("Luftdruck"), value: wxData.pressure ? Math.round(wxData.pressure) : "–", sub: "hPa" },
                                        { icon: "eye", label: brise.tr("Sichtweite"), value: wxData.visibility ? brise.formatVisibility(wxData.visibility) : "–", sub: brise.tr("Von der Messstation") },
                                        { icon: "thermometer", label: brise.tr("Taupunkt"), value: wxData.dew_point !== null && wxData.dew_point !== undefined ? view.temp(wxData.dew_point) : "–", sub: brise.tr("Wann der Tau kommt") },
                                        { icon: "cloud", label: brise.tr("Wolken"), value: wxData.cloud_cover !== null && wxData.cloud_cover !== undefined ? Math.round(wxData.cloud_cover) + " %" : "–", sub: brise.tr("Wie viel vom Himmel bedeckt ist") },
                                        { icon: "sun", label: brise.tr("Sonnenschein"), value: wxData.sunshine_minutes ? brise.formatDuration(wxData.sunshine_minutes) : "–", sub: brise.tr("Tageslicht") },
                                    ] : []
                                    delegate: Rectangle {
                                        width: (parent.width - 1) / 2
                                        height: 62
                                        color: Theme.day ? "#70ffffff" : "#8d09141d"
                                        Column {
                                            width: parent.width - 11
                                            anchors.left: parent.left; anchors.leftMargin: 11
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 3
                                            Row {
                                                width: parent.width
                                                spacing: 5
                                                UiIcon { name: modelData.icon; iconSize: 11 }
                                                Text { width: parent.width - 16; text: modelData.label; color: Theme.text3; font.pixelSize: 8; elide: Text.ElideRight }
                                            }
                                            Text { width: parent.width; text: modelData.value; color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 15; font.weight: Font.Medium; elide: Text.ElideRight }
                                            Text { width: parent.width; text: modelData.sub; color: Theme.text4; font.pixelSize: 8; elide: Text.ElideRight }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.columnSpan: 8
                        Layout.fillWidth: true
                        Layout.minimumHeight: 402
                        radius: Theme.radiusXl
                        color: Theme.day ? "#d9ffffff" : "#a6162936"
                        border.width: 1; border.color: Theme.lineStrong
                        Column {
                            anchors.fill: parent
                            anchors.margins: 20
                            spacing: 10
                            Row {
                                width: parent.width
                                Column {
                                    Text { text: brise.tr("Vorhersage"); color: Theme.text3; font.pixelSize: 9; font.weight: Font.DemiBold; font.letterSpacing: 1.4 }
                                    Text { text: brise.tr("Temperatur & Regen"); color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 16; font.weight: Font.Medium }
                                }
                            }
                            Canvas {
                                id: chart
                                width: parent.width
                                height: 190
                                onAvailableChanged: {
                                    if (available)
                                        chart.requestPaint()
                                }
                                onPaint: {
                                    if (!available)
                                        return
                                    const ctx = getContext("2d");
                                    if (!ctx)
                                        return
                                    ctx.clearRect(0, 0, width, height);
                                    const hours = wxData && wxData.hours ? wxData.hours.slice(0, 24) : [];
                                    if (!hours.length) return;
                                    const left = 34, right = 12, top = 14, bottom = 28;
                                    const pw = width - left - right, ph = height - top - bottom;
                                    const values = hours.map(h => h.temperature);
                                    const min = Math.min.apply(null, values) - 1;
                                    const max = Math.max.apply(null, values) + 1;
                                    ctx.strokeStyle = Theme.line;
                                    ctx.lineWidth = 1;
                                    ctx.setLineDash([2, 5]);
                                    for (let i = 0; i < 4; i++) {
                                        const y = top + (ph / 3) * i;
                                        ctx.beginPath(); ctx.moveTo(left, y); ctx.lineTo(width - right, y); ctx.stroke();
                                    }
                                    ctx.setLineDash([]);
                                    ctx.fillStyle = Theme.text3;
                                    ctx.font = "8.5px Inter";
                                    ctx.fillText(Math.round(max) + "°", 2, top + 4);
                                    ctx.fillText(Math.round(min) + "°", 2, top + ph + 4);
                                    hours.forEach((hour, index) => {
                                        const prob = hour.probability || 0;
                                        if (prob < 4) return;
                                        const x = left + (pw / Math.max(1, hours.length - 1)) * index;
                                        const barHeight = 5 + Math.pow(prob / 100, 0.8) * 36;
                                        ctx.fillStyle = Theme.sky;
                                        ctx.globalAlpha = 0.24 + prob / 160;
                                        ctx.fillRect(x - 3, height - bottom - barHeight, 6, barHeight);
                                        ctx.globalAlpha = 1;
                                    });
                                    ctx.strokeStyle = Theme.accent;
                                    ctx.lineWidth = 2.4;
                                    ctx.lineJoin = "round";
                                    ctx.beginPath();
                                    hours.forEach((hour, index) => {
                                        const x = left + (pw / Math.max(1, hours.length - 1)) * index;
                                        const y = top + ph - (hour.temperature - min) / (max - min) * ph;
                                        if (index === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                                    });
                                    ctx.stroke();
                                    ctx.fillStyle = Theme.text3;
                                    ctx.font = "8.5px Inter";
                                    for (let i = 0; i < hours.length; i += 4) {
                                        const x = left + (pw / Math.max(1, hours.length - 1)) * i;
                                        ctx.fillText(view.time(hours[i].timestamp), x - 10, height - 8);
                                    }
                                }
                                Component.onCompleted: {
                                    if (available) {
                                        const c = getContext("2d");
                                        if (c)
                                            c.setLineDash([]);
                                    }
                                }
                                Connections { target: brise; function onWeatherChanged() { chart.requestPaint() } }
                            }
                            Row {
                                spacing: 15
                                Text { text: brise.tr("Temperatur"); color: Theme.text3; font.pixelSize: 9 }
                                Text { text: brise.tr("Regenwahrscheinlichkeit in %"); color: Theme.text3; font.pixelSize: 9 }
                            }
                            Rectangle { width: parent.width; height: 1; color: Theme.line }
                            Text { text: brise.tr("Stündlich"); color: Theme.text3; font.pixelSize: 8; font.weight: Font.DemiBold; font.letterSpacing: 1.1 }
                            Row {
                                width: parent.width
                                clip: true
                                spacing: 2
                                Repeater {
                                    model: wxData && wxData.hours ? wxData.hours.slice(0, 12) : []
                                    delegate: Column {
                                        width: 57; height: 82
                                        spacing: 4
                                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: view.time(modelData.timestamp); color: index === 0 ? Theme.accent : Theme.text3; font.pixelSize: 8 }
                                        WxIcon { anchors.horizontalCenter: parent.horizontalCenter; name: modelData.icon; iconSize: 28 }
                                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: view.temp(modelData.temperature); color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 13 }
                                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.probability ? Math.round(modelData.probability) + " %" : ""; color: Theme.sky; font.pixelSize: 8 }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.columnSpan: 4
                        Layout.fillWidth: true
                        Layout.minimumHeight: 402
                        radius: Theme.radiusXl
                        color: Theme.day ? "#d9ffffff" : "#a6162936"
                        border.width: 1; border.color: Theme.lineStrong
                        Column {
                            anchors.fill: parent
                            anchors.margins: 20
                            spacing: 10
                            Text { text: brise.tr("Tageslicht"); color: Theme.text3; font.pixelSize: 9; font.weight: Font.DemiBold; font.letterSpacing: 1.4 }
                            Text { text: brise.tr("Sonne & Mond"); color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 16; font.weight: Font.Medium }
                            Canvas {
                                id: sunArc
                                width: parent.width; height: 140
                                onAvailableChanged: {
                                    if (available)
                                        sunArc.requestPaint()
                                }
                                onPaint: {
                                    if (!available)
                                        return
                                    const ctx = getContext("2d");
                                    if (!ctx)
                                        return
                                    ctx.clearRect(0, 0, width, height);
                                    const cx = width / 2, cy = 124, r = Math.min(116, width * 0.3625);
                                    ctx.strokeStyle = Theme.line;
                                    ctx.setLineDash([2, 4]);
                                    const inset = width * 0.05625;
                                    ctx.beginPath(); ctx.moveTo(inset, cy); ctx.lineTo(width - inset, cy); ctx.stroke();
                                    ctx.setLineDash([]);
                                    ctx.strokeStyle = Theme.warm;
                                    ctx.lineWidth = 2;
                                    ctx.beginPath(); ctx.arc(cx, cy, r, Math.PI, 0); ctx.stroke();
                                    ctx.fillStyle = Theme.warm;
                                    ctx.beginPath(); ctx.arc(cx - r, cy, 5, 0, Math.PI * 2); ctx.fill();
                                    ctx.fillStyle = Theme.violet;
                                    ctx.beginPath(); ctx.arc(cx + r, cy, 5, 0, Math.PI * 2); ctx.fill();
                                }
                                Component.onCompleted: {
                                    if (available)
                                        requestPaint()
                                }
                            }
                            Row {
                                width: parent.width
                                Rectangle {
                                    width: parent.width / 2; height: 50
                                    Row {
                                        anchors.centerIn: parent; spacing: 8
                                        UiIcon { name: "sun"; iconSize: 22; variant: "accent" }
                                        Column {
                                            Text { text: brise.tr("Sonnenaufgang"); color: Theme.text3; font.pixelSize: 8; font.letterSpacing: 0.7 }
                                            Text { text: wxData && wxData.days && wxData.days[0] ? view.time(wxData.days[0].sunrise) : "–"; color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 15 }
                                        }
                                    }
                                }
                                Rectangle {
                                    width: parent.width / 2; height: 50
                                    Row {
                                        anchors.centerIn: parent; spacing: 8
                                        UiIcon { name: "sun"; iconSize: 22 }
                                        Column {
                                            Text { text: brise.tr("Sonnenuntergang"); color: Theme.text3; font.pixelSize: 8; font.letterSpacing: 0.7 }
                                            Text { text: wxData && wxData.days && wxData.days[0] ? view.time(wxData.days[0].sunset) : "–"; color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 15 }
                                        }
                                    }
                                }
                            }
                            Rectangle { width: parent.width; height: 1; color: Theme.line }
                            Row {
                                spacing: 16
                                Image {
                                    source: Qt.resolvedUrl("../assets/moon.svg")
                                    width: 64; height: 64
                                    sourceSize.width: 76; sourceSize.height: 76
                                }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text { text: brise.tr("Mondphase"); color: Theme.violet; font.pixelSize: 8; font.weight: Font.DemiBold; font.letterSpacing: 0.9 }
                                    Text { text: view.moon.name; color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 14 }
                                    Text {
                                        text: view.moon.detail + " · " + brise.tr("{percent} % beleuchtet").replace("{percent}", view.moon.illumination)
                                        color: Theme.text3; font.pixelSize: 9
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.columnSpan: 8
                        Layout.fillWidth: true
                        radius: Theme.radiusXl
                        color: Theme.day ? "#d9ffffff" : "#a6162936"
                        border.width: 1; border.color: Theme.lineStrong
                        Column {
                            anchors.fill: parent
                            anchors.margins: 20
                            spacing: 9
                            Text { text: brise.tr("Ausblick"); color: Theme.text3; font.pixelSize: 9; font.weight: Font.DemiBold; font.letterSpacing: 1.4 }
                            Text { text: brise.tr("Die nächsten 7 Tage"); color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 16; font.weight: Font.Medium }
                            Repeater {
                                model: wxData && wxData.days ? wxData.days.slice(0, 7) : []
                                delegate: Column {
                                    width: parent.width
                                    height: 44
                                    Rectangle { width: parent.width; height: 1; color: Theme.line; visible: index > 0 }
                                    Row {
                                        width: parent.width
                                        height: 43
                                        spacing: 8
                                        Text { width: 70; anchors.verticalCenter: parent.verticalCenter; text: index === 0 ? brise.tr("Heute") : view.date(modelData.date); color: Theme.text; font.pixelSize: 11; elide: Text.ElideRight }
                                        WxIcon { anchors.verticalCenter: parent.verticalCenter; name: modelData.icon; iconSize: 30 }
                                        Text {
                                            id: outlookCondition
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: Math.max(40, Math.min(130, parent.width - 307))
                                            text: brise.conditionText(modelData.condition || "", modelData.icon || "")
                                            color: Theme.text2; font.pixelSize: 10; elide: Text.ElideRight
                                        }
                                        Text { width: 70; anchors.verticalCenter: parent.verticalCenter; color: Theme.sky; font.pixelSize: 8; text: modelData.precipitation > 0 ? brise.formatPrecip(modelData.precipitation) : brise.tr("trocken"); elide: Text.ElideRight }
                                        Item { width: Math.max(0, parent.width - 307 - outlookCondition.width); height: 1 }
                                        Text { width: 44; anchors.verticalCenter: parent.verticalCenter; text: view.temp(modelData.low); color: Theme.text3; font.pixelSize: 10; horizontalAlignment: Text.AlignRight }
                                        Text { width: 45; anchors.verticalCenter: parent.verticalCenter; text: view.temp(modelData.high); color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 13; horizontalAlignment: Text.AlignRight }
                                    }
                                }
                            }
                        }
                    }

                    Column {
                        Layout.columnSpan: 4
                        Layout.fillWidth: true
                        spacing: 16
                        Rectangle {
                            width: parent.width; height: 130
                            radius: Theme.radiusXl
                            color: Theme.day ? "#d9ffffff" : "#a6162936"
                            border.width: 1; border.color: Theme.lineStrong
                            Column {
                                anchors.fill: parent; anchors.margins: 17; spacing: 8
                                Row { spacing: 8; Rectangle { width: 27; height: 27; radius: 8; color: Theme.accentSoft; UiIcon { anchors.centerIn: parent; name: "sparkles"; iconSize: 14; variant: "accent" } } Text { anchors.verticalCenter: parent.verticalCenter; text: brise.tr("Brise-Tipp"); color: Theme.text3; font.pixelSize: 8; font.weight: Font.DemiBold; font.letterSpacing: 1 } }
                                Text { width: parent.width; text: brise.tr("Ein guter Abend für einen langen Spaziergang."); color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 14; wrapMode: Text.WordWrap }
                                Text { text: brise.tr("Voraussichtlich trocken — ruhiges Wetter in Sicht."); color: Theme.text3; font.pixelSize: 10; wrapMode: Text.WordWrap; width: parent.width }
                            }
                        }
                        Rectangle {
                            width: parent.width; height: 140
                            radius: Theme.radiusXl
                            color: Theme.day ? "#d9ffffff" : "#a6162936"
                            border.width: 1; border.color: Theme.lineStrong
                            Column {
                                anchors.fill: parent; anchors.margins: 17; spacing: 8
                                Row { spacing: 8; UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "bell"; iconSize: 11; variant: "accent" } Text { anchors.verticalCenter: parent.verticalCenter; text: brise.tr("Warnlage"); color: Theme.text3; font.pixelSize: 9; font.weight: Font.DemiBold; font.letterSpacing: 1.2 } }
                                Text { text: brise.tr("Amtliche Warnungen"); color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 16 }
                                Text { width: parent.width; text: wxData && wxData.alerts && wxData.alerts.length ? wxData.alerts[0].event : brise.tr("Keine aktiven Warnungen"); color: Theme.text3; font.pixelSize: 10; elide: Text.ElideRight }
                                Text { width: parent.width; text: brise.tr("Der DWD meldet für diese Region derzeit keine amtliche Wetterwarnung."); color: Theme.text4; font.pixelSize: 9; wrapMode: Text.WordWrap; elide: Text.ElideRight }
                            }
                        }
                        Rectangle {
                            id: radarCard
                            width: parent.width
                            height: Math.max(108, 52 + radarCopy.height)
                            radius: Theme.radiusLg
                            color: Theme.day ? "#d1ffffff" : "#d0122934"
                            border.width: 1; border.color: Theme.sky
                            Row {
                                width: radarCard.width - 34
                                anchors.left: parent.left; anchors.leftMargin: 17
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 10
                                UiIcon { name: "radar"; iconSize: 20; variant: "accent" }
                                Column {
                                    id: radarCopy
                                    width: radarCard.width - 64
                                    height: childrenRect.height
                                    Text { text: brise.tr("Regenradar"); color: Theme.sky; font.pixelSize: 8; font.weight: Font.DemiBold; font.letterSpacing: 1 }
                                    Text { text: brise.tr("Regenradar"); color: Theme.text; font.family: Theme.fontDisplay; font.pixelSize: 16 }
                                    Text {
                                        width: parent.width
                                        height: Math.max(14, implicitHeight)
                                        text: brise.tr("Behalte Regen und Schnee über {city} im animierten 90-Minuten-Radar im Blick.").replace("{city}", brise.currentCity.name)
                                        color: Theme.text3; font.pixelSize: 10; wrapMode: Text.WordWrap
                                    }
                                }
                            }
                            MouseArea { anchors.fill: parent; onClicked: brise.setView("radar") }
                        }
                    }
                }
            }
        }
    }
}
