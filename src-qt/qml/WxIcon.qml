import QtQuick

Image {
    id: icon
    property string name: "cloudy"
    property int iconSize: 27
    width: iconSize
    height: iconSize
    fillMode: Image.PreserveAspectFit
    smooth: true
    sourceSize.width: iconSize * 2
    sourceSize.height: iconSize * 2
    source: {
        const known = [
            "clear-day", "clear-night", "partly-cloudy-day", "partly-cloudy-night",
            "cloudy", "fog", "rain", "sleet", "snow", "hail", "thunderstorm", "wind"
        ];
        return Qt.resolvedUrl("../assets/wx/" + (known.indexOf(name) >= 0 ? name : "cloudy") + ".svg");
    }
}
