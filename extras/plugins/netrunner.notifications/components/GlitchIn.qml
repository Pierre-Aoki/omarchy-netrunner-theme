// Glitch permanent pour les bulles de crash : aberration chromatique
// cyan/magenta et tranches horizontales qui ripent.
//
// Deux régimes. Une rafale franche à l'apparition, puis de courtes secousses
// qui se répètent tant que la bulle est à l'écran — elle ne redevient jamais
// tout à fait stable, et s'arrête seulement quand la bulle disparaît.
// Les secousses d'entretien sont plus brèves et plus douces que l'entrée :
// le texte doit rester lisible entre deux, sinon la notification ne remplit
// plus son office.
//
// Surimpression pure. Le composant ne possède rien de la carte : il
// l'échantillonne, la recouvre le temps de la séquence, et se retire. La
// seule chose qu'il pilote en dehors de lui-même est l'opacité de `target`,
// remise à 1 sans condition à l'arrêt (une séquence interrompue laisserait
// sinon la bulle à demi transparente pour le reste de sa vie).
//
// Doit être un FRÈRE de `target`, jamais un enfant : un ShaderEffectSource qui
// échantillonne un de ses propres ancêtres se boucle sur lui-même et Qt
// affiche un carré noir.

import QtQuick
import QtQuick.Effects

Item {
  id: root

  property Item target: null

  // Couleurs de l'artefact optique, pas du thème : un décalage RVB se lit en
  // cyan/magenta quel que soit le fond, et les dériver de `colors.toml` les
  // rendrait invisibles sur un thème monochrome.
  property color coldFringe: "#55ead4"
  property color warmFringe: "#e0105f"

  // Amplitude du dédoublement chromatique, en pixels logiques.
  property real maxOffset: 14
  // Amplitude du ripage des tranches. Plus franc que les franges : c'est lui
  // qui donne la lecture « signal corrompu ».
  property real maxSlice: 58

  // Intervalle entre deux secousses d'entretien, tiré au hasard dans cette
  // fourchette : un rythme régulier se lit comme un clignotant, pas comme un
  // signal corrompu.
  property int idleMin: 900
  property int idleMax: 2600

  readonly property bool playing: intro.running || burst.running

  // Pilotées par la séquence.
  property real fringeShift: 0
  property real fringeAlpha: 0
  property real sliceShift: 0
  property real sliceAlpha: 0

  anchors.fill: target
  visible: playing
  // Laisse passer les clics : la carte en dessous reste cliquable pendant
  // l'animation, et c'est un clic qui ouvre le diagnostic.
  enabled: false

  function play() {
    if (!target) return
    intro.restart()
  }

  function stop() {
    idleTimer.stop()
    burst.stop()
    intro.stop()
    if (target) target.opacity = 1
    fringeAlpha = 0
    sliceAlpha = 0
  }

  // La bulle peut partir en plein cycle : sans cet arrêt, le timer survivrait
  // au délégué et rejouerait sur une cible détruite.
  Component.onDestruction: root.stop()

  Timer {
    id: idleTimer
    repeat: false
    onTriggered: burst.restart()
  }

  function scheduleBurst() {
    idleTimer.interval = root.idleMin + Math.round(Math.random() * (root.idleMax - root.idleMin))
    idleTimer.restart()
  }

  // ── Tranches ripées ─────────────────────────────────────────────────────
  // Trois bandes horizontales rejouées à côté de leur position réelle. Les
  // hauteurs sont en fraction pour suivre une carte d'une ou trois lignes.

  Repeater {
    model: [
      { top: 0.16, height: 0.14, dir:  1.0 },
      { top: 0.46, height: 0.10, dir: -1.4 },
      { top: 0.72, height: 0.16, dir:  0.7 }
    ]

    ShaderEffectSource {
      required property var modelData

      readonly property real bandY: root.height * modelData.top
      readonly property real bandH: Math.max(2, root.height * modelData.height)

      sourceItem: root.target
      // La bande découpée dans la source, et l'élément qui la redessine,
      // doivent couvrir le même rectangle — sinon la tranche est étirée.
      sourceRect: Qt.rect(0, bandY, root.width, bandH)
      y: bandY
      width: root.width
      height: bandH
      x: root.sliceShift * modelData.dir
      opacity: root.sliceAlpha
      visible: opacity > 0.01
      // La carte est déjà à l'écran : inutile de la resampler à chaque frame
      // une fois la séquence lancée, elle ne change pas pendant 400 ms.
      live: false
      hideSource: false
    }
  }

  // ── Franges chromatiques ────────────────────────────────────────────────
  // Une aberration chromatique se voit sur les BORDS, pas en teinte de fond.
  // Chaque frange est donc une copie teintée de la carte, décalée, dont on ne
  // laisse voir qu'une lisière large du décalage. Le corps de la carte reste
  // intact et lisible.
  //
  // Quatre impasses avant d'arriver là, toutes vérifiées à l'écran :
  //  1. Dessinées avant les tranches, elles étaient recouvertes : les tranches
  //     sont des copies opaques de la carte. Elles passent donc en dernier.
  //  2. Via un `component Fringe: MultiEffect`, `colorizationColor` posé au
  //     site d'instanciation n'atteignait pas l'effet, resté au rouge par
  //     défaut. D'où les deux effets écrits en toutes lettres.
  //  3. Deux copies pleine taille se recouvrent : la seconde efface la
  //     première et une seule teinte se voit. QML n'expose pas de fusion
  //     additive, seule qui permettrait de les superposer.
  //  4. Les masquer en dégradé partage la carte en deux panneaux de couleur
  //     avec une couture visible ; en dégradé pleine largeur, la teinte
  //     devient trop faible pour se lire.

  // Lisière gauche, froide.
  Item {
    x: -root.fringeShift
    width: root.fringeShift + 3
    height: root.height
    clip: true
    visible: root.fringeAlpha > 0.01

    MultiEffect {
      width: root.width
      height: root.height
      source: root.target
      colorization: 1.0
      colorizationColor: root.coldFringe
      brightness: 0.35
      opacity: root.fringeAlpha
    }
  }

  // Lisière droite, chaude. L'effet est repoussé vers la gauche d'autant que
  // la lisière est décalée vers la droite, pour que la copie reste alignée
  // sur la carte.
  Item {
    x: root.width - 3
    width: root.fringeShift + 3
    height: root.height
    clip: true
    visible: root.fringeAlpha > 0.01

    MultiEffect {
      x: -(root.width - 3) + root.fringeShift
      width: root.width
      height: root.height
      source: root.target
      colorization: 1.0
      colorizationColor: root.warmFringe
      brightness: 0.35
      opacity: root.fringeAlpha
    }
  }

  // ── Secousse d'entretien ────────────────────────────────────────────────
  // Rejouée indéfiniment à intervalle irrégulier. Beaucoup plus courte que
  // l'entrée (~260 ms contre ~900) et d'amplitude réduite : elle doit se
  // remarquer du coin de l'œil sans rendre la bulle illisible ni fatigante,
  // puisqu'une notification critique reste affichée jusqu'à ce qu'on la
  // ferme.

  ParallelAnimation {
    id: burst

    onStarted: {
      root.fringeAlpha = 0.7
      root.sliceAlpha = 0.7
      root.fringeShift = root.maxOffset * 0.65
    }
    onStopped: {
      if (root.target) root.target.opacity = 1
      root.fringeAlpha = 0
      root.sliceAlpha = 0
      root.sliceShift = 0
      // Se replanifie elle-même : c'est ce qui rend le régime permanent.
      if (root.target) root.scheduleBurst()
    }

    SequentialAnimation {
      NumberAnimation { target: root.target; property: "opacity"; to: 0.6; duration: 40 }
      NumberAnimation { target: root.target; property: "opacity"; to: 1; duration: 50 }
      NumberAnimation { target: root.target; property: "opacity"; to: 0.8; duration: 35 }
      NumberAnimation { target: root.target; property: "opacity"; to: 1; duration: 60 }
    }

    SequentialAnimation {
      NumberAnimation { target: root; property: "sliceShift"; to: root.maxSlice * 0.7; duration: 0 }
      PauseAnimation { duration: 65 }
      NumberAnimation { target: root; property: "sliceShift"; to: -root.maxSlice * 0.45; duration: 0 }
      PauseAnimation { duration: 55 }
      NumberAnimation { target: root; property: "sliceShift"; to: root.maxSlice * 0.25; duration: 0 }
      PauseAnimation { duration: 45 }
      NumberAnimation { target: root; property: "sliceShift"; to: 0; duration: 0 }
      NumberAnimation { target: root; property: "sliceAlpha"; to: 0; duration: 95 }
    }

    SequentialAnimation {
      PauseAnimation { duration: 110 }
      ParallelAnimation {
        NumberAnimation {
          target: root; property: "fringeShift"; to: 0
          duration: 150; easing.type: Easing.OutCubic
        }
        NumberAnimation {
          target: root; property: "fringeAlpha"; to: 0
          duration: 150; easing.type: Easing.InQuad
        }
      }
    }
  }

  // ── Séquence d'entrée ────────────────────────────────────────────────────────────

  ParallelAnimation {
    id: intro

    onStarted: {
      root.fringeAlpha = 0.9
      root.sliceAlpha = 0.85
      root.fringeShift = root.maxOffset
    }
    onStopped: {
      if (root.target) root.target.opacity = 1
      root.fringeAlpha = 0
      root.sliceAlpha = 0
      // Enchaîne sur le régime d'entretien.
      if (root.target) root.scheduleBurst()
    }

    // Le scintillement de la carte elle-même.
    SequentialAnimation {
      NumberAnimation { target: root.target; property: "opacity"; from: 0; to: 1; duration: 60 }
      NumberAnimation { target: root.target; property: "opacity"; to: 0.35; duration: 50 }
      NumberAnimation { target: root.target; property: "opacity"; to: 1; duration: 60 }
      NumberAnimation { target: root.target; property: "opacity"; to: 0.55; duration: 45 }
      NumberAnimation { target: root.target; property: "opacity"; to: 1; duration: 55 }
      NumberAnimation { target: root.target; property: "opacity"; to: 0.75; duration: 40 }
      NumberAnimation { target: root.target; property: "opacity"; to: 1; duration: 70 }
      PauseAnimation { duration: 60 }
      NumberAnimation { target: root.target; property: "opacity"; to: 0.6; duration: 35 }
      NumberAnimation { target: root.target; property: "opacity"; to: 1; duration: 90 }
    }

    // Les tranches ripent par à-coups francs, pas en fondu : un glitch
    // n'interpole pas. D'où les durées nulles.
    //
    // Plus de secousses et plus longtemps qu'en première version : à 420 ms
    // au total, l'effet était fini avant que l'œil arrive sur le coin de
    // l'écran. Réglé en regardant du mouvement, pas des images fixes.
    SequentialAnimation {
      NumberAnimation { target: root; property: "sliceShift"; to: root.maxSlice; duration: 0 }
      PauseAnimation { duration: 90 }
      NumberAnimation { target: root; property: "sliceShift"; to: -root.maxSlice * 0.75; duration: 0 }
      PauseAnimation { duration: 70 }
      NumberAnimation { target: root; property: "sliceShift"; to: root.maxSlice * 0.5; duration: 0 }
      PauseAnimation { duration: 80 }
      NumberAnimation { target: root; property: "sliceShift"; to: -root.maxSlice * 0.9; duration: 0 }
      PauseAnimation { duration: 60 }
      NumberAnimation { target: root; property: "sliceShift"; to: root.maxSlice * 0.3; duration: 0 }
      PauseAnimation { duration: 70 }
      NumberAnimation { target: root; property: "sliceShift"; to: -root.maxSlice * 0.45; duration: 0 }
      PauseAnimation { duration: 55 }
      NumberAnimation { target: root; property: "sliceShift"; to: 0; duration: 0 }
      NumberAnimation { target: root; property: "sliceAlpha"; to: 0; duration: 130 }
    }

    // Les franges, elles, convergent : c'est ce qui fait « se recale net »
    // plutôt que « disparaît ».
    SequentialAnimation {
      PauseAnimation { duration: 340 }
      ParallelAnimation {
        NumberAnimation {
          target: root; property: "fringeShift"; to: 0
          duration: 300; easing.type: Easing.OutCubic
        }
        NumberAnimation {
          target: root; property: "fringeAlpha"; to: 0
          duration: 300; easing.type: Easing.InQuad
        }
      }
    }
  }
}
