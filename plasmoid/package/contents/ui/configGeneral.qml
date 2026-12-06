import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    property alias cfg_serverUrl: serverUrl.text
    QQC2.TextField {
        id: serverUrl
        Kirigami.FormData.label: qsTr("Serveradresse:")
        placeholderText: "http://127.0.0.1:8080"
        inputMethodHints: Qt.ImhUrlCharactersOnly
    }
    QQC2.Label {
        Kirigami.FormData.label: qsTr("Hinweis:")
        text: qsTr("127.0.0.1 ist nur auf diesem Laptop erreichbar. Damit Gäste den QR-Code verwenden können, muss hier die WLAN-Adresse des Laptops stehen.")
        wrapMode: Text.WordWrap
        Layout.maximumWidth: 420
    }
}
