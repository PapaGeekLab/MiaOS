/*
 * MiaOS — colonne de cartes en verre pour le bureau :
 * horloge + date + météo (Open-Meteo), en cours de lecture (MPRIS), médias (Jellyfin), stockage, état du système.
 */
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.mpris as Mpris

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

    // ── données ───────────────────────────────────────────────────────
    property date maintenant: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.maintenant = new Date() }

    property var etat: ({})
    readonly property string sonde: "sh '" + Qt.resolvedUrl("../code/etat.sh").toString().replace("file://", "") + "'"
    P5Support.DataSource {
        id: exe
        engine: "executable"
        onNewData: (source, data) => {
            if (source !== root.sonde) { disconnectSource(source); return; }
            const r = {};
            data.stdout.trim().split("\n").forEach(l => {
                const i = l.indexOf("="); if (i < 0) return;
                const v = l.slice(i + 1); r[l.slice(0, i)] = isNaN(Number(v)) ? v : Number(v);
            });
            root.etat = r;
            disconnectSource(source);
        }
    }
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: exe.connectSource(root.sonde) }

    property string ville: Plasmoid.configuration.ville
    property real lat: NaN
    property real lon: NaN
    property string lieu: ""
    property var meteo: null
    onVilleChanged: geocoder()
    Component.onCompleted: geocoder()

    function requete(url, rappel) {
        const x = new XMLHttpRequest();
        x.onreadystatechange = () => {
            if (x.readyState === XMLHttpRequest.DONE && x.status === 200) {
                try { rappel(JSON.parse(x.responseText)); } catch (e) {}
            }
        };
        x.open("GET", url);
        x.send();
    }
    function geocoder() {
        meteo = null;
        if (!ville) return;
        requete("https://geocoding-api.open-meteo.com/v1/search?count=1&language=fr&name=" + encodeURIComponent(ville), d => {
            if (!d.results || !d.results.length) return;
            lat = d.results[0].latitude; lon = d.results[0].longitude; lieu = d.results[0].name;
            actualiserMeteo();
        });
    }
    function actualiserMeteo() {
        if (isNaN(lat)) return;
        requete("https://api.open-meteo.com/v1/forecast?timezone=auto&current=temperature_2m,weather_code,is_day"
                + "&daily=temperature_2m_max,temperature_2m_min&forecast_days=1&latitude=" + lat + "&longitude=" + lon,
                d => { root.meteo = d; });
    }
    Timer { interval: 15 * 60000; running: true; repeat: true; onTriggered: root.actualiserMeteo() }

    // Codes météo WMO → libellé + icône
    function decrire(code, jour) {
        const t = [
            [[0], "Ciel dégagé", jour ? "weather-clear" : "weather-clear-night"],
            [[1, 2], "Peu nuageux", jour ? "weather-few-clouds" : "weather-few-clouds-night"],
            [[3], "Couvert", "weather-overcast"],
            [[45, 48], "Brouillard", "weather-fog"],
            [[51, 53, 55, 56, 57], "Bruine", "weather-showers-scattered"],
            [[61, 63, 65, 66, 67, 80, 81, 82], "Pluie", "weather-showers"],
            [[71, 73, 75, 77, 85, 86], "Neige", "weather-snow"],
            [[95, 96, 99], "Orage", "weather-storm"]];
        for (const [codes, nom, icone] of t) if (codes.includes(code)) return { nom: nom, icone: icone };
        return { nom: "—", icone: "weather-none-available" };
    }

    // ── serveur de la maison : Glances + Uptime Kuma (réseau local, sans jeton) ──
    readonly property string serveur: "http://{{SERVEUR_IP}}"
    property var srv: ({})          // cpu, mem, temp, uptime, disques[]
    property bool srvEnLigne: false
    property var kuma: null         // { total, enPanne: [noms] }
    function requeteBrute(url, rappel, echec) {
        const x = new XMLHttpRequest();
        x.timeout = 8000;
        x.onreadystatechange = () => {
            if (x.readyState !== XMLHttpRequest.DONE) return;
            if (x.status === 200) { try { rappel(JSON.parse(x.responseText)); return; } catch (e) {} }
            if (echec) echec();
        };
        x.open("GET", url);
        x.send();
    }
    function actualiserServeur() {
        const g = serveur + ":61208/api/4/";
        requeteBrute(g + "quicklook", q => {
            srvEnLigne = true;
            const m = Object.assign({}, srv); m.cpu = q.cpu; m.mem = q.mem; srv = m;
        }, () => { srvEnLigne = false; });
        requeteBrute(g + "fs", l => {
            const m = Object.assign({}, srv);
            m.disques = l.filter(f => f.mnt_point.indexOf("/media/") === 0)
                         .map(f => ({ nom: f.mnt_point.split("/").pop(), pc: f.percent, taille: f.size }))
                         .sort((a, b) => a.nom.localeCompare(b.nom));
            srv = m;
        });
        requeteBrute(g + "sensors", l => {
            const p = l.find(c => c.label === "Package id 0") || l.find(c => c.type === "temperature_core");
            const m = Object.assign({}, srv); m.temp = p ? p.value : undefined; srv = m;
        });
        requeteBrute(g + "uptime", u => {
            const j = /^(\d+) day/.exec(u);
            const m = Object.assign({}, srv); m.uptime = j ? j[1] + " j" : String(u).split(":").slice(0, 2).join(" h ") ; srv = m;
        });
    }
    function actualiserKuma() {
        const k = serveur + ":3001/api/status-page/";
        requeteBrute(k + "default", page => {
            const noms = {};
            page.publicGroupList.forEach(gr => gr.monitorList.forEach(m => noms[m.id] = m.name));
            requeteBrute(k + "heartbeat/default", hb => {
                const enPanne = [];
                let total = 0;
                for (const id in hb.heartbeatList) {
                    const l = hb.heartbeatList[id];
                    if (!l.length) continue;
                    total++;
                    if (l[l.length - 1].status !== 1) enPanne.push(noms[id] || ("sonde " + id));
                }
                kuma = { total: total, enPanne: enPanne };
            }, () => { kuma = null; });
        }, () => { kuma = null; });
    }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.actualiserServeur() }
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.actualiserKuma() }
    readonly property bool systemeSain: etat.echecs === 0 && (!kuma || kuma.enPanne.length === 0) && !(etat.docteur > 0)
    function ouvrir(appli) { exe.connectSource("kstart --application " + appli + " #" + Date.now()) }
    function teinte(pc) { return pc >= 90 ? root.alerte : root.accent }

    // ── en cours de lecture : lecteur MPRIS actif (Supersonic, Jellyfin, Haruna, Firefox…) ──
    Mpris.Mpris2Model { id: lecteurs }
    readonly property var lecteur: lecteurs.currentPlayer
    readonly property bool enLecture: lecteur !== null && lecteur.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property bool lecteurVisible: lecteur !== null && lecteur.track !== ""
                                           && lecteur.playbackStatus !== Mpris.PlaybackStatus.Stopped

    // ── médias du serveur : à reprendre + nouveautés (miaos-medias carte, lecture seule) ──
    property var medias: null
    readonly property string sondeMedias: "$HOME/.local/bin/miaos-medias carte"
    P5Support.DataSource {
        id: exeMedias
        engine: "executable"
        onNewData: (source, data) => {
            if (source === root.sondeMedias && data["exit code"] === 0) {
                try { root.medias = JSON.parse(data.stdout); } catch (e) {}
            }
            disconnectSource(source);
        }
    }
    Timer { interval: 10 * 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: exeMedias.connectSource(root.sondeMedias) }
    function regarder(id) { exeMedias.connectSource("$HOME/.local/bin/miaos-medias regarde " + id + " #" + Date.now()) }

    function go(octets) { return (octets / 1e9).toLocaleString(fr, "f", 0) + " Go"; }

    // ── affichage ─────────────────────────────────────────────────────
    fullRepresentation: ColumnLayout {
        Layout.preferredWidth: root.u * 17
        Layout.preferredHeight: implicitHeight
        spacing: root.u * 0.8

        // Horloge, date, météo
        Carte {
            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true
                Text {
                    text: Qt.formatTime(root.maintenant, "HH:mm")
                    color: "white"; font.pixelSize: root.u * 3.4; font.weight: Font.Light
                }
                Text {
                    text: { const s = root.fr.toString(root.maintenant, "dddd d MMMM"); return s.charAt(0).toUpperCase() + s.slice(1); }
                    color: root.accent; font.pixelSize: root.u * 0.95; font.letterSpacing: 1
                }
                Rectangle { Layout.fillWidth: true; Layout.topMargin: root.u * 0.6; Layout.bottomMargin: root.u * 0.6; implicitHeight: 1; color: Qt.rgba(0.36, 0.95, 1, 0.3) }
                RowLayout {
                    spacing: root.u * 0.6
                    visible: root.meteo !== null
                    readonly property var d: root.meteo ? root.decrire(root.meteo.current.weather_code, root.meteo.current.is_day) : null
                    Kirigami.Icon { source: parent.d ? parent.d.icone : ""; Layout.preferredWidth: root.u * 2.6; Layout.preferredHeight: root.u * 2.6 }
                    ColumnLayout {
                        spacing: 0
                        Text {
                            text: root.meteo ? Math.round(root.meteo.current.temperature_2m) + " °C · " + (parent.parent.d ? parent.parent.d.nom : "") : ""
                            color: root.texte; font.pixelSize: root.u * 1.05; font.bold: true
                        }
                        Text {
                            text: root.meteo ? root.lieu + " · " + Math.round(root.meteo.daily.temperature_2m_min[0]) + "° / " + Math.round(root.meteo.daily.temperature_2m_max[0]) + "°" : ""
                            color: root.texteDoux; font.pixelSize: root.u * 0.75
                        }
                    }
                }
                Text {
                    visible: root.meteo === null
                    text: root.ville ? "Météo : connexion…" : "Météo : clic droit → Configurer pour choisir ta ville"
                    color: root.texteDoux; font.pixelSize: root.u * 0.75
                    wrapMode: Text.WordWrap; Layout.fillWidth: true
                }
            }
        }

        // En cours de lecture (visible seulement quand un lecteur joue ou est en pause)
        Carte {
            visible: root.lecteurVisible
            RowLayout {
                Layout.fillWidth: true
                spacing: root.u * 0.7
                Rectangle {   // pochette
                    Layout.preferredWidth: root.u * 3.6; Layout.preferredHeight: root.u * 3.6
                    radius: 8; color: Qt.rgba(0.36, 0.95, 1, 0.08)
                    border.color: Qt.rgba(0.36, 0.95, 1, 0.45)
                    clip: true
                    Image {
                        id: pochette
                        anchors.fill: parent; anchors.margins: 1
                        source: root.lecteur ? root.lecteur.artUrl : ""
                        fillMode: Image.PreserveAspectCrop; asynchronous: true
                        sourceSize.width: 256; sourceSize.height: 256
                    }
                    Kirigami.Icon {
                        anchors.centerIn: parent; width: parent.width * 0.6; height: width
                        visible: pochette.status !== Image.Ready
                        source: root.lecteur && root.lecteur.iconName ? root.lecteur.iconName : "miaos-musique"
                    }
                    TapHandler { onTapped: if (root.lecteur && root.lecteur.canRaise) root.lecteur.Raise() }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: root.enLecture ? "EN COURS DE LECTURE" : "EN PAUSE"
                        color: root.accent; font.pixelSize: root.u * 0.6; font.letterSpacing: 2
                    }
                    Text {
                        text: root.lecteur ? root.lecteur.track : ""
                        color: "white"; font.bold: true; font.pixelSize: root.u * 0.9
                        elide: Text.ElideRight; Layout.fillWidth: true
                    }
                    Text {
                        text: root.lecteur ? [root.lecteur.artist, root.lecteur.album].filter(t => t).join(" · ") || root.lecteur.identity : ""
                        color: root.texteDoux; font.pixelSize: root.u * 0.72
                        elide: Text.ElideRight; Layout.fillWidth: true
                    }
                    RowLayout {
                        spacing: root.u * 0.9
                        Layout.topMargin: root.u * 0.2
                        Repeater {
                            model: [
                                { icone: "media-skip-backward", actif: root.lecteur && root.lecteur.canGoPrevious, action: () => root.lecteur.Previous() },
                                { icone: root.enLecture ? "media-playback-pause" : "media-playback-start", actif: root.lecteur && root.lecteur.canControl, action: () => root.lecteur.PlayPause() },
                                { icone: "media-skip-forward", actif: root.lecteur && root.lecteur.canGoNext, action: () => root.lecteur.Next() }]
                            Kirigami.Icon {
                                required property var modelData
                                source: modelData.icone
                                opacity: modelData.actif ? 1 : 0.35
                                Layout.preferredWidth: root.u * 1.5; Layout.preferredHeight: root.u * 1.5
                                TapHandler { onTapped: if (parent.modelData.actif) parent.modelData.action() }
                            }
                        }
                    }
                }
            }
        }

        // Médias : à reprendre + nouveautés Jellyfin
        Carte {
            visible: root.medias !== null && (root.medias.reprendre.length > 0 || root.medias.nouveautes.length > 0)
            ColumnLayout {
                Layout.fillWidth: true
                spacing: root.u * 0.4
                RowLayout {
                    Kirigami.Icon { source: "miaos-jellyfin"; Layout.preferredWidth: root.u * 1.6; Layout.preferredHeight: root.u * 1.6 }
                    Text { text: "Médias"; color: root.texte; font.bold: true; font.pixelSize: root.u * 0.95; Layout.fillWidth: true }
                    Text { text: "Meta+Espace pour chercher"; color: root.texteDoux; font.pixelSize: root.u * 0.6 }
                }
                Repeater {   // à reprendre
                    model: root.medias ? root.medias.reprendre.slice(0, 1) : []
                    RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: root.u * 0.6
                        Affiche { source: modelData.image; Layout.preferredWidth: root.u * 2.4 }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text { text: "REPRENDRE"; color: root.accent; font.pixelSize: root.u * 0.6; font.letterSpacing: 2 }
                            Text { text: modelData.titre; color: "white"; font.bold: true; font.pixelSize: root.u * 0.85; elide: Text.ElideRight; Layout.fillWidth: true }
                            Text { text: modelData.detail; color: root.texteDoux; font.pixelSize: root.u * 0.7; elide: Text.ElideRight; Layout.fillWidth: true }
                            Jauge { pc: modelData.pourcent; fine: true; Layout.topMargin: root.u * 0.2 }
                        }
                        TapHandler { onTapped: root.regarder(parent.modelData.id) }
                    }
                }
                Text {
                    visible: root.medias !== null && root.medias.nouveautes.length > 0
                    text: "NOUVEAUTÉS"; color: root.accent; font.pixelSize: root.u * 0.6; font.letterSpacing: 2
                    Layout.topMargin: root.u * 0.2
                }
                RowLayout {   // affiches des nouveautés
                    Layout.fillWidth: true
                    spacing: root.u * 0.4
                    Repeater {
                        model: root.medias ? root.medias.nouveautes.slice(0, 4) : []
                        Affiche {
                            required property var modelData
                            source: modelData.image
                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            infobulle: modelData.titre + " — " + modelData.detail
                            TapHandler { onTapped: root.regarder(parent.modelData.id) }
                        }
                    }
                }
            }
        }

        // Stockage
        Carte {
            ColumnLayout {
                Layout.fillWidth: true
                spacing: root.u * 0.4
                RowLayout {
                    Kirigami.Icon { source: "drive-harddisk"; Layout.preferredWidth: root.u * 1.6; Layout.preferredHeight: root.u * 1.6 }
                    Text { text: "Stockage"; color: root.texte; font.bold: true; font.pixelSize: root.u * 0.95; Layout.fillWidth: true }
                    Text {
                        text: root.etat.disque ? Math.round(100 * (1 - root.etat.disquelibre / root.etat.disque)) + " %" : ""
                        color: root.accent; font.pixelSize: root.u * 0.95
                    }
                }
                Rectangle {   // jauge
                    Layout.fillWidth: true
                    implicitHeight: root.u * 0.5
                    radius: height / 2
                    color: Qt.rgba(1, 1, 1, 0.12)
                    border.color: Qt.rgba(0.36, 0.95, 1, 0.3)
                    Rectangle {
                        height: parent.height; radius: parent.radius
                        width: root.etat.disque ? parent.width * (1 - root.etat.disquelibre / root.etat.disque) : 0
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: "#1E7BFF" }
                            GradientStop { position: 1; color: root.accent }
                        }
                    }
                }
                Text {
                    text: root.etat.disque ? root.go(root.etat.disquelibre) + " libres sur " + root.go(root.etat.disque) : "…"
                    color: root.texteDoux; font.pixelSize: root.u * 0.75
                }
            }
        }

        // État du système : Surface (services + MiaOS docteur) + serveur (Uptime Kuma)
        Carte {
            RowLayout {
                Layout.fillWidth: true
                spacing: root.u * 0.7
                readonly property bool sain: root.systemeSain
                Rectangle {   // voyant
                    Layout.preferredWidth: root.u * 1.1; Layout.preferredHeight: root.u * 1.1
                    radius: width / 2
                    color: parent.sain ? root.ok : root.alerte
                    layer.enabled: true
                    layer.effect: MultiEffect { shadowEnabled: true; shadowColor: root.systemeSain ? root.ok : root.alerte; shadowBlur: 1; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.55; duration: 1400; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1; duration: 1400; easing.type: Easing.InOutSine }
                    }
                }
                ColumnLayout {
                    spacing: 0
                    Layout.fillWidth: true
                    Text {
                        text: root.etat.echecs === undefined ? "Analyse…"
                            : parent.parent.sain ? "Tout fonctionne correctement"
                            : root.kuma && root.kuma.enPanne.length ? "En panne : " + root.kuma.enPanne.join(", ")
                            : root.etat.docteur > 0 ? root.etat.docteurmsg
                            : root.etat.echecs + " service(s) en échec sur le Surface"
                        color: root.texte; font.bold: true; font.pixelSize: root.u * 0.9
                        Layout.fillWidth: true; wrapMode: Text.WordWrap
                    }
                    Text {
                        text: root.etat.memtotal ? "Mémoire : " + ((root.etat.memtotal - root.etat.memdispo) / 1048576).toLocaleString(root.fr, "f", 1)
                                                   + " / " + (root.etat.memtotal / 1048576).toLocaleString(root.fr, "f", 1) + " Go" : ""
                        color: root.texteDoux; font.pixelSize: root.u * 0.75
                    }
                    Text {
                        text: root.kuma ? "Serveur : " + (root.kuma.total - root.kuma.enPanne.length) + " / " + root.kuma.total + " services en ligne"
                                        : "Serveur : Uptime Kuma injoignable"
                        color: root.kuma ? root.texteDoux : root.alerte; font.pixelSize: root.u * 0.75
                    }
                }
                TapHandler { onTapped: root.ouvrir(root.etat.docteur > 0 ? "miaos-docteur" : "miaos-etat-services") }
            }
        }

        // Serveur de la maison (Glances)
        Carte {
            ColumnLayout {
                Layout.fillWidth: true
                spacing: root.u * 0.4
                RowLayout {
                    Layout.fillWidth: true
                    Kirigami.Icon { source: "miaos-serveur"; fallback: "network-server"; Layout.preferredWidth: root.u * 1.6; Layout.preferredHeight: root.u * 1.6 }
                    Text { text: "Serveur de la maison"; color: root.texte; font.bold: true; font.pixelSize: root.u * 0.95; Layout.fillWidth: true }
                    Text {
                        text: root.srvEnLigne ? "en ligne" + (root.srv.uptime ? " · " + root.srv.uptime : "") : "hors ligne"
                        color: root.srvEnLigne ? root.texteDoux : root.alerte; font.pixelSize: root.u * 0.7
                    }
                    TapHandler { onTapped: root.ouvrir("miaos-serveur") }
                }
                RowLayout {   // CPU · RAM · température
                    Layout.fillWidth: true
                    spacing: root.u * 0.6
                    Repeater {
                        model: [
                            { nom: "CPU", v: root.srv.cpu, txt: root.srv.cpu === undefined ? "—" : Math.round(root.srv.cpu) + " %" },
                            { nom: "RAM", v: root.srv.mem, txt: root.srv.mem === undefined ? "—" : Math.round(root.srv.mem) + " %" },
                            { nom: "Temp.", v: root.srv.temp === undefined ? undefined : root.srv.temp * 100 / 90, txt: root.srv.temp === undefined ? "—" : Math.round(root.srv.temp) + " °C" }]
                        ColumnLayout {
                            required property var modelData
                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            spacing: 2
                            RowLayout {
                                Text { text: modelData.nom; color: root.texteDoux; font.pixelSize: root.u * 0.7; Layout.fillWidth: true }
                                Text { text: modelData.txt; color: "white"; font.pixelSize: root.u * 0.8; font.bold: true }
                            }
                            Jauge { pc: modelData.v || 0 }
                        }
                    }
                }
                GridLayout {   // disques
                    Layout.fillWidth: true
                    Layout.topMargin: root.u * 0.2
                    columns: 2
                    columnSpacing: root.u * 0.8
                    rowSpacing: root.u * 0.25
                    Repeater {
                        model: root.srv.disques || []
                        ColumnLayout {
                            required property var modelData
                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            spacing: 1
                            RowLayout {
                                Text { text: modelData.nom; color: root.texteDoux; font.pixelSize: root.u * 0.65; elide: Text.ElideRight; Layout.fillWidth: true }
                                Text { text: Math.round(modelData.pc) + " %"; color: root.teinte(modelData.pc); font.pixelSize: root.u * 0.65 }
                            }
                            Jauge { pc: modelData.pc; fine: true }
                        }
                    }
                }
            }
        }
        Item { Layout.fillHeight: true }   // garde les cartes serrées en haut
    }

    component Affiche: Rectangle {
        property alias source: img.source
        property string infobulle: ""
        implicitHeight: width * 1.5
        radius: 6
        color: Qt.rgba(0.36, 0.95, 1, 0.08)
        border.color: Qt.rgba(0.36, 0.95, 1, 0.4)
        clip: true
        Image {
            id: img
            anchors.fill: parent; anchors.margins: 1
            fillMode: Image.PreserveAspectCrop; asynchronous: true
            sourceSize.height: 300
        }
        HoverHandler { id: survol }
        Rectangle {
            visible: survol.hovered && parent.infobulle !== ""
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: legende.implicitHeight + 6
            color: Qt.rgba(0, 0, 0, 0.75)
            Text { id: legende; anchors.fill: parent; anchors.margins: 3; text: parent.parent.infobulle; color: "white"; font.pixelSize: root.u * 0.55; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight }
        }
    }

    component Jauge: Rectangle {
        property real pc: 0
        property bool fine: false
        Layout.fillWidth: true
        implicitHeight: root.u * (fine ? 0.25 : 0.35)
        radius: height / 2
        color: Qt.rgba(1, 1, 1, 0.12)
        Rectangle {
            height: parent.height; radius: parent.radius
            width: parent.width * Math.max(0, Math.min(1, parent.pc / 100))
            color: root.teinte(parent.pc)
            Behavior on width { NumberAnimation { duration: 400 } }
        }
    }

    // ── carte en verre : fond translucide, lignes de balayage, coins HUD, halo sombre ──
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
