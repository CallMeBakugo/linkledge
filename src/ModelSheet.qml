import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "FieldHistory.js" as Fields

Sheet {
    id: sheet
    heading: qsTr("LM Studio")
    property var choices: []
    onAboutToShow: {
        base.text = client.modelBase;
        key.text = client.modelKeyFor(base.text);
        name.text = client.model;
        choices = [];
    }
    onClosed: {
        Fields.forget(key);
        client.cancelAI();
    }
    CopyText {
        text: qsTr("Start the local server in LM Studio’s Developer tab and select a chat model.")
        Layout.fillWidth: true
    }
    TextField {
        id: base
        objectName: "modelBaseField"
        placeholderText: qsTr("Model server URL")
        Layout.fillWidth: true
        selectByMouse: true
        onTextChanged: Fields.forget(key)
        onTextEdited: {
            sheet.choices = [];
            client.cancelAI();
        }
    }
    TextField {
        id: key
        objectName: "modelTokenField"
        placeholderText: qsTr("Model API token (optional, this session)")
        Layout.fillWidth: true
        echoMode: TextInput.Password
    }
    RowLayout {
        Layout.fillWidth: true
        TextField {
            id: name
            objectName: "modelNameField"
            Layout.fillWidth: true
            placeholderText: qsTr("Model identifier")
            selectByMouse: true
        }
        ActionButton {
            objectName: "discoverButton"
            text: client.thinking ? qsTr("Looking…") : qsTr("Find models")
            enabled: !client.thinking
            onClicked: client.discover(base.text, key.text)
        }
    }
    ComboBox {
        visible: sheet.choices.length > 0
        model: sheet.choices
        Layout.fillWidth: true
        onActivated: name.text = currentText
    }
    RowLayout {
        Layout.alignment: Qt.AlignRight
        ActionButton {
            text: qsTr("Close")
            subtle: true
            onClicked: sheet.close()
        }
        ActionButton {
            objectName: "saveModel"
            text: qsTr("Save model")
            primary: true
            enabled: !!base.text.trim() && !!name.text.trim() && !client.thinking
            onClicked: client.configureModel(base.text, name.text, key.text)
        }
    }
    Connections {
        target: client
        function onSignedOut() {
            Fields.forget(key);
        }
        function onModelsFound(names) {
            sheet.choices = names;
            if (names.length && names.indexOf(name.text) < 0)
                name.text = names[0];
        }
        function onModelConfigured() {
            sheet.close();
        }
    }
}
