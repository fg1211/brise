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
        const suffix = variant === "accent" || variant === "alert" || variant === "warm" ? "-" + variant : "";
        return Qt.resolvedUrl("../assets/ui/" + name + suffix + ".svg");
    }
}
