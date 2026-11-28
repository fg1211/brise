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
        const warm = Theme.day ? "#b77313" : "#ffd08b";
        const accent = Theme.accent;

        ctx.strokeStyle = Theme.day ? "rgba(27,79,79,0.14)" : "rgba(157,209,208,0.11)";
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.moveTo(18, 124);
        ctx.lineTo(302, 124);
        ctx.stroke();

        ctx.fillStyle = Theme.day ? "rgba(183,115,19,0.05)" : "rgba(255,208,139,0.055)";
        ctx.beginPath();
        ctx.moveTo(44, 124);
        ctx.arc(160, 124, 116, Math.PI, 0, false);
        ctx.closePath();
        ctx.fill();

        ctx.strokeStyle = Theme.day ? "rgba(183,115,19,0.24)" : "rgba(255,208,139,0.28)";
        ctx.lineWidth = 1.4;
        ctx.beginPath();
        ctx.arc(160, 124, 116, Math.PI, 0, false);
        ctx.stroke();

        if (arc.progress > 0) {
            const angle = Math.PI - Math.PI * Math.max(0, Math.min(1, arc.progress));
            ctx.save();
            const gradient = ctx.createLinearGradient(44, 124, 276, 124);
            gradient.addColorStop(0, Theme.day ? "rgba(183,115,19,0.4)" : "rgba(255,208,139,0.45)");
            gradient.addColorStop(0.45, warm);
            gradient.addColorStop(1, accent);
            ctx.strokeStyle = gradient;
            ctx.lineWidth = 2.4;
            ctx.lineCap = "round";
            ctx.beginPath();
            ctx.arc(160, 124, 116, Math.PI, Math.PI * 2 - angle, false);
            ctx.stroke();
            ctx.restore();
        }

        const sunAngle = Math.PI - Math.PI * Math.max(0, Math.min(1, arc.progress));
        const sunX = 160 + 116 * Math.cos(sunAngle);
        const sunY = 124 - 116 * Math.sin(sunAngle);
        ctx.fillStyle = warm;
        ctx.beginPath();
        ctx.arc(sunX, sunY, 4.5, 0, Math.PI * 2);
        ctx.fill();

        ctx.fillStyle = Theme.day ? "rgba(117,88,190,0.5)" : "rgba(192,170,255,0.7)";
        ctx.beginPath();
        ctx.arc(48, 128, 1.7, 0, Math.PI * 2);
        ctx.fill();
        ctx.fillStyle = Theme.day ? "rgba(183,115,19,0.5)" : "rgba(255,208,139,0.7)";
        ctx.beginPath();
        ctx.arc(272, 128, 1.7, 0, Math.PI * 2);
        ctx.fill();

        if (arc.night) {
            ctx.fillStyle = Theme.day ? "rgba(44,87,82,0.35)" : "rgba(228,236,255,0.72)";
            for (const star of [[78, 66, 1.3], [236, 52, 1.1], [276, 92, 1.4], [118, 44, 0.9]]) {
                ctx.beginPath();
                ctx.arc(star[0], star[1], star[2], 0, Math.PI * 2);
                ctx.fill();
            }
            const moonAngle = Math.PI - Math.PI * Math.max(0, Math.min(1, arc.moonProgress));
            const moonX = 160 + 116 * Math.cos(moonAngle);
            const moonY = 124 - 116 * Math.sin(moonAngle);
            ctx.strokeStyle = Theme.day ? "rgba(117,88,190,0.5)" : "rgba(192,170,255,0.55)";
            ctx.lineWidth = 1.4;
            ctx.setLineDash([3, 4]);
            ctx.beginPath();
            ctx.arc(160, 124, 116, Math.PI, Math.PI * 2 - moonAngle, false);
            ctx.stroke();
            ctx.setLineDash([]);
            ctx.fillStyle = "#e9eeff";
            ctx.beginPath();
            ctx.arc(moonX, moonY, 6, 0, Math.PI * 2);
            ctx.fill();
        }
    }
}
