import QtQuick

Item {
    id: overlay
    property bool opened: false
    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
    visible: opened

    property var results: []
    property int selectedIndex: 0
    property bool remoteLoading: false
    property var remoteCities: brise.searchList || []
    property bool showEmpty: overlay.results.length === 0 && !overlay.remoteLoading
        && normalize(searchInput.text).length > 0

    function normalize(value) {
        return String(value || "")
            .toLowerCase()
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .replace(/ß/g, "ss")
            .trim()
    }

    function isFavorite(cityId) {
        var ids = brise.favoriteIds || []
        for (var i = 0; i < ids.length; i++) {
            if (ids[i] === cityId)
                return true
        }
        return false
    }

    function countryLabel(code) {
        var key = String(code || "").toUpperCase()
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
        return names[key] || key
    }

    function decorate(city, remote) {
        var row = {
            id: city.id || "", name: city.name || "", state: city.state || "",
            country: city.country || "", lat: city.lat || 0, lon: city.lon || 0,
            custom: !!city.custom, remote: !!remote,
            icon: city.icon || "", summary: city.summary || city.condition || "",
            temperature: city.temperature !== undefined ? city.temperature : city.temp
        }
        var summaries = brise.favoriteList || []
        for (var i = 0; i < summaries.length; i++) {
            if (summaries[i].id !== row.id)
                continue
            if (!row.icon && summaries[i].icon)
                row.icon = summaries[i].icon
            if (row.temperature === undefined && summaries[i].temperature !== undefined)
                row.temperature = summaries[i].temperature
            break
        }
        return row
    }

    function matches(city, parts) {
        var haystack = normalize(String(city.name || "") + " " + String(city.state || "")
            + " " + countryLabel(city.country) + " " + String(city.id || ""))
        for (var i = 0; i < parts.length; i++) {
            if (haystack.indexOf(parts[i]) < 0)
                return false
        }
        return true
    }

    function subtitleFor(city) {
        var place = String(city.state || "")
        if (city.remote) {
            var country = countryLabel(city.country)
            if (country && country !== place)
                place = place ? place + ", " + country : country
        }
        if (!place)
            place = countryLabel(city.country)
        return city.summary ? city.summary + " · " + place : place
    }

    function rebuild() {
        var query = normalize(searchInput.text)
        var parts = query.length ? query.split(/\s+/) : []
        var localFavorites = []
        var localPlaces = []
        var remotePlaces = []
        var all = brise.allCities || []

        for (var i = 0; i < all.length; i++) {
            var city = all[i]
            if (!city || (parts.length && !matches(city, parts)))
                continue
            var row = decorate(city, false)
            if (isFavorite(city.id))
                localFavorites.push(row)
            else
                localPlaces.push(row)
        }
        if (!parts.length) {
            localFavorites = localFavorites.slice(0, 6)
            localPlaces = localPlaces.slice(0, 6)
        }

        var seen = {}
        for (var j = 0; j < all.length; j++)
            seen[normalize(String(all[j].name || "") + String(all[j].state || ""))] = true
        var found = remoteCities || []
        for (var k = 0; k < found.length; k++) {
            var remote = found[k]
            if (!remote || (parts.length && !matches(remote, parts)))
                continue
            var key = normalize(String(remote.name || "") + String(remote.state || ""))
            if (seen[key])
                continue
            seen[key] = true
            remotePlaces.push(decorate(remote, true))
        }

        var next = []
        for (var f = 0; f < localFavorites.length; f++) {
            var favoriteRow = localFavorites[f]
            favoriteRow.sectionLabel = brise.tr("Deine Favoriten")
            next.push(favoriteRow)
        }
        for (var p = 0; p < localPlaces.length; p++) {
            var placeRow = localPlaces[p]
            placeRow.sectionLabel = parts.length ? brise.tr("Städte") : brise.tr("Städte entdecken")
            next.push(placeRow)
        }
        for (var r = 0; r < remotePlaces.length; r++) {
            var remoteRow = remotePlaces[r]
            remoteRow.sectionLabel = brise.tr("Weitere Orte weltweit")
            next.push(remoteRow)
        }
        results = next
        if (selectedIndex >= results.length)
            selectedIndex = Math.max(0, results.length - 1)
    }

    function moveSelection(delta) {
        if (!results.length)
            return
        selectedIndex = (selectedIndex + delta + results.length) % results.length
        resultList.positionViewAtIndex(selectedIndex, ListView.Contain)
    }

    function selectRow(index) {
        var row = results[index]
        if (!row || !row.id)
            return
        var city = {
            id: row.id, name: row.name, state: row.state, country: row.country,
            lat: row.lat, lon: row.lon, custom: !!row.custom
        }
        brise.addCity(JSON.stringify(city))
        close()
    }

    function toggleRow(index) {
        var row = results[index]
        if (row && row.id)
            brise.toggleFavorite(row.id)
    }

    function handleKey(event) {
        if (event.key === Qt.Key_Up) {
            moveSelection(-1)
            event.accepted = true
        } else if (event.key === Qt.Key_Down) {
            moveSelection(1)
            event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            selectRow(selectedIndex)
            event.accepted = true
        } else if (event.key === Qt.Key_Escape) {
            brise.closeOverlay()
            event.accepted = true
        }
    }

    function open() {
        brise.closeOverlay()
        searchInput.text = ""
        selectedIndex = 0
        remoteLoading = false
        opened = true
    }

    function close() {
        if (!opened)
            return
        opened = false
        remoteLoading = false
        debounce.stop()
        brise.clearSearch()
    }

    onOpenedChanged: {
        if (opened) {
            rebuild()
            Qt.callLater(function() { searchInput.forceActiveFocus() })
        } else {
            debounce.stop()
        }
    }

    Connections {
        target: brise
        function onOverlayClosed() { close() }
    }

    Connections {
        target: brise
        function onSettingsChanged() { rebuild() }
    }

    Timer {
        id: debounce
        interval: 250
        repeat: false
        onTriggered: {
            if (!overlay.opened || normalize(searchInput.text).length < 2)
                return
            remoteLoading = true
            brise.search(searchInput.text)
        }
    }

    onRemoteCitiesChanged: {
        remoteLoading = false
        rebuild()
    }

    MouseArea {
        anchors.fill: parent
        onClicked: brise.closeOverlay()
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.day ? "#4b1c3030" : "#a803080c"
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
        width: Math.max(320, Math.min(640, overlay.width - 56))
        height: Math.max(360, Math.min(720, overlay.height * 0.78))
        radius: 25
        color: Theme.day ? "#3307160d" : "#cc000000"
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 12
        z: 1
    }

    GlassCard {
        id: dialog
        width: Math.max(320, Math.min(640, overlay.width - 56))
        height: Math.max(360, Math.min(720, overlay.height * 0.78))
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
                height: 67
                color: "transparent"
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: Theme.line
                }
                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 18
                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12
                    UiIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "search"
                        iconSize: 19
                        variant: "accent"
                    }
                    Item {
                        width: Math.max(120, parent.width - 78)
                        anchors.verticalCenter: parent.verticalCenter
                        TextInput {
                            id: searchInput
                            anchors.fill: parent
                            color: Theme.text
                            font.family: Theme.fontBody
                            font.pixelSize: 15
                            selectByMouse: true
                            focus: true
                            onTextChanged: {
                                overlay.selectedIndex = 0
                                overlay.rebuild()
                                if (overlay.normalize(text).length < 2) {
                                    debounce.stop()
                                    remoteLoading = false
                                    brise.clearSearch()
                                } else {
                                    debounce.restart()
                                }
                            }
                            Keys.onPressed: {
                                overlay.handleKey(event)
                            }
                        }
                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: brise.tr("Ort oder Befehl suchen …")
                            color: Theme.text3
                            font.family: Theme.fontBody
                            font.pixelSize: 15
                            elide: Text.ElideRight
                            visible: searchInput.text === ""
                        }
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 34
                        height: 22
                        radius: 6
                        color: Theme.panelSoft
                        Text {
                            anchors.centerIn: parent
                            text: "ESC"
                            color: Theme.text3
                            font.pixelSize: 9
                            font.weight: Font.DemiBold
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: brise.closeOverlay()
                        }
                    }
                }
            }

            ListView {
                id: resultList
                width: parent.width
                height: parent.height - 101
                clip: true
                model: overlay.results
                currentIndex: overlay.selectedIndex
                section.property: "sectionLabel"
                section.labelPositioning: ViewSection.CurrentLabelAtStart
                section.delegate: Rectangle {
                    width: resultList.width
                    height: 27
                    color: "transparent"
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        text: section
                        color: Theme.text3
                        font.family: Theme.fontBody
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }
                }
                delegate: Rectangle {
                    width: resultList.width
                    height: 52
                    radius: 10
                    color: rowArea.containsMouse || index === overlay.selectedIndex
                        ? Theme.accentSoft : "transparent"
                    border.width: index === overlay.selectedIndex ? 1 : 0
                    border.color: Theme.lineStrong

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 11
                        Rectangle {
                            width: 32
                            height: 32
                            radius: 9
                            color: Theme.panelSoft
                            WxIcon {
                                anchors.centerIn: parent
                                visible: modelData.icon && modelData.icon !== ""
                                name: modelData.icon || "cloudy"
                                iconSize: 25
                            }
                            UiIcon {
                                anchors.centerIn: parent
                                visible: !modelData.icon || modelData.icon === ""
                                name: "pin"
                                iconSize: 15
                            }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(100, resultList.width - 205)
                            spacing: 2
                            Text {
                                text: modelData.name
                                color: Theme.text
                                font.family: Theme.fontBody
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                                width: parent.width
                            }
                            Text {
                                text: overlay.subtitleFor(modelData)
                                color: modelData.remote ? Theme.accent : Theme.text3
                                font.pixelSize: 10
                                elide: Text.ElideRight
                                width: parent.width
                            }
                        }
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        Text {
                            visible: modelData.temperature !== undefined && modelData.temperature !== null
                            text: modelData.temperature !== undefined && modelData.temperature !== null ? brise.formatTemp(modelData.temperature) : ""
                            color: Theme.text
                            font.family: Theme.fontDisplay
                            font.pixelSize: 17
                            font.weight: Font.Medium
                        }
                        Rectangle {
                            width: 26
                            height: 26
                            radius: 7
                            z: 2
                            color: favArea.containsMouse ? Theme.warmSoft : "transparent"
                            UiIcon {
                                anchors.centerIn: parent
                                name: overlay.isFavorite(modelData.id) ? "starFilled" : "star"
                                iconSize: 14
                                variant: overlay.isFavorite(modelData.id) ? "accent" : ""
                            }
                            MouseArea {
                                id: favArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    mouse.accepted = true
                                    overlay.toggleRow(index)
                                }
                                z: 2
                            }
                        }
                    }

                    MouseArea {
                        id: rowArea
                        anchors.fill: parent
                        hoverEnabled: true
                        z: 1
                        onClicked: overlay.selectRow(index)
                    }
                }
                footer: Component {
                    Item {
                        width: resultList.width
                        height: overlay.remoteLoading || overlay.showEmpty ? (overlay.showEmpty ? 90 : 42) : 0
                        visible: height > 0
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            height: 1
                            color: Theme.line
                        }
                        Row {
                            anchors.centerIn: parent
                            spacing: 10
                            visible: overlay.remoteLoading
                            Rectangle {
                                width: 12
                                height: 12
                                radius: 6
                                color: "transparent"
                                border.width: 2
                                border.color: Theme.accent
                                opacity: 0.8
                            }
                            Text {
                                text: brise.tr("Weitere Orte weltweit werden gesucht …")
                                color: Theme.text3
                                font.pixelSize: 11
                            }
                        }
                        Column {
                            anchors.centerIn: parent
                            spacing: 4
                            visible: overlay.showEmpty
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: brise.tr("Kein Ort gefunden")
                                color: Theme.text2
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: brise.tr("Versuche einen anderen Ortsnamen oder einen Befehl wie „Radar“.")
                                color: Theme.text3
                                font.pixelSize: 11
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        z: 3
        anchors.left: dialog.left
        anchors.right: dialog.right
        anchors.bottom: dialog.bottom
        width: dialog.width
        height: 34
        color: Theme.day ? "#080e3b2e" : "#08000000"
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 1
            color: Theme.line
        }
        Row {
            anchors.left: parent.left
            anchors.leftMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 16
            Text {
                text: "↑ ↓  " + brise.tr("Navigieren")
                color: Theme.text3
                font.pixelSize: 9
            }
            Text {
                text: "↵  " + brise.tr("Öffnen")
                color: Theme.text3
                font.pixelSize: 9
            }
            Text {
                text: brise.tr("Strg K") + "  " + brise.tr("Jederzeit")
                color: Theme.text3
                font.pixelSize: 9
            }
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            text: brise.tr("Open-Meteo · offene Daten")
            color: Theme.text3
            font.pixelSize: 9
        }
    }

    Keys.onPressed: {
        overlay.handleKey(event)
    }
}
