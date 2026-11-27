import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Kirigami.ApplicationWindow {
    id: window
    width: 820
    height: 700
    minimumWidth: 680
    minimumHeight: 580
    title: "Foto-Upload Local"
    pageStack.initialPage: Kirigami.ScrollablePage {
        title: "Foto-Upload Local"
        ColumnLayout {
            spacing: Kirigami.Units.largeSpacing
            Kirigami.Heading { text: "Fotos lokal sammeln" }
            QQC2.Label { text: "Server starten, QR-Code zeigen und Fotos ohne Cloud empfangen."; Layout.fillWidth: true }
            Kirigami.FormLayout {
                Layout.fillWidth: true
                RowLayout {
                    Kirigami.FormData.label: "Speicherordner:"
                    QQC2.TextField { text: backend.folder; Layout.fillWidth: true; onEditingFinished: backend.setFolder(text) }
                    QQC2.Button { text: "Auswählen"; onClicked: backend.chooseFolder() }
                }
                QQC2.TextField { Kirigami.FormData.label: "Port:"; text: backend.port; inputMethodHints: Qt.ImhDigitsOnly; onEditingFinished: backend.setPort(text) }
            }
            RowLayout {
                QQC2.Button { text: "Event starten"; enabled: !backend.running; onClicked: backend.start() }
                QQC2.Button { text: "Stoppen"; enabled: backend.running; onClicked: backend.stop() }
                QQC2.Button { text: "Diagnose"; onClicked: backend.diagnose() }
                Item { Layout.fillWidth: true }
                QQC2.Button { text: "In den Systembereich"; onClicked: backend.hide() }
            }
            Kirigami.InlineMessage { visible: true; text: backend.status; type: backend.running ? Kirigami.MessageType.Positive : Kirigami.MessageType.Information; Layout.fillWidth: true }
            QQC2.Label { text: backend.diagnosis; opacity: .75; Layout.fillWidth: true }
            RowLayout {
                visible: backend.running
                Image { source: backend.running ? backend.url + "/local-qr.png" : ""; sourceSize.width: 180; sourceSize.height: 180; Layout.preferredWidth: 180; Layout.preferredHeight: 180 }
                ColumnLayout {
                    QQC2.Label { text: backend.stats; font.bold: true }
                    QQC2.TextField { text: backend.url; readOnly: true; selectByMouse: true }
                    QQC2.Button { text: "Upload-Seite öffnen"; onClicked: backend.open("") }
                    QQC2.Button { text: "Verwaltung öffnen"; onClicked: backend.open("/admin") }
                }
            }
            Kirigami.Separator { Layout.fillWidth: true }
            Kirigami.Heading { text: "Album anlegen"; level: 2 }
            GridLayout {
                columns: 4
                Layout.fillWidth: true
                QQC2.TextField { id: eventTitle; placeholderText: "Name der Feier"; Layout.fillWidth: true }
                QQC2.TextField { id: eventSlug; placeholderText: "adresse-zur-feier"; Layout.fillWidth: true }
                QQC2.TextField { id: eventPassword; placeholderText: "Galeriepasswort"; echoMode: TextInput.Password; Layout.fillWidth: true }
                QQC2.Button { text: "Anlegen"; onClicked: { backend.createEvent(eventTitle.text, eventSlug.text, eventPassword.text); eventPassword.clear() } }
            }
            QQC2.Label { text: backend.events; wrapMode: Text.WordWrap; Layout.fillWidth: true }
        }
    }
    onClosing: function(close) { close.accepted = false; window.hide() }
}
