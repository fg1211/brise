import QtQuick

Rectangle {
    id: card
    default property alias content: contentItem.data
    property int cardRadius: Theme.radiusXl
    property bool heroStyle: false

    radius: cardRadius
    clip: true
    border.width: 0
    border.color: Theme.day ? "#420d9f86" : "#477deed3"
    color: "transparent"

    Canvas {
        anchors.fill: parent
        antialiasing: true
        visible: Theme.stackedCards

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onVisibleChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            const w = width;
            const h = height;
            ctx.clearRect(0, 0, w, h);
            ctx.save();
            ctx.beginPath();
            ctx.moveTo(cardRadius, 0);
            ctx.arcTo(w, 0, w, h, cardRadius);
            ctx.arcTo(w, h, 0, h, cardRadius);
            ctx.arcTo(0, h, 0, 0, cardRadius);
            ctx.arcTo(0, 0, w, 0, cardRadius);
            ctx.closePath();
            ctx.clip();

            if (!card.heroStyle) {
                CssGradient.ellipse(ctx, w, h, 0, 0, 1.25, 0.85, Theme.day ? [
                    [0, "rgba(13,159,134,0.16)"], [0.58, "rgba(13,159,134,0)"]
                ] : [
                    [0, "rgba(125,238,211,0.22)"], [0.58, "rgba(125,238,211,0)"]
                ]);
                ctx.fillStyle = CssGradient.linearGradient(ctx, w, h, 155, Theme.day ? [
                    [0, "rgba(255,255,255,0.88)"], [0.5, "rgba(249,253,252,0.76)"],
                    [1, "rgba(240,249,246,0.8)"]
                ] : [
                    [0, "rgba(24,45,60,0.76)"], [0.5, "rgba(13,28,40,0.68)"],
                    [1, "rgba(9,19,28,0.76)"]
                ]);
                ctx.fillRect(0, 0, w, h);
                ctx.fillStyle = CssGradient.linearGradient(ctx, w, h, 115, Theme.day ? [
                    [0.3, "rgba(255,255,255,0)"], [0.45, "rgba(255,255,255,0.22)"],
                    [0.52, "rgba(13,159,134,0.05)"], [0.68, "rgba(255,255,255,0)"]
                ] : [
                    [0.3, "rgba(255,255,255,0)"], [0.45, "rgba(255,255,255,0.08)"],
                    [0.52, "rgba(165,255,231,0.055)"], [0.68, "rgba(255,255,255,0)"]
                ]);
                ctx.fillRect(0, 0, w, h);
            }

            ctx.restore();
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.leftMargin: card.cardRadius
        anchors.right: parent.right
        anchors.rightMargin: card.cardRadius
        anchors.top: parent.top
        height: 1
        radius: 1
        color: Theme.day ? "#ccffffff" : "#1fffffff"
        visible: Theme.stackedCards
    }

    Item {
        id: contentItem
        anchors.fill: parent
    }
}
