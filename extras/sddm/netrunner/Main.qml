// Netrunner — thème SDDM
//
// Palette reprise telle quelle de
//   ~/.config/omarchy/themes/netrunner/colors.toml
// Le crimson porte le chrome (filets, cadre, wordmark) ; le texte
// courant est sur un neutre biaisé rose, jamais sur le crimson.
//
// Motif structurant : le coin coupé, le même que
// decoration:rounding_power = 1.0 dans Hyprland.

import QtQuick 2.15
import SddmComponents 2.0

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#060102"

    // ---------------------------------------------------------------
    // Palette
    // ---------------------------------------------------------------
    readonly property color cVoid:    "#060102"
    readonly property color cGround:  "#0f0508"
    readonly property color cSurface: "#1d0a0f"
    readonly property color cEdge:    "#5c0419"
    readonly property color cEdgeHot: "#880425"
    readonly property color cCrimson: "#c5003c"
    readonly property color cLit:     "#ff2a5a"
    readonly property color cPink:    "#ff4d70"
    readonly property color cYellow:  "#f3e600"
    readonly property color cCyan:    "#55ead4"
    readonly property color cText:    "#f0d7dd"
    readonly property color cDim:     "#a8737f"

    readonly property string mono: "JetBrainsMono Nerd Font"

    // Échelle : le thème doit tenir aussi bien en 1920x1080 qu'en 2560x1600.
    readonly property real u: Math.max(0.8, Math.min(width / 1920, height / 1080))

    // Couleur d'état — tout le chrome bascule d'un coup.
    readonly property color accent: root.failed ? cYellow
                                  : root.granted ? cCyan
                                  : cCrimson

    // ---------------------------------------------------------------
    // État
    // ---------------------------------------------------------------
    property string currentUser: {
        var u = userModel.lastUser
        if (u && u.length > 0)
            return u
        // Premier démarrage : aucun "dernier utilisateur" mémorisé.
        if (userModel.rowCount() > 0)
            return (userModel.data(userModel.index(0, 0), Qt.UserRole + 1) || "").toString()
        return ""
    }
    property bool failed: false
    property bool granted: false
    property bool busy: false

    // Deux sessions portent "uwsm" dans leur nom (omarchy.desktop et
    // hyprland-uwsm.desktop). Prendre la premiere correspondance rendrait
    // le choix dependant de l'ordre de balayage des repertoires : on
    // classe explicitement, Omarchy d'abord.
    property int sessionIndex: {
        var omarchyIdx = -1
        var uwsmIdx = -1
        for (var i = 0; i < sessionModel.rowCount(); i++) {
            var name = (sessionModel.data(sessionModel.index(i, 0), Qt.DisplayRole) || "").toString().toLowerCase()
            if (omarchyIdx === -1 && name.indexOf("omarchy") !== -1)
                omarchyIdx = i
            if (uwsmIdx === -1 && name.indexOf("uwsm") !== -1)
                uwsmIdx = i
        }
        if (omarchyIdx !== -1)
            return omarchyIdx
        if (uwsmIdx !== -1)
            return uwsmIdx
        return sessionModel.lastIndex
    }

    readonly property string sessionName: {
        var idx = root.sessionIndex
        if (idx < 0 || idx >= sessionModel.rowCount())
            return "—"
        return (sessionModel.data(sessionModel.index(idx, 0), Qt.DisplayRole) || "—").toString()
    }

    // `keyboard` n'est pas garanti selon la build de SDDM : accès défensif.
    readonly property bool capsOn: (typeof keyboard !== "undefined" && keyboard.capsLock) ? true : false

    property string statusText: qsTr("AWAITING AUTHENTICATION")

    function attempt() {
        if (root.busy)
            return
        root.busy = true
        root.failed = false
        root.statusText = qsTr("VERIFYING CREDENTIALS…")
        sddm.login(root.currentUser, password.text, root.sessionIndex)
    }

    Connections {
        target: sddm

        function onLoginFailed() {
            root.busy = false
            root.granted = false
            root.failed = true
            root.statusText = qsTr("ACCESS DENIED — CREDENTIALS REJECTED")
            password.text = ""
            password.forceActiveFocus()
            denyShake.restart()
        }

        function onLoginSucceeded() {
            root.busy = false
            root.failed = false
            root.granted = true
            root.statusText = qsTr("ACCESS GRANTED — OPENING SESSION")
        }
    }

    // ===============================================================
    // Fond : grille pointillée, dessinée une seule fois
    // ===============================================================
    Canvas {
        anchors.fill: parent
        opacity: 0.5
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            ctx.fillStyle = Qt.rgba(0.77, 0.0, 0.24, 0.35);
            var s = 30 * root.u;
            for (var x = s; x < width; x += s)
                for (var y = s; y < height; y += s)
                    ctx.fillRect(x, y, 1, 1);
        }
    }

    // ===============================================================
    // Appareillage de bord — emprunté à la première référence
    // ===============================================================

    // Règle graduée, bord gauche
    Column {
        anchors.left: parent.left
        anchors.leftMargin: 34 * root.u
        anchors.verticalCenter: parent.verticalCenter
        spacing: 9 * root.u

        Repeater {
            model: 26
            Rectangle {
                // Une graduation sur cinq est longue : c'est une vraie échelle.
                width: (index % 5 === 0 ? 22 : 11) * root.u
                height: 1
                color: root.cEdgeHot
                opacity: index % 5 === 0 ? 0.9 : 0.5
            }
        }
    }

    // Colonne binaire, bord droit
    Column {
        anchors.right: parent.right
        anchors.rightMargin: 34 * root.u
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3 * root.u

        Repeater {
            model: 8
            Text {
                text: binaryFor(index)
                font.family: root.mono
                font.pixelSize: 11 * root.u
                font.letterSpacing: 1.5
                color: root.cEdgeHot
                opacity: 0.75

                function binaryFor(i) {
                    var seeds = ["01001110", "01000101", "01010100", "01010010",
                                 "01010101", "01001110", "01001110", "01000101"];
                    return seeds[i % seeds.length];
                }
            }
        }
    }

    // Code-barres, bas-gauche
    Row {
        anchors.left: parent.left
        anchors.leftMargin: 34 * root.u
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 52 * root.u
        spacing: 2 * root.u

        Repeater {
            model: 34
            Rectangle {
                // Largeurs pseudo-aléatoires mais stables d'un lancement à l'autre.
                width: ((index * 7919) % 4 + 1) * root.u
                height: 24 * root.u
                color: root.cCrimson
                opacity: ((index * 5381) % 10) > 3 ? 0.85 : 0.25
            }
        }
    }

    // Micro-libellés de coin
    Text {
        anchors.left: parent.left
        anchors.leftMargin: 34 * root.u
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 30 * root.u
        text: "NETRUNNER // ACCESS TERMINAL"
        font.family: root.mono
        font.pixelSize: 10 * root.u
        font.letterSpacing: 2
        color: root.cDim
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 34 * root.u
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 30 * root.u
        text: "NODE KB-7734 · UPLINK V4.0.0"
        font.family: root.mono
        font.pixelSize: 10 * root.u
        font.letterSpacing: 2
        color: root.cDim
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 34 * root.u
        anchors.top: parent.top
        anchors.topMargin: 30 * root.u
        text: clock.now.toLocaleDateString(Qt.locale("en_US"), "ddd dd MMM").toUpperCase()
              + " · " + Qt.formatDateTime(clock.now, "HH:mm")
        font.family: root.mono
        font.pixelSize: 10 * root.u
        font.letterSpacing: 2
        color: root.cDim
    }

    QtObject {
        id: clock
        property var now: new Date()
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: clock.now = new Date()
    }

    // Coins : équerres
    Repeater {
        model: 4
        Item {
            readonly property bool isLeft: index === 0 || index === 2
            readonly property bool isTop: index < 2
            width: 26 * root.u
            height: 26 * root.u
            x: isLeft ? 22 * root.u : root.width - width - 22 * root.u
            y: isTop ? 22 * root.u : root.height - height - 22 * root.u

            Rectangle {
                width: parent.width; height: 1
                color: root.cCrimson
                anchors.top: parent.isTop ? parent.top : undefined
                anchors.bottom: parent.isTop ? undefined : parent.bottom
            }
            Rectangle {
                width: 1; height: parent.height
                color: root.cCrimson
                anchors.left: parent.isLeft ? parent.left : undefined
                anchors.right: parent.isLeft ? undefined : parent.right
            }
        }
    }

    // ===============================================================
    // Cadre central segmenté — emprunté à la seconde référence
    // ===============================================================
    Item {
        id: stage
        anchors.centerIn: parent
        width: Math.min(root.width * 0.62, 760 * root.u)
        height: Math.min(root.height * 0.74, 620 * root.u)

        // Secousse au refus
        SequentialAnimation {
            id: denyShake
            NumberAnimation { target: stage; property: "anchors.horizontalCenterOffset"; to:  9; duration: 55 }
            NumberAnimation { target: stage; property: "anchors.horizontalCenterOffset"; to: -9; duration: 55 }
            NumberAnimation { target: stage; property: "anchors.horizontalCenterOffset"; to:  5; duration: 55 }
            NumberAnimation { target: stage; property: "anchors.horizontalCenterOffset"; to:  0; duration: 70 }
        }

        // --- Barres lourdes, haut ---
        Rectangle {
            x: parent.width * 0.06; y: 0
            width: parent.width * 0.24; height: 5 * root.u
            color: root.accent
            Behavior on color { ColorAnimation { duration: 220 } }
        }
        Rectangle {
            x: parent.width * 0.70; y: 0
            width: parent.width * 0.24; height: 5 * root.u
            color: root.accent
            Behavior on color { ColorAnimation { duration: 220 } }
        }

        // --- Rangée de chevrons ---
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 14 * root.u
            text: "‹ ‹ ‹ ‹ ‹ ‹ ‹ ‹     › › › › › › › ›"
            font.family: root.mono
            font.pixelSize: 12 * root.u
            font.letterSpacing: 1
            color: root.accent
            opacity: 0.85
            Behavior on color { ColorAnimation { duration: 220 } }
        }

        // --- Rangée de hachures, haut ---
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 32 * root.u
            width: parent.width * 0.9
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideNone
            clip: true
            text: "\\\\\\\\\\\\\\\\\\\\\\\\\\\\  ▪  ////////////////"
            font.family: root.mono
            font.pixelSize: 11 * root.u
            color: root.cEdgeHot
        }

        // --- Montants verticaux à trous ---
        Repeater {
            model: 2
            Column {
                readonly property bool leftSide: index === 0
                x: leftSide ? 0 : stage.width - 1
                y: 62 * root.u
                spacing: 26 * root.u

                Repeater {
                    model: 3
                    Rectangle {
                        width: 1
                        height: (index === 1 ? 90 : 46) * root.u
                        color: root.accent
                        opacity: 0.7
                        Behavior on color { ColorAnimation { duration: 220 } }
                    }
                }
            }
        }

        // --- Rangée de hachures + tirets, bas ---
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 26 * root.u
            text: "////////////////  ▪  \\\\\\\\\\\\\\\\\\\\\\\\\\\\"
            font.family: root.mono
            font.pixelSize: 11 * root.u
            color: root.cEdgeHot
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            width: parent.width * 0.86
            height: 1
            color: root.cEdge
        }

        // ===========================================================
        // Contenu
        // ===========================================================
        Column {
            anchors.centerIn: parent
            width: parent.width * 0.72
            spacing: 26 * root.u

            // --- Wordmark ---
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.horizontalCenterOffset: font.letterSpacing / 2
                text: "NETRUNNER"
                font.family: root.mono
                font.pixelSize: 46 * root.u
                font.bold: true
                font.letterSpacing: 14 * root.u
                color: root.accent
                Behavior on color { ColorAnimation { duration: 220 } }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.horizontalCenterOffset: font.letterSpacing / 2
                text: "INTRUSION PROTOCOL · 104.008"
                font.family: root.mono
                font.pixelSize: 11 * root.u
                font.letterSpacing: 4
                color: root.cDim
            }

            Item { width: 1; height: 4 * root.u }

            // --- Opérateur ---
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10 * root.u

                Rectangle {
                    width: 7 * root.u; height: 7 * root.u
                    color: root.accent
                    anchors.verticalCenter: parent.verticalCenter
                    Behavior on color { ColorAnimation { duration: 220 } }
                }
                Text {
                    text: "OPERATOR"
                    font.family: root.mono
                    font.pixelSize: 11 * root.u
                    font.letterSpacing: 3
                    color: root.cDim
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: root.currentUser.length > 0
                          ? root.currentUser.toUpperCase()
                          : qsTr("NO OPERATOR ON RECORD")
                    font.family: root.mono
                    font.pixelSize: 13 * root.u
                    font.letterSpacing: 3
                    color: root.cText
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // --- Champ phrase secrète ---
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                height: 54 * root.u

                ChamferBox {
                    anchors.fill: parent
                    cut: 14 * root.u
                    lineW: 1.5
                    stroke: password.activeFocus ? root.accent : root.cEdge
                    fillColor: root.cGround
                    Behavior on stroke { ColorAnimation { duration: 180 } }
                }

                // Balayage de scan pendant la vérification
                Rectangle {
                    id: sweep
                    width: 70 * root.u
                    height: parent.height - 4
                    y: 2
                    visible: root.busy
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.5; color: Qt.rgba(1, 0.30, 0.44, 0.30) }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                    NumberAnimation on x {
                        running: root.busy
                        loops: Animation.Infinite
                        from: 2
                        to: stage.width * 0.72 - 70 * root.u
                        duration: 900
                    }
                }

                TextInput {
                    id: password
                    anchors.fill: parent
                    anchors.leftMargin: 22 * root.u
                    anchors.rightMargin: 22 * root.u
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    font.family: root.mono
                    font.pixelSize: 20 * root.u
                    font.letterSpacing: 6
                    color: root.cText
                    selectionColor: root.cEdgeHot
                    selectedTextColor: root.cText
                    focus: true
                    enabled: !root.busy && !root.granted

                    onTextChanged: {
                        if (root.failed) {
                            root.failed = false
                            root.statusText = qsTr("EN ATTENTE D'AUTHENTIFICATION")
                        }
                    }

                    Keys.onPressed: function (event) {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.attempt()
                            event.accepted = true
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "PASSPHRASE"
                        font.family: root.mono
                        font.pixelSize: 13 * root.u
                        font.letterSpacing: 3
                        color: "#6b3a44"
                        visible: password.text.length === 0
                    }
                }
            }

            // --- Tampon d'intrusion : se remplit à la frappe ---
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6 * root.u

                Repeater {
                    model: 12
                    Item {
                        readonly property bool lit: password.text.length > index
                        width: 34 * root.u
                        height: 22 * root.u

                        ChamferBox {
                            anchors.fill: parent
                            cut: 5 * root.u
                            lineW: 1
                            stroke: parent.lit ? root.accent : root.cEdge
                            fillColor: parent.lit ? root.accent : "transparent"
                            Behavior on stroke { ColorAnimation { duration: 150 } }
                            Behavior on fillColor { ColorAnimation { duration: 150 } }
                        }

                        Text {
                            anchors.centerIn: parent
                            // Glyphe stable par position : la grille ne clignote pas.
                            text: ["1C","55","BD","E9","7A","FF","A0","3D","C5","88","F3","2B"][index]
                            font.family: root.mono
                            font.pixelSize: 10 * root.u
                            font.bold: true
                            color: parent.lit ? root.cVoid : root.cEdgeHot
                        }
                    }
                }
            }

            // --- Statut ---
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 9 * root.u

                Rectangle {
                    id: dot
                    width: 8 * root.u; height: 8 * root.u
                    color: root.accent
                    anchors.verticalCenter: parent.verticalCenter
                    Behavior on color { ColorAnimation { duration: 220 } }

                    SequentialAnimation on opacity {
                        running: root.busy
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.2; duration: 350 }
                        NumberAnimation { to: 1.0; duration: 350 }
                    }
                }

                Text {
                    text: root.statusText
                    font.family: root.mono
                    font.pixelSize: 12 * root.u
                    font.letterSpacing: 2
                    color: root.failed ? root.cYellow
                         : root.granted ? root.cCyan
                         : root.cDim
                    anchors.verticalCenter: parent.verticalCenter
                    Behavior on color { ColorAnimation { duration: 220 } }
                }
            }

            // --- Session retenue : rendue visible plutôt que devinée ---
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "SESSION · " + root.sessionName.toUpperCase()
                font.family: root.mono
                font.pixelSize: 10 * root.u
                font.letterSpacing: 2
                color: root.cDim
                opacity: 0.8
            }

            // --- Verrouillage majuscules : signalé avant l'échec ---
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "⚠  CAPS LOCK ENGAGED"
                font.family: root.mono
                font.pixelSize: 11 * root.u
                font.letterSpacing: 2
                color: root.cYellow
                opacity: root.capsOn ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }
        }
    }

    // ===============================================================
    // Voile : scanlines + vignette
    // ===============================================================
    Canvas {
        anchors.fill: parent
        opacity: 0.30
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            ctx.fillStyle = Qt.rgba(0.02, 0.004, 0.008, 0.75);
            for (var y = 0; y < height; y += 3)
                ctx.fillRect(0, y, width, 1);
        }
    }

    // Apparition à l'ouverture
    NumberAnimation {
        target: stage
        property: "opacity"
        from: 0
        to: 1
        duration: 550
        easing.type: Easing.OutCubic
        running: true
    }

    Component.onCompleted: password.forceActiveFocus()
}
