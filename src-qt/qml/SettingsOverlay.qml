import QtQuick

Item {
    id: overlay
    property bool opened: false
    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
    visible: opened
    focus: opened

    property var regionRows: []
    property var unitRows: []
    property var refreshRows: []
    property var performanceRows: []
    property var themeOptions: []
    property var accentOptions: []
    property var providerOptions: []
    property var cityRows: []
    property bool chooserOpen: false
    property string chooserTitle: ""
    property var chooserOptions: []
    property var chooserValue: ""
    property var chooserCallback: null

    function opt(value, label) {
        return { value: value, label: label }
    }

    function makeCountryOptions() {
        var names = {
            DE: brise.tr("Deutschland"), AT: brise.tr("Österreich"), CH: brise.tr("Schweiz"),
            NL: brise.tr("Niederlande"), BE: brise.tr("Belgien"), LU: brise.tr("Luxemburg"),
            FR: brise.tr("Frankreich"), IT: brise.tr("Italien"), ES: brise.tr("Spanien"),
            PT: brise.tr("Portugal"), GB: brise.tr("Vereinigtes Königreich"), IE: brise.tr("Irland"),
            DK: brise.tr("Dänemark"), SE: brise.tr("Schweden"), NO: brise.tr("Norwegen"),
            FI: brise.tr("Finnland"), IS: brise.tr("Island"), PL: brise.tr("Polen"),
            CZ: brise.tr("Tschechien"), SK: brise.tr("Slowakei"), HU: brise.tr("Ungarn"),
            RO: brise.tr("Rumänien"), BG: brise.tr("Bulgarien"), GR: brise.tr("Griechenland"),
            HR: brise.tr("Kroatien"), SI: brise.tr("Slowenien"), EE: brise.tr("Estland"),
            LV: brise.tr("Lettland"), LT: brise.tr("Litauen"), UA: brise.tr("Ukraine"),
            TR: brise.tr("Türkei"), US: brise.tr("Vereinigte Staaten"), CA: brise.tr("Kanada"),
            MX: brise.tr("Mexiko"), BR: brise.tr("Brasilien"), AU: brise.tr("Australien"),
            NZ: brise.tr("Neuseeland"), JP: brise.tr("Japan"), CN: brise.tr("China"),
            IN: brise.tr("Indien"), ZA: brise.tr("Südafrika")
        }
        var list = [opt("ALL", brise.tr("Weltweit"))]
        for (var code in names)
            list.push(opt(code, names[code]))
        list.sort(function(a, b) {
            if (a.value === "ALL") return -1
            if (b.value === "ALL") return 1
            return String(a.label).localeCompare(String(b.label))
        })
        var current = String(brise.settingsMap.country || "DE")
        var found = false
        for (var i = 0; i < list.length; i++) {
            if (list[i].value === current)
                found = true
        }
        if (!found)
            list.push(opt(current, current))
        return list
    }

    function labelFor(options, value) {
        if (!options)
            return String(value === undefined || value === null ? "" : value)
        for (var i = 0; i < options.length; i++) {
            if (String(options[i].value) === String(value))
                return options[i].label
        }
        return String(value === undefined || value === null ? "" : value)
    }

    function providerFor(cityId) {
        var overrides = brise.settingsMap.city_providers || {}
        var fallback = brise.settingsMap.country === "DE" ? (brise.settingsMap.provider || "dwd") : "open-meteo"
        return overrides[cityId] || fallback
    }

    function rebuildCities() {
        var rows = []
        var seen = {}
        var all = brise.allCities || []
        var favorites = brise.favoriteIds || []

        function add(city) {
            if (!city || !city.id || seen[city.id])
                return
            seen[city.id] = true
            rows.push({
                cityId: city.id,
                label: city.name || city.id,
                hint: city.state || "",
                options: providerOptions,
                value: providerFor(city.id)
            })
        }

        for (var i = 0; i < favorites.length; i++) {
            var match = null
            for (var j = 0; j < all.length; j++) {
                if (all[j].id === favorites[i]) {
                    match = all[j]
                    break
                }
            }
            add(match || { id: favorites[i], name: favorites[i] })
        }
        add(brise.currentCity)
        cityRows = rows
    }

    function rebuild() {
        providerOptions = [
            opt("dwd", brise.tr("Deutscher Wetterdienst (DWD)")),
            opt("open-meteo", brise.tr("Open-Meteo"))
        ]
        regionRows = [
            {
                key: "country", label: brise.tr("Land"), options: makeCountryOptions(),
                value: String(brise.settingsMap.country || "DE"),
                hint: brise.tr("Die Ortsuche ist weltweit. Dieses Land bestimmt die Wetterquelle (DWD nur für Deutschland) und die Deutschlandkarte.")
            },
            {
                key: "language", label: brise.tr("Sprache"), value: brise.settingsMap.language || "de",
                options: [
                    opt("de", brise.tr("Deutsch")), opt("en", brise.tr("Englisch")),
                    opt("nl", brise.tr("Niederländisch"))
                ],
                hint: brise.tr("Die Sprache der Oberfläche – unabhängig vom Land.")
            },
            {
                key: "provider", label: brise.tr("Wetterquelle"),
                value: brise.settingsMap.provider || "dwd", options: providerOptions,
                disabled: brise.settingsMap.country !== "DE",
                hint: brise.tr("Für Deutschland kannst du zwischen DWD und Open-Meteo wählen. Andere Länder nutzen Open-Meteo.")
            }
        ]
        unitRows = [
            {
                key: "temp_unit", label: brise.tr("Temperatur"), value: brise.settingsMap.temp_unit || "c",
                options: [opt("c", brise.tr("Celsius (°C)")), opt("f", brise.tr("Fahrenheit (°F)"))],
                hint: brise.tr("Gilt für alle Anzeigen und Diagramme.")
            },
            {
                key: "wind_unit", label: brise.tr("Windgeschwindigkeit"), value: brise.settingsMap.wind_unit || "kmh",
                options: [
                    opt("kmh", brise.tr("Kilometer pro Stunde")), opt("ms", brise.tr("Meter pro Sekunde")),
                    opt("mph", brise.tr("Meilen pro Stunde"))
                ],
                hint: brise.tr("Böen und Wind werden passend umgerechnet.")
            },
            {
                key: "precip_unit", label: brise.tr("Niederschlagsmenge"), value: brise.settingsMap.precip_unit || "mm",
                options: [opt("mm", brise.tr("Millimeter")), opt("in", brise.tr("Zoll"))],
                hint: brise.tr("Millimeter oder Zoll in Details und Diagrammen.")
            }
        ]
        refreshRows = [
            {
                key: "refresh_minutes", label: brise.tr("Automatisch aktualisieren"),
                value: brise.settingsMap.refresh_minutes,
                options: [
                    opt(5, brise.tr("Alle 5 Minuten")), opt(10, brise.tr("Alle 10 Minuten")),
                    opt(15, brise.tr("Alle 15 Minuten")), opt(30, brise.tr("Alle 30 Minuten")),
                    opt(0, brise.tr("Nur manuell"))
                ],
                hint: brise.tr("Brise holt neue Messwerte, ohne dass du etwas tun musst.")
            }
        ]
        performanceRows = [
            {
                key: "animations", label: brise.tr("Animationen"),
                value: !!brise.settingsMap.animations,
                hint: brise.tr("Sanfte Animationen. Du kannst sie jederzeit ausmachen.")
            },
            {
                key: "acceleration", label: brise.tr("Hardwarebeschleunigung"),
                value: !!brise.settingsMap.acceleration,
                hint: brise.tr("Grafikkarte nutzen, wenn verfügbar. Auf NVIDIA/Wayland wählt Brise automatisch den 180-Hz-Pfad.")
            },
            {
                key: "vsync", label: brise.tr("VSync"), value: !!brise.settingsMap.vsync,
                hint: brise.tr("Darstellung im Monitor-Takt bis 180 Hz. Aus aktiviert ein sparsames 60-fps-Limit – für flüssiges Scrollen eingeschaltet lassen.")
            }
        ]
        themeOptions = [
            opt("system", brise.tr("System folgen")), opt("night", brise.tr("Mitternacht")),
            opt("day", brise.tr("Tageslicht")), opt("dusk", brise.tr("Abendrot")),
            opt("ocean", brise.tr("Ozean")), opt("forest", brise.tr("Nordwald"))
        ]
        accentOptions = [
            opt("mint", brise.tr("Minze")), opt("sky", brise.tr("Himmelblau")),
            opt("violet", brise.tr("Violett")), opt("amber", brise.tr("Bernstein")),
            opt("coral", brise.tr("Koralle")), opt("slate", brise.tr("Schiefer"))
        ]
        rebuildCities()
    }

    function swatchColor(id) {
        switch (id) {
        case "system": return Theme.accent
        case "night": return Theme.bgDeep
        case "day": return Theme.warm
        case "dusk": return Theme.warm
        case "ocean": return Theme.sky
        case "forest": return Theme.success
        case "mint": return Theme.day ? "#0d9f86" : "#7deed3"
        case "sky": return Theme.day ? "#2478bb" : "#74c0ff"
        case "violet": return Theme.day ? "#7558be" : "#c0aaff"
        case "amber": return Theme.day ? "#a16a12" : "#ffc46b"
        case "coral": return Theme.day ? "#bd5344" : "#ff9c8c"
        case "slate": return Theme.day ? "#4d6472" : "#b8c7d1"
        default: return Theme.accent
        }
    }

    function showChooser(title, options, value, callback) {
        chooserTitle = title
        chooserOptions = options
        chooserValue = value
        chooserCallback = callback
        chooserOpen = true
    }

    function choose(value) {
        if (chooserCallback)
            chooserCallback(value)
        chooserOpen = false
    }

    function open() {
        brise.closeOverlay()
        chooserOpen = false
        rebuild()
        opened = true
    }

    function close() {
        if (!opened)
            return
        chooserOpen = false
        opened = false
    }

    Component.onCompleted: rebuild()

    Connections {
        target: brise
        function onOverlayClosed() { close() }
    }

    Connections {
        target: brise
        function onSettingsChanged() { rebuild() }
    }

    Component {
        id: selectRowComponent
        Item {
            id: row
            property var rowModel: ({ label: "", hint: "", options: [], value: "" })
            implicitHeight: Math.max(54, copyColumn.implicitHeight + 18)

            Column {
                id: copyColumn
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(120, row.width - 232)
                spacing: 3
                Text {
                    text: rowModel.label
                    color: Theme.text
                    font.family: Theme.fontBody
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                    width: parent.width
                }
                Text {
                    text: rowModel.hint || ""
                    color: Theme.text3
                    font.pixelSize: 10
                    lineHeight: 1.4
                    wrapMode: Text.WordWrap
                    width: parent.width
                    visible: text !== ""
                }
            }

            Rectangle {
                id: picker
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 200
                height: 32
                radius: 9
                opacity: rowModel.disabled ? 0.45 : 1
                color: Theme.day ? "#a6ffffff" : "#08ffffff"
                border.width: 1
                border.color: Theme.line
                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    anchors.rightMargin: 28
                    anchors.verticalCenter: parent.verticalCenter
                    text: overlay.labelFor(rowModel.options, rowModel.value)
                    color: Theme.text2
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
                UiIcon {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    name: "chevronRight"
                    iconSize: 12
                    rotation: 90
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: !rowModel.disabled
                    onClicked: {
                        overlay.showChooser(rowModel.label, rowModel.options, rowModel.value, function(value) {
                            if (rowModel.cityId)
                                brise.setSetting("city_provider", rowModel.cityId + ":" + value)
                            else
                                brise.setSetting(rowModel.key, value)
                        })
                    }
                }
            }
        }
    }

    Component {
        id: toggleRowComponent
        Item {
            id: row
            property var rowModel: ({ label: "", hint: "", options: [], value: "" })
            implicitHeight: Math.max(50, copyColumn.implicitHeight + 18)

            Column {
                id: copyColumn
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(120, row.width - 70)
                spacing: 3
                Text {
                    text: rowModel.label
                    color: Theme.text
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                    width: parent.width
                }
                Text {
                    text: rowModel.hint || ""
                    color: Theme.text3
                    font.pixelSize: 10
                    lineHeight: 1.4
                    wrapMode: Text.WordWrap
                    width: parent.width
                }
            }

            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 38
                height: 22
                radius: 11
                color: rowModel.value ? Theme.accentSoft : Theme.panelSoft
                border.width: 1
                border.color: rowModel.value ? Theme.accent : Theme.line
                Rectangle {
                    x: rowModel.value ? 20 : 3
                    y: 3
                    width: 14
                    height: 14
                    radius: 7
                    color: rowModel.value ? Theme.accent : Theme.text3
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: brise.setSetting(rowModel.key, !rowModel.value)
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: {
            if (chooserOpen)
                chooserOpen = false
            else
                brise.closeOverlay()
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.day ? "#521c3030" : "#a803080c"
    }

    Rectangle {
        anchors.fill: parent
        opacity: 0.5
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.day ? "#20ffffff" : "#201a2d38" }
            GradientStop { position: 0.5; color: Theme.day ? "#05ffffff" : "#05070f17" }
            GradientStop { position: 1; color: Theme.day ? "#1824382e" : "#55030a10" }
        }
    }

    Rectangle {
        width: Math.max(420, Math.min(620, overlay.width - 56))
        height: Math.max(460, Math.min(820, overlay.height * 0.84))
        radius: 25
        color: Theme.day ? "#3307160d" : "#cc000000"
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 12
        z: 1
    }

    GlassCard {
        id: dialog
        width: Math.max(420, Math.min(620, overlay.width - 56))
        height: Math.max(460, Math.min(820, overlay.height * 0.84))
        anchors.centerIn: parent
        cardRadius: 24
        clip: true
        z: 2

        gradient: Gradient {
            GradientStop { position: 0; color: Theme.day ? "#faffff" : "#162836" }
            GradientStop { position: 1; color: Theme.day ? "#f4fbfa" : "#0a151f" }
        }

        Column {
            anchors.fill: parent

            Rectangle {
                width: parent.width
                height: 94
                color: "transparent"
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: Theme.line
                }
                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 22
                    anchors.top: parent.top
                    anchors.topMargin: 21
                    anchors.right: parent.right
                    anchors.rightMargin: 62
                    spacing: 5
                    Text {
                        text: brise.tr("Brise · Persönlich")
                        color: Theme.accent
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.4
                    }
                    Text {
                        text: brise.tr("Einstellungen")
                        color: Theme.text
                        font.family: Theme.fontDisplay
                        font.pixelSize: 21
                        font.weight: Font.Medium
                    }
                    Text {
                        text: brise.tr("Hier stellst du Brise so ein, wie es für dich am besten passt.")
                        color: Theme.text3
                        font.pixelSize: 11
                    }
                }
                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    anchors.top: parent.top
                    anchors.topMargin: 20
                    width: 30
                    height: 30
                    radius: 8
                    color: closeArea.containsMouse ? Theme.panelSoft : "transparent"
                    border.width: closeArea.containsMouse ? 1 : 0
                    border.color: Theme.line
                    UiIcon {
                        anchors.centerIn: parent
                        name: "close"
                        iconSize: 15
                    }
                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: brise.closeOverlay()
                    }
                }
            }

            Flickable {
                id: body
                width: parent.width
                height: parent.height - 94 - 88
                clip: true
                contentWidth: width
                contentHeight: sections.y + sections.implicitHeight + 20
                Column {
                    id: sections
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.topMargin: 18

                    Text {
                        width: body.width
                        text: brise.tr("Region & Sprache")
                        color: Theme.text3
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.3
                    }
                    Item { width: body.width; height: 8 }
                    Repeater {
                        model: overlay.regionRows
                        Loader {
                            sourceComponent: selectRowComponent
                            width: body.width
                            height: item ? item.implicitHeight : 54
                            property var rowModel: modelData
                        }
                    }

                    Rectangle {
                        width: body.width
                        height: 17
                        color: "transparent"
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 1
                            color: Theme.line
                        }
                    }
                    Text {
                        width: body.width
                        text: brise.tr("Darstellung")
                        color: Theme.text3
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.3
                    }
                    Item { width: body.width; height: 8 }
                    Text {
                        width: body.width
                        text: brise.tr("Farbwelt")
                        color: Theme.text
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    Text {
                        width: body.width
                        text: brise.tr("Dunkel, hell, warm oder kühl – such einfach aus, was sich gut anfühlt.")
                        color: Theme.text3
                        font.pixelSize: 10
                    }
                    Item { width: body.width; height: 8 }
                    Flow {
                        width: body.width
                        spacing: 7
                        Repeater {
                            model: overlay.themeOptions
                            delegate: Rectangle {
                                property bool active: brise.settingsMap.theme === modelData.value
                                width: chipText.implicitWidth + 30
                                height: 30
                                radius: 9
                                color: active ? Theme.accentSoft : Theme.panelSoft
                                border.width: active ? 1 : 0
                                border.color: Theme.accent
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 7
                                    Rectangle {
                                        width: 8
                                        height: 8
                                        radius: 4
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: overlay.swatchColor(modelData.value)
                                    }
                                    Text {
                                        id: chipText
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.label
                                        color: active ? Theme.text : Theme.text2
                                        font.pixelSize: 11
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: brise.setSetting("theme", modelData.value)
                                }
                            }
                        }
                    }
                    Item { width: body.width; height: 10 }
                    Text {
                        width: body.width
                        text: brise.tr("Akzentfarbe")
                        color: Theme.text
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    Text {
                        width: body.width
                        text: brise.tr("Ein bisschen Farbe für Highlights und Diagramme.")
                        color: Theme.text3
                        font.pixelSize: 10
                    }
                    Item { width: body.width; height: 8 }
                    Flow {
                        width: body.width
                        spacing: 7
                        Repeater {
                            model: overlay.accentOptions
                            delegate: Rectangle {
                                property bool active: brise.settingsMap.accent === modelData.value
                                width: chipText.implicitWidth + 30
                                height: 30
                                radius: 9
                                color: active ? Theme.accentSoft : Theme.panelSoft
                                border.width: active ? 1 : 0
                                border.color: Theme.accent
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 7
                                    Rectangle {
                                        width: 10
                                        height: 10
                                        radius: 5
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: overlay.swatchColor(modelData.value)
                                        border.width: 1
                                        border.color: Theme.line
                                    }
                                    Text {
                                        id: chipText
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.label
                                        color: active ? Theme.text : Theme.text2
                                        font.pixelSize: 11
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: brise.setSetting("accent", modelData.value)
                                }
                            }
                        }
                    }
                    Item { width: body.width; height: 10 }

                    Rectangle {
                        width: body.width
                        height: 17
                        color: "transparent"
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 1
                            color: Theme.line
                        }
                    }
                    Text {
                        width: body.width
                        text: brise.tr("Einheiten")
                        color: Theme.text3
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.3
                    }
                    Item { width: body.width; height: 8 }
                    Repeater {
                        model: overlay.unitRows
                        Loader {
                            sourceComponent: selectRowComponent
                            width: body.width
                            height: item ? item.implicitHeight : 54
                            property var rowModel: modelData
                        }
                    }

                    Rectangle {
                        width: body.width
                        height: 17
                        color: "transparent"
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 1
                            color: Theme.line
                        }
                    }
                    Text {
                        width: body.width
                        text: brise.tr("Aktualisierung")
                        color: Theme.text3
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.3
                    }
                    Item { width: body.width; height: 8 }
                    Repeater {
                        model: overlay.refreshRows
                        Loader {
                            sourceComponent: selectRowComponent
                            width: body.width
                            height: item ? item.implicitHeight : 54
                            property var rowModel: modelData
                        }
                    }

                    Rectangle {
                        width: body.width
                        height: 17
                        color: "transparent"
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 1
                            color: Theme.line
                        }
                    }
                    Text {
                        width: body.width
                        text: brise.tr("Grafik")
                        color: Theme.text3
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.3
                    }
                    Item { width: body.width; height: 8 }
                    Repeater {
                        model: overlay.performanceRows
                        Loader {
                            sourceComponent: toggleRowComponent
                            width: body.width
                            height: item ? item.implicitHeight : 50
                            property var rowModel: modelData
                        }
                    }
                    Item { width: body.width; height: 6 }
                    Rectangle {
                        width: body.width
                        height: 32
                        radius: 10
                        color: Theme.panelSoft
                        border.width: 1
                        border.color: Theme.line
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: brise.tr("Grafikänderungen werden sofort übernommen. Für die volle Wirkung starte Brise neu.")
                            color: Theme.text3
                            font.pixelSize: 10
                            wrapMode: Text.WordWrap
                        }
                    }

                    Rectangle {
                        width: body.width
                        height: 17
                        color: "transparent"
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 1
                            color: Theme.line
                        }
                    }
                    Text {
                        width: body.width
                        text: brise.tr("Wetterquelle")
                        color: Theme.text3
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.3
                    }
                    Text {
                        width: body.width
                        text: brise.tr("Für Deutschland kannst du zwischen DWD und Open-Meteo wählen. Andere Länder nutzen Open-Meteo.")
                        color: Theme.text3
                        font.pixelSize: 10
                    }
                    Item { width: body.width; height: 6 }
                    Repeater {
                        model: overlay.cityRows
                        Loader {
                            sourceComponent: selectRowComponent
                            width: body.width
                            height: item ? item.implicitHeight : 54
                            property var rowModel: modelData
                        }
                    }
                    Item { width: body.width; height: 6 }
                    Rectangle {
                        width: body.width
                        height: 54
                        radius: 10
                        color: Theme.panelSoft
                        border.width: 1
                        border.color: Theme.line
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: brise.tr("Mit der Ortsuche lässt sich jeder Ort weltweit hinzufügen. Die Suche nutzt Open-Meteo Geocoding mit Daten von GeoNames; Wetter und Warnungen kommen je nach Ort von DWD oder Open-Meteo.")
                            color: Theme.text3
                            font.pixelSize: 10
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 88
                color: Theme.day ? "#080e3b2e" : "#08000000"
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    height: 1
                    color: Theme.line
                }
                Item {
                    anchors.left: parent.left
                    anchors.leftMargin: 22
                    anchors.right: parent.right
                    anchors.rightMargin: 22
                    anchors.top: parent.top
                    anchors.topMargin: 12
                    height: 32
                    Rectangle {
                        id: resetButton
                        anchors.left: parent.left
                        width: resetText.implicitWidth + 32
                        height: 32
                        radius: 9
                        color: Theme.panelSoft
                        border.width: 1
                        border.color: Theme.line
                        Row {
                            anchors.centerIn: parent
                            spacing: 7
                            UiIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: "refresh"
                                iconSize: 13
                            }
                            Text {
                                id: resetText
                                anchors.verticalCenter: parent.verticalCenter
                                text: brise.tr("Standardeinstellungen laden")
                                color: Theme.text2
                                font.pixelSize: 11
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: brise.resetSettings()
                        }
                    }
                    Rectangle {
                        anchors.right: parent.right
                        width: doneText.implicitWidth + 32
                        height: 32
                        radius: 9
                        color: Theme.accent
                        Text {
                            id: doneText
                            anchors.centerIn: parent
                            text: brise.tr("Fertig")
                            color: Theme.day ? "#08201c" : "#081b1a"
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: brise.closeOverlay()
                        }
                    }
                }
                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 22
                    anchors.right: parent.right
                    anchors.rightMargin: 22
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 12
                    spacing: 12
                    Text {
                        width: parent.width - versionText.implicitWidth - 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: brise.tr("Brise nutzt kostenlose, offene Wetterdaten von DWD und Open-Meteo. Es werden keine Konten, API-Schlüssel oder Tracking-Dienste benötigt.")
                        color: Theme.text3
                        font.pixelSize: 9
                        elide: Text.ElideRight
                    }
                    Text {
                        id: versionText
                        anchors.verticalCenter: parent.verticalCenter
                        text: brise.tr("Brise") + " " + brise.appVersion
                        color: Theme.text3
                        font.pixelSize: 9
                    }
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.day ? "#3303080c" : "#7703080c"
            visible: chooserOpen
            z: 10
            MouseArea {
                anchors.fill: parent
                onClicked: chooserOpen = false
            }
        }

        Rectangle {
            id: chooserBox
            anchors.centerIn: parent
            width: Math.min(360, dialog.width - 60)
            height: Math.min(chooserList.contentHeight + 74, dialog.height - 70)
            radius: 16
            visible: chooserOpen
            z: 11
            color: Theme.day ? "#f7fcfb" : "#132435"
            border.width: 1
            border.color: Theme.lineStrong
            Column {
                anchors.fill: parent
                Text {
                    width: parent.width
                    height: 42
                    leftPadding: 16
                    rightPadding: 16
                    verticalAlignment: Text.AlignVCenter
                    text: chooserTitle
                    color: Theme.text
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                ListView {
                    id: chooserList
                    width: parent.width
                    height: parent.height - 42
                    clip: true
                    model: chooserOptions
                    delegate: Rectangle {
                        width: chooserList.width
                        height: 38
                        color: chooserArea.containsMouse || String(modelData.value) === String(chooserValue)
                            ? Theme.accentSoft : "transparent"
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 16
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: Theme.text2
                            font.pixelSize: 11
                        }
                        Rectangle {
                            anchors.right: parent.right
                            anchors.rightMargin: 16
                            anchors.verticalCenter: parent.verticalCenter
                            width: 7
                            height: 7
                            radius: 4
                            color: Theme.accent
                            visible: String(modelData.value) === String(chooserValue)
                        }
                        MouseArea {
                            id: chooserArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: overlay.choose(modelData.value)
                        }
                    }
                }
            }
        }
    }

    Keys.onPressed: {
        if (event.key === Qt.Key_Escape) {
            if (chooserOpen)
                chooserOpen = false
            else
                brise.closeOverlay()
            event.accepted = true
        }
    }
}
