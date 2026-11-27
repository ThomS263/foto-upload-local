import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    property alias cfg_serverUrl: serverUrl.text
    QQC2.TextField {
        id: serverUrl
        Kirigami.FormData.label: "Serveradresse:"
        placeholderText: "http://127.0.0.1:8080"
        inputMethodHints: Qt.ImhUrlCharactersOnly
    }
    QQC2.Label {
        Kirigami.FormData.label: "Hinweis:"
        text: "Für denselben Laptop 127.0.0.1 verwenden. Für einen anderen Server die vollständige Adresse eintragen."
        wrapMode: Text.WordWrap
        Layout.maximumWidth: 420
    }
}
