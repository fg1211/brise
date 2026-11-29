import QtQuick

Canvas {
    id: compass
    property real degrees: 0
    property bool dayTheme: Theme.day
    width: 84
    height: 84
    antialiasing: true
    onDegreesChanged: requestPaint()
    onDayThemeChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        const cx = compass.width / 2;
        const cy = compass.height / 2;
        const r = compass.width / 2;
        ctx.clearRect(0, 0, compass.width, compass.height);

        ctx.save();
        ctx.beginPath();
        ctx.arc(cx, cy, r - 1, 0, Math.PI * 2);
        ctx.clip();
        const inner = ctx.createRadialGradient(cx, cy, 0, cx, cy, r);
        inner.addColorStop(0, Theme.day ? "rgba(13,159,134,0.1)" : "rgba(125,238,211,0.075)");
        inner.addColorStop(0.55, Theme.day ? "rgba(13,159,134,0)" : "rgba(125,238,211,0)");
        ctx.fillStyle = inner;
        ctx.fillRect(0, 0, compass.width, compass.height);
        const base = ctx.createRadialGradient(cx, cy, 0, cx, cy, r);
        base.addColorStop(0, Theme.day ? "rgba(255,255,255,0.55)" : "rgba(8,20,28,0.55)");
        base.addColorStop(1, Theme.day ? "rgba(255,255,255,0.1)" : "rgba(8,20,28,0.1)");
        ctx.fillStyle = base;
        ctx.fillRect(0, 0, compass.width, compass.height);
        ctx.restore();

        ctx.strokeStyle = Theme.day ? "rgba(29,95,85,0.13)" : "rgba(171,219,214,0.12)";
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.arc(cx, cy, r - 0.5, 0, Math.PI * 2);
        ctx.stroke();

        ctx.strokeStyle = Theme.day ? "rgba(163,212,208,0.13)" : "rgba(163,212,208,0.13)";
        ctx.lineWidth = 1;
        ctx.setLineDash([2, 3]);
        ctx.beginPath();
        ctx.arc(cx, cy, r - 7, 0, Math.PI * 2);
        ctx.stroke();
        ctx.setLineDash([]);

        ctx.strokeStyle = "rgba(163,212,208,0.09)";
        ctx.beginPath();
        ctx.arc(cx, cy, r - 17, 0, Math.PI * 2);
        ctx.stroke();

        ctx.save();
        ctx.globalAlpha = 0.65;
        ctx.strokeStyle = "rgba(198,231,227,0.24)";
        ctx.lineWidth = 1;
        for (let angle = 0; angle < 360; angle += 30) {
            const radians = angle * Math.PI / 180;
            ctx.beginPath();
            ctx.moveTo(cx + Math.cos(radians) * (r - 6), cy + Math.sin(radians) * (r - 6));
            ctx.lineTo(cx + Math.cos(radians) * (r - 2), cy + Math.sin(radians) * (r - 2));
            ctx.stroke();
        }
        ctx.restore();

        ctx.font = "700 7px Inter";
        ctx.textAlign = "center";
        ctx.textBaseline = "middle";
        ctx.fillStyle = Theme.accent;
        ctx.fillText("N", cx, cy - r + 8);
        ctx.fillStyle = Theme.text3;
        ctx.fillText("S", cx, cy + r - 8);
        ctx.fillText("O", cx + r - 8, cy);
        ctx.fillText("W", cx - r + 8, cy);

        ctx.save();
        ctx.translate(cx, cy);
        ctx.rotate(compass.degrees * Math.PI / 180);
        const needleTop = ctx.createLinearGradient(0, -28, 0, 10);
        needleTop.addColorStop(0, Theme.accent);
        needleTop.addColorStop(1, Theme.day ? "rgba(13,159,134,0.2)" : "rgba(125,238,211,0.2)");
        ctx.fillStyle = needleTop;
        ctx.beginPath();
        ctx.moveTo(0, -28);
        ctx.lineTo(7, 1);
        ctx.lineTo(-7, 1);
        ctx.closePath();
        ctx.fill();
        ctx.fillStyle = Theme.day ? "rgba(13,159,134,0.22)" : "rgba(125,238,211,0.22)";
        ctx.beginPath();
        ctx.moveTo(0, 28);
        ctx.lineTo(7, 1);
        ctx.lineTo(-7, 1);
        ctx.closePath();
        ctx.fill();
        ctx.restore();

        ctx.save();
        ctx.shadowColor = "rgba(125,238,211,0.5)";
        ctx.shadowBlur = 8;
        ctx.fillStyle = Theme.accent;
        ctx.beginPath();
        ctx.arc(cx, cy, 2.5, 0, Math.PI * 2);
        ctx.fill();
        ctx.restore();
    }
}
