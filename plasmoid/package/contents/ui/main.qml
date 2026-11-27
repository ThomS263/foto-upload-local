import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root
    width: 320
    height: 260
    property bool online: false
    function checkServer() {
        const request = new XMLHttpRequest()
        request.timeout = 1500
        request.onreadystatechange = function() {
            if (request.readyState === XMLHttpRequest.DONE)
                root.online = request.status === 200
        }
        request.open("GET", "http://127.0.0.1:8080/health")
        request.send()
    }
    Component.onCompleted: checkServer()
    Timer { interval: 5000; running: true; repeat: true; onTriggered: root.checkServer() }
    compactRepresentation: Kirigami.Icon { source: root.online ? "folder-pictures-symbolic" : "folder-pictures" }
    fullRepresentation: ColumnLayout {
        anchors.fill: parent; anchors.margins: Kirigami.Units.largeSpacing
        Kirigami.Heading { text: "Foto-Upload Local" }
        QQC2.Label { text: root.online ? "● Server läuft" : "○ Server ist gestoppt"; color: root.online ? Kirigami.Theme.positiveTextColor : Kirigami.Theme.neutralTextColor }
        QQC2.Label { text: "Starte zuerst die Desktop-App. Danach können Gäste den QR-Code scannen."; wrapMode: Text.WordWrap; Layout.fillWidth: true }
        Item { Layout.fillHeight: true }
        QQC2.Button { text: "Foto-Upload öffnen"; enabled: root.online; Layout.fillWidth: true; onClicked: Qt.openUrlExternally("http://127.0.0.1:8080") }
        QQC2.Button { text: "Status aktualisieren"; Layout.fillWidth: true; onClicked: root.checkServer() }
    }
}
