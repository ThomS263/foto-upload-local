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
    property string message: qsTr("Noch nicht geprüft")
    property string detail: ""
    property string lastChecked: ""
    property int fileCount: 0
    property int albumCount: 0
    property string serverVersion: ""
    readonly property bool loopbackAddress: serverUrl.indexOf("127.0.0.1") !== -1 || serverUrl.indexOf("localhost") !== -1
    readonly property string serverUrl: {
        let value = Plasmoid.configuration.serverUrl.trim()
        while (value.endsWith("/")) value = value.slice(0, -1)
        return value || "http://127.0.0.1:8080"
    }

    function checkServer() {
        checking = true
        detail = ""
        const request = new XMLHttpRequest()
        request.timeout = 2500
        request.onreadystatechange = function() {
            if (request.readyState !== XMLHttpRequest.DONE) return
            checking = false
            online = request.status === 200
            lastChecked = new Date().toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
            message = online ? qsTr("Server erreichbar") : qsTr("Server antwortet nicht")
            if (online) {
                const stats = new XMLHttpRequest()
                stats.timeout = 2500
                stats.onreadystatechange = function() {
                    if (stats.readyState !== XMLHttpRequest.DONE) return
                    if (stats.status !== 200) {
                        root.detail = qsTr("Server läuft, Statusdaten fehlen")
                        return
                    }
                    try {
                        const data = JSON.parse(stats.responseText)
                        root.fileCount = Number(data.files || 0)
                        root.albumCount = Number(data.albums || 0)
                        root.serverVersion = String(data.version || "")
                    } catch (error) {
                        root.detail = qsTr("Statusantwort ist ungültig")
                    }
                }
                stats.onerror = function() { root.detail = qsTr("Statusdaten nicht erreichbar") }
                stats.ontimeout = stats.onerror
                stats.open("GET", serverUrl + "/local-status.json")
                stats.send()
            } else if (request.status === 0) {
                detail = qsTr("Desktop-App starten oder Serveradresse prüfen")
            } else {
                detail = qsTr("HTTP-Fehler %1").arg(request.status)
            }
        }
        request.onerror = function() {
            checking = false
            online = false
            lastChecked = new Date().toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
            message = qsTr("Server nicht erreichbar")
            detail = qsTr("Desktop-App starten oder Serveradresse prüfen")
        }
        request.ontimeout = request.onerror
        request.open("GET", serverUrl + "/health")
        request.send()
    }

    Component.onCompleted: checkServer()
    onServerUrlChanged: checkServer()
    Timer { interval: 5000; running: true; repeat: true; onTriggered: root.checkServer() }

    compactRepresentation: Item {
        Kirigami.Icon {
            anchors.fill: parent
            anchors.margins: Math.max(2, Math.round(parent.width * .12))
            source: "folder-pictures-symbolic"
            Accessible.name: root.online ? qsTr("Foto-Upload Local ist erreichbar") : qsTr("Foto-Upload Local ist nicht erreichbar")
        }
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
                QQC2.Label { text: qsTr("Lokaler Foto-Server"); opacity: .7 }
            }
        }
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 72
            radius: Kirigami.Units.cornerRadius
            color: Kirigami.Theme.alternateBackgroundColor
            RowLayout {
                anchors.fill: parent; anchors.margins: Kirigami.Units.largeSpacing
                Rectangle { Layout.preferredWidth: 13; Layout.preferredHeight: 13; radius: 7; color: root.online ? Kirigami.Theme.positiveTextColor : Kirigami.Theme.negativeTextColor }
                ColumnLayout {
                    Layout.fillWidth: true
                    QQC2.Label { text: root.checking ? qsTr("Verbindung wird geprüft …") : root.message; font.bold: true }
                    QQC2.Label { text: root.serverUrl; opacity: .7; elide: Text.ElideMiddle; Layout.fillWidth: true }
                    QQC2.Label { visible: root.detail !== ""; text: root.detail; opacity: .8; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                }
                QQC2.BusyIndicator { running: root.checking; visible: running; Layout.preferredWidth: 28; Layout.preferredHeight: 28 }
            }
        }
        QQC2.Label {
            Layout.fillWidth: true
            text: root.online ? qsTr("Gäste können jetzt den QR-Code scannen.") : qsTr("Starte die Desktop-App und drücke dort „Event starten“.")
            wrapMode: Text.WordWrap
        }
        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: root.online && root.loopbackAddress
            type: Kirigami.MessageType.Warning
            text: qsTr("127.0.0.1 funktioniert nur auf diesem Computer. Stelle für Gäste die WLAN-Adresse des Laptops ein.")
        }
        RowLayout {
            visible: root.online
            Layout.fillWidth: true
            Image {
                source: root.online ? root.serverUrl + "/local-qr.png" : ""
                sourceSize.width: 112; sourceSize.height: 112
                Layout.preferredWidth: 112; Layout.preferredHeight: 112
                Accessible.name: qsTr("QR-Code für die Upload-Seite")
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Qt.openUrlExternally(root.serverUrl) }
            }
            ColumnLayout {
                QQC2.Label { text: qsTr("%1 Dateien").arg(root.fileCount); font.bold: true }
                QQC2.Label { text: qsTr("%1 aktive Alben").arg(root.albumCount) }
                QQC2.Label { text: root.serverVersion ? qsTr("Version %1").arg(root.serverVersion) : ""; opacity: .7 }
                QQC2.Label { text: qsTr("QR-Code antippen, um die Seite zu öffnen"); opacity: .7; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                QQC2.Label { visible: root.lastChecked !== ""; text: qsTr("Geprüft: %1").arg(root.lastChecked); opacity: .6 }
            }
        }
        Item { Layout.fillHeight: true }
        GridLayout {
            columns: 2; Layout.fillWidth: true
            QQC2.Button { text: qsTr("Desktop-App starten"); icon.name: "system-run"; Accessible.name: text; Layout.fillWidth: true; onClicked: Qt.openUrlExternally("applications:org.thoms263.FotoUploadLocal.desktop") }
            QQC2.Button { text: qsTr("Aktualisieren"); icon.name: "view-refresh"; Accessible.name: text; Layout.fillWidth: true; onClicked: root.checkServer() }
            QQC2.Button { text: qsTr("Upload-Seite"); icon.name: "internet-web-browser"; Accessible.name: text; enabled: root.online; Layout.fillWidth: true; onClicked: Qt.openUrlExternally(root.serverUrl) }
            QQC2.Button { text: qsTr("Verwaltung"); icon.name: "configure"; Accessible.name: text; enabled: root.online; Layout.fillWidth: true; onClicked: Qt.openUrlExternally(root.serverUrl + "/admin") }
        }
    }
}
