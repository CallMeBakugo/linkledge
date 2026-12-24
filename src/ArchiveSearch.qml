import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "FieldHistory.js" as Fields

WorkspacePanel {
    id: panel
    SessionFields {
        fields: [query, embedding]
    }
    heading: qsTr("Search archives")
    glyph: "search"
    readonly property var archive: client.archive
    signal readHit(var hit)
    property var modelChoices: []
    function run() {
        archive.search(query.text, mode.currentIndex === 1, embedding.text);
    }
    onAboutToShow: {
        embedding.text = archive.embeddingModel;
        modelChoices = [];
        query.forceActiveFocus();
    }
    onClosed: archive.cancel()
    Connections {
        target: client
        function onSignedOut() {
            Fields.forget(query);
            mode.currentIndex = 0;
        }
    }
    RowLayout {
        Layout.fillWidth: true
        TextField {
            id: query
            objectName: "archiveQuery"
            placeholderText: qsTr("Search saved article text…")
            Layout.fillWidth: true
            selectByMouse: true
            onAccepted: if (text.trim())
                panel.run()
        }
        ComboBox {
            id: mode
            objectName: "archiveSearchMode"
            model: [qsTr("Keywords"), qsTr("Local semantic")]
            Accessible.name: qsTr("Search method")
            onActivated: archive.cancel()
        }
        ActionButton {
            text: archive.busy ? qsTr("Stop") : qsTr("Search")
            objectName: "runArchiveSearch"
            primary: true
            enabled: archive.busy || !!query.text.trim()
            onClicked: archive.busy ? archive.stop() : panel.run()
        }
    }
    RowLayout {
        visible: mode.currentIndex === 1
        Layout.fillWidth: true
        TextField {
            id: embedding
            objectName: "embeddingModelName"
            Layout.fillWidth: true
            placeholderText: qsTr("LM Studio embedding model identifier")
            selectByMouse: true
        }
        ActionButton {
            text: qsTr("Find models")
            objectName: "findEmbeddingModels"
            enabled: !archive.busy
            onClicked: archive.findModels()
        }
    }
    ComboBox {
        id: available
        visible: mode.currentIndex === 1 && panel.modelChoices.length > 0
        Layout.fillWidth: true
        model: panel.modelChoices
        Accessible.name: qsTr("Available model identifiers")
        onActivated: embedding.text = currentText
    }
    Connections {
        target: archive
        function onModelsFound(names) {
            panel.modelChoices = names;
            const index = names.indexOf(embedding.text);
            available.currentIndex = Math.max(0, index);
            if (names.length && index < 0)
                embedding.text = names[0];
        }
    }
    CopyText {
        Layout.fillWidth: true
        font.pixelSize: 12
        text: mode.currentIndex ? qsTr("Embeds the query and saved passages using your loopback LM Studio server.") : qsTr("Searches the full text of readable articles and saved webpages.")
    }
    CopyText {
        Layout.fillWidth: true
        visible: !!text
        text: archive.status
    }
    ListView {
        id: list
        clip: true
        Layout.fillWidth: true
        Layout.fillHeight: true
        model: archive.results
        spacing: 6
        ScrollBar.vertical: ScrollBar {}
        delegate: ItemDelegate {
            required property var modelData
            objectName: "archiveHit-" + modelData.id
            width: ListView.view.width
            padding: 12
            background: Rectangle {
                radius: appTheme.radius
                color: parent.hovered ? appTheme.colors.hover : appTheme.colors.button
            }
            contentItem: ColumnLayout {
                spacing: 5
                CopyText {
                    text: modelData.title
                    Layout.fillWidth: true
                    font.weight: Font.DemiBold
                    color: appTheme.colors.text
                }
                CopyText {
                    text: modelData.excerpt
                    Layout.fillWidth: true
                    font.pixelSize: 14
                }
                CopyText {
                    text: qsTr("%1 · Passage %2").arg(modelData.domain).arg(modelData.passage + 1)
                    font.pixelSize: 12
                    color: appTheme.colors.link
                }
            }
            onClicked: {
                archive.cancel();
                panel.readHit(modelData);
            }
        }
    }
}
