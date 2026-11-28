import QtQuick

pragma Singleton

QtObject {
    function linearGradient(ctx, w, h, angle, stops) {
        const radians = angle * Math.PI / 180;
        const dx = Math.sin(radians);
        const dy = -Math.cos(radians);
        const length = Math.abs(w * dx) + Math.abs(h * dy);
        const cx = w / 2;
        const cy = h / 2;
        const gradient = ctx.createLinearGradient(
            cx - dx * length / 2, cy - dy * length / 2,
            cx + dx * length / 2, cy + dy * length / 2);
        for (const stop of stops)
            gradient.addColorStop(stop[0], stop[1]);
        return gradient;
    }

    function ellipse(ctx, w, h, cx, cy, rx, ry, stops) {
        const unit = 1024;
        ctx.save();
        ctx.translate(cx * w, cy * h);
        ctx.scale(rx * w / unit, ry * h / unit);
        const gradient = ctx.createRadialGradient(0, 0, 0, 0, 0, unit);
        for (const stop of stops)
            gradient.addColorStop(stop[0], stop[1]);
        ctx.fillStyle = gradient;
        ctx.fillRect(-unit, -unit, unit * 2, unit * 2);
        ctx.restore();
    }
}
