import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Kirigami.ApplicationWindow {
    id: window
    width: 900
    height: 760
    minimumWidth: 700
    minimumHeight: 600
    title: "Foto-Upload Local"

    pageStack.initialPage: Kirigami.ScrollablePage {
        title: "Foto-Upload Local"

        ColumnLayout {
            spacing: Kirigami.Units.largeSpacing

            Kirigami.Heading { text: "Fotos lokal sammeln" }
            QQC2.Label {
                text: "Server starten, QR-Code zeigen und Fotos ohne Cloud empfangen."
                Layout.fillWidth: true
            }

            Kirigami.InlineMessage {
                visible: !backend.configured
                type: Kirigami.MessageType.Information
                text: "Erste Einrichtung: Speicherordner und Port prüfen, danach Einrichtung abschließen."
                Layout.fillWidth: true
                actions: [
                    Kirigami.Action {
                        text: "Einrichtung abschließen"
                        onTriggered: backend.finishSetup()
                    }
                ]
            }

            Kirigami.FormLayout {
                Layout.fillWidth: true
                RowLayout {
                    Kirigami.FormData.label: "Speicherordner:"
                    QQC2.TextField {
                        text: backend.folder
                        Layout.fillWidth: true
                        onEditingFinished: backend.setFolder(text)
                    }
                    QQC2.Button { text: "Auswählen"; onClicked: backend.chooseFolder() }
                    QQC2.Button { text: "Öffnen"; onClicked: backend.openFolder() }
                }
                QQC2.TextField {
                    Kirigami.FormData.label: "Port:"
                    text: backend.port
                    inputMethodHints: Qt.ImhDigitsOnly
                    onEditingFinished: backend.setPort(text)
                }
                QQC2.Switch {
                    Kirigami.FormData.label: "System:"
                    text: "Beim Anmelden starten"
                    checked: backend.autostart
                    onToggled: backend.setAutostart(checked)
                }
            }

            RowLayout {
                QQC2.Button {
                    text: "Event starten"
                    icon.name: "media-playback-start"
                    enabled: !backend.running
                    onClicked: backend.start()
                }
                QQC2.Button {
                    text: "Stoppen"
                    icon.name: "media-playback-stop"
                    enabled: backend.running
                    onClicked: backend.stop()
                }
                QQC2.Button {
                    text: "Netzwerk prüfen"
                    icon.name: "network-connect"
                    onClicked: backend.diagnose()
                }
                Item { Layout.fillWidth: true }
                QQC2.Button { text: "In den Systembereich"; onClicked: backend.hide() }
            }

            Kirigami.InlineMessage {
                visible: true
                text: backend.status
                type: backend.running ? Kirigami.MessageType.Positive : Kirigami.MessageType.Information
                Layout.fillWidth: true
            }
            QQC2.Label {
                text: backend.diagnosis
                opacity: 0.75
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Kirigami.Card {
                visible: backend.running
                Layout.fillWidth: true
                contentItem: RowLayout {
                    spacing: Kirigami.Units.largeSpacing
                    Image {
                        source: backend.running ? backend.url + "/local-qr.png" : ""
                        sourceSize.width: 190
                        sourceSize.height: 190
                        Layout.preferredWidth: 190
                        Layout.preferredHeight: 190
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Kirigami.Heading { text: "Bereit für Gäste"; level: 2 }
                        QQC2.Label { text: backend.stats; font.bold: true }
                        QQC2.TextField {
                            text: backend.url
                            readOnly: true
                            selectByMouse: true
                            Layout.fillWidth: true
                        }
                        RowLayout {
                            QQC2.Button { text: "Upload-Seite"; onClicked: backend.open("") }
                            QQC2.Button { text: "Galerie"; onClicked: backend.open("") }
                            QQC2.Button { text: "Verwaltung"; onClicked: backend.open("/admin") }
                        }
                    }
                }
            }

            Kirigami.Separator { Layout.fillWidth: true }
            Kirigami.Heading { text: "Album anlegen"; level: 2 }
            GridLayout {
                columns: 4
                Layout.fillWidth: true
                QQC2.TextField { id: eventTitle; placeholderText: "Name der Feier"; Layout.fillWidth: true }
                QQC2.TextField { id: eventSlug; placeholderText: "adresse-zur-feier"; Layout.fillWidth: true }
                QQC2.TextField {
                    id: eventPassword
                    placeholderText: "Galeriepasswort"
                    echoMode: TextInput.Password
                    Layout.fillWidth: true
                }
                QQC2.Button {
                    text: "Anlegen"
                    enabled: backend.running && eventTitle.text.length > 0 && eventSlug.text.length > 0
                    onClicked: {
                        backend.createEvent(eventTitle.text, eventSlug.text, eventPassword.text)
                        eventPassword.clear()
                    }
                }
            }

            Kirigami.Heading { text: "Alben"; level: 2; visible: backend.running }
            Repeater {
                model: backend.events
                delegate: Kirigami.Card {
                    required property var modelData
                    Layout.fillWidth: true
                    contentItem: RowLayout {
                        Kirigami.Icon {
                            source: modelData.archived ? "folder-locked" : "folder-pictures"
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 36
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            QQC2.Label { text: modelData.title; font.bold: true }
                            QQC2.Label {
                                text: modelData.files + (modelData.files === 1 ? " Datei" : " Dateien") + " · /" + modelData.slug
                                opacity: 0.7
                            }
                        }
                        QQC2.Button {
                            text: "ZIP exportieren"
                            icon.name: "archive-insert"
                            onClicked: backend.exportEvent(modelData.slug)
                        }
                        QQC2.Button {
                            text: modelData.archived ? "Aktivieren" : "Archivieren"
                            onClicked: backend.archiveEvent(modelData.slug, !modelData.archived)
                        }
                    }
                }
            }
        }
    }

    onClosing: function(close) {
        close.accepted = false
        window.hide()
    }
}
