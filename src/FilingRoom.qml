import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "FieldHistory.js" as Fields

WorkspacePanel {
    id: room
    SessionFields {
        fields: [tagField]
    }
    heading: qsTr("Filing inbox")
    glyph: "folder"
    canClose: !client.writing
    property var candidates: []
    property var selectedIds: []
    property var queue: []
    property int cursor: -1
    property int accepted: 0
    property var record: ({})
    property var tags: []
    property bool proposal: false
    property string stage: "select"
    signal setupModel
    function populate() {
        const rows = [];
        const all = scope.currentIndex !== 2;
        const ids = all ? Array.from(library.ids()).sort((a, b) => b - a) : [];
        const count = all ? ids.length : library.count;
        for (let i = 0; i < count; i++) {
            const r = all ? library.byId(ids[i]) : library.at(i);
            if (scope.currentIndex === 0 && r.collectionName.toLowerCase() !== "unorganized")
                continue;
            if (scope.currentIndex === 1 && r.tags.length)
                continue;
            rows.push(r);
        }
        candidates = rows;
        selectedIds = [];
    }
    function next() {
        client.cancelAI();
        cursor++;
        if (cursor >= queue.length) {
            stage = "done";
            return;
        }
        stage = "review";
        proposal = false;
        record = library.byId(queue[cursor]);
        tags = Array.from(record.tags || []);
        tagField.clear();
        folders.currentIndex = Array.from(client.collections).findIndex(f => f.id === record.collectionId);
        if (record.id)
            requestDraft();
    }
    function requestDraft() {
        proposal = false;
        client.suggest(record.id, record.url, record.name, record.description, Array.from(record.tags), excerpt.checked);
    }
    function addTag() {
        const name = tagField.text.trim();
        if (name && !tags.includes(name))
            tags = tags.concat([name]);
        tagField.clear();
    }
    onAboutToShow: {
        stage = "select";
        cursor = -1;
        accepted = 0;
        queue = [];
        proposal = false;
        excerpt.checked = false;
        scope.currentIndex = 0;
        populate();
        if (!candidates.length) {
            scope.currentIndex = 2;
            populate();
        }
    }
    onClosed: {
        client.cancelAI();
        record = {};
        queue = [];
        candidates = [];
        selectedIds = [];
    }
    Connections {
        target: client
        function onSignedOut() {
            Fields.forget(tagField);
            room.tags = [];
        }
        function onSuggestion(draft) {
            if (!room.visible || room.stage !== "review")
                return;
            room.tags = Array.from(new Set(Array.from(room.record.tags).concat(Array.from(draft.tags))));
            const options = Array.from(client.collections);
            const matches = options.filter(f => f.name === draft.collection);
            const target = matches.length === 1 ? matches[0].id : room.record.collectionId;
            folders.currentIndex = options.findIndex(f => f.id === target);
            room.proposal = true;
        }
        function onSaved(id) {
            if (room.visible && room.stage === "review" && id === room.record.id) {
                room.accepted++;
                room.next();
            }
        }
    }
    RowLayout {
        visible: room.stage === "select"
        Layout.fillWidth: true
        ComboBox {
            id: scope
            objectName: "filingScope"
            model: [qsTr("Unorganized collection"), qsTr("Untagged bookmarks"), qsTr("Current library results")]
            Layout.fillWidth: true
            onActivated: room.populate()
        }
        ActionButton {
            text: room.selectedIds.length && room.selectedIds.length === room.candidates.length ? qsTr("Clear selection") : qsTr("Select all")
            objectName: "selectFiling"
            enabled: room.candidates.length > 0
            onClicked: room.selectedIds = room.selectedIds.length === room.candidates.length ? [] : room.candidates.map(r => r.id)
        }
    }
    ListView {
        visible: room.stage === "select"
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        model: room.candidates
        ScrollBar.vertical: ScrollBar {}
        delegate: CheckDelegate {
            required property var modelData
            width: ListView.view.width
            text: modelData.displayTitle
            checked: room.selectedIds.includes(modelData.id)
            onClicked: room.selectedIds = room.selectedIds.includes(modelData.id) ? room.selectedIds.filter(v => v !== modelData.id) : room.selectedIds.concat([modelData.id])
            contentItem: Column {
                spacing: 4
                rightPadding: 48
                CopyText {
                    text: modelData.displayTitle
                    width: parent.width - 48
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    font.weight: Font.DemiBold
                    color: appTheme.colors.text
                }
                CopyText {
                    text: [modelData.collectionName, modelData.domain].filter(Boolean).join(" · ")
                    width: parent.width - 48
                    maximumLineCount: 1
                    elide: Text.ElideRight
                    font.pixelSize: 12
                }
            }
        }
        CopyText {
            visible: !room.candidates.length
            anchors.centerIn: parent
            text: qsTr("No bookmarks in this view.")
        }
    }
    CheckBox {
        id: excerpt
        visible: room.stage === "select"
        text: qsTr("Include available archived text")
    }
    CopyText {
        visible: room.stage === "select"
        Layout.fillWidth: true
        text: qsTr("Selected bookmark details and filing suggestions use %1. You review each change before saving.").arg(client.modelBase)
        font.pixelSize: 12
    }
    RowLayout {
        visible: room.stage === "select"
        Layout.fillWidth: true
        CopyText {
            Layout.fillWidth: true
            text: qsTr("%1 selected").arg(room.selectedIds.length)
        }
        ActionButton {
            objectName: "suggestFiling"
            primary: true
            glyph: "spark"
            text: client.model ? qsTr("Suggest filing") : qsTr("Set up LM Studio")
            enabled: !client.syncing && (!client.model || room.selectedIds.length > 0)
            onClicked: {
                if (!client.model) {
                    room.setupModel();
                    return;
                }
                room.queue = room.selectedIds.slice();
                room.next();
            }
        }
    }
    ColumnLayout {
        visible: room.stage === "review"
        Layout.fillWidth: true
        Layout.fillHeight: true
        Caption {
            text: qsTr("Bookmark %1 of %2").arg(room.cursor + 1).arg(room.queue.length)
        }
        CopyText {
            text: room.record.displayTitle || ""
            color: appTheme.colors.text
            font.pixelSize: 21
            Layout.fillWidth: true
        }
        CopyText {
            text: room.record.url || ""
            Layout.fillWidth: true
            elide: Text.ElideMiddle
            maximumLineCount: 1
        }
        Rectangle {
            color: appTheme.colors.line
            Layout.fillWidth: true
            implicitHeight: 1
        }
        ScrollView {
            id: review
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true
            RowLayout {
                width: review.availableWidth
                spacing: 20
                ColumnLayout {
                    Layout.alignment: Qt.AlignTop
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Caption {
                        text: qsTr("Current filing")
                    }
                    CopyText {
                        text: room.record.collectionName || ""
                        Layout.fillWidth: true
                        color: appTheme.colors.text
                    }
                    CopyText {
                        text: (room.record.tags || []).join(" · ") || qsTr("No tags")
                        Layout.fillWidth: true
                    }
                }
                ColumnLayout {
                    Layout.alignment: Qt.AlignTop
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Caption {
                        text: qsTr("Proposed filing")
                    }
                    CopyText {
                        visible: !room.proposal
                        text: client.thinking ? qsTr("Generating suggestion…") : qsTr("No suggestion yet.")
                        Layout.fillWidth: true
                    }
                    ComboBox {
                        id: folders
                        objectName: "proposedFolder"
                        visible: room.proposal
                        Layout.fillWidth: true
                        model: client.collections
                        textRole: "name"
                        Accessible.name: qsTr("Proposed collection")
                    }
                    Flow {
                        visible: room.proposal
                        Layout.fillWidth: true
                        spacing: 4
                        Repeater {
                            model: room.tags
                            ActionButton {
                                required property string modelData
                                glyph: "close"
                                text: modelData
                                hint: qsTr("Remove tag")
                                onClicked: room.tags = room.tags.filter(t => t !== modelData)
                            }
                        }
                    }
                    RowLayout {
                        visible: room.proposal
                        Layout.fillWidth: true
                        TextField {
                            id: tagField
                            objectName: "filingTag"
                            Layout.fillWidth: true
                            Layout.preferredWidth: 90
                            maximumLength: 50
                            placeholderText: qsTr("Add a tag")
                            onAccepted: room.addTag()
                        }
                        ActionButton {
                            glyph: "new"
                            hint: qsTr("Add tag")
                            enabled: !!tagField.text.trim()
                            onClicked: room.addTag()
                        }
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            ActionButton {
                text: qsTr("Retry suggestion")
                visible: !client.thinking && !room.proposal
                enabled: !!room.record.id
                onClicked: room.requestDraft()
            }
            Item {
                Layout.fillWidth: true
            }
            ActionButton {
                text: qsTr("Skip")
                objectName: "skipFiling"
                enabled: !client.writing
                onClicked: room.next()
            }
            ActionButton {
                text: qsTr("Accept and continue")
                objectName: "acceptFiling"
                primary: true
                enabled: room.proposal && !client.writing && folders.currentIndex >= 0
                onClicked: {
                    room.addTag();
                    const r = room.record;
                    client.saveLink(r.id, r.url, r.name, r.description, client.collections[folders.currentIndex].id, room.tags);
                }
            }
        }
    }
    ColumnLayout {
        visible: room.stage === "done"
        Layout.fillWidth: true
        Layout.fillHeight: true
        Item {
            Layout.fillHeight: true
        }
        CopyText {
            text: qsTr("Filing complete")
            font.pixelSize: 24
            Layout.alignment: Qt.AlignHCenter
        }
        CopyText {
            text: qsTr("%1 accepted · %2 skipped").arg(room.accepted).arg(room.queue.length - room.accepted)
            Layout.alignment: Qt.AlignHCenter
        }
        ActionButton {
            text: qsTr("Done")
            primary: true
            Layout.alignment: Qt.AlignHCenter
            onClicked: room.close()
        }
        Item {
            Layout.fillHeight: true
        }
    }
}
