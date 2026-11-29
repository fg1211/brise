import QtQuick
import QtQuick.Window

Image {
    id: icon
    property string name: "info"
    property string variant: ""
    property int iconSize: 16
    width: iconSize
    height: iconSize
    fillMode: Image.PreserveAspectFit
    smooth: true
    readonly property int rasterSize: Math.ceil(Math.max(2, Screen.devicePixelRatio || 1))
    sourceSize.width: iconSize * rasterSize
    sourceSize.height: iconSize * rasterSize
    source: {
        if (!name)
            return "";
        const known = ["accent", "alert", "warm", "sky", "violet", "success"];
        const suffix = known.indexOf(variant) !== -1 ? "-" + variant : "";
        return Qt.resolvedUrl("../assets/ui/" + name + suffix + ".svg");
    }
}
