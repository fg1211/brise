import QtQuick

Canvas {
    id: compass
    property real degrees: 0
    width: 84
    height: 84
    antialiasing: true
    onDegreesChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        const cx = compass.width / 2;
        const cy = compass.height / 2;
        const r = 36;
        ctx.clearRect(0, 0, compass.width, compass.height);

        ctx.strokeStyle = Theme.day ? "rgba(27,79,79,0.16)" : "rgba(125,238,211,0.18)";
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.arc(cx, cy, r, 0, Math.PI * 2);
        ctx.stroke();
        ctx.strokeStyle = Theme.day ? "rgba(27,79,79,0.09)" : "rgba(125,238,211,0.09)";
        ctx.beginPath();
        ctx.arc(cx, cy, r - 7, 0, Math.PI * 2);
        ctx.stroke();

        for (let index = 0; index < 24; index += 1) {
            const angle = index * Math.PI / 12;
            const inner = index % 6 === 0 ? r - 11 : r - 5;
            ctx.strokeStyle = index % 6 === 0 ? "rgba(125,238,211,0.32)" : "rgba(125,238,211,0.14)";
            ctx.beginPath();
            ctx.moveTo(cx + Math.cos(angle) * inner, cy + Math.sin(angle) * inner);
            ctx.lineTo(cx + Math.cos(angle) * (r - 2), cy + Math.sin(angle) * (r - 2));
            ctx.stroke();
        }

        ctx.fillStyle = Theme.text3;
        ctx.font = "8px Inter";
        ctx.textAlign = "center";
        ctx.textBaseline = "middle";
        ctx.fillText("N", cx, cy - r + 8);
        ctx.fillText("O", cx + r - 8, cy);
        ctx.fillText("S", cx, cy + r - 8);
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

        ctx.fillStyle = Theme.accent;
        ctx.beginPath();
        ctx.arc(cx, cy, 2.2, 0, Math.PI * 2);
        ctx.fill();
    }
}
