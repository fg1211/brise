import QtQuick
import QtQuick.Window

Image {
    id: icon
    property string name: "cloudy"
    property int iconSize: 27
    width: iconSize
    height: iconSize
    fillMode: Image.PreserveAspectFit
    smooth: true
    readonly property int rasterSize: Math.ceil(Math.max(2, Screen.devicePixelRatio || 1))
    sourceSize.width: iconSize * rasterSize
    sourceSize.height: iconSize * rasterSize
    source: {
        const known = [
            "clear-day", "clear-night", "partly-cloudy-day", "partly-cloudy-night",
            "cloudy", "fog", "rain", "sleet", "snow", "hail", "thunderstorm", "wind"
        ];
        return Qt.resolvedUrl("../assets/wx/" + (known.indexOf(name) >= 0 ? name : "cloudy") + ".svg");
    }
}
