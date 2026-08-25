// Cadre à coins coupés — le motif structurant du thème.
//
// Dessiné avec Qt Quick Shapes et NON avec un Canvas, pour une raison mesurée
// le 2026-08-25 sur le menu : un Canvas est peint hors du graphe de scène, et
// son contenu n'existe qu'à l'image SUIVANT sa création. Partout où le
// composant qui le porte est détruit puis recréé — un délégué de ListView, une
// bulle de notification, un panneau rouvert — la boîte repart donc vide une à
// deux images : le texte et les Rectangle sont là, le fond, le cadre et les
// tuiles manquent. C'était le clignotement visible au ralenti sur un
// enregistrement d'ouverture du menu, et `renderStrategy: Canvas.Immediate`
// n'y changeait rien (mesuré : deux images à 0,041 de luminance contre 0,063
// au repos ; 313 pixels turquoise au lieu de 1061).
//
// Un ShapePath est un nœud du graphe de scène : il est rasterisé dans la même
// image que le texte qu'il accompagne, donc l'écart ne peut plus exister.
//
// Les coins non coupés produisent des segments de longueur nulle plutôt que
// des segments omis : la liste d'éléments d'un chemin ne peut pas être
// conditionnelle en QML, et un segment dégénéré ne se voit pas.

import QtQuick
import QtQuick.Shapes

Item {
    id: box

    property color stroke: "#c5003c"
    property color fillColor: "transparent"
    // Dégradé vertical optionnel, en liste de paires [offset, couleur].
    // Prioritaire sur `fillColor`. Trois arrêts au plus.
    property var fillGradient: null
    property real cut: 12
    property real lineW: 1.5

    // Par défaut : coupe en diagonale opposée (haut-gauche / bas-droite).
    property bool cutTL: true
    property bool cutTR: false
    property bool cutBR: true
    property bool cutBL: false

    readonly property bool hasGradient: !!box.fillGradient && box.fillGradient.length > 0
    // Demi-trait, pour que le contour reste dans les bornes.
    readonly property real inset: box.lineW / 2

    function stopAt(i, field, fallback) {
        if (!box.hasGradient || i >= box.fillGradient.length) return fallback
        return box.fillGradient[i][field]
    }

    LinearGradient {
        id: plate
        x1: 0
        y1: 0
        x2: 0
        y2: box.height
        GradientStop { position: box.stopAt(0, 0, 0);   color: box.stopAt(0, 1, "transparent") }
        GradientStop { position: box.stopAt(1, 0, 0.5); color: box.stopAt(1, 1, "transparent") }
        GradientStop { position: box.stopAt(2, 0, 1);   color: box.stopAt(2, 1, "transparent") }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: box.lineW > 0 ? box.stroke : "transparent"
            strokeWidth: box.lineW
            fillColor: box.hasGradient ? "transparent" : box.fillColor
            fillGradient: box.hasGradient ? plate : null
            // Sommets nets : `MiterJoin` laisse la pointe de la coupe.
            joinStyle: ShapePath.MiterJoin
            miterLimit: 8
            capStyle: ShapePath.FlatCap

            startX: box.cutTL ? box.cut + box.inset : box.inset
            startY: box.inset

            PathLine { x: box.width - (box.cutTR ? box.cut + box.inset : box.inset); y: box.inset }
            PathLine { x: box.width - box.inset; y: box.cutTR ? box.cut + box.inset : box.inset }
            PathLine { x: box.width - box.inset; y: box.height - (box.cutBR ? box.cut + box.inset : box.inset) }
            PathLine { x: box.width - (box.cutBR ? box.cut + box.inset : box.inset); y: box.height - box.inset }
            PathLine { x: box.cutBL ? box.cut + box.inset : box.inset; y: box.height - box.inset }
            PathLine { x: box.inset; y: box.height - (box.cutBL ? box.cut + box.inset : box.inset) }
            PathLine { x: box.inset; y: box.cutTL ? box.cut + box.inset : box.inset }
            PathLine { x: box.cutTL ? box.cut + box.inset : box.inset; y: box.inset }
        }
    }
}
