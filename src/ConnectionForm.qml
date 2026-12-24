import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

ColumnLayout {
    id: form
    SessionFields {
        id: credentials
        fields: [access]
    }
    spacing: 8
    TextField {
        id: host
        objectName: "serverField"
        Layout.fillWidth: true
        placeholderText: qsTr("Linkwarden server URL")
        text: client.server
        selectByMouse: true
        onTextChanged: if (access)
            credentials.forget(access)
        onAccepted: access.forceActiveFocus()
    }
    TextField {
        id: access
        objectName: "tokenField"
        Layout.fillWidth: true
        placeholderText: qsTr("Access token")
        echoMode: TextInput.Password
        selectByMouse: true
        onAccepted: submit.clicked()
    }
    CopyText {
        text: qsTr("Create a token in Linkwarden under Settings → Access Tokens.")
        font.pixelSize: 12
        Layout.fillWidth: true
    }
    CheckBox {
        id: remember
        text: qsTr("Remember in desktop keyring")
        checked: true
    }
    ActionButton {
        id: submit
        objectName: "connectButton"
        Layout.fillWidth: true
        primary: true
        glyph: "link"
        text: client.connecting ? qsTr("Connecting…") : qsTr("Connect to Linkwarden")
        enabled: !client.connecting && !!host.text.trim() && !!access.text.trim()
        onClicked: if (enabled)
            client.login(host.text, access.text, remember.checked)
    }
    Connections {
        target: client
        function onSignedIn() {
            credentials.forget(access);
        }
    }
}
