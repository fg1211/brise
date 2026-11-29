import QtQuick
import QtQuick.Controls
import QtQuick.Window

Item {
    id: view
    function tr(key) {
        if (!brise)
            return ""
        var language = brise.language
        return brise.tr(key)
    }

    width: parent ? parent.width : 0
    height: parent ? parent.height : 0

    readonly property var cities: brise.germanyData || []
    readonly property string metric: brise.germanyMetric || "temp"
    readonly property bool narrow: view.width < 1120
    readonly property int total: cities.length > 0 ? cities.length : 21
    readonly property string status: brise.statusText || ""
    readonly property bool hasError: cities.length === 0 && status !== ""
        && status !== "DWD" && status !== "Open-Meteo"
        && status !== tr("Wetter lädt")
    readonly property bool loading: cities.length === 0 && !hasError

    readonly property var metricButtons: [
        { key: "temp", label: tr("Temperatur") },
        { key: "wind", label: tr("Wind") },
        { key: "sun", label: tr("Sonne") }
    ]
    readonly property var scales: ({
        temp: [[-12, "#4576b8"], [-4, "#4f96cc"], [3, "#69c7c1"], [10, "#a9ddab"], [17, "#e7d486"], [24, "#eda36a"], [32, "#e36b5e"]],
        wind: [[0, "#5a94bd"], [10, "#7fd8c3"], [20, "#a9ddab"], [32, "#e4d17f"], [45, "#eda36a"], [65, "#e36b5e"]],
        sun: [[0, "#5b6b7d"], [8, "#7199a9"], [18, "#a9c99a"], [32, "#e4d17f"], [46, "#ffca73"], [60, "#ffb35c"]]
    })
    readonly property var offsets: ({
        duesseldorf: [-17, -9], koeln: [18, 20], dortmund: [14, 8],
        mainz: [-22, 12], frankfurt: [16, -12], saarbruecken: [-8, 11],
        freiburg: [-9, 11], hannover: [10, -10], magdeburg: [11, -9],
        nuernberg: [10, 10], stuttgart: [-10, 10], muenchen: [10, -8],
        muenster: [-14, -8]
    })

    // GERMANY_GEO.bounds and GERMANY_VIEW from ui/js/app.js.
    readonly property real viewWidth: 620
    readonly property real viewHeight: 760
    readonly property real viewPadding: 24
    readonly property real minLon: 5.5
    readonly property real minLat: 47.1
    readonly property real maxLon: 15.4
    readonly property real maxLat: 55.2
    readonly property real midLat: (minLat + maxLat) / 2
    readonly property real cosLat: Math.cos(midLat * Math.PI / 180)
    readonly property real lonSpan: (maxLon - minLon) * cosLat
    readonly property real latSpan: maxLat - minLat
    readonly property real projectionScale: Math.min(
        (viewWidth - viewPadding * 2) / lonSpan,
        (viewHeight - viewPadding * 2) / latSpan)
    readonly property real projectionWidth: lonSpan * projectionScale
    readonly property real projectionHeight: latSpan * projectionScale
    readonly property real originX: (viewWidth - projectionWidth) / 2
    readonly property real originY: (viewHeight - projectionHeight) / 2
    readonly property real mapScale: Math.min(mapArea.width / viewWidth, mapArea.height / viewHeight)

    function trf(key, values) {
        var text = tr(key);
        for (var name in values)
            text = text.split("{" + name + "}").join(values[name]);
        return text;
    }

    function projectX(lon) { return originX + ((lon || 0) - minLon) * cosLat * projectionScale; }
    function projectY(lat) { return originY + (maxLat - (lat || 0)) * projectionScale; }

    function field() {
        return metric === "wind" ? "wind" : metric === "sun" ? "sunshine" : "temperature";
    }

    function rawValue(city, name) {
        var value = city ? city[name === undefined ? field() : name] : null;
        return value === null || value === undefined || !isFinite(Number(value)) ? null : Number(value);
    }

    function windFactor() {
        var unit = String((brise.settingsMap || {}).wind_unit || "kmh").toLowerCase();
        return unit === "ms" ? 1 / 3.6 : unit === "mph" ? 0.621371 : 1;
    }

    function windUnitLabel() {
        var unit = String((brise.settingsMap || {}).wind_unit || "kmh").toLowerCase();
        return unit === "ms" ? tr("m/s") : unit === "mph" ? tr("mph") : tr("km/h");
    }

    function tempFactor() {
        return String((brise.settingsMap || {}).temp_unit || "c").toLowerCase() === "f" ? 9 / 5 : 1;
    }

    function tempOffset() {
        return String((brise.settingsMap || {}).temp_unit || "c").toLowerCase() === "f" ? 32 : 0;
    }

    function tempUnitLabel() {
        return String((brise.settingsMap || {}).temp_unit || "c").toLowerCase() === "f" ? "°F" : "°C";
    }

    function metricShort() {
        return metric === "wind" ? tr("Wind") : metric === "sun" ? tr("Sonnenschein") : tr("Temperatur");
    }

    function rankingTitle() {
        return metric === "wind" ? tr("Windigste Städte")
            : metric === "sun" ? tr("Sonnigste Städte") : tr("Wärmste Städte");
    }

    function displayValue(city) {
        var value = rawValue(city);
        if (value === null) return { value: "–", unit: "" };
        if (metric === "temp") return { value: brise.formatTemp(value), unit: "" };
        if (metric === "wind") return { value: String(Math.round(value * windFactor())), unit: windUnitLabel() };
        return { value: String(Math.round(value)), unit: tr("Min.") };
    }

    function rankingDisplay(city) {
        var value = rawValue(city);
        if (value === null) return { value: "–", unit: "" };
        if (metric === "temp")
            return { value: String(Math.round(value * tempFactor() + tempOffset())), unit: tempUnitLabel() };
        if (metric === "wind") return { value: String(Math.round(value * windFactor())), unit: windUnitLabel() };
        return { value: String(Math.round(value)), unit: tr("Min.") };
    }

    function bubbleUnit() {
        return metric === "wind" ? windUnitLabel() : metric === "sun" ? tr("Min.") : "";
    }

    function hexPart(value) {
        var digits = "0123456789abcdef";
        return digits.charAt((value >> 4) & 15) + digits.charAt(value & 15);
    }

    function colorStops(hex) {
        var text = String(hex).replace("#", "");
        return [parseInt(text.substring(0, 2), 16), parseInt(text.substring(2, 4), 16), parseInt(text.substring(4, 6), 16)];
    }

    function metricColor(value) {
        if (value === null || !isFinite(value)) return "#8c6c848c";
        var stops = scales[metric] || scales.temp;
        if (value <= stops[0][0]) return stops[0][1];
        if (value >= stops[stops.length - 1][0]) return stops[stops.length - 1][1];
        for (var i = 0; i < stops.length - 1; i += 1) {
            var low = stops[i];
            var high = stops[i + 1];
            if (value >= low[0] && value <= high[0]) {
                var amount = (value - low[0]) / (high[0] - low[0]);
                var from = colorStops(low[1]);
                var to = colorStops(high[1]);
                return "#" + hexPart(Math.round(from[0] + (to[0] - from[0]) * amount))
                    + hexPart(Math.round(from[1] + (to[1] - from[1]) * amount))
                    + hexPart(Math.round(from[2] + (to[2] - from[2]) * amount));
            }
        }
        return stops[0][1];
    }

    function legendLabels() {
        if (metric === "wind")
            return [Math.round(0 * windFactor()) + " " + windUnitLabel(), Math.round(65 * windFactor()) + " " + windUnitLabel()];
        if (metric === "sun")
            return ["0 " + tr("Min."), "60 " + tr("Min.")];
        return [brise.formatTemp(-10), brise.formatTemp(32)];
    }

    function rankedCities() {
        var list = [];
        for (var i = 0; i < cities.length; i += 1)
            list.push({ city: cities[i], value: rawValue(cities[i]) });
        list.sort(function (a, b) {
            if (a.value === null && b.value === null)
                return String(a.city.name).localeCompare(String(b.city.name), "de");
            if (a.value === null) return 1;
            if (b.value === null) return -1;
            return b.value - a.value;
        });
        return list;
    }

    readonly property var ranked: rankedCities()

    function pick(name, mode) {
        var best = null;
        for (var i = 0; i < cities.length; i += 1) {
            var city = cities[i];
            var value = rawValue(city, name);
            if (value === null) continue;
            if (!best || (mode === "max" ? value > best.value : value < best.value))
                best = { city: city, value: value };
        }
        return best;
    }

    function subLabel(city) {
        return city ? (city.name || "") + " · " + (city.state || "") : "";
    }

    function highlightCards() {
        var cards = [];
        var hottest = pick("temperature", "max");
        var coldest = pick("temperature", "min");
        var windiest = pick("wind", "max");
        var sunniest = pick("sunshine", "max");
        if (hottest) cards.push({ label: tr("Wärmster Ort"), icon: "sun", value: brise.formatTemp(hottest.value), sub: subLabel(hottest.city) });
        if (coldest) cards.push({ label: tr("Kältester Ort"), icon: "thermometer", value: brise.formatTemp(coldest.value), sub: subLabel(coldest.city) });
        if (windiest) cards.push({ label: tr("Stärkster Wind"), icon: "wind", value: brise.formatWind(windiest.value), sub: subLabel(windiest.city) });
        if (sunniest) cards.push({ label: tr("Meiste Sonne"), icon: "sun", value: String(Math.round(sunniest.value)) + " " + tr("Min."), sub: subLabel(sunniest.city) });
        return cards;
    }

    readonly property var highlights: highlightCards()
    readonly property var legend: legendLabels()
    readonly property int loadedCount: {
        var count = 0;
        for (var i = 0; i < cities.length; i += 1)
            if (rawValue(cities[i]) !== null) count += 1;
        return count;
    }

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
                spacing: 16

                Item {
                    id: layout
                    width: parent.width
                    height: narrow ? mapCard.height + 16 + rankingCard.height : Math.max(mapCard.height, rankingCard.height)

                    GlassCard {
                        id: mapCard
                        x: 0
                        y: 0
                        width: narrow ? layout.width : layout.width - 358
                        height: 647

                        Item {
                            id: header
                            x: 20
                            y: 16
                            width: parent.width - 40
                            height: 54

                            CardHead {
                                id: head
                                anchors.left: parent.left
                                anchors.top: parent.top
                                width: Math.max(150, header.width - toolbar.width - 14)
                                kickerText: tr("Deutschland · aktuell")
                                titleText: tr("Wetterkarte")
                            }

                            Row {
                                id: toolbar
                                anchors.right: parent.right
                                anchors.top: parent.top
                                spacing: 9

                                Rectangle {
                                    width: segmentedRow.implicitWidth + 6
                                    height: 30
                                    radius: 9
                                    color: Theme.day ? "#0a123b37" : "#080fffff"
                                    border.width: 1
                                    border.color: Theme.line
                                    Row {
                                        id: segmentedRow
                                        anchors.centerIn: parent
                                        spacing: 2
                                        Repeater {
                                            model: metricButtons
                                            Rectangle {
                                                width: buttonLabel.implicitWidth + 18
                                                height: 24
                                                radius: 6
                                                color: modelData.key === view.metric ? Theme.accentSoft : "transparent"
                                                Text {
                                                    id: buttonLabel
                                                    anchors.centerIn: parent
                                                    text: modelData.label
                                                    color: modelData.key === view.metric ? Theme.text : Theme.text3
                                                    font.pixelSize: 10
                                                    font.weight: Font.DemiBold
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    onClicked: brise.setGermanyMetric(modelData.key)
                                                }
                                            }
                                        }
                                    }
                                }

                                Row {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: !narrow
                                    spacing: 7
                                    Rectangle {
                                        width: 4
                                        height: 4
                                        anchors.verticalCenter: parent.verticalCenter
                                        radius: 2
                                        color: Theme.success
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: trf("{count}/{total} Stationen · {time} Uhr", {
                                            count: loadedCount,
                                            total: total,
                                            time: loadedCount ? new Date().toTimeString().slice(0, 5) : tr("lädt")
                                        })
                                        color: Theme.text3
                                        font.pixelSize: 10
                                    }
                                }

                                Rectangle {
                                    width: 30
                                    height: 30
                                    radius: 9
                                    color: refreshMouse.containsMouse ? Theme.panelSoft : "transparent"
                                    border.width: 1
                                    border.color: Theme.line
                                    UiIcon {
                                        anchors.centerIn: parent
                                        name: "refresh"
                                        iconSize: 14
                                    }
                                    MouseArea {
                                        id: refreshMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: brise.loadGermany()
                                    }
                                }
                            }
                        }

                        Rectangle {
                            id: mapArea
                            x: 8
                            y: 73
                            width: parent.width - 16
                            height: 510
                            radius: 12
                            clip: true
                            color: "transparent"

                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.height * 0.74
                                height: width
                                radius: width / 2
                                color: Theme.day ? "#0953aca6" : "#0953aca6"
                                opacity: Theme.day ? 0.35 : 1
                            }

                            Item {
                                id: mapCanvas
                                width: viewWidth * mapScale
                                height: viewHeight * mapScale
                                anchors.centerIn: parent

                                Image {
                                    anchors.fill: parent
                                    source: Qt.resolvedUrl("../assets/germany.svg")
                                    fillMode: Image.PreserveAspectFit
                                    smooth: true
                                    readonly property int rasterSize: Math.ceil(Math.max(2, Screen.devicePixelRatio || 1))
                                    sourceSize.width: Math.ceil(width * rasterSize)
                                    sourceSize.height: Math.ceil(height * rasterSize)
                                }

                                Repeater {
                                    model: cities
                                    Item {
                                        property real px: projectX(modelData.lon) + (offsets[modelData.id] ? offsets[modelData.id][0] : 0)
                                        property real py: projectY(modelData.lat) + (offsets[modelData.id] ? offsets[modelData.id][1] : 0)
                                        property real bubbleScale: mapScale
                                        property real dx: offsets[modelData.id] ? offsets[modelData.id][0] : 0
                                        property real dy: offsets[modelData.id] ? offsets[modelData.id][1] : 0
                                        property real dotX: -dx * bubbleScale
                                        property real dotY: -dy * bubbleScale
                                        property int valueFont: Math.max(9, Math.round(13 * bubbleScale))
                                        property int unitFont: Math.max(7, Math.round(6.5 * bubbleScale))
                                        property int nameFont: Math.max(8, Math.round(8 * bubbleScale))
                                        property var shown: displayValue(modelData)
                                        property bool hasUnit: bubbleUnit() !== ""
                                        x: px * bubbleScale - 19 * bubbleScale
                                        y: py * bubbleScale - 19 * bubbleScale
                                        width: 38 * bubbleScale
                                        height: 38 * bubbleScale

                                        Rectangle {
                                            x: 19 * bubbleScale - 19 * bubbleScale
                                            y: 19 * bubbleScale - 19 * bubbleScale
                                            width: 38 * bubbleScale
                                            height: 38 * bubbleScale
                                            radius: 19 * bubbleScale
                                            color: Theme.day ? "#08ffffff" : "#08ffffff"
                                            border.width: 1
                                            border.color: bubbleMouse.containsMouse ? Theme.accent : "#1affffff"
                                        }

                                        Rectangle {
                                            x: dotX + 19 * bubbleScale
                                            y: dotY + 19 * bubbleScale
                                            width: Math.sqrt(dx * dx + dy * dy) * bubbleScale
                                            height: Math.max(0.8, 0.8 * bubbleScale)
                                            color: Theme.day ? "#59184e44" : "#47cbf0e9"
                                            transform: Rotation {
                                                origin.x: 0
                                                origin.y: 0
                                                angle: Math.atan2(dy, dx) * 180 / Math.PI
                                            }
                                        }

                                        Rectangle {
                                            x: dotX + 19 * bubbleScale - 2.1 * bubbleScale
                                            y: dotY + 19 * bubbleScale - 2.1 * bubbleScale
                                            width: 4.2 * bubbleScale
                                            height: 4.2 * bubbleScale
                                            radius: 2.1 * bubbleScale
                                            color: Theme.day ? "#b3123e36" : "#d1f4fff9"
                                            border.width: 0.8 * bubbleScale
                                            border.color: Theme.day ? "#b3ffffff" : "#8c071118"
                                        }

                                        Rectangle {
                                            id: bubble
                                            x: 19 * bubbleScale - 14.5 * bubbleScale
                                            y: 19 * bubbleScale - 14.5 * bubbleScale
                                            width: 29 * bubbleScale
                                            height: 29 * bubbleScale
                                            radius: 14.5 * bubbleScale
                                            color: metricColor(rawValue(modelData))
                                        }

                                        Text {
                                            x: 19 * bubbleScale - 14.5 * bubbleScale
                                            y: 19 * bubbleScale - 14.5 * bubbleScale
                                            width: 29 * bubbleScale
                                            height: 29 * bubbleScale
                                            text: shown.value
                                            color: "#f7fffd"
                                            font.family: Theme.fontDisplay
                                            font.pixelSize: valueFont
                                            font.weight: Font.DemiBold
                                            font.letterSpacing: -0.5 * bubbleScale
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                            anchors.verticalCenterOffset: hasUnit ? -2 * bubbleScale : 0
                                            style: Text.Outline
                                            styleColor: Theme.day ? "#d1ffffff" : "#d1071118"
                                        }

                                        Text {
                                            x: 19 * bubbleScale - 14.5 * bubbleScale
                                            y: 19 * bubbleScale + 7.5 * bubbleScale
                                            width: 29 * bubbleScale
                                            text: hasUnit ? bubbleUnit() : ""
                                            color: "#a6f8fffd"
                                            font.pixelSize: unitFont
                                            font.weight: Font.Medium
                                            horizontalAlignment: Text.AlignHCenter
                                            style: Text.Outline
                                            styleColor: Theme.day ? "#d1ffffff" : "#d1071118"
                                        }

                                        Text {
                                            x: 19 * bubbleScale - 38 * bubbleScale
                                            y: 19 * bubbleScale + 25 * bubbleScale
                                            width: 76 * bubbleScale
                                            text: modelData.name || ""
                                            color: Theme.day ? "#cc163e38" : "#b2def2ee"
                                            font.pixelSize: nameFont
                                            font.weight: Font.Medium
                                            horizontalAlignment: Text.AlignHCenter
                                            style: Text.Outline
                                            styleColor: Theme.day ? "#e6f4f4f9" : "#cc071118"
                                        }

                                        MouseArea {
                                            id: bubbleMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onClicked: {
                                                brise.selectCity(modelData.id);
                                                brise.setView("weather");
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                visible: view.loading
                                radius: 12
                                color: Theme.day ? "#59101818" : "#5908121a"
                                Column {
                                    anchors.centerIn: parent
                                    spacing: 10
                                    BusyIndicator {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: 20
                                        height: 20
                                        running: true
                                    }
                                    Text {
                                        text: trf("Aktuelle Werte aus {count} Städten werden geladen …", { count: total })
                                        color: Theme.text3
                                        font.pixelSize: 10
                                    }
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                visible: view.hasError
                                radius: 12
                                color: Theme.day ? "#c2e9f0ef" : "#c207121a"
                                Column {
                                    anchors.centerIn: parent
                                    width: Math.min(330, parent.width - 50)
                                    spacing: 9
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: tr("Karte läuft gerade nicht")
                                        color: Theme.text2
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: parent.width
                                        text: status
                                        color: Theme.text3
                                        font.pixelSize: 10
                                        wrapMode: Text.WordWrap
                                        horizontalAlignment: Text.AlignHCenter
                                    }
                                    Rectangle {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: retryLabel.implicitWidth + 26
                                        height: 30
                                        radius: 8
                                        color: Theme.accentSoft
                                        border.width: 1
                                        border.color: Theme.lineStrong
                                        Text {
                                            id: retryLabel
                                            anchors.centerIn: parent
                                            text: tr("Noch mal probieren")
                                            color: Theme.accent
                                            font.pixelSize: 10
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            onClicked: brise.loadGermany()
                                        }
                                    }
                                }
                            }
                        }

                        Item {
                            x: 13
                            y: mapArea.y + mapArea.height + 8
                            width: parent.width - 26
                            height: 44

                            Rectangle {
                                anchors.top: parent.top
                                width: parent.width
                                height: 1
                                color: Theme.line
                            }

                            Row {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.topMargin: 12
                                spacing: 9

                                Rectangle {
                                    width: Math.min(220, mapCard.width * 0.34)
                                    height: 5
                                    radius: 2.5
                                    opacity: 0.82
                                    gradient: Gradient {
                                        GradientStop { position: 0; color: "#5aa5d8" }
                                        GradientStop { position: 0.34; color: "#7fd8c3" }
                                        GradientStop { position: 0.63; color: "#e9d384" }
                                        GradientStop { position: 0.82; color: "#efa36b" }
                                        GradientStop { position: 1; color: "#e66e62" }
                                    }
                                }

                                Column {
                                    spacing: 1
                                    Text {
                                        text: metricShort()
                                        color: Theme.text4
                                        font.pixelSize: 9
                                        font.letterSpacing: 0.6
                                        font.capitalization: Font.AllUppercase
                                    }
                                    Text {
                                        text: legend[0] + " — " + legend[1]
                                        color: Theme.text3
                                        font.pixelSize: 10
                                        font.weight: Font.Medium
                                    }
                                }
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.topMargin: 17
                                visible: !narrow
                                text: tr("Stadt anklicken für das komplette Wetter")
                                color: Theme.text4
                                font.pixelSize: 10
                            }
                        }
                    }

                    GlassCard {
                        id: rankingCard
                        x: narrow ? 0 : layout.width - 342
                        y: narrow ? mapCard.height + 16 : 0
                        width: narrow ? layout.width : 342
                        height: narrow ? 440 : mapCard.height

                        CardHead {
                            x: 20
                            y: 16
                            width: parent.width - 40
                            kickerText: trf("Rangliste · {value}", { value: metricShort() })
                            titleText: rankingTitle()
                            pillText: trf("{count} Städte", { count: total })
                            pillTone: "muted"
                        }

                        ListView {
                            id: rankingList
                            x: 10
                            y: 75
                            width: parent.width - 20
                            height: parent.height - 75 - 40
                            clip: true
                            model: ranked
                            boundsBehavior: Flickable.StopAtBounds
                            delegate: Item {
                                width: rankingList.width
                                height: 42

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 8
                                    color: rankingMouse.containsMouse ? Theme.panelSoft : "transparent"
                                    Rectangle {
                                        anchors.top: parent.top
                                        width: parent.width
                                        height: 1
                                        color: Theme.line
                                        visible: index > 0
                                    }
                                }

                                Text {
                                    x: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 20
                                    text: String(index + 1)
                                    color: index === 0 ? Theme.warm : Theme.text4
                                    font.family: Theme.fontDisplay
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                    horizontalAlignment: Text.AlignHCenter
                                }

                                Column {
                                    x: 35
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 100
                                    Text {
                                        text: modelData.city.name || ""
                                        color: Theme.text2
                                        font.pixelSize: 10
                                        font.weight: Font.Medium
                                        elide: Text.ElideRight
                                        width: parent.width
                                    }
                                    Text {
                                        text: modelData.city.state || ""
                                        color: Theme.text4
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                        width: parent.width
                                    }
                                }

                                Column {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 53
                                    Row {
                                        anchors.right: parent.right
                                        spacing: 2
                                        Text {
                                            id: rankValue
                                            text: rankingDisplay(modelData.city).value
                                            color: Theme.text
                                            font.family: Theme.fontDisplay
                                            font.pixelSize: 14
                                            font.weight: Font.Medium
                                            font.letterSpacing: -0.4
                                        }
                                        Text {
                                            anchors.verticalCenter: rankValue.verticalCenter
                                            text: rankingDisplay(modelData.city).unit
                                            color: Theme.text3
                                            font.pixelSize: 10
                                        }
                                    }
                                    Row {
                                        anchors.right: parent.right
                                        spacing: 3
                                        WxIcon {
                                            anchors.verticalCenter: parent.verticalCenter
                                            name: modelData.city.icon || "cloudy"
                                            iconSize: 17
                                        }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: metric !== "temp" && rawValue(modelData.city, "temperature") !== null
                                                ? brise.formatTemp(rawValue(modelData.city, "temperature"))
                                                : (modelData.city.condition ? brise.conditionText(modelData.city.condition, modelData.city.icon) : tr("Keine Daten"))
                                            color: Theme.text4
                                            font.pixelSize: 10
                                            elide: Text.ElideRight
                                            width: 38
                                            horizontalAlignment: Text.AlignRight
                                        }
                                    }
                                }

                                MouseArea {
                                    id: rankingMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        brise.selectCity(modelData.city.id);
                                        brise.setView("weather");
                                    }
                                }
                            }
                        }

                        Item {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 40
                            Rectangle {
                                anchors.top: parent.top
                                width: parent.width
                                height: 1
                                color: Theme.line
                            }
                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: 16
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 6
                                UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "shield"; iconSize: 11 }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: tr("Frische Werte vom DWD")
                                    color: Theme.text4
                                    font.pixelSize: 10
                                }
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: 16
                                anchors.verticalCenter: parent.verticalCenter
                                text: loadedCount ? new Date().toTimeString().slice(0, 5) + " " : ""
                                color: Theme.text4
                                font.pixelSize: 10
                            }
                        }
                    }
                }

                Item {
                    width: parent.width
                    height: narrow ? 216 : 100

                    Flow {
                        anchors.fill: parent
                        spacing: 16
                        Repeater {
                            model: highlights
                            GlassCard {
                                width: narrow ? (view.width - 68) / 2 : (view.width - 108) / 4
                                height: 100
                                cardRadius: Theme.radiusLg

                                Row {
                                    x: 15
                                    y: 14
                                    spacing: 6
                                    UiIcon {
                                        anchors.verticalCenter: parent.verticalCenter
                                        name: modelData.icon
                                        iconSize: 12
                                        variant: "accent"
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.label
                                        color: Theme.text3
                                        font.pixelSize: 10
                                        font.weight: Font.DemiBold
                                        font.letterSpacing: 0.6
                                        font.capitalization: Font.AllUppercase
                                    }
                                }
                                Text {
                                    x: 15
                                    y: 34
                                    text: modelData.value
                                    color: Theme.text
                                    font.family: Theme.fontDisplay
                                    font.pixelSize: 20
                                    font.weight: Font.Medium
                                    font.letterSpacing: -0.8
                                }
                                Text {
                                    x: 15
                                    y: 65
                                    width: parent.width - 30
                                    text: modelData.sub
                                    color: Theme.text3
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
