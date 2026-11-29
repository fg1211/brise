import QtQuick

Item {
    id: teaser
    property string text: ""
    property string cityName: ""

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusLg
        color: "transparent"
        border.width: 1
        border.color: "#247cc8ff"
    }

    Canvas {
        anchors.fill: parent
        antialiasing: true
        property bool dayTheme: Theme.day
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onDayThemeChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            const w = width;
            const h = height;
            ctx.clearRect(0, 0, w, h);
            ctx.save();
            ctx.beginPath();
            ctx.moveTo(Theme.radiusLg, 0);
            ctx.arcTo(w, 0, w, h, Theme.radiusLg);
            ctx.arcTo(w, h, 0, h, Theme.radiusLg);
            ctx.arcTo(0, h, 0, 0, Theme.radiusLg);
            ctx.arcTo(0, 0, w, 0, Theme.radiusLg);
            ctx.closePath();
            ctx.clip();
            CssGradient.ellipse(ctx, w, h, 1, 0, 0.9, 1.4, Theme.day ? [
                [0, "rgba(113,193,206,0.25)"], [0.6, "rgba(113,193,206,0)"]
            ] : [
                [0, "rgba(84,166,183,0.2)"], [0.6, "rgba(84,166,183,0)"]
            ]);
            ctx.fillStyle = CssGradient.linearGradient(ctx, w, h, 140, Theme.day ? [
                [0, "rgba(255,255,255,0.82)"], [1, "rgba(239,248,246,0.76)"]
            ] : [
                [0, "rgba(18,41,52,0.86)"], [1, "rgba(9,22,31,0.86)"]
            ]);
            ctx.fillRect(0, 0, w, h);
            ctx.restore();
        }
    }

    Canvas {
        anchors.right: parent.right
        anchors.rightMargin: -18
        anchors.top: parent.top
        anchors.topMargin: -26
        width: 140
        height: 140
        antialiasing: true
        property bool dayTheme: Theme.day
        onDayThemeChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, 140, 140);
            ctx.strokeStyle = Theme.day ? "rgba(113,193,206,0.14)" : "rgba(124,200,255,0.1)";
            ctx.lineWidth = 1;
            ctx.beginPath();
            ctx.arc(70, 70, 69, 0, Math.PI * 2);
            ctx.stroke();
            for (let radius = 22; radius < 70; radius += 23) {
                ctx.beginPath();
                ctx.arc(70, 70, radius, 0, Math.PI * 2);
                ctx.stroke();
            }
            for (let angle = 0; angle < 360; angle += 30) {
                const radians = angle * Math.PI / 180;
                ctx.beginPath();
                ctx.moveTo(70, 70);
                ctx.lineTo(70 + Math.cos(radians) * 70, 70 + Math.sin(radians) * 70);
                ctx.stroke();
            }
            const sweep = ctx.createConicalGradient ? ctx.createConicalGradient(70, 70, 0) : null;
            if (sweep) {
                sweep.addColorStop(0, Theme.day ? "rgba(113,193,206,0.2)" : "rgba(124,200,255,0.16)");
                sweep.addColorStop(0.12, "rgba(124,200,255,0)");
                sweep.addColorStop(1, "rgba(124,200,255,0)");
                ctx.fillStyle = sweep;
                ctx.beginPath();
                ctx.moveTo(70, 70);
                ctx.arc(70, 70, 70, 0, Math.PI * 2);
                ctx.closePath();
                ctx.fill();
            }
        }
    }

    Column {
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.right: parent.right
        anchors.rightMargin: 17
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -2
        spacing: 0

        Row {
            spacing: 5
            UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "radar"; iconSize: 11; variant: "accent" }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "DWD-RADAR"
                color: Theme.sky
                font.family: Theme.fontBody
                font.pixelSize: 8
                font.weight: Font.DemiBold
                font.letterSpacing: 0.96
            }
        }

        Rectangle { width: parent.width; height: 7; color: "transparent" }

        Text {
            text: "Regenradar"
            color: Theme.text
            font.family: Theme.fontDisplay
            font.pixelSize: 16
            font.weight: Font.Medium
            font.letterSpacing: -0.48
        }

        Rectangle { width: parent.width; height: 3; color: "transparent" }

        Text {
            width: Math.min(240, parent.width)
            text: teaser.text
            color: Theme.text3
            font.family: Theme.fontBody
            font.pixelSize: Math.round(9.5)
            lineHeight: 1.45
            wrapMode: Text.WordWrap
        }

        Rectangle { width: parent.width; height: 6; color: "transparent" }

        Row {
            spacing: 4
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Animierte Vorschau"
                color: Theme.text2
                font.family: Theme.fontBody
                font.pixelSize: 9
                font.weight: Font.Medium
            }
            UiIcon { anchors.verticalCenter: parent.verticalCenter; name: "arrowUpRight"; iconSize: 11; variant: "accent" }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: brise.setView("radar")
    }
}
