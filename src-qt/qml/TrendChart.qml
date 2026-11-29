import QtQuick

Canvas {
    id: chart
    property var chartData: ({})
    property bool dayTheme: Theme.day
    property string axisLabelColor: Theme.text3
    property string curveColor: Theme.accent
    property string nowColor: Theme.accentStrong
    width: 713
    height: 243
    antialiasing: true
    onChartDataChanged: requestPaint()
    onDayThemeChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onAxisLabelColorChanged: requestPaint()
    onCurveColorChanged: requestPaint()
    onNowColorChanged: requestPaint()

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
        const sx = chart.width / dataWidth;
        const sy = chart.height / dataHeight;
        const px = (value) => value * sx;
        const py = (value) => value * sy;

        const top = Number(data.top || 22);
        const bottom = Number(data.bottom || 34);
        const left = Number(data.left || 39);
        const right = Number(data.right || 17);
        const baseline = Number(data.baseline || (dataHeight - bottom));
        const lineColor = curveColor;
        const rainColor = dayTheme ? "#378fd2" : "#65baff";
        const nightColor = dayTheme ? "rgba(44,87,142,0.055)" : "rgba(122,162,255,0.065)";
        const gridColor = dayTheme ? "rgba(28,85,78,0.16)" : "rgba(164,211,207,0.14)";
        const tickColor = dayTheme ? "rgba(42,88,82,0.3)" : "rgba(164,211,207,0.36)";

        for (const rect of (data.night_rects || [])) {
            ctx.fillStyle = nightColor;
            ctx.fillRect(px(rect.x), py(top), Math.max(0, rect.width) * sx, (baseline - top) * sy);
        }

        ctx.setLineDash([2, 5]);
        ctx.strokeStyle = gridColor;
        ctx.lineWidth = 1;
        for (const line of (data.grid || [])) {
            ctx.beginPath();
            ctx.moveTo(px(left), py(line.y));
            ctx.lineTo(px(dataWidth - right), py(line.y));
            ctx.stroke();
        }
        ctx.setLineDash([]);

        for (const bar of (data.bars || [])) {
            const gradient = ctx.createLinearGradient(0, py(bar.y), 0, py(bar.y + bar.height));
            gradient.addColorStop(0, rgba(rainColor, 0.9));
            gradient.addColorStop(1, rgba(rainColor, 0.12));
            ctx.fillStyle = gradient;
            ctx.globalAlpha = Number(bar.opacity || 1);
            ctx.fillRect(px(bar.x), py(bar.y), bar.width * sx, bar.height * sy);
        }
        ctx.globalAlpha = 1;

        const area = ctx.createLinearGradient(0, py(top), 0, py(baseline));
        area.addColorStop(0, rgba(lineColor, 0.32));
        area.addColorStop(0.75, rgba(lineColor, 0.06));
        area.addColorStop(1, rgba(lineColor, 0));
        ctx.fillStyle = area;
        ctx.beginPath();
        ctx.moveTo(px(points[0].x), py(points[0].y));
        for (let i = 0; i < points.length - 1; i += 1) {
            const control = points[i].controls || {};
            ctx.bezierCurveTo(
                control.cp1x !== undefined ? px(control.cp1x) : px(points[i].x),
                control.cp1y !== undefined ? py(control.cp1y) : py(points[i].y),
                control.cp2x !== undefined ? px(control.cp2x) : px(points[i + 1].x),
                control.cp2y !== undefined ? py(control.cp2y) : py(points[i + 1].y),
                px(points[i + 1].x),
                py(points[i + 1].y),
            );
        }
        ctx.lineTo(px(points[points.length - 1].x), py(baseline));
        ctx.lineTo(px(points[0].x), py(baseline));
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
        ctx.moveTo(px(points[0].x), py(points[0].y));
        for (let i = 0; i < points.length - 1; i += 1) {
            const control = points[i].controls || {};
            ctx.bezierCurveTo(
                control.cp1x !== undefined ? px(control.cp1x) : px(points[i].x),
                control.cp1y !== undefined ? py(control.cp1y) : py(points[i].y),
                control.cp2x !== undefined ? px(control.cp2x) : px(points[i + 1].x),
                control.cp2y !== undefined ? py(control.cp2y) : py(points[i + 1].y),
                px(points[i + 1].x),
                py(points[i + 1].y),
            );
        }
        ctx.stroke();
        ctx.restore();

        ctx.setLineDash([3, 4]);
        ctx.strokeStyle = dayTheme ? "rgba(13,159,134,0.48)" : "rgba(125,238,211,0.48)";
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.moveTo(px(data.now_x || left), py(top));
        ctx.lineTo(px(data.now_x || left), py(baseline));
        ctx.stroke();
        ctx.setLineDash([]);

        ctx.fillStyle = nowColor;
        ctx.beginPath();
        ctx.arc(px(points[0].x), py(points[0].y), 3.5, 0, Math.PI * 2);
        ctx.fill();
        ctx.strokeStyle = dayTheme ? "#f8fcfb" : "#0d1a25";
        ctx.lineWidth = 2;
        ctx.stroke();

        ctx.strokeStyle = tickColor;
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.moveTo(px(left), py(baseline));
        ctx.lineTo(px(dataWidth - right), py(baseline));
        ctx.stroke();

        ctx.fillStyle = axisLabelColor;
        ctx.font = "10px Inter";
        ctx.textAlign = "right";
        ctx.textBaseline = "middle";
        for (const line of (data.grid || []))
            ctx.fillText(line.label, px(left - 8), py(line.y));

        ctx.textAlign = "center";
        ctx.textBaseline = "top";
        for (const tick of (data.x_ticks || [])) {
            ctx.strokeStyle = tickColor;
            ctx.beginPath();
            ctx.moveTo(px(tick.x), py(baseline));
            ctx.lineTo(px(tick.x), py(baseline + 4));
            ctx.stroke();
            ctx.fillText(tick.label, px(tick.x), py(baseline + 9));
        }

        ctx.fillStyle = nowColor;
        ctx.font = "700 9.5px Inter";
        ctx.textBaseline = "alphabetic";
        const nowX = Number.isFinite(data.now_label_x) ? data.now_label_x
            : Math.min(dataWidth - right - 20, Math.max(left + 20, data.now_x || left));
        ctx.fillText(data.now_label || "JETZT", px(nowX), py(top - 6));
    }
}
