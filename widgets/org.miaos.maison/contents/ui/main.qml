/*
 * MiaOS — carte en verre « Maison » (Home Assistant) :
 * températures / humidité par pièce, prises et lumières à basculer d'un toucher.
 * Les appels passent par ../code/ha.py (le jeton reste dans ~/.config/miaos/secrets.env).
 */
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    readonly property color accent: "#5CF2FF"
    readonly property color texte: "#DFF7FF"
    readonly property color texteDoux: "#9CC8E0"
    readonly property color ok: "#3CB043"
    readonly property color alerte: "#FFB347"
    readonly property real u: Kirigami.Units.gridUnit
    readonly property var fr: Qt.locale("fr_FR")

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    // ── configuration : « Nom|entité|entité » ─────────────────────────
    readonly property var pieces: Plasmoid.configuration.pieces.map(l => {
        const p = l.split("|"); return { nom: p[0], temp: (p[1] || "").trim(), hum: (p[2] || "").trim() };
    })
    readonly property var interrupteurs: Plasmoid.configuration.interrupteurs.map(l => {
        const p = l.split("|"); return { nom: p[0], id: (p[1] || "").trim() };
    })
    readonly property var toutesEntites: {
        const ids = [];
        pieces.forEach(p => { if (p.temp) ids.push(p.temp); if (p.hum) ids.push(p.hum); });
        interrupteurs.forEach(i => { if (i.id) ids.push(i.id); });
        return ids;
    }

    // ── données ───────────────────────────────────────────────────────
    property var etats: ({})        // id → { etat, unite }
    property bool connecte: false
    property bool charge: false
    property string erreur: ""

    readonly property string pont: "python3 '" + Qt.resolvedUrl("../code/ha.py").toString().replace("file://", "") + "'"
    P5Support.DataSource {
        id: exe
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source);
            let r;
            try { r = JSON.parse(data.stdout); } catch (e) { r = { ok: false, erreur: "réponse illisible" }; }
            if (source.indexOf(" etat ") < 0) { rafraichirBientot.restart(); return; }   // retour d'une bascule
            root.charge = true;
            root.connecte = r.ok;
            root.erreur = r.ok ? "" : r.erreur;
            if (r.ok) {
                const m = {};
                r.entites.forEach(e => m[e.id] = e);
                root.etats = m;
            }
        }
    }
    function actualiser() {
        if (toutesEntites.length) exe.connectSource(pont + " etat " + toutesEntites.join(" ") + " #" + Date.now());
    }
    function basculer(id) {
        // affichage immédiat, confirmé par l'actualisation qui suit
        const m = Object.assign({}, etats);
        if (m[id]) m[id] = { id: id, etat: m[id].etat === "on" ? "off" : "on", unite: "" };
        etats = m;
        exe.connectSource(pont + " bascule " + id + " #" + Date.now());
    }
    Timer { interval: 20000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.actualiser() }
    Timer { id: rafraichirBientot; interval: 900; onTriggered: root.actualiser() }
    onToutesEntitesChanged: actualiser()

    function valeur(id) {
        const e = etats[id];
        if (!e || e.etat === "unknown" || e.etat === "unavailable" || isNaN(Number(e.etat))) return null;
        return Number(e.etat);
    }
    function ouvrirHA() { exe.connectSource("kstart --application miaos-maison #" + Date.now()) }

    // ── affichage ─────────────────────────────────────────────────────
    fullRepresentation: ColumnLayout {
        Layout.preferredWidth: root.u * 17
        Layout.preferredHeight: implicitHeight
        spacing: root.u * 0.8

        Carte {
            ColumnLayout {
                Layout.fillWidth: true
                spacing: root.u * 0.5

                // En-tête : toucher → ouvre Home Assistant
                RowLayout {
                    Layout.fillWidth: true
                    spacing: root.u * 0.5
                    Kirigami.Icon { source: "miaos-maison"; fallback: "go-home"; Layout.preferredWidth: root.u * 1.6; Layout.preferredHeight: root.u * 1.6 }
                    Text { text: "Maison"; color: root.texte; font.bold: true; font.pixelSize: root.u * 0.95; Layout.fillWidth: true }
                    Text {
                        text: !root.charge ? "connexion…" : root.connecte ? "en ligne" : "hors ligne"
                        color: root.connecte ? root.texteDoux : root.alerte; font.pixelSize: root.u * 0.7
                    }
                    Rectangle {
                        Layout.preferredWidth: root.u * 0.6; Layout.preferredHeight: width; radius: width / 2
                        color: root.connecte ? root.ok : root.alerte
                        layer.enabled: true
                        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: root.connecte ? root.ok : root.alerte; shadowBlur: 1; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
                    }
                    TapHandler { onTapped: root.ouvrirHA() }
                }
                Text {
                    visible: root.charge && !root.connecte
                    text: root.erreur === "jeton absent" ? "Jeton manquant : lance outils/enregistre-secret.sh HA_TOKEN"
                                                         : "Home Assistant injoignable (" + root.erreur + ")"
                    color: root.alerte; font.pixelSize: root.u * 0.7
                    wrapMode: Text.WordWrap; Layout.fillWidth: true
                }
                Ligne {}

                // Températures par pièce
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: root.u * 0.8
                    rowSpacing: root.u * 0.4
                    Repeater {
                        model: root.pieces
                        ColumnLayout {
                            required property var modelData
                            readonly property var t: root.valeur(modelData.temp)
                            readonly property var h: root.valeur(modelData.hum)
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            spacing: 0
                            Text { text: modelData.nom; color: root.texteDoux; font.pixelSize: root.u * 0.7; elide: Text.ElideRight; Layout.fillWidth: true }
                            RowLayout {
                                spacing: root.u * 0.4
                                Text {
                                    text: parent.parent.t === null ? "—" : parent.parent.t.toLocaleString(root.fr, "f", 1) + "°"
                                    color: "white"; font.pixelSize: root.u * 1.35; font.weight: Font.Light
                                }
                                Text {
                                    visible: parent.parent.h !== null
                                    text: parent.parent.h === null ? "" : Math.round(parent.parent.h) + " %"
                                    color: root.accent; font.pixelSize: root.u * 0.7
                                    Layout.alignment: Qt.AlignBaseline
                                }
                            }
                        }
                    }
                }
                Ligne {}

                // Interrupteurs
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: root.u * 0.4
                    rowSpacing: root.u * 0.4
                    Repeater {
                        model: root.interrupteurs
                        Rectangle {
                            id: tuile
                            required property var modelData
                            readonly property string etat: root.etats[modelData.id] ? root.etats[modelData.id].etat : ""
                            readonly property bool allume: etat === "on"
                            readonly property bool dispo: etat === "on" || etat === "off"
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: root.u * 2.4
                            radius: 8
                            opacity: dispo ? 1 : 0.4
                            color: allume ? Qt.rgba(0.36, 0.95, 1, appui.pressed ? 0.32 : 0.18) : Qt.rgba(1, 1, 1, appui.pressed ? 0.14 : 0.05)
                            border.color: allume ? root.accent : Qt.rgba(0.36, 0.95, 1, 0.25)
                            Behavior on color { ColorAnimation { duration: 150 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: root.u * 0.6; anchors.rightMargin: root.u * 0.5
                                spacing: root.u * 0.45
                                Rectangle {   // voyant
                                    Layout.preferredWidth: root.u * 0.5; Layout.preferredHeight: width; radius: width / 2
                                    color: tuile.allume ? root.accent : Qt.rgba(1, 1, 1, 0.25)
                                    layer.enabled: tuile.allume
                                    layer.effect: MultiEffect { shadowEnabled: true; shadowColor: root.accent; shadowBlur: 1; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
                                }
                                Text {
                                    text: tuile.modelData.nom
                                    color: tuile.allume ? "white" : root.texteDoux
                                    font.pixelSize: root.u * 0.78; font.bold: tuile.allume
                                    elide: Text.ElideRight; Layout.fillWidth: true
                                }
                            }
                            MouseArea {
                                id: appui
                                anchors.fill: parent
                                enabled: tuile.dispo
                                onClicked: root.basculer(tuile.modelData.id)
                            }
                        }
                    }
                }
            }
        }
        Item { Layout.fillHeight: true }
    }

    component Ligne: Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.rgba(0.36, 0.95, 1, 0.3) }

    // ── carte en verre (même style que org.miaos.cartes) ──
    component Carte: Item {
        id: carte
        default property alias contenu: zone.data
        Layout.fillWidth: true
        implicitHeight: zone.implicitHeight + root.u * 1.6

        Rectangle {
            anchors.fill: parent
            radius: 12
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0.04, 0.16, 0.29, 0.38) }
                GradientStop { position: 1; color: Qt.rgba(0.004, 0.012, 0.03, 0.48) }
            }
            border.color: Qt.rgba(0.36, 0.95, 1, 0.45)
        }
        Item {
            anchors.fill: parent; anchors.margins: 1
            clip: true
            Image { anchors.fill: parent; source: Qt.resolvedUrl("../images/scanlines.svg"); fillMode: Image.Tile }
        }
        Repeater {
            model: 4
            Item {
                required property int index
                readonly property bool droite: index % 2 === 1
                readonly property bool bas: index > 1
                width: root.u * 0.9; height: width
                x: droite ? carte.width - width + 2 : -2
                y: bas ? carte.height - height + 2 : -2
                Rectangle { width: parent.width; height: 2; color: root.accent; y: parent.bas ? parent.height - 2 : 0 }
                Rectangle { width: 2; height: parent.height; color: root.accent; x: parent.droite ? parent.width - 2 : 0 }
            }
        }
        ColumnLayout {
            id: zone
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: root.u * 0.8 }
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "black"; shadowBlur: 0.5; shadowOpacity: 0.9; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
        }
    }
}
