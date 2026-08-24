// Cadre à coins coupés — le motif structurant du thème.
// Dessiné au Canvas : le trait suit la diagonale, ce qu'un
// Rectangle QML ne sait pas faire.
import QtQuick 2.15

Canvas {
    id: box

    property color stroke: "#c5003c"
    property color fillColor: "transparent"
    property real cut: 12
    property real lineW: 1.5

    // Par défaut : coupe en diagonale opposée (haut-gauche / bas-droite).
    property bool cutTL: true
    property bool cutTR: false
    property bool cutBR: true
    property bool cutBL: false

    onStrokeChanged: requestPaint()
    onFillColorChanged: requestPaint()
    onCutChanged: requestPaint()
    onLineWChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        var ctx = getContext("2d");
        ctx.reset();

        var w = width;
        var h = height;
        var c = cut;
        var i = lineW / 2; // demi-trait, pour que le stroke reste dans les bornes

        ctx.beginPath();
        ctx.moveTo(cutTL ? c + i : i, i);
        ctx.lineTo(w - (cutTR ? c + i : i), i);
        if (cutTR) ctx.lineTo(w - i, c + i);
        ctx.lineTo(w - i, h - (cutBR ? c + i : i));
        if (cutBR) ctx.lineTo(w - (c + i), h - i);
        ctx.lineTo(cutBL ? c + i : i, h - i);
        if (cutBL) ctx.lineTo(i, h - (c + i));
        ctx.lineTo(i, cutTL ? c + i : i);
        ctx.closePath();

        if (fillColor.a > 0) {
            ctx.fillStyle = fillColor;
            ctx.fill();
        }
        if (lineW > 0) {
            ctx.strokeStyle = stroke;
            ctx.lineWidth = lineW;
            ctx.stroke();
        }
    }
}
