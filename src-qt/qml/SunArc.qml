import QtQuick

Canvas {
    id: arc
    property real progress: 0
    property real moonProgress: 0
    property bool night: false
    width: 320
    height: 140
    antialiasing: true
    onProgressChanged: requestPaint()
    onMoonProgressChanged: requestPaint()
    onNightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.clearRect(0, 0, arc.width, arc.height);

        ctx.strokeStyle = "rgba(171,216,211,0.15)";
        ctx.lineWidth = 1;
        ctx.setLineDash([2, 4]);
        ctx.beginPath();
        ctx.moveTo(18, 124);
        ctx.lineTo(302, 124);
        ctx.stroke();
        ctx.setLineDash([]);

        const fill = ctx.createLinearGradient(160, 8, 160, 124);
        fill.addColorStop(0, "rgba(255,208,139,0.12)");
        fill.addColorStop(1, "rgba(125,238,211,0)");
        ctx.globalAlpha = 0.65;
        ctx.fillStyle = fill;
        ctx.beginPath();
        ctx.moveTo(44, 124);
        ctx.arc(160, 124, 116, Math.PI, 0, false);
        ctx.closePath();
        ctx.fill();
        ctx.globalAlpha = 1;

        ctx.strokeStyle = "rgba(196,226,222,0.17)";
        ctx.lineWidth = 1.2;
        ctx.setLineDash([2, 5]);
        ctx.beginPath();
        ctx.arc(160, 124, 116, Math.PI, 0, false);
        ctx.stroke();
        ctx.setLineDash([]);

        if (arc.progress > 0) {
            const angle = Math.PI - Math.PI * Math.max(0, Math.min(1, arc.progress));
            const gradient = ctx.createLinearGradient(44, 124, 276, 124);
            gradient.addColorStop(0, "rgba(255,208,139,0.3)");
            gradient.addColorStop(0.45, "#ffd08b");
            gradient.addColorStop(1, "#7deed3");
            ctx.save();
            ctx.strokeStyle = gradient;
            ctx.lineWidth = 2;
            ctx.lineCap = "round";
            ctx.beginPath();
            ctx.arc(160, 124, 116, Math.PI, Math.PI * 2 - angle, false);
            ctx.stroke();
            ctx.restore();
        }

        const sunAngle = Math.PI - Math.PI * Math.max(0, Math.min(1, arc.progress));
        const sunX = 160 + 116 * Math.cos(sunAngle);
        const sunY = 124 - 116 * Math.sin(sunAngle);
        ctx.save();
        ctx.shadowColor = "rgba(255,208,139,0.65)";
        ctx.shadowBlur = 8;
        ctx.strokeStyle = "rgba(255,232,185,0.28)";
        ctx.lineWidth = 6;
        ctx.beginPath();
        ctx.arc(sunX, sunY, 4.5, 0, Math.PI * 2);
        ctx.stroke();
        ctx.restore();
        ctx.fillStyle = "#ffd995";
        ctx.beginPath();
        ctx.arc(sunX, sunY, 4.5, 0, Math.PI * 2);
        ctx.fill();

        ctx.fillStyle = "rgba(255,208,139,0.7)";
        ctx.beginPath();
        ctx.arc(48, 128, 1.7, 0, Math.PI * 2);
        ctx.fill();
        ctx.fillStyle = "rgba(192,170,255,0.7)";
        ctx.beginPath();
        ctx.arc(272, 128, 1.7, 0, Math.PI * 2);
        ctx.fill();

        if (arc.night) {
            ctx.fillStyle = "rgba(226,234,255,0.78)";
            for (const star of [[78, 66, 1.3], [236, 52, 1.1], [276, 92, 1.4], [118, 44, 0.9]]) {
                ctx.beginPath();
                ctx.arc(star[0], star[1], star[2], 0, Math.PI * 2);
                ctx.fill();
            }
            const moonAngle = Math.PI - Math.PI * Math.max(0, Math.min(1, arc.moonProgress));
            const moonX = 160 + 116 * Math.cos(moonAngle);
            const moonY = 124 - 116 * Math.sin(moonAngle);
            ctx.strokeStyle = "rgba(196,205,255,0.24)";
            ctx.lineWidth = 1.2;
            ctx.setLineDash([2, 5]);
            ctx.beginPath();
            ctx.arc(160, 124, 116, Math.PI, Math.PI * 2 - moonAngle, false);
            ctx.stroke();
            ctx.setLineDash([]);
            ctx.save();
            ctx.shadowColor = "rgba(190,205,255,0.8)";
            ctx.shadowBlur = 7;
            ctx.fillStyle = "#e7ecff";
            ctx.beginPath();
            ctx.arc(moonX, moonY, 6, 0, Math.PI * 2);
            ctx.fill();
            ctx.restore();
        }
    }
}
