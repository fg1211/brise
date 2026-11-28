import QtQuick

Canvas {
    id: moon
    property real illumination: 0.5
    property bool waxing: true
    width: 76
    height: 76
    antialiasing: true
    onIlluminationChanged: requestPaint()
    onWaxingChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        const size = moon.width;
        const scale = size / 32;
        const cx = 16 * scale;
        const cy = 16 * scale;
        const r = 10 * scale;
        ctx.clearRect(0, 0, size, size);

        const glow = ctx.createRadialGradient(cx, cy, r * 0.32, cx, cy, r * 1.45);
        glow.addColorStop(0, "rgba(219,230,255,0.45)");
        glow.addColorStop(1, "rgba(196,212,255,0)");
        ctx.fillStyle = glow;
        ctx.beginPath();
        ctx.arc(cx, cy, r * 1.45, 0, Math.PI * 2);
        ctx.fill();

        ctx.fillStyle = Theme.day ? "#dbe4f4" : "#202d43";
        ctx.beginPath();
        ctx.arc(cx, cy, r, 0, Math.PI * 2);
        ctx.fill();

        const value = Math.max(0, Math.min(1, moon.illumination));
        if (value > 0.001) {
            const rx = Math.abs(1 - 2 * value) * 10 * scale;
            const outerClockwise = moon.waxing;
            const innerClockwise = moon.waxing ? (value < 0.5) : (value >= 0.5);
            ctx.save();
            ctx.beginPath();
            if (value >= 0.999) {
                ctx.arc(cx, cy, r, 0, Math.PI * 2);
            } else {
                ctx.moveTo(cx, cy - r);
                ctx.arc(cx, cy, r, -Math.PI / 2, Math.PI / 2, !outerClockwise);
                ctx.ellipse(cx, cy, rx, r, 0, Math.PI / 2, -Math.PI / 2, !innerClockwise);
                ctx.closePath();
            }
            ctx.clip();
            const surface = ctx.createRadialGradient(cx - r * 0.3, cy - r * 0.44, r * 0.05, cx, cy, r * 1.7);
            surface.addColorStop(0, "#ffffff");
            surface.addColorStop(0.55, "#e9eeff");
            surface.addColorStop(1, "#aebbd6");
            ctx.fillStyle = surface;
            ctx.fillRect(cx - r, cy - r, r * 2, r * 2);
            ctx.fillStyle = "rgba(127,141,171,0.3)";
            for (const crater of [[-4, -3.5, 2.1], [3.5, -5.5, 1.3], [1.5, 3, 2.5], [-5.5, 4, 1.1]]) {
                ctx.beginPath();
                ctx.arc(cx + crater[0] * scale, cy + crater[1] * scale, crater[2] * scale, 0, Math.PI * 2);
                ctx.fill();
            }
            ctx.restore();
        }

        ctx.strokeStyle = "rgba(255,255,255,0.28)";
        ctx.lineWidth = 0.6 * scale;
        ctx.beginPath();
        ctx.arc(cx, cy, r, 0, Math.PI * 2);
        ctx.stroke();
    }
}
