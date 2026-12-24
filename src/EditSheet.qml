import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "FieldHistory.js" as Fields

Sheet {
    id: editor
    SessionFields {
        fields: [url, titleInput, description, tagInput]
    }
    heading: record.id ? qsTr("Edit bookmark") : qsTr("Add bookmark")
    desiredWidth: 590
    closePolicy: Popup.NoAutoClose
    property var record: ({})
    property var tagList: []
    property var draft: null
    property bool dirty: false
    readonly property bool hasChanges: dirty || !!tagInput.text.trim()
    property bool covered: false
    property var folderChoices: []
    signal needsModel
    signal discardRequested
    function addTag(value) {
        value = value.trim();
        if (value && tagList.indexOf(value) < 0) {
            tagList = tagList.concat([value]);
            dirty = true;
        }
        tagInput.clear();
    }
    function start(item, collectionId) {
        record = item || {};
        draft = null;
        url.text = record.url || "";
        titleInput.text = record.name || "";
        description.text = record.description || "";
        tagList = Array.from(record.tags || []);
        tagInput.clear();
        folderChoices = (record.id ? [] : [
                {
                    id: 0,
                    name: qsTr("Default collection")
                }
            ]).concat(Array.from(client.collections));
        const target = record.collectionId || collectionId || 0;
        folder.currentIndex = Math.max(0, folderChoices.findIndex(f => f.id === target));
        excerpt.checked = false;
        dirty = false;
        open();
        url.forceActiveFocus();
    }
    function closeEditor() {
        if (client.writing)
            return;
        if (hasChanges)
            discardRequested();
        else
            close();
    }
    function abandon() {
        dirty = false;
        tagInput.clear();
        close();
    }
    onClosed: {
        client.cancelAI();
        draft = null;
    }
    Connections {
        target: client
        function onSignedOut() {
            Fields.forget(url);
            Fields.forget(titleInput);
            Fields.forget(description);
            Fields.forget(tagInput);
            editor.record = {};
            editor.tagList = [];
            editor.folderChoices = [];
        }
    }
    Shortcut {
        sequence: "Escape"
        enabled: editor.opened && !client.writing && !editor.covered
        onActivated: editor.closeEditor()
    }
    TextField {
        id: url
        objectName: "bookmarkUrl"
        Layout.fillWidth: true
        placeholderText: qsTr("Bookmark URL")
        selectByMouse: true
        maximumLength: 2048
        readOnly: !!editor.record.id && !editor.record.url
        onTextEdited: editor.dirty = true
    }
    TextField {
        id: titleInput
        objectName: "bookmarkTitle"
        Layout.fillWidth: true
        placeholderText: qsTr("Title (optional)")
        selectByMouse: true
        maximumLength: 2048
        onTextEdited: editor.dirty = true
    }
    ComboBox {
        id: folder
        objectName: "folderChoice"
        Layout.fillWidth: true
        model: editor.folderChoices
        textRole: "name"
        Accessible.name: qsTr("Collection")
        onActivated: editor.dirty = true
    }
    ScrollView {
        Layout.fillWidth: true
        Layout.preferredHeight: 80
        clip: true
        TextArea {
            id: description
            objectName: "description"
            placeholderText: qsTr("Description")
            wrapMode: TextEdit.Wrap
            selectByMouse: true
            onTextChanged: if (editor.opened)
                editor.dirty = true
        }
    }
    Caption {
        text: qsTr("Tags")
    }
    Flow {
        Layout.fillWidth: true
        spacing: 5
        visible: editor.tagList.length > 0
        Repeater {
            model: editor.tagList
            ActionButton {
                required property string modelData
                implicitHeight: 28
                text: modelData
                glyph: "close"
                hint: qsTr("Remove tag")
                onClicked: {
                    editor.tagList = editor.tagList.filter(t => t !== modelData);
                    editor.dirty = true;
                }
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        TextField {
            id: tagInput
            objectName: "tagInput"
            Layout.fillWidth: true
            placeholderText: qsTr("Add a tag")
            maximumLength: 50
            onAccepted: editor.addTag(text)
        }
        ActionButton {
            text: qsTr("Add tag")
            enabled: !!tagInput.text.trim()
            onClicked: editor.addTag(tagInput.text)
        }
    }
    Flow {
        Layout.fillWidth: true
        spacing: 5
        visible: tagInput.text.trim().length > 0
        Repeater {
            model: tagInput.text.trim() ? library.tags.filter(t => t.toLowerCase().includes(tagInput.text.trim().toLowerCase()) && !editor.tagList.includes(t)).slice(0, 5) : []
            ActionButton {
                required property string modelData
                text: modelData
                implicitHeight: 27
                onClicked: editor.addTag(modelData)
            }
        }
    }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: appTheme.colors.line
    }
    RowLayout {
        Layout.fillWidth: true
        Glyph {
            kind: "spark"
            color: appTheme.colors.link
        }
        CopyText {
            text: qsTr("LM Studio")
            font.weight: Font.DemiBold
            Layout.fillWidth: true
        }
        ActionButton {
            text: client.thinking ? qsTr("Cancel request") : client.model ? qsTr("Suggest details") : qsTr("Set up model")
            objectName: "suggestButton"
            onClicked: {
                if (client.thinking) {
                    client.cancelAI();
                    return;
                }
                if (!client.model) {
                    editor.needsModel();
                    return;
                }
                editor.draft = null;
                client.suggest(editor.record.id || 0, url.text, titleInput.text, description.text, editor.tagList, excerpt.checked);
            }
        }
    }
    CopyText {
        visible: !!client.model
        Layout.fillWidth: true
        font.pixelSize: 12
        text: qsTr("Send this bookmark and collection and tag names to %1.").arg(client.modelBase)
    }
    CheckBox {
        id: excerpt
        objectName: "excerpt"
        visible: !!editor.record.id
        text: qsTr("Include archived page text when available")
        enabled: !client.thinking
    }
    CopyText {
        visible: client.thinking
        text: qsTr("Waiting for the model…")
        Layout.fillWidth: true
    }
    Rectangle {
        visible: !!editor.draft
        Layout.fillWidth: true
        implicitHeight: preview.implicitHeight + 24
        color: appTheme.colors.suggestion
        border.color: appTheme.colors.suggestionBorder
        radius: appTheme.radius
        ColumnLayout {
            id: preview
            x: 12
            y: 12
            width: parent.width - 24
            spacing: 6
            Caption {
                text: qsTr("Suggested details")
            }
            CopyText {
                text: editor.draft?.description || ""
                Layout.fillWidth: true
                visible: !!text
            }
            CopyText {
                text: (editor.draft?.tags || []).join("  ·  ")
                Layout.fillWidth: true
                visible: !!text
            }
            CopyText {
                text: editor.draft?.collection || ""
                Layout.fillWidth: true
                visible: !!text
            }
            CopyText {
                text: editor.draft?.usedExcerpt ? qsTr("Based on bookmark details and archived text.") : qsTr("Based on bookmark details.")
                font.pixelSize: 11
                Layout.fillWidth: true
            }
            ActionButton {
                text: qsTr("Use suggestions")
                objectName: "useSuggestions"
                onClicked: {
                    const d = editor.draft;
                    if (d.description)
                        description.text = d.description;
                    editor.tagList = Array.from(new Set(editor.tagList.concat(Array.from(d.tags))));
                    const i = editor.folderChoices.findIndex(f => f.name === d.collection);
                    if (i >= 0)
                        folder.currentIndex = i;
                    editor.draft = null;
                    editor.dirty = true;
                }
            }
        }
    }
    RowLayout {
        Layout.alignment: Qt.AlignRight
        ActionButton {
            text: qsTr("Cancel")
            subtle: true
            enabled: !client.writing
            onClicked: editor.closeEditor()
        }
        ActionButton {
            text: client.writing ? qsTr("Saving…") : qsTr("Save bookmark")
            objectName: "saveBookmark"
            primary: true
            enabled: !client.writing && !client.syncing && !client.thinking
            onClicked: {
                if (tagInput.text.trim())
                    editor.addTag(tagInput.text);
                client.saveLink(editor.record.id || 0, url.text, titleInput.text, description.text, editor.folderChoices[folder.currentIndex]?.id || 0, editor.tagList);
            }
        }
    }
}
