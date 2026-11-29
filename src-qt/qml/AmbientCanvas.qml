import QtQuick

Canvas {
    id: ambient
    antialiasing: true

    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onVisibleChanged: requestPaint()

    function rgba(rgb, alpha) {
        return "rgba(" + rgb[0] + "," + rgb[1] + "," + rgb[2] + "," + alpha + ")";
    }

    onPaint: {
        const ctx = getContext("2d");
        const w = width;
        const h = height;
        const day = Theme.day;
        ctx.clearRect(0, 0, w, h);

        ctx.fillStyle = CssGradient.linearGradient(ctx, w, h, 180, day ? [
            [0, "#f3faf8"], [0.6, "#e4f0ee"], [1, "#dce9e8"]
        ] : [
            [0, "#0b1b26"], [0.52, "#07121b"], [1, "#050b11"]
        ]);
        ctx.fillRect(0, 0, w, h);

        CssGradient.ellipse(ctx, w, h, 0.06, -0.08, 0.95, 0.65, day ? [
            [0, "rgba(58,194,163,0.28)"], [0.64, "rgba(58,194,163,0)"]
        ] : [
            [0, "rgba(45,205,176,0.26)"], [0.64, "rgba(45,205,176,0)"]
        ]);
        CssGradient.ellipse(ctx, w, h, 0.96, 0.12, 0.85, 0.6, day ? [
            [0, "rgba(96,164,222,0.2)"], [0.66, "rgba(96,164,222,0)"]
        ] : [
            [0, "rgba(88,160,255,0.18)"], [0.66, "rgba(88,160,255,0)"]
        ]);
        if (!day)
            CssGradient.ellipse(ctx, w, h, 0.55, 1.08, 0.9, 0.55, [
                [0, "rgba(174,141,255,0.14)"], [0.68, "rgba(174,141,255,0)"]
            ]);

        const ew = w * 1.28;
        const eh = h * 1.28;
        const beforeScale = 1.00836;
        ctx.save();
        ctx.translate(-0.14 * w + ew * (1 - beforeScale) / 2 - 28.0553,
                      -0.14 * h + eh * (1 - beforeScale) / 2 - 13.1394);
        ctx.scale(beforeScale, beforeScale);
        CssGradient.ellipse(ctx, ew, eh, 0.16, 0.04, 0.42, 0.38, day ? [
            [0, "rgba(51,176,145,0.32)"], [0.72, "rgba(51,176,145,0)"]
        ] : [
            [0, "rgba(125,238,211,0.42)"], [0.72, "rgba(125,238,211,0)"]
        ]);
        CssGradient.ellipse(ctx, ew, eh, 0.84, 0.22, 0.38, 0.42, day ? [
            [0, "rgba(78,148,205,0.24)"], [0.74, "rgba(78,148,205,0)"]
        ] : [
            [0, "rgba(124,200,255,0.32)"], [0.74, "rgba(124,200,255,0)"]
        ]);
        CssGradient.ellipse(ctx, ew, eh, 0.52, 1.04, 0.48, 0.36, day ? [
            [0, "rgba(141,119,202,0.16)"], [0.72, "rgba(141,119,202,0)"]
        ] : [
            [0, "rgba(192,170,255,0.24)"], [0.72, "rgba(192,170,255,0)"]
        ]);
        ctx.restore();

        const sw = w * 1.4;
        const sh = h * 1.4;
        ctx.save();
        ctx.translate(-0.2 * w - 100.264, -0.2 * h);
        ctx.fillStyle = CssGradient.linearGradient(ctx, sw, sh, 115, day ? [
            [0.34, "rgba(13,159,134,0)"], [0.44, "rgba(13,159,134,0.14)"],
            [0.52, "rgba(33,121,184,0.1)"], [0.64, "rgba(33,121,184,0)"]
        ] : [
            [0.34, "rgba(125,238,211,0)"], [0.44, "rgba(125,238,211,0.17)"],
            [0.52, "rgba(124,200,255,0.14)"], [0.64, "rgba(124,200,255,0)"]
        ]);
        ctx.fillRect(0, 0, sw, sh);
        ctx.restore();

        if (!day) {
            ctx.save();
            ctx.globalAlpha = 0.85;
            CssGradient.ellipse(ctx, w, h, 667.5 / w, -18.3 / h, 423.5 / w, 423.5 / h, [
                [0, "rgba(118,132,214,0.15)"], [0.68, "rgba(118,132,214,0)"]
            ]);
            CssGradient.ellipse(ctx, w, h, 1226.2 / w, 1668.9 / h, 369.9 / w, 369.9 / h, [
                [0, "rgba(87,114,190,0.13)"], [0.68, "rgba(87,114,190,0)"]
            ]);
            ctx.restore();
        }

        ctx.save();
        ctx.lineWidth = 1;
        const gridAlpha = day ? 0.035 : 0.025;
        for (let x = 0; x <= w; x += 78) {
            ctx.strokeStyle = day ? "rgba(35,100,92," + gridAlpha.toFixed(3) + ")" : "rgba(140,197,195," + gridAlpha.toFixed(3) + ")";
            ctx.beginPath(); ctx.moveTo(x + 0.5, 0); ctx.lineTo(x + 0.5, h * 0.75); ctx.stroke();
        }
        for (let y = 0; y <= h * 0.75; y += 78) {
            const alpha = gridAlpha * Math.max(0, 1 - y / (h * 0.75));
            ctx.strokeStyle = day ? "rgba(35,100,92," + alpha.toFixed(4) + ")" : "rgba(140,197,195," + alpha.toFixed(4) + ")";
            ctx.beginPath(); ctx.moveTo(0, y + 0.5); ctx.lineTo(w, y + 0.5); ctx.stroke();
        }
        ctx.restore();

        if (!day) {
            const stars = [
                [24, 38, 1.2, 0.8], [132, 96, 1, 0.55], [208, 22, 1.4, 0.65], [78, 158, 0.9, 0.6]
            ];
            for (let y = 0; y < h + 190; y += 190) {
                for (let x = 0; x < w + 260; x += 260) {
                    for (const star of stars) {
                        ctx.fillStyle = star[3] === 0.65 ? "rgba(255,238,214,0.40)" : "rgba(228,236,255," + (star[3] * 0.62).toFixed(3) + ")";
                        ctx.beginPath();
                        ctx.arc(x + star[0], y + star[1], star[2], 0, Math.PI * 2);
                        ctx.fill();
                    }
                }
            }
        }
    }
}
