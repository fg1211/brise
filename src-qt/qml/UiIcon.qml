import QtQuick

Image {
    id: icon
    property string name: "info"
    property string variant: ""
    property int iconSize: 16
    width: iconSize
    height: iconSize
    fillMode: Image.PreserveAspectFit
    smooth: true
    sourceSize.width: iconSize * 2
    sourceSize.height: iconSize * 2
    source: {
        if (!name)
            return "";
        const known = ["accent", "alert", "warm", "sky", "violet", "success"];
        const suffix = known.indexOf(variant) !== -1 ? "-" + variant : "";
        return Qt.resolvedUrl("../assets/ui/" + name + suffix + ".svg");
    }
}
