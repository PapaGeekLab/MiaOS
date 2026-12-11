/*
 * MiaOS — bouton et menu « Démarrer » façon XP 2026 (cyan hologramme).
 * Bouton : pilule dégradée cyan → bleu avec halo, logo MiaOS.
 * Menu : en-tête avatar + nom, colonne gauche (applis), colonne droite (emplacements),
 * pied avec verrouiller / fermer la session / redémarrer / arrêter.
 */
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.private.sessions as Sessions
import org.kde.coreaddons as KCoreAddons

PlasmoidItem {
    id: root

    readonly property color accent: "#5CF2FF"
    readonly property color bleu: "#1E7BFF"
    readonly property color nuit: "#0B2A4A"
    readonly property color texte: "#DFF7FF"
    readonly property color texteDoux: "#8FBCD6"
    readonly property url logo: Qt.resolvedUrl("../images/logo.svg")
    readonly property real u: Kirigami.Units.gridUnit

    preferredRepresentation: compactRepresentation
    Plasmoid.icon: "start-here"
    toolTipMainText: "Démarrer"
    toolTipSubText: "Applications, documents et arrêt"

    // ── lancement de commandes ────────────────────────────────────────
    P5Support.DataSource {
        id: exe
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
    }
    function run(cmd) { exe.connectSource(cmd); root.expanded = false }
    function app(id) { run("kstart --application " + id) }

    // ── mode tablette (Type Cover détaché) : barre plus haute pour le doigt ──
    readonly property int hauteurBureau: 48
    readonly property int hauteurTablette: 64
    function ajusteBarre() {
        var h = Kirigami.Settings.tabletMode ? hauteurTablette : hauteurBureau
        exe.connectSource("qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "
            + "'panels().forEach(function(p){ if (p.location == \"bottom\" && p.height != " + h + ") p.height = " + h + "; })'")
    }
    Connections {
        target: Kirigami.Settings
        function onTabletModeChanged() { root.ajusteBarre() }
    }
    Component.onCompleted: if (Kirigami.Settings.tabletMode) ajusteBarre()

    Sessions.SessionManagement { id: session }
    KCoreAddons.KUser { id: kuser }

    // ── bouton dans la barre ──────────────────────────────────────────
    compactRepresentation: MouseArea {
        id: bouton
        hoverEnabled: true
        // largeur = pastille du logo + texte « Démarrer » + marges (le texte n'est jamais coupé)
        TextMetrics { id: mesure; text: "Démarrer"; font.bold: true; font.italic: true; font.pixelSize: Math.round((bouton.height - 8) * 0.42) }
        Layout.minimumWidth: Math.max(Math.round(root.u * 6.8), Math.ceil((bouton.height - 8) + mesure.advanceWidth + root.u * 1.3 + 12))
        Layout.preferredWidth: Layout.minimumWidth
        Layout.fillHeight: true
        onClicked: root.expanded = !root.expanded

        Rectangle {
            id: pilule
            anchors.fill: parent
            anchors.topMargin: 4; anchors.bottomMargin: 4; anchors.leftMargin: 2; anchors.rightMargin: 2
            radius: height / 2
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: bouton.pressed ? "#3FC9DA" : root.accent }
                GradientStop { position: 1.0; color: bouton.pressed ? "#145BC0" : root.bleu }
            }
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, bouton.containsMouse || root.expanded ? 0.85 : 0.5)
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: root.accent
                shadowBlur: bouton.containsMouse || root.expanded ? 1.0 : 0.6
                shadowOpacity: bouton.containsMouse || root.expanded ? 0.95 : 0.6
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 0
            }

            // reflet « gel » façon XP sur la moitié haute
            Rectangle {
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                height: parent.height * 0.45
                radius: height / 2
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.45) }
                    GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0.05) }
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 3
                anchors.rightMargin: root.u * 0.7
                spacing: root.u * 0.35
                Rectangle {   // pastille sombre qui porte le logo
                    Layout.preferredHeight: pilule.height - 6
                    Layout.preferredWidth: Layout.preferredHeight
                    radius: width / 2
                    color: "#010308"
                    border.color: Qt.rgba(1, 1, 1, 0.7)
                    Image {
                        anchors.fill: parent; anchors.margins: 2
                        source: root.logo
                        sourceSize: Qt.size(width * 2, height * 2)
                        smooth: true
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: "Démarrer"
                    color: "#02152B"
                    font.bold: true
                    font.italic: true
                    font.pixelSize: Math.round(pilule.height * 0.42)
                    elide: Text.ElideRight
                }
            }
        }
    }

    // ── menu ──────────────────────────────────────────────────────────
    fullRepresentation: Item {
        id: menu
        Layout.preferredWidth: root.u * 29
        Layout.preferredHeight: root.u * 31
        Layout.minimumWidth: root.u * 24
        Layout.minimumHeight: root.u * 26

        property bool tousLesProgrammes: false
        Connections {
            target: root
            function onExpandedChanged() {
                if (root.expanded) apparition.restart()
                else menu.tousLesProgrammes = false
            }
        }

        // Apparition holographique : scintillement, léger zoom et barre de balayage
        transformOrigin: Item.BottomLeft
        ParallelAnimation {
            id: apparition
            SequentialAnimation {
                NumberAnimation { target: menu; property: "opacity"; from: 0; to: 0.75; duration: 70 }
                NumberAnimation { target: menu; property: "opacity"; to: 0.2; duration: 50 }
                NumberAnimation { target: menu; property: "opacity"; to: 0.95; duration: 60 }
                NumberAnimation { target: menu; property: "opacity"; to: 0.5; duration: 40 }
                NumberAnimation { target: menu; property: "opacity"; to: 1; duration: 130 }
            }
            NumberAnimation { target: menu; property: "scale"; from: 0.96; to: 1; duration: 280; easing.type: Easing.OutCubic }
            SequentialAnimation {
                PropertyAction { target: balayage; property: "visible"; value: true }
                NumberAnimation { target: balayage; property: "y"; from: -balayage.height; to: menu.height; duration: 480; easing.type: Easing.InOutQuad }
                PropertyAction { target: balayage; property: "visible"; value: false }
            }
        }

        // Fond verre sombre quasi opaque : garde les noms lisibles même
        // quand une fenêtre chargée se trouve derrière le menu.
        Rectangle {
            anchors.fill: parent
            anchors.margins: -root.u * 0.3
            radius: 10
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0.043, 0.165, 0.29, 0.88) }   // #0B2A4A
                GradientStop { position: 1; color: Qt.rgba(0.004, 0.012, 0.031, 0.92) }  // #010308
            }
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // En-tête : avatar + nom
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: root.u * 4
                radius: 8
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.rgba(0.12, 0.48, 1, 0.18) }
                    GradientStop { position: 1; color: Qt.rgba(0.04, 0.16, 0.29, 0.15) }
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: root.u * 0.6
                    layer.enabled: true
                    layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "black"; shadowBlur: 0.5; shadowOpacity: 0.95; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
                    spacing: root.u * 0.7
                    Rectangle {
                        Layout.preferredWidth: root.u * 2.8
                        Layout.preferredHeight: root.u * 2.8
                        radius: 8
                        color: "#010308"
                        border.color: root.accent
                        border.width: 2
                        clip: true
                        Image {
                            anchors.fill: parent; anchors.margins: 3
                            source: kuser.faceIconUrl.toString() !== "" ? kuser.faceIconUrl : root.logo
                            sourceSize: Qt.size(width * 2, height * 2)
                            fillMode: Image.PreserveAspectCrop
                        }
                    }
                    ColumnLayout {
                        spacing: 0
                        Text {
                            text: kuser.fullName || kuser.loginName
                            color: "white"; font.bold: true; font.pixelSize: root.u * 1.1
                        }
                        Text {
                            text: "MiaOS ONLINE · PRONTO"
                            color: root.accent; font.pixelSize: root.u * 0.6; font.letterSpacing: 2
                        }
                    }
                    Item { Layout.fillWidth: true }
                }
            }
            Rectangle {   // liseré lumineux (l'orange XP devient cyan)
                Layout.fillWidth: true
                Layout.preferredHeight: 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 0.5; color: root.accent }
                    GradientStop { position: 1; color: "transparent" }
                }
            }

            // Corps : deux colonnes
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.topMargin: root.u * 0.4
                spacing: 0

                // Colonne gauche — applications
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 50
                    Layout.fillHeight: true
                    radius: 6
                    color: Qt.rgba(0.36, 0.95, 1, 0.04)
                    border.color: Qt.rgba(0.36, 0.95, 1, 0.15)

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: root.u * 0.3
                        spacing: 2
                        visible: !menu.tousLesProgrammes

                        Entree { icone: "firefox"; titre: "Internet"; detail: "Firefox"; grand: true; onActive: root.app("org.mozilla.firefox") }
                        Entree { icone: "kmail"; titre: "Mail"; detail: "KMail"; grand: true; onActive: root.app("org.kde.kmail2") }
                        Separateur {}
                        Entree { icone: "gwenview"; titre: "Galerie"; detail: "Photos et images"; onActive: root.app("org.kde.gwenview") }
                        Entree { icone: "miaos-musique"; titre: "Musique"; detail: "Navidrome — Supersonic"; onActive: root.app("io.github.dweymouth.supersonic") }
                        Entree { icone: "miaos-jellyfin"; titre: "Films et séries"; detail: "Jellyfin"; onActive: root.app("org.jellyfin.JellyfinDesktop") }
                        Entree { icone: "miaos-maison"; titre: "Maison"; detail: "Home Assistant"; onActive: root.app("miaos-maison") }
                        Entree { icone: "miaos-serveur"; titre: "Serveur"; detail: "CasaOS — serveur de la maison"; onActive: root.app("miaos-serveur") }
                        Entree { icone: "preferences-system"; titre: "Paramètres"; detail: "Configuration du système"; onActive: root.app("systemsettings") }
                        Entree { icone: "help-browser"; titre: "Aide"; detail: "Centre d'aide"; onActive: root.app("org.kde.khelpcenter") }
                        Item { Layout.fillHeight: true }
                        Separateur {}
                        Entree {
                            icone: "go-next"; titre: "Tous les programmes"; fleche: true
                            onActive: menu.tousLesProgrammes = true
                        }
                    }

                    // Vue « Tous les programmes »
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: root.u * 0.3
                        spacing: 2
                        visible: menu.tousLesProgrammes

                        Entree { icone: "go-previous"; titre: "Retour"; onActive: menu.tousLesProgrammes = false }
                        Separateur {}
                        ListView {
                            id: liste
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            model: Kicker.AppsModel {
                                id: applis
                                flat: true
                                sorted: true
                                showSeparators: false
                                appletInterface: root
                            }
                            delegate: Entree {
                                required property int index
                                required property var model
                                width: ListView.view.width
                                icone: model.decoration
                                titre: model.display
                                onActive: { applis.trigger(index, "", null); root.expanded = false }
                            }
                            PC3.ScrollBar.vertical: PC3.ScrollBar {}
                        }
                    }
                }

                // Colonne droite — emplacements
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 50
                    Layout.fillHeight: true
                    radius: 6
                    color: Qt.rgba(0.12, 0.48, 1, 0.06)
                    border.color: Qt.rgba(0.36, 0.95, 1, 0.18)

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: root.u * 0.3
                        spacing: 2
                        Entree { icone: "folder-documents"; titre: "Documents"; onActive: root.run("xdg-open \"$(xdg-user-dir DOCUMENTS)\"") }
                        Entree { icone: "computer"; titre: "Ce PC"; onActive: root.run("dolphin --new-window /") }
                        Separateur {}
                        Entree { icone: "preferences-system"; titre: "Panneau de configuration"; onActive: root.app("systemsettings") }
                        Entree { icone: "printer"; titre: "Imprimantes"; onActive: root.run("kcmshell6 kcm_printer_manager") }
                        Separateur {}
                        Entree { icone: "system-search"; titre: "Rechercher"; onActive: root.run("qdbus-qt6 org.kde.krunner /App display") }
                        Entree { icone: "system-run"; titre: "Exécuter…"; onActive: root.run("qdbus-qt6 org.kde.krunner /App display") }
                        Item { Layout.fillHeight: true }
                    }
                }
            }

            // Pied : session
            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: root.u * 0.4
                Layout.preferredHeight: root.u * 2.8
                radius: 8
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.rgba(0.04, 0.16, 0.29, 0.15) }
                    GradientStop { position: 1; color: Qt.rgba(0.12, 0.48, 1, 0.16) }
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: root.u * 0.3
                    spacing: root.u * 0.3
                    Item { Layout.fillWidth: true }
                    BoutonSession { icone: "system-lock-screen"; titre: "Verrouiller"; teinte: root.accent; onActive: { root.expanded = false; session.lock() } }
                    BoutonSession { icone: "system-log-out"; titre: "Fermer la session"; teinte: "#FFB347"; onActive: { root.expanded = false; session.requestLogout() } }
                    BoutonSession { icone: "system-reboot"; titre: "Redémarrer"; teinte: "#3CB043"; onActive: { root.expanded = false; session.requestReboot() } }
                    BoutonSession { icone: "system-shutdown"; titre: "Arrêter"; teinte: "#FF4D5E"; onActive: { root.expanded = false; session.requestShutdown() } }
                }
            }
        }
        // Coins façon HUD holographique
        Repeater {
            model: 4
            Item {
                required property int index
                readonly property bool droite: index % 2 === 1
                readonly property bool bas: index > 1
                width: root.u * 1.2; height: width
                x: droite ? menu.width - width + 2 : -2
                y: bas ? menu.height - height + 2 : -2
                Rectangle { width: parent.width; height: 2; color: root.accent; y: parent.bas ? parent.height - 2 : 0 }
                Rectangle { width: 2; height: parent.height; color: root.accent; x: parent.droite ? parent.width - 2 : 0 }
                layer.enabled: true
                layer.effect: MultiEffect { shadowEnabled: true; shadowColor: root.accent; shadowBlur: 0.8; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
            }
        }

        // Lignes de balayage qui défilent lentement (seulement quand le menu est ouvert)
        Item {
            anchors.fill: parent
            clip: true
            z: 10
            Image {
                width: parent.width
                height: parent.height + 4
                source: Qt.resolvedUrl("../images/scanlines.svg")
                fillMode: Image.Tile
                NumberAnimation on y { from: 0; to: -4; duration: 500; loops: Animation.Infinite; running: root.expanded }
            }
        }

        // Barre lumineuse qui balaie le menu à l'ouverture
        Rectangle {
            id: balayage
            visible: false
            z: 11
            width: parent.width
            height: root.u * 3
            gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.85; color: Qt.rgba(0.36, 0.95, 1, 0.22) }
                GradientStop { position: 1; color: Qt.rgba(0.36, 0.95, 1, 0.75) }
            }
        }
    }

    // ── composants ────────────────────────────────────────────────────
    component Entree: MouseArea {
        id: e
        property var icone
        property string titre
        property string detail
        property bool grand: false
        property bool fleche: false
        signal active()
        Layout.fillWidth: true
        implicitHeight: root.u * (grand ? 2.9 : 2.3)
        hoverEnabled: true
        onClicked: active()

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: e.pressed ? Qt.rgba(0.36, 0.95, 1, 0.30) : Qt.rgba(0.36, 0.95, 1, 0.16)
            border.color: Qt.rgba(0.36, 0.95, 1, 0.55)
            visible: e.containsMouse || e.pressed
        }
        RowLayout {   // halo sombre : texte et icônes lisibles sur le verre clair
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "black"; shadowBlur: 0.5; shadowOpacity: 0.95; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
            anchors.fill: parent
            anchors.leftMargin: root.u * 0.4
            anchors.rightMargin: root.u * 0.4
            spacing: root.u * 0.5
            Kirigami.Icon {
                source: e.icone
                Layout.preferredWidth: e.grand ? root.u * 2.1 : root.u * 1.5
                Layout.preferredHeight: Layout.preferredWidth
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    Layout.fillWidth: true
                    text: e.titre
                    color: root.texte
                    font.bold: e.grand || e.fleche
                    font.pixelSize: root.u * 0.8
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    visible: e.detail !== ""
                    text: e.detail
                    color: root.texteDoux
                    font.pixelSize: root.u * 0.62
                    elide: Text.ElideRight
                }
            }
        }
    }

    component Separateur: Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: root.u * 0.5
        Layout.rightMargin: root.u * 0.5
        Layout.topMargin: 3
        Layout.bottomMargin: 3
        implicitHeight: 1
        color: Qt.rgba(0.36, 0.95, 1, 0.22)
    }

    component BoutonSession: MouseArea {
        id: bs
        property string icone
        property string titre
        property color teinte
        signal active()
        hoverEnabled: true
        onClicked: active()
        Layout.fillHeight: true
        implicitWidth: rangee.implicitWidth + root.u * 0.8
        PC3.ToolTip.text: titre
        PC3.ToolTip.visible: containsMouse
        PC3.ToolTip.delay: 600

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: Qt.rgba(1, 1, 1, bs.pressed ? 0.18 : 0.10)
            visible: bs.containsMouse || bs.pressed
        }
        RowLayout {
            id: rangee
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "black"; shadowBlur: 0.5; shadowOpacity: 0.95; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
            anchors.centerIn: parent
            spacing: root.u * 0.3
            Rectangle {
                Layout.preferredWidth: root.u * 1.6
                Layout.preferredHeight: root.u * 1.6
                radius: width / 2
                color: Qt.rgba(bs.teinte.r, bs.teinte.g, bs.teinte.b, 0.25)
                border.color: bs.teinte
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: root.u; height: root.u
                    source: bs.icone
                }
            }
            Text {
                visible: bs.titre === "Arrêter" || bs.titre === "Fermer la session"
                text: bs.titre
                color: "white"
                font.pixelSize: root.u * 0.7
            }
        }
    }
}
