/*
 * MiaOS — barre « Rechercher dans MiaOS » en haut du bureau.
 * Un toucher (ou clic) ouvre KRunner : applis, fichiers, calculs, commandes.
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
    readonly property real u: Kirigami.Units.gridUnit

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    P5Support.DataSource {
        id: exe
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
    }

    fullRepresentation: MouseArea {
        id: barre
        Layout.preferredWidth: root.u * 26
        Layout.preferredHeight: root.u * 2.6
        hoverEnabled: true
        onClicked: exe.connectSource("qdbus-qt6 org.kde.krunner /App display")

        Rectangle {
            id: pilule
            anchors.fill: parent
            radius: height / 2
            color: Qt.rgba(0.04, 0.16, 0.29, barre.containsMouse ? 0.55 : 0.38)
            border.color: Qt.rgba(0.36, 0.95, 1, barre.containsMouse ? 0.9 : 0.5)
            border.width: 1
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true; shadowColor: root.accent
                shadowBlur: barre.containsMouse ? 0.9 : 0.5; shadowOpacity: 0.6
                shadowHorizontalOffset: 0; shadowVerticalOffset: 0
            }
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: root.u * 0.9
            anchors.rightMargin: root.u * 0.9
            spacing: root.u * 0.6
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "black"; shadowBlur: 0.5; shadowOpacity: 0.9; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
            Kirigami.Icon { source: "search"; color: root.accent; isMask: true; Layout.preferredWidth: root.u * 1.2; Layout.preferredHeight: root.u * 1.2 }
            Text {
                Layout.fillWidth: true
                text: "Rechercher dans MiaOS"
                color: "#B8E6F5"
                font.pixelSize: root.u * 0.95
            }
            Text { text: "Alt+Espace"; color: Qt.rgba(0.36, 0.95, 1, 0.6); font.pixelSize: root.u * 0.7 }
        }
    }
}
