import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property var cfg_pieces: []
    property var cfg_interrupteurs: []

    function lignes(t) { return t.split("\n").map(l => l.trim()).filter(l => l.length > 0) }

    Kirigami.FormLayout {
        QQC2.TextArea {
            Kirigami.FormData.label: "Pièces :"
            Layout.preferredWidth: Kirigami.Units.gridUnit * 30
            Layout.preferredHeight: Kirigami.Units.gridUnit * 8
            font.family: "monospace"
            text: cfg_pieces.join("\n")
            onTextChanged: cfg_pieces = lignes(text)
        }
        QQC2.Label { text: "Une ligne par pièce : Nom|sensor.température|sensor.humidité (humidité facultative)"; opacity: 0.7 }
        QQC2.TextArea {
            Kirigami.FormData.label: "Interrupteurs :"
            Layout.preferredWidth: Kirigami.Units.gridUnit * 30
            Layout.preferredHeight: Kirigami.Units.gridUnit * 8
            font.family: "monospace"
            text: cfg_interrupteurs.join("\n")
            onTextChanged: cfg_interrupteurs = lignes(text)
        }
        QQC2.Label { text: "Une ligne par bouton : Nom|switch.xxx (ou light.xxx, input_boolean.xxx…)"; opacity: 0.7 }
        QQC2.Label { text: "Le jeton Home Assistant est lu dans ~/.config/miaos/secrets.env (HA_TOKEN)."; opacity: 0.7 }
    }
}
