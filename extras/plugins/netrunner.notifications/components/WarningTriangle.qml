// Triangle d'alerte, dessiné au trait — remplace le glyphe « tête de robot »
// sur les bulles de crash.
//
// Au Canvas plutôt qu'en glyphe Nerd Font, pour les mêmes raisons que
// ChamferBox : les angles doivent être VIFS et le triangle creux. Les
// symboles d'alerte des polices d'icônes sont soit pleins, soit adoucis aux
// sommets, et suivent la graisse de la police au lieu de celle du thème.
//
// Le glitch n'est pas dessiné ici : GlitchIn échantillonne la carte entière,
// icône comprise, donc le triangle ripe avec le reste sans code en double.

import QtQuick

Canvas {
    id: tri

    property color stroke: "#c5003c"
    // Graisse du trait, en fraction de la largeur : le triangle reste
    // identique à lui-même quelle que soit la taille du slot d'icône.
    property real weight: 0.075

    onStrokeChanged: requestPaint()
    onWeightChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        var ctx = getContext("2d")
        ctx.reset()

        var w = width
        var h = height
        var lw = Math.max(1.5, w * weight)
        var i = lw / 2

        ctx.strokeStyle = stroke
        ctx.fillStyle = stroke
        ctx.lineWidth = lw
        // Sommets nets : `miter` laisse la pointe, `round` l'arrondirait et on
        // retomberait sur l'aspect des polices d'icônes.
        ctx.lineJoin = "miter"
        ctx.miterLimit = 8
        ctx.lineCap = "butt"

        // Le triangle. Légèrement plus large que haut, base plate, comme la
        // référence. L'inset tient compte du demi-trait pour que rien ne soit
        // rogné par les bords du Canvas.
        var apexY = i + h * 0.06
        var baseY = h - i - h * 0.06
        ctx.beginPath()
        ctx.moveTo(w / 2, apexY)
        ctx.lineTo(w - i, baseY)
        ctx.lineTo(i, baseY)
        ctx.closePath()
        ctx.stroke()

        // Le point d'exclamation. La barre s'affine vers le bas — un
        // rectangle droit donnerait un « i » d'imprimerie, pas un signe
        // d'alerte.
        var barTop = h * 0.34
        var barBot = h * 0.63
        var topHalf = w * 0.055
        var botHalf = w * 0.032
        ctx.beginPath()
        ctx.moveTo(w / 2 - topHalf, barTop)
        ctx.lineTo(w / 2 + topHalf, barTop)
        ctx.lineTo(w / 2 + botHalf, barBot)
        ctx.lineTo(w / 2 - botHalf, barBot)
        ctx.closePath()
        ctx.fill()

        // Le point, détaché.
        ctx.beginPath()
        ctx.arc(w / 2, h * 0.745, w * 0.048, 0, Math.PI * 2)
        ctx.fill()
    }
}
