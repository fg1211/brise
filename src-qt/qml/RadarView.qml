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

    readonly property var city: brise.currentCity || ({})
    readonly property var radar: brise.radarData || ({})
    readonly property var frames: radar.frames || []
    readonly property int frameCount: frames.length
    readonly property int frameIndex: Math.max(0, Math.min(brise.radarFrame, Math.max(0, frameCount - 1)))
    readonly property bool narrow: view.width < 1160
    readonly property bool noDwd: city.country && city.country !== "DE"
    readonly property string status: brise.statusText || ""
    readonly property bool ready: frameCount > 0
    readonly property bool hasError: !ready && !noDwd && status !== ""
        && status !== "DWD" && status !== "Open-Meteo"
    readonly property bool loading: !ready && !noDwd && !hasError
    readonly property real stageHeight: narrow
        ? Math.max(380, Math.min(510, view.height * 0.48))
        : Math.max(420, Math.min(555, view.height * 0.52))

    readonly property var legendRows: [
        { label: tr("leicht"), range: "< 2 mm/h", color: "#bf5fc1ff" },
        { label: tr("mäßig"), range: "2–6 mm/h", color: "#cc46dcce" },
        { label: tr("kräftig"), range: "6–10 mm/h", color: "#e6f9e264" },
        { label: tr("stark"), range: "10–25 mm/h", color: "#f2ffa84c" },
        { label: tr("extrem"), range: "> 25 mm/h", color: "#ffe854c9" }
    ]

    function trf(key, values) {
        var text = tr(key);
        for (var name in values)
            text = text.split("{" + name + "}").join(values[name]);
        return text;
    }

    function frameTime(index) {
        var value = index >= 0 && index < frameCount ? brise.shortTime(frames[index].timestamp) : "";
        return value || "–:–";
    }

    function isForecast(index) {
        if (index < 0 || index >= frameCount) return false;
        var stamp = Date.parse(frames[index].timestamp || "");
        return isFinite(stamp) && stamp > Date.now() + 60000;
    }

    function liveIndex() {
        var now = Date.now();
        var best = 0;
        var bestDistance = Infinity;
        for (var i = 0; i < frameCount; i += 1) {
            var stamp = Date.parse(frames[i].timestamp || "");
            if (!isFinite(stamp)) continue;
            var distance = Math.abs(stamp - now);
            if (distance < bestDistance) {
                bestDistance = distance;
                best = i;
            }
        }
        return best;
    }

    function base64Bytes(encoded) {
        var alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
        var bytes = [];
        var buffer = 0;
        var bits = 0;
        for (var i = 0; i < encoded.length; i += 1) {
            var value = alphabet.indexOf(encoded.charAt(i));
            if (value < 0) continue;
            buffer = ((buffer << 6) | value) & 0xffffff;
            bits += 6;
            if (bits >= 8) {
                bits -= 8;
                bytes.push((buffer >> bits) & 255);
            }
        }
        return bytes;
    }

    function centerValue(index) {
        var frame = frames[index];
        if (!frame) return 0;
        var width = Number(frame.width) || 0;
        var height = Number(frame.height) || 0;
        if (width <= 0 || height <= 0) return 0;
        var bytes = base64Bytes(String(frame.data || ""));
        var cx = Math.floor(width / 2);
        var cy = Math.floor(height / 2);
        var value = 0;
        for (var y = Math.max(0, cy - 1); y <= Math.min(height - 1, cy + 1); y += 1) {
            for (var x = Math.max(0, cx - 1); x <= Math.min(width - 1, cx + 1); x += 1)
                value = Math.max(value, bytes[y * width + x] || 0);
        }
        return value;
    }

    function computeMaxIntensity() {
        var value = 0;
        for (var i = 0; i < frameCount; i += 1)
            value = Math.max(value, centerValue(i));
        return value;
    }

    function intensityText(raw) {
        var mmh = raw * 0.12;
        if (mmh <= 0.15) return tr("trocken");
        if (mmh < 1.2) return tr("Nieselregen");
        if (mmh < 4) return tr("leichter Regen");
        if (mmh < 10) return tr("mäßiger Regen");
        if (mmh < 25) return tr("starker Regen");
        return tr("sehr starker Regen");
    }

    function barHeight(index) {
        return Math.max(2, Math.round((centerValue(index) / (maxIntensityRaw || 1)) * 100));
    }

    readonly property real maxIntensityRaw: computeMaxIntensity()

    // Approximate the DWD canvas projection (radar.js) so the city marker sits
    // over the same place as the rendered frame.
    readonly property real radarMinLon: 5.5
    readonly property real radarMinLat: 47.1
    readonly property real radarMaxLon: 15.4
    readonly property real radarMaxLat: 55.2
    readonly property real radarCosLat: Math.cos(((radarMinLat + radarMaxLat) / 2) * Math.PI / 180)
    readonly property real radarLonSpan: (radarMaxLon - radarMinLon) * radarCosLat
    readonly property real radarLatSpan: radarMaxLat - radarMinLat
    readonly property real radarScale: Math.min(
        (stageRect.width - Math.max(22, Math.min(44, stageRect.width * 0.045)) * 2) / radarLonSpan,
        (stageRect.height - Math.max(22, Math.min(44, stageRect.width * 0.045)) * 2) / radarLatSpan)
    readonly property real radarOriginX: (stageRect.width - radarLonSpan * radarScale) / 2
    readonly property real radarOriginY: (stageRect.height - radarLatSpan * radarScale) / 2

    function markerX(lon) {
        return radarOriginX + ((lon || 0) - radarMinLon) * radarCosLat * radarScale;
    }

    function markerY(lat) {
        return radarOriginY + (radarMaxLat - (lat || 0)) * radarScale;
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
                    height: narrow
                        ? mainCard.height + 16 + sideColumn.height
                        : Math.max(mainCard.height, sideColumn.height)

                    GlassCard {
                        id: mainCard
                        x: 0
                        y: 0
                        width: narrow ? layout.width : layout.width - 338
                        height: marksRow.y + marksRow.height + 12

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
                                kickerText: tr("Niederschlag") + " · " + (city.name || "")
                                titleText: tr("Regenradar")
                            }

                            Row {
                                id: toolbar
                                anchors.right: parent.right
                                anchors.top: parent.top
                                spacing: 9

                                Rectangle {
                                    width: 34
                                    height: 34
                                    radius: 10
                                    color: playMouse.containsMouse ? Theme.accentStrong : Theme.accent
                                    Text {
                                        anchors.centerIn: parent
                                        text: brise.radarPlaying ? "❚❚" : "▶"
                                        color: Theme.day ? "#ffffff" : "#06211c"
                                        font.pixelSize: 13
                                    }
                                    ToolTip.text: brise.radarPlaying ? tr("Radar pausieren") : tr("Radar abspielen")
                                    ToolTip.visible: playMouse.containsMouse
                                    ToolTip.delay: 500
                                    MouseArea {
                                        id: playMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: brise.toggleRadarPlayback()
                                    }
                                }

                                Rectangle {
                                    width: nowLabel.implicitWidth + 28
                                    height: 34
                                    radius: 9
                                    color: nowMouse.containsMouse ? Theme.panelSoft : "transparent"
                                    border.width: 1
                                    border.color: nowMouse.containsMouse ? Theme.lineStrong : Theme.line
                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 5
                                        UiIcon {
                                            anchors.verticalCenter: parent.verticalCenter
                                            name: "navigation"
                                            iconSize: 12
                                        }
                                        Text {
                                            id: nowLabel
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: tr("Jetzt")
                                            color: Theme.text2
                                            font.pixelSize: 10
                                            font.weight: Font.Medium
                                        }
                                    }
                                    MouseArea {
                                        id: nowMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: {
                                            brise.stopRadarPlayback();
                                            brise.setRadarFrame(liveIndex());
                                        }
                                    }
                                }

                                Rectangle {
                                    width: frameLabel.implicitWidth + 20
                                    height: 34
                                    radius: 9
                                    color: Theme.day ? "#0affffff" : "#060fffff"
                                    border.width: 1
                                    border.color: Theme.line
                                    Row {
                                        id: frameLabel
                                        anchors.centerIn: parent
                                        spacing: 7
                                        Text {
                                            text: trf("{time} Uhr", { time: frameTime(frameIndex) })
                                            color: Theme.text
                                            font.family: Theme.fontDisplay
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            font.letterSpacing: -0.4
                                        }
                                        Rectangle {
                                            radius: 4
                                            color: isForecast(frameIndex) ? Theme.skySoft : Theme.accentSoft
                                            width: badgeLabel.implicitWidth + 10
                                            height: 16
                                            Text {
                                                id: badgeLabel
                                                anchors.centerIn: parent
                                                text: ready ? (isForecast(frameIndex) ? tr("Prognose") : tr("Live")) : tr("Aktuell")
                                                color: isForecast(frameIndex) ? Theme.sky : Theme.accent
                                                font.pixelSize: 10
                                                font.weight: Font.DemiBold
                                                font.letterSpacing: 0.5
                                                font.capitalization: Font.AllUppercase
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            id: stageRect
                            x: 14
                            y: 82
                            width: parent.width - 28
                            height: stageHeight
                            radius: 17
                            clip: true
                            border.width: 1
                            border.color: Theme.line
                            color: Theme.day ? "#dfecec" : "#08151d"

                            Image {
                                anchors.fill: parent
                                source: brise.radarImageSource
                                fillMode: Image.PreserveAspectFit
                                smooth: false
                                asynchronous: true
                                sourceSize.width: Math.max(1, Math.ceil(width * Screen.devicePixelRatio))
                                sourceSize.height: Math.max(1, Math.ceil(height * Screen.devicePixelRatio))
                            }

                            Item {
                                id: marker
                                x: markerX(city.lon)
                                y: markerY(city.lat)
                                width: 0
                                height: 0
                                visible: ready && x >= 0 && x <= stageRect.width && y >= 0 && y <= stageRect.height
                                Rectangle {
                                    x: -6.5
                                    y: -6.5
                                    width: 13
                                    height: 13
                                    radius: 6.5
                                    color: Theme.accentSoft
                                    border.width: 1
                                    border.color: Theme.accent
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 4
                                        height: 4
                                        radius: 2
                                        color: Theme.accentStrong
                                    }
                                }
                                Rectangle {
                                    x: 12
                                    y: -8
                                    width: markerLabel.implicitWidth + 12
                                    height: 17
                                    radius: 5
                                    color: Theme.day ? "#d9ffffff" : "#d6071118"
                                    border.width: 1
                                    border.color: Theme.accentSoft
                                    Text {
                                        id: markerLabel
                                        anchors.centerIn: parent
                                        text: city.name || ""
                                        color: Theme.text
                                        font.pixelSize: 10
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }

                            Row {
                                anchors.top: parent.top
                                anchors.topMargin: 12
                                anchors.left: parent.left
                                anchors.leftMargin: 13
                                anchors.right: parent.right
                                anchors.rightMargin: 13
                                spacing: 10

                                Rectangle {
                                    width: liveChipLabel.implicitWidth + 26
                                    height: 22
                                    radius: 7
                                    color: Theme.day ? "#d2ffffff" : "#8c071118"
                                    border.width: 1
                                    border.color: Theme.day ? Theme.lineStrong : "#1fb5e0db"
                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 6
                                        Rectangle {
                                            width: 4
                                            height: 4
                                            anchors.verticalCenter: parent.verticalCenter
                                            radius: 2
                                            color: isForecast(frameIndex) ? Theme.sky : Theme.success
                                        }
                                        Text {
                                            id: liveChipLabel
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: tr("DWD-Radarverbund · 5-Minuten-Komposite")
                                            color: Theme.text2
                                            font.pixelSize: 10
                                            font.weight: Font.Medium
                                        }
                                    }
                                }

                                Rectangle {
                                    width: frameChipLabel.implicitWidth + 26
                                    height: 22
                                    radius: 7
                                    color: Theme.day ? "#d2ffffff" : "#8c071118"
                                    border.width: 1
                                    border.color: Theme.day ? Theme.lineStrong : "#1fb5e0db"
                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 6
                                        Rectangle {
                                            width: 4
                                            height: 4
                                            anchors.verticalCenter: parent.verticalCenter
                                            radius: 2
                                            color: isForecast(frameIndex) ? Theme.sky : Theme.success
                                        }
                                        Text {
                                            id: frameChipLabel
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: ready ? (isForecast(frameIndex) ? tr("Vorhersage") : tr("Messung")) + " · "
                                                + (frameIndex + 1) + "/" + frameCount : tr("lädt")
                                            color: Theme.text2
                                            font.pixelSize: 10
                                            font.weight: Font.Medium
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                anchors.right: parent.right
                                anchors.rightMargin: 13
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 12
                                visible: view.ready
                                width: inLegend.implicitWidth + 20
                                height: 58
                                radius: 9
                                color: Theme.day ? "#d2ffffff" : "#a8071118"
                                border.width: 1
                                border.color: Theme.day ? Theme.lineStrong : "#1fb5e0db"

                                Column {
                                    id: inLegend
                                    anchors.centerIn: parent
                                    spacing: 4
                                    Row {
                                        width: 132
                                        Text {
                                            id: precipLabel
                                            text: tr("Niederschlag")
                                            color: Theme.text2
                                            font.pixelSize: 10
                                            font.letterSpacing: 0.6
                                            font.capitalization: Font.AllUppercase
                                        }
                                        Item {
                                            width: Math.max(0, 132 - precipLabel.implicitWidth - precipUnit.implicitWidth)
                                            height: 1
                                        }
                                        Text {
                                            id: precipUnit
                                            text: tr("mm/h")
                                            color: Theme.text2
                                            font.pixelSize: 10
                                            font.letterSpacing: 0.6
                                        }
                                    }
                                    Rectangle {
                                        width: 132
                                        height: 5
                                        radius: 2.5
                                        gradient: Gradient {
                                            GradientStop { position: 0; color: "#5fc1ff" }
                                            GradientStop { position: 0.28; color: "#46d8c8" }
                                            GradientStop { position: 0.48; color: "#8fe98d" }
                                            GradientStop { position: 0.64; color: "#ffe566" }
                                            GradientStop { position: 0.78; color: "#ffab4f" }
                                            GradientStop { position: 0.9; color: "#ff5b58" }
                                            GradientStop { position: 1; color: "#d964e1" }
                                        }
                                    }
                                    Row {
                                        width: 132
                                        Text { id: scaleLight; text: tr("leicht"); color: Theme.text3; font.pixelSize: 10 }
                                        Item {
                                            width: Math.max(0, (132 - scaleLight.implicitWidth - scaleMedium.implicitWidth
                                                - scaleStrong.implicitWidth - scaleExtreme.implicitWidth) / 3)
                                            height: 1
                                        }
                                        Text { id: scaleMedium; text: tr("mäßig"); color: Theme.text3; font.pixelSize: 10 }
                                        Item {
                                            width: Math.max(0, (132 - scaleLight.implicitWidth - scaleMedium.implicitWidth
                                                - scaleStrong.implicitWidth - scaleExtreme.implicitWidth) / 3)
                                            height: 1
                                        }
                                        Text { id: scaleStrong; text: tr("stark"); color: Theme.text3; font.pixelSize: 10 }
                                        Item {
                                            width: Math.max(0, (132 - scaleLight.implicitWidth - scaleMedium.implicitWidth
                                                - scaleStrong.implicitWidth - scaleExtreme.implicitWidth) / 3)
                                            height: 1
                                        }
                                        Text { id: scaleExtreme; text: tr("extrem"); color: Theme.text3; font.pixelSize: 10 }
                                    }
                                }
                            }

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 14
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 13
                                text: tr("DWD Radarverbund · via Bright Sky") + (brise.radarStale ? " · " + tr("Offline-Daten") : "")
                                visible: !view.noDwd
                                color: Theme.text3
                                font.pixelSize: 10
                                font.letterSpacing: 0.2
                            }

                            Rectangle {
                                anchors.fill: parent
                                visible: view.loading
                                color: Theme.day ? "#85081218" : "#8507121a"
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 11
                                    BusyIndicator {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 22
                                        height: 22
                                        running: true
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: tr("Radarkomposite werden geladen …")
                                        color: Theme.day ? Theme.text2 : "#bfdeefef"
                                        font.pixelSize: 11
                                    }
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                visible: view.noDwd || view.hasError
                                color: Theme.day ? "#c2e9f0ef" : "#c207121a"
                                Column {
                                    anchors.centerIn: parent
                                    width: Math.min(360, parent.width - 60)
                                    spacing: 9
                                    UiIcon {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        name: "warning"
                                        iconSize: 24
                                        variant: "alert"
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: view.noDwd ? tr("Radar nur für Deutschland") : tr("Radar ist gerade nicht erreichbar")
                                        color: Theme.text
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        horizontalAlignment: Text.AlignHCenter
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: parent.width
                                        text: view.noDwd ? tr("Der Regenradar kommt vom DWD und ist nur für Orte in Deutschland verfügbar.") : status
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
                                            font.weight: Font.Medium
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            onClicked: brise.loadRadar()
                                        }
                                    }
                                }
                            }
                        }

                        Item {
                            id: scrubber
                            x: 20
                            y: stageRect.y + stageRect.height + 6
                            width: parent.width - 40
                            height: 20
                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: frameTime(0)
                                color: Theme.text3
                                font.pixelSize: 10
                            }
                            Slider {
                                id: timeline
                                anchors.left: parent.left
                                anchors.leftMargin: 51
                                anchors.right: parent.right
                                anchors.rightMargin: 51
                                anchors.verticalCenter: parent.verticalCenter
                                height: 20
                                from: 0
                                to: Math.max(0, frameCount - 1)
                                stepSize: 1
                                value: frameIndex
                                enabled: frameCount > 1
                                onMoved: brise.setRadarFrame(Math.round(timeline.value))
                                background: Item {
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width
                                        height: 4
                                        radius: 2
                                        color: Theme.day ? "#33176058" : "#3317e6b4"
                                    }
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width * (frameCount > 1 ? timeline.value / (frameCount - 1) : 1)
                                        height: 4
                                        radius: 2
                                        color: Theme.accent
                                    }
                                }
                                handle: Rectangle {
                                    x: timeline.leftPadding + timeline.visualPosition * (timeline.availableWidth - width)
                                    y: (timeline.height - height) / 2
                                    width: 13
                                    height: 13
                                    radius: 6.5
                                    color: Theme.accentStrong
                                    border.width: 2
                                    border.color: Theme.day ? "#f8fcfb" : "#0a1822"
                                }
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: frameCount ? frameTime(frameCount - 1) : tr("+90 Min.")
                                color: Theme.text3
                                font.pixelSize: 10
                            }
                        }

                        Row {
                            id: marksRow
                            x: 20
                            y: scrubber.y + 26
                            width: parent.width - 40
                            height: 18
                            Text { width: parent.width / 3; text: tr("Beobachtung"); color: Theme.text4; font.pixelSize: 10 }
                            Text { width: parent.width / 3; text: tr("Jetzt"); color: Theme.text4; font.pixelSize: 10; horizontalAlignment: Text.AlignHCenter }
                            Text { width: parent.width / 3; text: tr("Prognose"); color: Theme.text4; font.pixelSize: 10; horizontalAlignment: Text.AlignRight }
                        }
                    }

                    Column {
                        id: sideColumn
                        x: narrow ? 0 : layout.width - 322
                        y: narrow ? mainCard.height + 16 : 0
                        width: narrow ? layout.width : 322
                        spacing: 16

                        GlassCard {
                            width: parent.width
                            height: 224
                            cardRadius: Theme.radiusLg
                            visible: !view.noDwd

                            Rectangle {
                                x: 17
                                y: 17
                                width: 37
                                height: 37
                                radius: 11
                                color: Theme.skySoft
                                UiIcon {
                                    anchors.centerIn: parent
                                    name: ready ? "sun" : "radar"
                                    iconSize: 18
                                    variant: "accent"
                                }
                            }
                            Text {
                                x: 17
                                y: 64
                                text: trf("Über {city}", { city: city.name || "" })
                                color: Theme.text3
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                                font.letterSpacing: 1
                                font.capitalization: Font.AllUppercase
                            }
                            Text {
                                x: 17
                                y: 78
                                width: parent.width - 34
                                text: ready ? tr("Trocken in Sicht") : tr("Radar wird ausgewertet …")
                                color: Theme.text
                                font.family: Theme.fontDisplay
                                font.pixelSize: 17
                                font.weight: Font.Medium
                                font.letterSpacing: -0.5
                            }
                            Text {
                                x: 17
                                y: 103
                                width: parent.width - 34
                                text: ready
                                    ? tr("Die Radardaten zeigen für die nächsten 90 Minuten keinen Regen über deinem Ort.")
                                    : tr("Die 5-Minuten-Komposite des DWD werden geladen.")
                                color: Theme.text3
                                font.pixelSize: 10
                                lineHeight: 1.58
                                wrapMode: Text.WordWrap
                            }
                            Item {
                                x: 17
                                y: 157
                                width: parent.width - 34
                                height: 52
                                Row {
                                    anchors.fill: parent
                                    spacing: 3
                                    Repeater {
                                        model: frameCount
                                        Rectangle {
                                            width: (parent.width - (frameCount - 1) * 3) / Math.max(1, frameCount)
                                            height: Math.max(2, (barHeight(index) / 100) * 52)
                                            anchors.bottom: parent.bottom
                                            radius: 1
                                            color: centerValue(index) >= 6
                                                ? (index > frameIndex ? Theme.accent : Theme.sky)
                                                : (index === frameIndex ? Theme.accent : (index > frameIndex ? Theme.sky : Theme.accentSoft))
                                        }
                                    }
                                }
                            }
                            Row {
                                x: 17
                                y: 211
                                width: parent.width - 34
                                Text { width: parent.width / 3; text: frameTime(0); color: Theme.text4; font.pixelSize: 10 }
                                Text { width: parent.width / 3; text: tr("Jetzt"); color: Theme.text4; font.pixelSize: 10; horizontalAlignment: Text.AlignHCenter }
                                Text { width: parent.width / 3; text: frameCount ? frameTime(frameCount - 1) : tr("+90 Min."); color: Theme.text4; font.pixelSize: 10; horizontalAlignment: Text.AlignRight }
                            }
                        }

                        GlassCard {
                            width: parent.width
                            height: 138
                            cardRadius: Theme.radiusLg
                            visible: view.ready
                            Text {
                                x: 17
                                y: 15
                                text: tr("Was die Farben bedeuten")
                                color: Theme.text
                                font.family: Theme.fontDisplay
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                font.letterSpacing: -0.3
                            }
                            Column {
                                x: 17
                                y: 41
                                spacing: 1
                                Repeater {
                                    model: legendRows
                                    Row {
                                        width: sideColumn.width - 34
                                        height: 17
                                        spacing: 7
                                        Rectangle {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 18
                                            height: 5
                                            radius: 2.5
                                            color: modelData.color
                                        }
                                        Text {
                                            id: legendLabel
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.label
                                            color: Theme.text3
                                            font.pixelSize: 10
                                        }
                                        Item {
                                            width: Math.max(0, parent.width - 14 - 18
                                                - legendLabel.implicitWidth - legendRange.implicitWidth)
                                            height: 1
                                        }
                                        Text {
                                            id: legendRange
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.range
                                            color: Theme.text4
                                            font.pixelSize: 10
                                        }
                                    }
                                }
                            }
                        }

                        GlassCard {
                            width: parent.width
                            height: 158
                            cardRadius: Theme.radiusLg
                            visible: !view.noDwd
                            Row {
                                x: 16
                                y: 14
                                spacing: 8
                                Rectangle {
                                    width: sourceMark.implicitWidth + 10
                                    height: 18
                                    radius: 4
                                    border.width: 1
                                    border.color: Theme.lineStrong
                                    Text {
                                        id: sourceMark
                                        anchors.centerIn: parent
                                        text: "DWD"
                                        color: Theme.accent
                                        font.family: Theme.fontDisplay
                                        font.pixelSize: 10
                                        font.weight: Font.DemiBold
                                        font.letterSpacing: 1
                                    }
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: tr("Amtliches Radar")
                                    color: Theme.text3
                                    font.pixelSize: 10
                                }
                            }
                            Text {
                                x: 16
                                y: 39
                                width: parent.width - 32
                                text: tr("Radarverbund des Deutschen Wetterdienstes, alle fünf Minuten neu. Vergangene Messungen und 90-Minuten-Prognose in einer Ansicht.")
                                color: Theme.text3
                                font.pixelSize: 10
                                lineHeight: 1.55
                                wrapMode: Text.WordWrap
                            }
                            Row {
                                x: 16
                                y: 105
                                width: parent.width - 32
                                spacing: 12
                                Column {
                                    Text { text: tr("Radius"); color: Theme.text4; font.pixelSize: 10; font.letterSpacing: 0.8; font.capitalization: Font.AllUppercase }
                                    Text { text: Math.round((radar.distance || 120000) / 1000) + " km"; color: Theme.text2; font.pixelSize: 10 }
                                }
                                Column {
                                    Text { text: tr("Radarbilder"); color: Theme.text4; font.pixelSize: 10; font.letterSpacing: 0.8; font.capitalization: Font.AllUppercase }
                                    Text { text: frameCount ? frameCount : "–"; color: Theme.text2; font.pixelSize: 10 }
                                }
                                Column {
                                    Text { text: ready ? tr("Max. Intensität") : tr("Aktualisierung"); color: Theme.text4; font.pixelSize: 10; font.letterSpacing: 0.8; font.capitalization: Font.AllUppercase }
                                    Text { text: ready ? intensityText(maxIntensityRaw) : tr("5 Min."); color: Theme.text2; font.pixelSize: 10 }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
