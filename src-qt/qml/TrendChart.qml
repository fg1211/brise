import QtQuick

Canvas {
    id: chart
    property var chartData: ({})
    property bool dayTheme: Theme.day
    width: 713
    height: 243
    antialiasing: true
    onChartDataChanged: requestPaint()
    onDayThemeChanged: requestPaint()

    function rgba(hex, alpha) {
        return "rgba(" + parseInt(hex.slice(1, 3), 16) + "," + parseInt(hex.slice(3, 5), 16) + "," + parseInt(hex.slice(5, 7), 16) + "," + alpha + ")";
    }

    onPaint: {
        const ctx = getContext("2d");
        const data = chart.chartData || {};
        const points = data.points || [];
        ctx.clearRect(0, 0, chart.width, chart.height);
        if (points.length < 2)
            return;

        const dataWidth = Number(data.width || chart.width);
        const dataHeight = Number(data.height || chart.height);
        ctx.save();
        ctx.scale(chart.width / dataWidth, chart.height / dataHeight);

        const top = Number(data.top || 22);
        const bottom = Number(data.bottom || 34);
        const left = Number(data.left || 39);
        const right = Number(data.right || 17);
        const baseline = Number(data.baseline || (dataHeight - bottom));
        const lineColor = dayTheme ? "#0f9b83" : "#89f4d9";
        const rainColor = dayTheme ? "#378fd2" : "#65baff";
        const nightColor = dayTheme ? "rgba(44,87,142,0.055)" : "rgba(122,162,255,0.065)";
        const gridColor = dayTheme ? "rgba(28,85,78,0.1)" : "rgba(164,211,207,0.075)";
        const tickColor = dayTheme ? "rgba(42,88,82,0.18)" : "rgba(164,211,207,0.2)";

        for (const rect of (data.night_rects || [])) {
            ctx.fillStyle = nightColor;
            ctx.fillRect(rect.x, top, Math.max(0, rect.width), baseline - top);
        }

        ctx.setLineDash([2, 5]);
        ctx.strokeStyle = gridColor;
        ctx.lineWidth = 1;
        for (const line of (data.grid || [])) {
            ctx.beginPath();
            ctx.moveTo(left, line.y);
            ctx.lineTo(dataWidth - right, line.y);
            ctx.stroke();
        }
        ctx.setLineDash([]);

        for (const bar of (data.bars || [])) {
            const gradient = ctx.createLinearGradient(0, bar.y, 0, bar.y + bar.height);
            gradient.addColorStop(0, rgba(rainColor, 0.9));
            gradient.addColorStop(1, rgba(rainColor, 0.12));
            ctx.fillStyle = gradient;
            ctx.globalAlpha = Number(bar.opacity || 1);
            ctx.fillRect(bar.x, bar.y, bar.width, bar.height);
        }
        ctx.globalAlpha = 1;

        const area = ctx.createLinearGradient(0, top, 0, baseline);
        area.addColorStop(0, rgba(lineColor, 0.32));
        area.addColorStop(0.75, rgba(lineColor, 0.06));
        area.addColorStop(1, rgba(lineColor, 0));
        ctx.fillStyle = area;
        ctx.beginPath();
        ctx.moveTo(points[0].x, points[0].y);
        for (let i = 0; i < points.length - 1; i += 1) {
            const control = points[i].controls || {};
            ctx.bezierCurveTo(
                control.cp1x !== undefined ? control.cp1x : points[i].x,
                control.cp1y !== undefined ? control.cp1y : points[i].y,
                control.cp2x !== undefined ? control.cp2x : points[i + 1].x,
                control.cp2y !== undefined ? control.cp2y : points[i + 1].y,
                points[i + 1].x,
                points[i + 1].y,
            );
        }
        ctx.lineTo(points[points.length - 1].x, baseline);
        ctx.lineTo(points[0].x, baseline);
        ctx.closePath();
        ctx.fill();

        ctx.save();
        ctx.strokeStyle = lineColor;
        ctx.lineWidth = 2.4;
        ctx.lineCap = "round";
        ctx.lineJoin = "round";
        ctx.shadowColor = rgba(lineColor, 0.16);
        ctx.shadowBlur = 10;
        ctx.shadowOffsetY = 4;
        ctx.beginPath();
        ctx.moveTo(points[0].x, points[0].y);
        for (let i = 0; i < points.length - 1; i += 1) {
            const control = points[i].controls || {};
            ctx.bezierCurveTo(
                control.cp1x !== undefined ? control.cp1x : points[i].x,
                control.cp1y !== undefined ? control.cp1y : points[i].y,
                control.cp2x !== undefined ? control.cp2x : points[i + 1].x,
                control.cp2y !== undefined ? control.cp2y : points[i + 1].y,
                points[i + 1].x,
                points[i + 1].y,
            );
        }
        ctx.stroke();
        ctx.restore();

        ctx.setLineDash([3, 4]);
        ctx.strokeStyle = Theme.day ? "rgba(13,159,134,0.48)" : "rgba(125,238,211,0.48)";
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.moveTo(data.now_x || left, top);
        ctx.lineTo(data.now_x || left, baseline);
        ctx.stroke();
        ctx.setLineDash([]);

        ctx.fillStyle = Theme.day ? "#0d9f86" : "#7deed3";
        ctx.beginPath();
        ctx.arc(points[0].x, points[0].y, 3.5, 0, Math.PI * 2);
        ctx.fill();
        ctx.strokeStyle = Theme.day ? "#f8fcfb" : "#0d1a25";
        ctx.lineWidth = 2;
        ctx.stroke();

        ctx.strokeStyle = tickColor;
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.moveTo(left, baseline);
        ctx.lineTo(dataWidth - right, baseline);
        ctx.stroke();

        ctx.fillStyle = Theme.day ? "#71878b" : "#708991";
        ctx.font = "8.5px Inter";
        ctx.textAlign = "right";
        ctx.textBaseline = "middle";
        for (const line of (data.grid || []))
            ctx.fillText(line.label, left - 8, line.y + 3.5);

        ctx.textAlign = "center";
        ctx.textBaseline = "top";
        for (const tick of (data.x_ticks || [])) {
            ctx.strokeStyle = tickColor;
            ctx.beginPath();
            ctx.moveTo(tick.x, baseline);
            ctx.lineTo(tick.x, baseline + 4);
            ctx.stroke();
            ctx.fillText(tick.label, tick.x, baseline + 9);
        }

        ctx.fillStyle = Theme.day ? "#0d9f86" : "#7deed3";
        ctx.font = "700 7.5px Inter";
        ctx.textBaseline = "alphabetic";
        const nowX = Math.min(dataWidth - right - 20, Math.max(left + 20, data.now_x || left));
        ctx.fillText(data.now_label || "JETZT", nowX, top - 7);
        ctx.restore();
    }
}
