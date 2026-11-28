import QtQuick

Rectangle {
    id: card
    default property alias content: contentItem.data
    property int cardRadius: Theme.radiusXl

    radius: cardRadius
    clip: true
    border.width: 1
    border.color: Theme.day ? "#42176058" : "#477deed3"
    color: Theme.day ? "#d9ffffff" : "#c2182d3c"

    Rectangle {
        anchors.fill: parent
        radius: card.cardRadius
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.day ? "#e0ffffff" : "#c2182d3c" }
            GradientStop { position: 0.5; color: Theme.day ? "#c2f9fdfc" : "#ad0d1c28" }
            GradientStop { position: 1; color: Theme.day ? "#ccf0f9f6" : "#c209131c" }
        }
    }

    Canvas {
        anchors.fill: parent
        antialiasing: true
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onVisibleChanged: requestPaint()

        function rgba(hex, alpha) {
            return "rgba(" + parseInt(hex.slice(1, 3), 16) + "," + parseInt(hex.slice(3, 5), 16) + "," + parseInt(hex.slice(5, 7), 16) + "," + alpha + ")";
        }

        onPaint: {
            const ctx = getContext("2d");
            const width = card.width;
            const height = card.height;
            ctx.clearRect(0, 0, width, height);
            ctx.save();
            ctx.beginPath();
            ctx.moveTo(cardRadius, 0);
            ctx.arcTo(width, 0, width, height, cardRadius);
            ctx.arcTo(width, height, 0, height, cardRadius);
            ctx.arcTo(0, height, 0, 0, cardRadius);
            ctx.arcTo(0, 0, width, 0, cardRadius);
            ctx.closePath();
            ctx.clip();

            const tint = rgba(Theme.accent.toString().slice(0, 7), Theme.day ? 0.16 : 0.22);
            const glow = ctx.createRadialGradient(0, 0, 0, 0, 0, Math.max(width, height) * 1.25);
            glow.addColorStop(0, tint);
            glow.addColorStop(0.58, rgba(Theme.accent.toString().slice(0, 7), 0));
            glow.addColorStop(1, rgba(Theme.accent.toString().slice(0, 7), 0));
            ctx.fillStyle = glow;
            ctx.fillRect(0, 0, width, height);

            const streak = ctx.createLinearGradient(0, 0, width, height);
            streak.addColorStop(0.3, "rgba(255,255,255,0)");
            streak.addColorStop(0.45, Theme.day ? "rgba(255,255,255,0.22)" : "rgba(255,255,255,0.08)");
            streak.addColorStop(0.52, Theme.day ? "rgba(13,159,134,0.05)" : "rgba(165,255,231,0.055)");
            streak.addColorStop(0.68, "rgba(255,255,255,0)");
            ctx.fillStyle = streak;
            ctx.fillRect(0, 0, width, height);
            ctx.restore();
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 1
        color: Theme.day ? "#ccffffff" : "#6bffffff"
    }

    Item {
        id: contentItem
        anchors.fill: parent
    }
}
