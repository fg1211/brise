#!/usr/bin/env python3
"""Headless layout diagnostic: report QML Text items that overflow their box."""
import json
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "src-qt"
sys.path.insert(0, str(ROOT))
os.environ["QT_QPA_PLATFORM"] = "offscreen"

from PySide6.QtCore import QPointF, Qt, QTimer  # noqa: E402
from PySide6.QtGui import QFontDatabase, QGuiApplication  # noqa: E402
from PySide6.QtQml import QQmlApplicationEngine  # noqa: E402
from PySide6.QtQuick import QQuickItem  # noqa: E402

from brise_app import Controller, RadarImageProvider  # noqa: E402

os.environ.setdefault("QT_ENABLE_HIGHDPI_SCALING", "1")
os.environ.setdefault("QT_SCALE_FACTOR_ROUNDING_POLICY", "PassThrough")
if hasattr(QGuiApplication, "setHighDpiScaleFactorRoundingPolicy"):
    QGuiApplication.setHighDpiScaleFactorRoundingPolicy(Qt.HighDpiScaleFactorRoundingPolicy.PassThrough)
app = QGuiApplication(sys.argv)
font_dir = ROOT / "assets" / "fonts"
for font in sorted(font_dir.glob("*")):
    QFontDatabase.addApplicationFont(font.as_posix())

controller = Controller()
engine = QQmlApplicationEngine()
engine.addImageProvider("brise", RadarImageProvider(controller))
finished = False


def show_warnings(errors):
    if not finished:
        for error in errors:
            print("QML:", error.toString(), file=sys.stderr)


engine.warnings.connect(show_warnings)
engine.rootContext().setContextProperty("brise", controller)
engine.load((ROOT / "qml" / "main.qml").as_posix())
if not engine.rootObjects():
    print("No QML root object", file=sys.stderr)
    raise SystemExit(1)

width = int(os.environ.get("BRISE_INSPECT_WIDTH", "1440"))
height = int(os.environ.get("BRISE_INSPECT_HEIGHT", "900"))
root = engine.rootObjects()[0]
root.setWidth(width)
root.setHeight(height)
controller.initialize()

view = os.environ.get("BRISE_INSPECT_VIEW", "")
if view:
    controller.setView(view)

overlay = os.environ.get("BRISE_INSPECT_OVERLAY", "")
if overlay:
    for item in root.findChildren(QQuickItem):
        kind = item.metaObject().className()
        if (overlay in ("search", "both") and kind.startswith("SearchOverlay")) or \
           (overlay in ("settings", "both") and kind.startswith("SettingsOverlay")):
            item.setProperty("opened", True)


def effectively_visible(item: QQuickItem) -> bool:
    current = item
    while current is not None:
        if not bool(current.property("visible") or False) or float(current.property("opacity") or 1) <= 0:
            return False
        current = current.parent()
    return True


def inspect() -> None:
    rows = []
    for item in root.findChildren(QQuickItem) + [root]:
        if effectively_visible(item) and item.property("text") is not None:
            text = str(item.property("text") or "")
            w = float(item.property("width") or 0)
            iw = float(item.property("implicitWidth") or 0)
            h = float(item.property("height") or 0)
            ih = float(item.property("implicitHeight") or 0)
            try:
                truncated = bool(item.property("truncated") or False)
                lines = int(item.property("lineCount") or 1)
            except RuntimeError:
                truncated, lines = False, 1
            if w > 0 and iw > w + 1 and not truncated and lines <= 1:
                rows.append({
                    "kind": "width",
                    "text": text[:70],
                    "w": round(w, 1),
                    "implicit": round(iw, 1),
                    "overflow": round(iw - w, 1),
                    "parent": item.parent().metaObject().className() if item.parent() else "",
                    "object": item.metaObject().className(),
                })
            elif h > 0 and ih > h + 1 and lines > 1:
                rows.append({
                    "kind": "height",
                    "text": text[:70],
                    "h": round(h, 1),
                    "implicit": round(ih, 1),
                    "overflow": round(ih - h, 1),
                    "parent": item.parent().metaObject().className() if item.parent() else "",
                    "object": item.metaObject().className(),
                })
            parent = item.parent()
            if parent is not None and hasattr(parent, "width"):
                pos = item.mapToItem(parent, QPointF(0, 0))
                pw = float(parent.property("width") or 0)
                ph = float(parent.property("height") or 0)
                right = pos.x() + float(item.property("width") or 0)
                bottom = pos.y() + float(item.property("height") or 0)
                if pw > 0 and right > pw + 2:
                    rows.append({
                        "kind": "parent-width",
                        "text": text[:70],
                        "x": round(pos.x(), 1),
                        "w": round(float(item.property("width") or 0), 1),
                        "right": round(right, 1),
                        "parentWidth": round(pw, 1),
                        "overflow": round(right - pw, 1),
                        "parent": parent.metaObject().className(),
                        "object": item.metaObject().className(),
                    })
                elif ph > 0 and bottom > ph + 2:
                    rows.append({
                        "kind": "parent-height",
                        "text": text[:70],
                        "bottom": round(bottom, 1),
                        "parentHeight": round(ph, 1),
                        "overflow": round(bottom - ph, 1),
                        "parent": parent.metaObject().className(),
                        "object": item.metaObject().className(),
                    })
    rows.sort(key=lambda r: r["overflow"], reverse=True)
    print(json.dumps(rows, ensure_ascii=False, indent=1))
    print("INSPECT DONE", file=sys.stderr)
    globals()["finished"] = True
    app.quit()


QTimer.singleShot(1800, inspect)
raise SystemExit(app.exec())
