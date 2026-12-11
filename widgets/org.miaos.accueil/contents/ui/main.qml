/*
 * MiaOS — fond animé de l'écran de connexion (Plasma Login Manager).
 * Salutation selon l'heure (« Bom dia / Boa tarde / Boa noite »), heure + date en haut à droite,
 * anneaux HUD qui tournent lentement, barre de balayage. La carte de mot de passe est celle de KDE.
 */
import QtQuick
import QtQuick.Effects
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root

    readonly property color accent: "#5CF2FF"
    readonly property color bleu: "#1E7BFF"
    readonly property color texte: "#DFF7FF"
    readonly property string nom: root.configuration.nom || "{{PRENOM}}"
    readonly property real e: Math.min(width, height)   // échelle

    property date maintenant: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.maintenant = new Date() }

    function salutation(h) {
        if (h >= 5 && h < 12) return "Bom dia";
        if (h >= 12 && h < 19) return "Boa tarde";
        return "Boa noite";
    }

    Rectangle { anchors.fill: parent; color: "#010308" }
    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl("../images/fond.png")
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    Rectangle {   // assombrit légèrement les bords
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.35) }
            GradientStop { position: 0.4; color: Qt.rgba(0, 0, 0, 0.05) }
            GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.45) }
        }
    }

    // Anneaux HUD centrés, qui tournent lentement en sens opposés
    component Arcs: Canvas {
        property real rayon
        property real epaisseur: 2
        property color couleur: root.accent
        property var segments: []   // [[début°, longueur°], …]
        width: rayon * 2 + 20; height: width
        anchors.centerIn: parent
        onPaint: {
            const c = getContext("2d");
            c.reset();
            c.strokeStyle = couleur; c.lineWidth = epaisseur; c.lineCap = "round";
            for (const [a, l] of segments) {
                c.beginPath();
                c.arc(width / 2, height / 2, rayon, a * Math.PI / 180, (a + l) * Math.PI / 180);
                c.stroke();
            }
        }
        onRayonChanged: requestPaint()
    }
    Item {
        anchors.fill: parent
        opacity: 0.55
        Arcs {
            rayon: root.e * 0.44
            segments: [[10, 50], [95, 20], [150, 70], [250, 35], [300, 25]]
            RotationAnimator on rotation { from: 0; to: 360; duration: 90000; loops: Animation.Infinite }
        }
        Arcs {
            rayon: root.e * 0.47
            epaisseur: 1
            couleur: root.bleu
            segments: [[0, 120], [180, 90]]
            RotationAnimator on rotation { from: 360; to: 0; duration: 140000; loops: Animation.Infinite }
        }
    }

    // Barre de balayage lumineuse, toutes les 9 secondes
    Rectangle {
        id: balayage
        width: parent.width; height: root.e * 0.12
        opacity: 0.35
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.9; color: Qt.rgba(0.36, 0.95, 1, 0.10) }
            GradientStop { position: 1; color: Qt.rgba(0.36, 0.95, 1, 0.45) }
        }
        SequentialAnimation on y {
            loops: Animation.Infinite
            NumberAnimation { from: -balayage.height; to: root.height; duration: 4500; easing.type: Easing.InOutSine }
            PauseAnimation { duration: 4500 }
        }
    }

    // Salutation en haut à gauche
    Row {
        x: root.e * 0.05; y: root.e * 0.05
        spacing: root.e * 0.02
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "black"; shadowBlur: 0.6; shadowOpacity: 0.9; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
        Image {
            source: Qt.resolvedUrl("../images/logo.svg")
            width: root.e * 0.085; height: width
            sourceSize: Qt.size(width * 2, height * 2)
            anchors.verticalCenter: parent.verticalCenter
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Text {
                text: root.salutation(root.maintenant.getHours()) + " " + root.nom
                color: "white"; font.pixelSize: root.e * 0.045; font.weight: Font.Light
            }
            Text {
                text: "MiaOS ONLINE · PRONTO"
                color: root.accent; font.pixelSize: root.e * 0.016; font.letterSpacing: root.e * 0.004
            }
        }
    }

    // Heure et date en haut à droite (portugais)
    Column {
        anchors.right: parent.right; anchors.rightMargin: root.e * 0.05
        y: root.e * 0.04
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "black"; shadowBlur: 0.6; shadowOpacity: 0.9; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
        Text {
            anchors.right: parent.right
            text: Qt.formatTime(root.maintenant, "HH:mm")
            color: "white"; font.pixelSize: root.e * 0.09; font.weight: Font.ExtraLight
        }
        Text {
            anchors.right: parent.right
            text: Qt.locale("pt_PT").toString(root.maintenant, "dddd, d 'de' MMMM")
            color: root.accent; font.pixelSize: root.e * 0.022
        }
    }
}
