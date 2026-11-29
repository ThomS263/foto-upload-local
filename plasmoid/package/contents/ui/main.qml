import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root
    width: 360
    height: 340
    property bool online: false
    property bool checking: false
    property string message: "Noch nicht geprüft"
    property int fileCount: 0
    property int albumCount: 0
    property string serverVersion: ""
    readonly property string serverUrl: {
        let value = Plasmoid.configuration.serverUrl.trim()
        while (value.endsWith("/")) value = value.slice(0, -1)
        return value || "http://127.0.0.1:8080"
    }

    function checkServer() {
        checking = true
        const request = new XMLHttpRequest()
        request.timeout = 2500
        request.onreadystatechange = function() {
            if (request.readyState !== XMLHttpRequest.DONE) return
            checking = false
            online = request.status === 200
            message = online ? "Server erreichbar" : "Server nicht erreichbar"
            if (online) {
                const stats = new XMLHttpRequest()
                stats.onreadystatechange = function() {
                    if (stats.readyState === XMLHttpRequest.DONE && stats.status === 200) {
                        const data = JSON.parse(stats.responseText)
                        root.fileCount = data.files || 0
                        root.albumCount = data.albums || 0
                        root.serverVersion = data.version || ""
                    }
                }
                stats.open("GET", serverUrl + "/local-status.json")
                stats.send()
            }
        }
        request.onerror = function() {
            checking = false
            online = false
            message = "Server nicht erreichbar"
        }
        request.open("GET", serverUrl + "/health")
        request.send()
    }

    Component.onCompleted: checkServer()
    onServerUrlChanged: checkServer()
    Timer { interval: 5000; running: true; repeat: true; onTriggered: root.checkServer() }

    compactRepresentation: Item {
        Kirigami.Icon { anchors.fill: parent; anchors.margins: Math.max(2, Math.round(parent.width * .12)); source: "folder-pictures-symbolic" }
        Rectangle {
            width: Math.max(7, parent.width * .24); height: width; radius: width / 2
            anchors.right: parent.right; anchors.bottom: parent.bottom
            color: root.online ? Kirigami.Theme.positiveTextColor : Kirigami.Theme.negativeTextColor
            border.width: 1; border.color: Kirigami.Theme.backgroundColor
        }
    }

    fullRepresentation: ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.largeSpacing
        RowLayout {
            Layout.fillWidth: true
            Kirigami.Icon { source: "folder-pictures-symbolic"; Layout.preferredWidth: 42; Layout.preferredHeight: 42 }
            ColumnLayout {
                spacing: 0
                Kirigami.Heading { text: "Foto-Upload Local"; level: 2 }
                QQC2.Label { text: "Lokaler Foto-Server"; opacity: .7 }
            }
        }
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 72
            radius: Kirigami.Units.cornerRadius
            color: Kirigami.Theme.alternateBackgroundColor
            RowLayout {
                anchors.fill: parent; anchors.margins: Kirigami.Units.largeSpacing
                Rectangle { width: 13; height: 13; radius: 7; color: root.online ? Kirigami.Theme.positiveTextColor : Kirigami.Theme.negativeTextColor }
                ColumnLayout {
                    Layout.fillWidth: true
                    QQC2.Label { text: root.checking ? "Verbindung wird geprüft …" : root.message; font.bold: true }
                    QQC2.Label { text: root.serverUrl; opacity: .7; elide: Text.ElideMiddle; Layout.fillWidth: true }
                }
                QQC2.BusyIndicator { running: root.checking; visible: running; Layout.preferredWidth: 28; Layout.preferredHeight: 28 }
            }
        }
        QQC2.Label {
            Layout.fillWidth: true
            text: root.online ? "Gäste können jetzt den QR-Code in der Desktop-App scannen." : "Starte die Desktop-App und drücke dort „Event starten“."
            wrapMode: Text.WordWrap
        }
        RowLayout {
            visible: root.online
            Layout.fillWidth: true
            Image { source: root.online ? root.serverUrl + "/local-qr.png" : ""; sourceSize.width: 92; sourceSize.height: 92; Layout.preferredWidth: 92; Layout.preferredHeight: 92 }
            ColumnLayout {
                QQC2.Label { text: root.fileCount + " Dateien"; font.bold: true }
                QQC2.Label { text: root.albumCount + " aktive Alben" }
                QQC2.Label { text: root.serverVersion ? "Version " + root.serverVersion : ""; opacity: .7 }
                QQC2.Label { text: "QR-Code mit Gästen teilen"; opacity: .7 }
            }
        }
        Item { Layout.fillHeight: true }
        GridLayout {
            columns: 2; Layout.fillWidth: true
            QQC2.Button { text: "Desktop-App starten"; icon.name: "system-run"; Layout.fillWidth: true; onClicked: Qt.openUrlExternally("applications:org.thoms263.FotoUploadLocal.desktop") }
            QQC2.Button { text: "Aktualisieren"; icon.name: "view-refresh"; Layout.fillWidth: true; onClicked: root.checkServer() }
            QQC2.Button { text: "Upload-Seite"; icon.name: "internet-web-browser"; enabled: root.online; Layout.fillWidth: true; onClicked: Qt.openUrlExternally(root.serverUrl) }
            QQC2.Button { text: "Verwaltung"; icon.name: "configure"; enabled: root.online; Layout.fillWidth: true; onClicked: Qt.openUrlExternally(root.serverUrl + "/admin") }
        }
    }
}
