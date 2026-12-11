import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_ville: ville.text

    Kirigami.FormLayout {
        QQC2.TextField {
            id: ville
            Kirigami.FormData.label: "Ville pour la météo :"
            placeholderText: "ex. Lisbonne"
        }
        QQC2.Label {
            text: "Données météo : Open-Meteo (gratuit, sans compte)."
            opacity: 0.7
        }
    }
}
