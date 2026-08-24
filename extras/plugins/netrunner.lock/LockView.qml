// Netrunner — écran de verrouillage
//
// Vue seule. Le contrat avec Service.qml est INCHANGÉ : mêmes 9 propriétés
// entrantes, mêmes 4 signaux sortants, mêmes noms. Aucune logique
// d'authentification ici — elle reste entièrement dans Service.qml.
//
// Palette et motif (coin coupé) repris du thème SDDM netrunner.

import QtQuick
import QtQuick.Effects

Item {
    id: root

    // --- CONTRAT piloté par Service.qml — ne pas renommer ---
    property string backgroundPath: ""
    property int backgroundVersion: 0
    property bool fingerprintConfigured: false
    property bool authenticatingPassword: false
    property string failureMessage: ""
    property int failedAttempts: 0
    property bool inputEnabled: true
    property bool loadBackground: true
    property string passwordText: ""
    property bool syncingPasswordText: false

    signal submitPassword(string password)
    signal passwordTextEdited(string password)
    signal clearFailureRequested()
    signal wakeRequested()

    function fileUrl(path) {
        if (!path) return ""
        var encoded = String(path).split("/").map(encodeURIComponent).join("/")
        return "file://" + encoded + "?v=" + backgroundVersion
    }
    function forcePasswordFocus() { passwordInput.forceActiveFocus() }
    function clearPassword() { passwordTextEdited("") }
    function syncPasswordText() {
        if (passwordInput.text === passwordText) return
        syncingPasswordText = true
        passwordInput.text = passwordText
        syncingPasswordText = false
    }

    onPasswordTextChanged: syncPasswordText()
    onInputEnabledChanged: { if (inputEnabled) Qt.callLater(forcePasswordFocus) }
    Component.onCompleted: {
        syncPasswordText()
        if (inputEnabled) Qt.callLater(forcePasswordFocus)
    }

    // --- Palette, identique au thème SDDM ---
    readonly property color cVoid:    "#060102"
    readonly property color cGround:  "#0f0508"
    readonly property color cEdge:    "#5c0419"
    readonly property color cEdgeHot: "#880425"
    readonly property color cCrimson: "#c5003c"
    readonly property color cYellow:  "#f3e600"
    readonly property color cText:    "#f0d7dd"
    readonly property color cDim:     "#a8737f"

    readonly property string mono: "JetBrainsMono Nerd Font"
    readonly property real u: Math.max(0.8, Math.min(width / 1920, height / 1080))

    readonly property bool errorState: failureMessage.length > 0
    readonly property color accent: errorState ? cYellow : cCrimson

    onErrorStateChanged: { if (errorState) denyShake.restart() }

    // =============== Fond ===============
    Rectangle {
        anchors.fill: parent
        color: root.cVoid

        Image {
            id: wallpaper
            anchors.fill: parent
            source: root.loadBackground ? root.fileUrl(root.backgroundPath) : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            sourceSize.width: width
            sourceSize.height: height
            visible: false
        }

        MultiEffect {
            anchors.fill: wallpaper
            source: wallpaper
            autoPaddingEnabled: false
            blurEnabled: root.loadBackground && wallpaper.status === Image.Ready
            blur: 1.0
            blurMax: 128
            blurMultiplier: 1.25
            // Le HUD doit primer : le papier peint descend très bas.
            brightness: -0.55
            saturation: -0.35
        }

        Rectangle {
            anchors.fill: parent
            color: root.cGround
            opacity: 0.72
        }

        Canvas {
            anchors.fill: parent
            opacity: 0.45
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

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onClicked: { root.wakeRequested(); root.forcePasswordFocus() }
            onPositionChanged: root.wakeRequested()
        }
    }

    // =============== Appareillage de bord ===============
    Column {
        anchors.left: parent.left
        anchors.leftMargin: 34 * root.u
        anchors.verticalCenter: parent.verticalCenter
        spacing: 9 * root.u
        Repeater {
            model: 26
            Rectangle {
                width: (index % 5 === 0 ? 22 : 11) * root.u
                height: 1
                color: root.cEdgeHot
                opacity: index % 5 === 0 ? 0.9 : 0.5
            }
        }
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 34 * root.u
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 52 * root.u
        spacing: 2 * root.u
        Repeater {
            model: 34
            Rectangle {
                width: ((index * 7919) % 4 + 1) * root.u
                height: 24 * root.u
                color: root.cCrimson
                opacity: ((index * 5381) % 10) > 3 ? 0.85 : 0.25
            }
        }
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 34 * root.u
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 30 * root.u
        text: "NETRUNNER // SESSION LOCKED"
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
        text: root.failedAttempts > 0
              ? "ATTEMPTS REJECTED · " + root.failedAttempts
              : "NODE KB-7734 · UPLINK V4.0.0"
        font.family: root.mono
        font.pixelSize: 10 * root.u
        font.letterSpacing: 2
        color: root.failedAttempts > 0 ? root.cYellow : root.cDim
    }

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
                color: root.accent
                anchors.top: parent.isTop ? parent.top : undefined
                anchors.bottom: parent.isTop ? undefined : parent.bottom
                Behavior on color { ColorAnimation { duration: 220 } }
            }
            Rectangle {
                width: 1; height: parent.height
                color: root.accent
                anchors.left: parent.isLeft ? parent.left : undefined
                anchors.right: parent.isLeft ? undefined : parent.right
                Behavior on color { ColorAnimation { duration: 220 } }
            }
        }
    }

    // =============== Horloge ===============
    QtObject { id: clock; property var now: new Date() }
    Timer { interval: 5000; running: true; repeat: true; onTriggered: clock.now = new Date() }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: root.height * 0.14
        spacing: 4 * root.u

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: font.letterSpacing / 2
            text: Qt.formatDateTime(clock.now, "HH:mm")
            font.family: root.mono
            font.pixelSize: 76 * root.u
            font.bold: true
            font.letterSpacing: 10 * root.u
            color: root.cText
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: font.letterSpacing / 2
            // Locale figée en anglais : l'interface est en anglais, la date doit suivre,
            // quel que soit LC_TIME.
            text: clock.now.toLocaleDateString(Qt.locale("en_US"), "dddd d MMMM").toUpperCase()
            font.family: root.mono
            font.pixelSize: 12 * root.u
            font.letterSpacing: 5
            color: root.cDim
        }
    }

    // =============== Scène centrale ===============
    Item {
        id: stage
        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.height * 0.06
        width: Math.min(root.width * 0.62, 760 * root.u)
        height: Math.min(root.height * 0.46, 420 * root.u)

        SequentialAnimation {
            id: denyShake
            NumberAnimation { target: stage; property: "anchors.horizontalCenterOffset"; to:  9; duration: 55 }
            NumberAnimation { target: stage; property: "anchors.horizontalCenterOffset"; to: -9; duration: 55 }
            NumberAnimation { target: stage; property: "anchors.horizontalCenterOffset"; to:  5; duration: 55 }
            NumberAnimation { target: stage; property: "anchors.horizontalCenterOffset"; to:  0; duration: 70 }
        }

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

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 14 * root.u
            text: "‹ ‹ ‹ ‹ ‹ ‹ ‹ ‹     › › › › › › › ›"
            font.family: root.mono
            font.pixelSize: 12 * root.u
            color: root.accent
            opacity: 0.85
            Behavior on color { ColorAnimation { duration: 220 } }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 32 * root.u
            text: "\\\\\\\\\\\\\\  ▪  ///////"
            font.family: root.mono
            font.pixelSize: 11 * root.u
            color: root.cEdgeHot
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 24 * root.u
            text: "///////  ▪  \\\\\\\\\\\\\\"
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

        Column {
            anchors.centerIn: parent
            width: parent.width * 0.72
            spacing: 22 * root.u

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.horizontalCenterOffset: font.letterSpacing / 2
                text: "NETRUNNER"
                font.family: root.mono
                font.pixelSize: 34 * root.u
                font.bold: true
                font.letterSpacing: 12 * root.u
                color: root.accent
                Behavior on color { ColorAnimation { duration: 220 } }
            }

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                height: 54 * root.u

                ChamferBox {
                    anchors.fill: parent
                    cut: 14 * root.u
                    lineW: 1.5
                    stroke: root.errorState ? root.cYellow
                          : (passwordInput.activeFocus ? root.cCrimson : root.cEdge)
                    fillColor: root.cVoid
                    Behavior on stroke { ColorAnimation { duration: 180 } }
                }

                Rectangle {
                    width: 70 * root.u
                    height: parent.height - 4
                    y: 2
                    visible: root.authenticatingPassword
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.5; color: Qt.rgba(1, 0.30, 0.44, 0.30) }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                    NumberAnimation on x {
                        running: root.authenticatingPassword
                        loops: Animation.Infinite
                        from: 2
                        to: stage.width * 0.72 - 70 * root.u
                        duration: 900
                    }
                }

                TextInput {
                    id: passwordInput
                    anchors.fill: parent
                    anchors.leftMargin: 22 * root.u
                    anchors.rightMargin: (22 * root.u) + (root.fingerprintConfigured ? 30 * root.u : 0)
                    verticalAlignment: TextInput.AlignVCenter
                    activeFocusOnPress: true
                    clip: true
                    enabled: root.inputEnabled && !root.authenticatingPassword
                    readOnly: root.authenticatingPassword
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    passwordMaskDelay: 0
                    font.family: root.mono
                    font.pixelSize: 20 * root.u
                    font.letterSpacing: 6
                    color: root.cText
                    selectionColor: root.cEdgeHot
                    selectedTextColor: root.cText
                    cursorVisible: activeFocus && !root.authenticatingPassword && text.length > 0
                    cursorDelegate: Rectangle {
                        width: 2
                        color: root.cCrimson
                        visible: passwordInput.cursorVisible
                    }

                    onTextChanged: {
                        if (!root.syncingPasswordText) root.passwordTextEdited(text)
                        if (text.length > 0) root.wakeRequested()
                        if (text.length > 0 && root.failureMessage.length > 0) root.clearFailureRequested()
                    }

                    onAccepted: {
                        var submitted = root.passwordText
                        root.passwordTextEdited("")
                        if (submitted.length > 0) root.submitPassword(submitted)
                    }

                    Keys.onPressed: function (event) {
                        root.wakeRequested()
                        if (event.key === Qt.Key_Escape
                            || (event.modifiers & Qt.ControlModifier && event.key === Qt.Key_U)) {
                            root.passwordTextEdited("")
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
                        visible: passwordInput.text.length === 0
                    }
                }

                Text {
                    objectName: "fingerprintIndicator"
                    anchors.right: parent.right
                    anchors.rightMargin: 20 * root.u
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.fingerprintConfigured
                    text: "󰈷"
                    font.family: root.mono
                    font.pixelSize: 20 * root.u
                    color: root.cDim
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6 * root.u

                Repeater {
                    model: 12
                    Item {
                        readonly property bool lit: passwordInput.text.length > index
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
                            text: ["1C","55","BD","E9","7A","FF","A0","3D","C5","88","F3","2B"][index]
                            font.family: root.mono
                            font.pixelSize: 10 * root.u
                            font.bold: true
                            color: parent.lit ? root.cVoid : root.cEdgeHot
                        }
                    }
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 9 * root.u

                Rectangle {
                    width: 8 * root.u; height: 8 * root.u
                    color: root.accent
                    anchors.verticalCenter: parent.verticalCenter
                    Behavior on color { ColorAnimation { duration: 220 } }

                    SequentialAnimation on opacity {
                        running: root.authenticatingPassword
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.2; duration: 350 }
                        NumberAnimation { to: 1.0; duration: 350 }
                    }
                }

                Text {
                    text: root.authenticatingPassword
                          ? "VERIFYING CREDENTIALS…"
                          : (root.errorState ? root.failureMessage.toUpperCase()
                                             : "SESSION LOCKED — IDENTIFY YOURSELF")
                    font.family: root.mono
                    font.pixelSize: 12 * root.u
                    font.letterSpacing: 2
                    color: root.errorState ? root.cYellow : root.cDim
                    anchors.verticalCenter: parent.verticalCenter
                    Behavior on color { ColorAnimation { duration: 220 } }
                }
            }
        }
    }
}
