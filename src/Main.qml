import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import "FieldHistory.js" as Fields

ApplicationWindow {
    id: win
    SessionFields {
        fields: [search, newFolder]
    }
    visible: true
    width: 1190
    height: 760
    minimumWidth: 640
    minimumHeight: 470
    title: qsTr("Linkledge — Linkwarden")
    color: appTheme.colors.window
    font.family: "Inter"
    font.pixelSize: 14
    Material.theme: appTheme.mode === "light" ? Material.Light : Material.Dark
    Material.background: appTheme.colors.sheet
    Material.accent: appTheme.controlAccent
    Material.roundedScale: appTheme.radius
    property bool nav: width >= 850
    property bool tagMode: false
    property int collectionId: 0
    property string chosenTag: ""
    property string section: qsTr("All bookmarks")
    property int selectedId: 0
    property var record: ({})
    property bool detailVisible: false
    readonly property bool wide: width >= 1100
    readonly property bool canWrite: client.connected && !client.syncing && !client.writing
    readonly property bool dialogs: editor.visible || filing.visible || archiveSearch.visible || reader.visible || appearance.visible || modelSheet.visible || account.visible || removeSheet.visible || collectionSheet.visible || help.visible || discard.visible || errorPopup.visible
    property bool quitAfterDiscard: false
    function pick(index, show) {
        record = library.at(index);
        selectedId = record.id || 0;
        list.currentIndex = index;
        if (show)
            detailVisible = !!selectedId;
    }
    function applyFilter() {
        library.filter(search.text, collectionId, chosenTag, order.currentIndex);
    }
    function navigate(id, tag, label) {
        collectionId = id;
        chosenTag = tag;
        section = label;
        search.clear();
        detailVisible = false;
        selectedId = 0;
        if (width < 850)
            nav = false;
        applyFilter();
    }
    function newLink() {
        if (canWrite && !dialogs)
            editor.start({}, collectionId);
    }
    function editLink() {
        if (canWrite && record.id && !dialogs)
            editor.start(record, collectionId);
    }
    function report(msg) {
        errorText.text = msg;
        errorPopup.open();
    }
    function trash() {
        if (canWrite && record.id && !dialogs) {
            removeSheet.targetId = record.id;
            removeSheet.targetName = record.displayTitle;
            removeSheet.open();
        }
    }
    onClosing: function (event) {
        if (client.writing || (editor.visible && editor.hasChanges)) {
            event.accepted = false;
            if (!client.writing) {
                quitAfterDiscard = true;
                discard.open();
            }
        }
    }
    Shortcut {
        sequences: [StandardKey.Find, "Ctrl+K"]
        context: Qt.ApplicationShortcut
        enabled: client.connected && !win.dialogs
        onActivated: {
            search.forceActiveFocus();
            search.selectAll();
        }
    }
    Shortcut {
        sequence: "Ctrl+N"
        context: Qt.ApplicationShortcut
        onActivated: win.newLink()
    }
    Shortcut {
        sequence: "Ctrl+E"
        context: Qt.ApplicationShortcut
        onActivated: win.editLink()
    }
    Shortcut {
        sequence: "Ctrl+R"
        context: Qt.ApplicationShortcut
        enabled: !win.dialogs
        onActivated: client.refresh()
    }
    Shortcut {
        sequence: "Ctrl+,"
        context: Qt.ApplicationShortcut
        enabled: client.connected && !win.dialogs
        onActivated: account.open()
    }
    Shortcut {
        sequence: "Ctrl+Q"
        context: Qt.ApplicationShortcut
        onActivated: win.close()
    }
    Shortcut {
        sequence: "?"
        context: Qt.ApplicationShortcut
        enabled: !win.dialogs && !search.activeFocus
        onActivated: help.open()
    }
    Connections {
        target: library
        function onChanged() {
            let i = library.rowForId(win.selectedId);
            if (i < 0)
                i = library.count ? 0 : -1;
            win.pick(i, false);
        }
    }
    Connections {
        target: client
        function onSignedOut() {
            Fields.forget(search);
            Fields.forget(newFolder);
        }
        function onSignedIn() {
            account.close();
            win.navigate(0, "", qsTr("All bookmarks"));
        }
        function onSuggestion(draft) {
            if (editor.visible) {
                editor.draft = draft;
                Qt.callLater(editor.revealEnd);
            }
        }
        function onSaved(id) {
            if (editor.visible) {
                editor.dirty = false;
                editor.close();
            }
            collectionSheet.close();
            removeSheet.close();
            if (id && library.rowForId(id) >= 0)
                win.pick(library.rowForId(id), true);
        }
        function onNotice(message) {
            toastText.text = message;
            toast.open();
            toastTimer.restart();
        }
        function onProblem(message) {
            win.report(message);
        }
    }
    RowLayout {
        anchors.fill: parent
        spacing: 0
        LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
        LayoutMirroring.childrenInherit: true
        Rectangle {
            visible: win.nav && client.connected
            Layout.preferredWidth: 237
            Layout.fillHeight: true
            color: appTheme.colors.sidebar
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 7
                RowLayout {
                    Layout.topMargin: 10
                    Layout.leftMargin: 5
                    Layout.bottomMargin: 26
                    spacing: 10
                    Image {
                        source: "qrc:/mark.svg"
                        sourceSize.width: 32
                        sourceSize.height: 32
                    }
                    Text {
                        text: "Linkledge"
                        color: appTheme.colors.text
                        font.pixelSize: 21
                        font.weight: Font.DemiBold
                        font.letterSpacing: -0.8
                    }
                }
                Caption {
                    text: qsTr("Library")
                    Layout.leftMargin: 8
                }
                NavRow {
                    Layout.fillWidth: true
                    text: qsTr("All bookmarks")
                    glyph: "books"
                    selected: !win.collectionId && !win.chosenTag
                    trailing: library.total.toLocaleString(Qt.locale(), 'f', 0)
                    onClicked: win.navigate(0, "", text)
                }
                NavRow {
                    objectName: "openFiling"
                    Layout.fillWidth: true
                    text: qsTr("Filing inbox")
                    glyph: "folder"
                    enabled: win.canWrite
                    onClicked: filing.open()
                }
                NavRow {
                    objectName: "openArchiveSearch"
                    Layout.fillWidth: true
                    text: qsTr("Search archives")
                    glyph: "search"
                    enabled: win.canWrite
                    onClicked: archiveSearch.open()
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 16
                    spacing: 2
                    ActionButton {
                        text: qsTr("Collections")
                        subtle: win.tagMode
                        onClicked: win.tagMode = false
                    }
                    ActionButton {
                        text: qsTr("Tags")
                        subtle: !win.tagMode
                        onClicked: win.tagMode = true
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    ActionButton {
                        visible: !win.tagMode
                        glyph: "new"
                        hint: qsTr("Create collection")
                        subtle: true
                        implicitWidth: 26
                        enabled: win.canWrite
                        onClicked: {
                            newFolder.clear();
                            collectionSheet.open();
                        }
                    }
                }
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 2
                    ScrollBar.vertical: ScrollBar {}
                    model: win.tagMode ? library.tags : client.collections
                    delegate: NavRow {
                        required property var modelData
                        width: ListView.view.width
                        text: win.tagMode ? String(modelData) : (modelData.parent ? modelData.parent + " / " : "") + modelData.name
                        glyph: win.tagMode ? "tag" : "folder"
                        selected: win.tagMode ? win.chosenTag === modelData : win.collectionId === modelData.id
                        onClicked: win.navigate(win.tagMode ? 0 : modelData.id, win.tagMode ? modelData : "", text)
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: appTheme.colors.line
                }
                NavRow {
                    Layout.fillWidth: true
                    text: qsTr("LM Studio")
                    glyph: "spark"
                    onClicked: modelSheet.open()
                }
                NavRow {
                    Layout.fillWidth: true
                    objectName: "libraryAppearance"
                    text: qsTr("Appearance")
                    glyph: "appearance"
                    onClicked: appearance.open()
                }
                NavRow {
                    Layout.fillWidth: true
                    text: qsTr("Connection")
                    glyph: "settings"
                    onClicked: account.open()
                }
            }
        }
        Rectangle {
            visible: win.nav && client.connected
            Layout.fillHeight: true
            implicitWidth: 1
            color: appTheme.colors.line
        }
        Item {
            visible: !client.connected
            Layout.fillWidth: true
            Layout.fillHeight: true
            ScrollView {
                id: welcomeScroll
                anchors.fill: parent
                contentWidth: availableWidth
                contentHeight: Math.max(win.height, welcome.implicitHeight + 80)
                clip: true
                ColumnLayout {
                    id: welcome
                    width: Math.min(368, welcomeScroll.availableWidth - 52)
                    x: (welcomeScroll.availableWidth - width) / 2
                    y: Math.max(32, (welcomeScroll.availableHeight - implicitHeight) / 2)
                    spacing: 10
                    Image {
                        source: "qrc:/mark.svg"
                        sourceSize.width: 54
                        sourceSize.height: 54
                        Layout.bottomMargin: 8
                    }
                    Text {
                        text: "Linkledge"
                        font.pixelSize: 39
                        font.weight: Font.DemiBold
                        font.letterSpacing: -1.6
                        color: appTheme.colors.text
                    }
                    CopyText {
                        text: qsTr("Connect your Linkwarden library.")
                        Layout.bottomMargin: 12
                        Layout.fillWidth: true
                        font.pixelSize: 17
                    }
                    ConnectionForm {
                        Layout.fillWidth: true
                    }
                    ActionButton {
                        objectName: "welcomeAppearance"
                        text: qsTr("Appearance")
                        glyph: "appearance"
                        subtle: true
                        Layout.alignment: Qt.AlignHCenter
                        onClicked: appearance.open()
                    }
                }
            }
        }
        ColumnLayout {
            visible: client.connected
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                Layout.margins: 18
                spacing: 10
                ActionButton {
                    glyph: "menu"
                    hint: qsTr("Toggle sidebar")
                    subtle: true
                    onClicked: win.nav = !win.nav
                }
                Caption {
                    text: qsTr("Linkwarden")
                    Layout.fillWidth: true
                }
                ActionButton {
                    glyph: "spark"
                    visible: !win.nav
                    hint: qsTr("LM Studio")
                    subtle: true
                    onClicked: modelSheet.open()
                }
                ActionButton {
                    glyph: "appearance"
                    visible: !win.nav
                    hint: qsTr("Appearance")
                    subtle: true
                    onClicked: appearance.open()
                }
                ActionButton {
                    glyph: "settings"
                    visible: !win.nav
                    hint: qsTr("Connection")
                    subtle: true
                    onClicked: account.open()
                }
                ActionButton {
                    glyph: "help"
                    hint: qsTr("Keyboard shortcuts")
                    subtle: true
                    onClicked: help.open()
                }
                ActionButton {
                    glyph: "refresh"
                    hint: qsTr("Refresh library")
                    subtle: true
                    enabled: win.canWrite
                    onClicked: client.refresh()
                }
                ActionButton {
                    text: qsTr("Add bookmark")
                    glyph: "new"
                    primary: true
                    objectName: "newLink"
                    enabled: win.canWrite
                    onClicked: win.newLink()
                }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: appTheme.colors.line
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0
                ColumnLayout {
                    visible: win.wide || !win.detailVisible
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 0
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.margins: 24
                        spacing: 15
                        Text {
                            text: (win.collectionId || win.chosenTag) ? win.section : qsTr("All bookmarks")
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            color: appTheme.colors.text
                            font.pixelSize: 31
                            font.weight: Font.DemiBold
                            font.letterSpacing: -1.2
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 9
                            TextField {
                                id: search
                                objectName: "searchField"
                                Layout.fillWidth: true
                                Layout.preferredWidth: 120
                                leftPadding: 35
                                placeholderText: qsTr("Search bookmarks…")
                                selectByMouse: true
                                onTextChanged: filterDelay.restart()
                                Glyph {
                                    kind: "search"
                                    x: 9
                                    anchors.verticalCenter: parent.verticalCenter
                                    size: 17
                                }
                                Keys.onDownPressed: {
                                    list.forceActiveFocus();
                                    win.pick(Math.max(0, list.currentIndex), false);
                                }
                            }
                            ComboBox {
                                id: order
                                Layout.preferredWidth: 133
                                model: [qsTr("Newest first"), qsTr("Oldest first"), qsTr("Title A–Z")]
                                Accessible.name: qsTr("Sort bookmarks")
                                onActivated: win.applyFilter()
                            }
                        }
                        Caption {
                            text: client.syncing ? qsTr("Syncing library…") : qsTr("%1 bookmarks").arg(library.count.toLocaleString(Qt.locale(), 'f', 0))
                        }
                    }
                    ListView {
                        id: list
                        objectName: "bookmarkList"
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.leftMargin: 16
                        Layout.rightMargin: 16
                        clip: true
                        spacing: 2
                        model: library
                        ScrollBar.vertical: ScrollBar {}
                        keyNavigationEnabled: true
                        Keys.onReturnPressed: if (currentIndex >= 0)
                            win.pick(currentIndex, true)
                        Keys.onSpacePressed: if (currentIndex >= 0)
                            win.pick(currentIndex, true)
                        Keys.onDeletePressed: win.trash()
                        onCurrentIndexChanged: if (activeFocus && currentIndex >= 0) {
                            win.record = library.at(currentIndex);
                            win.selectedId = win.record.id || 0;
                        }
                        delegate: ItemDelegate {
                            id: row
                            required property var bookmark
                            required property int index
                            width: ListView.view.width
                            height: 81
                            padding: 10
                            Accessible.name: bookmark.displayTitle
                            onClicked: {
                                win.pick(index, true);
                                list.forceActiveFocus();
                            }
                            background: Rectangle {
                                radius: appTheme.radius
                                color: win.selectedId === row.bookmark.id ? appTheme.colors.selected : row.hovered ? appTheme.colors.hover : "transparent"
                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: 1
                                    color: appTheme.colors.line
                                }
                                Rectangle {
                                    visible: win.selectedId === row.bookmark.id
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 2
                                    height: 34
                                    color: appTheme.accent
                                }
                            }
                            contentItem: RowLayout {
                                spacing: 13
                                Rectangle {
                                    implicitWidth: 41
                                    implicitHeight: 43
                                    radius: appTheme.radius
                                    readonly property int tint: {
                                        const label = row.bookmark.domain || row.bookmark.displayTitle;
                                        let hash = 0;
                                        for (let i = 0; i < label.length; ++i)
                                            hash = (31 * hash + label.charCodeAt(i)) | 0;
                                        return (hash >>> 0) % appTheme.colors.tileBackground.length;
                                    }
                                    color: appTheme.colors.tileBackground[tint]
                                    Text {
                                        anchors.centerIn: parent
                                        text: (row.bookmark.domain.replace(/^www\./, "") || row.bookmark.displayTitle).charAt(0).toUpperCase()
                                        font.family: "serif"
                                        font.pixelSize: 25
                                        color: appTheme.colors.tileText[parent.tint]
                                    }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 5
                                    Text {
                                        text: row.bookmark.displayTitle
                                        textFormat: Text.PlainText
                                        color: appTheme.colors.text
                                        font.pixelSize: 15
                                        font.weight: Font.DemiBold
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: [row.bookmark.domain || row.bookmark.type, row.bookmark.collectionName].filter(Boolean).join("   ·   ")
                                        textFormat: Text.PlainText
                                        color: appTheme.colors.muted
                                        font.pixelSize: 12
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }
                                Glyph {
                                    kind: "chevron"
                                    size: 14
                                    color: appTheme.colors.icon
                                }
                            }
                        }
                        ColumnLayout {
                            anchors.centerIn: parent
                            width: parent.width - 28
                            visible: library.count === 0
                            spacing: 12
                            Glyph {
                                kind: "bookmark"
                                size: 32
                                Layout.alignment: Qt.AlignHCenter
                            }
                            CopyText {
                                text: client.syncing ? qsTr("Loading bookmarks…") : library.total ? qsTr("No matching bookmarks") : qsTr("Your first bookmark goes here")
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                            }
                            ActionButton {
                                visible: !library.total && win.canWrite
                                text: qsTr("Add bookmark")
                                Layout.alignment: Qt.AlignHCenter
                                onClicked: win.newLink()
                            }
                        }
                    }
                }
                Rectangle {
                    visible: win.wide
                    Layout.fillHeight: true
                    implicitWidth: 1
                    color: appTheme.colors.line
                }
                Rectangle {
                    visible: win.wide || win.detailVisible
                    Layout.preferredWidth: win.wide ? 305 : 0
                    Layout.fillWidth: !win.wide
                    Layout.fillHeight: true
                    color: appTheme.colors.inspector
                    ScrollView {
                        id: detailScroll
                        anchors.fill: parent
                        clip: true
                        contentWidth: availableWidth
                        contentHeight: detail.implicitHeight + 44
                        ColumnLayout {
                            id: detail
                            x: 21
                            y: 22
                            width: detailScroll.availableWidth - 42
                            spacing: 15
                            RowLayout {
                                Layout.fillWidth: true
                                ActionButton {
                                    visible: !win.wide
                                    glyph: "back"
                                    hint: qsTr("Back to bookmarks")
                                    onClicked: win.detailVisible = false
                                }
                                Caption {
                                    text: qsTr("Bookmark details")
                                    Layout.fillWidth: true
                                }
                                ActionButton {
                                    visible: !!win.record.id
                                    glyph: "trash"
                                    hint: qsTr("Remove bookmark")
                                    subtle: true
                                    enabled: win.canWrite
                                    onClicked: win.trash()
                                }
                            }
                            CopyText {
                                visible: !win.record.id
                                text: qsTr("Select a bookmark to see its details.")
                                Layout.fillWidth: true
                            }
                            ColumnLayout {
                                visible: !!win.record.id
                                Layout.fillWidth: true
                                spacing: 15
                                CopyText {
                                    text: win.record.displayTitle || ""
                                    color: appTheme.colors.text
                                    font.pixelSize: 23
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: -0.6
                                    Layout.fillWidth: true
                                }
                                TextEdit {
                                    id: address
                                    objectName: "originalAddress"
                                    text: win.record.url || ""
                                    visible: !!text
                                    readOnly: true
                                    selectByMouse: true
                                    textFormat: TextEdit.PlainText
                                    color: appTheme.colors.link
                                    font.family: "Inter"
                                    font.pixelSize: 12
                                    Layout.fillWidth: true
                                    wrapMode: TextEdit.WrapAnywhere
                                }
                                RowLayout {
                                    ActionButton {
                                        objectName: "originalAction"
                                        readonly property bool manual: !client.browserArguments(address.text).length
                                        text: manual ? qsTr("Select URL") : qsTr("Open original")
                                        glyph: manual ? "link" : "open"
                                        visible: !!win.record.url
                                        onClicked: {
                                            if (manual) {
                                                address.forceActiveFocus();
                                                address.selectAll();
                                            } else {
                                                client.openUrl(win.record.url);
                                            }
                                        }
                                    }
                                    ActionButton {
                                        text: qsTr("Edit")
                                        glyph: "edit"
                                        enabled: win.canWrite
                                        onClicked: win.editLink()
                                    }
                                }
                                ActionButton {
                                    objectName: "readSavedCopy"
                                    text: qsTr("Read saved copy")
                                    glyph: "books"
                                    visible: (win.record.formats || []).length > 0
                                    onClicked: reader.display(win.record, -1, -1, "")
                                }
                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: 1
                                    color: appTheme.colors.line
                                }
                                Caption {
                                    text: qsTr("Description")
                                }
                                CopyText {
                                    text: win.record.description || qsTr("No description")
                                    Layout.fillWidth: true
                                    color: win.record.description ? appTheme.colors.body : appTheme.colors.muted
                                }
                                Caption {
                                    text: qsTr("Collection")
                                }
                                CopyText {
                                    text: win.record.collectionName || "—"
                                    Layout.fillWidth: true
                                }
                                Caption {
                                    text: qsTr("Tags")
                                }
                                Flow {
                                    Layout.fillWidth: true
                                    spacing: 5
                                    Repeater {
                                        model: win.record.tags || []
                                        ActionButton {
                                            required property string modelData
                                            text: modelData
                                            glyph: "tag"
                                            implicitHeight: 28
                                            onClicked: {
                                                win.tagMode = true;
                                                win.navigate(0, modelData, modelData);
                                            }
                                        }
                                    }
                                    CopyText {
                                        visible: !(win.record.tags || []).length
                                        text: qsTr("No tags")
                                    }
                                }
                                Caption {
                                    text: qsTr("Date added")
                                    visible: !!win.record.createdAt
                                }
                                CopyText {
                                    visible: !!win.record.createdAt
                                    text: win.record.createdAt ? new Date(win.record.createdAt).toLocaleDateString(Qt.locale(), Locale.LongFormat) : ""
                                    Layout.fillWidth: true
                                }
                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: 1
                                    color: appTheme.colors.line
                                }
                                ActionButton {
                                    text: qsTr("Organize with LM Studio")
                                    glyph: "spark"
                                    enabled: win.canWrite
                                    onClicked: {
                                        win.editLink();
                                        if (!client.model)
                                            modelSheet.open();
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    Timer {
        id: filterDelay
        interval: 90
        onTriggered: win.applyFilter()
    }
    EditSheet {
        id: editor
        objectName: "editor"
        covered: modelSheet.visible || discard.visible || errorPopup.visible
        onNeedsModel: modelSheet.open()
        onDiscardRequested: {
            win.quitAfterDiscard = false;
            discard.open();
        }
    }
    FilingRoom {
        id: filing
        objectName: "filingRoom"
        onSetupModel: modelSheet.open()
    }
    ArchiveSearch {
        id: archiveSearch
        objectName: "archiveSearch"
        onReadHit: function (hit) {
            reader.display(library.byId(hit.id), hit.format, hit.passage, hit.excerpt);
        }
    }
    ArchiveReader {
        id: reader
        objectName: "archiveReader"
        onSetupModel: modelSheet.open()
    }
    AppearanceSheet {
        id: appearance
        objectName: "appearanceSheet"
    }
    ModelSheet {
        id: modelSheet
        objectName: "modelSheet"
    }
    Sheet {
        id: account
        heading: qsTr("Connection")
        Caption {
            text: qsTr("Linkwarden server")
        }
        CopyText {
            text: client.server
            Layout.fillWidth: true
        }
        RowLayout {
            Layout.alignment: Qt.AlignRight
            ActionButton {
                text: qsTr("Disconnect")
                enabled: !client.writing
                onClicked: {
                    account.close();
                    client.logout();
                }
            }
            ActionButton {
                text: qsTr("Done")
                primary: true
                onClicked: account.close()
            }
        }
    }
    Sheet {
        id: collectionSheet
        objectName: "collectionSheet"
        heading: qsTr("New collection")
        closePolicy: client.writing ? Popup.NoAutoClose : Popup.CloseOnEscape
        TextField {
            id: newFolder
            objectName: "newCollectionName"
            Layout.fillWidth: true
            maximumLength: 2048
            placeholderText: qsTr("Collection name")
            onAccepted: if (!client.writing && text.trim())
                client.createCollection(text)
        }
        RowLayout {
            Layout.alignment: Qt.AlignRight
            ActionButton {
                text: qsTr("Cancel")
                enabled: !client.writing
                onClicked: collectionSheet.close()
            }
            ActionButton {
                text: qsTr("Create collection")
                primary: true
                enabled: !!newFolder.text.trim() && !client.writing
                onClicked: client.createCollection(newFolder.text)
            }
        }
    }
    Sheet {
        id: removeSheet
        objectName: "removeSheet"
        heading: qsTr("Remove bookmark?")
        property int targetId: 0
        property string targetName: ""
        closePolicy: client.writing ? Popup.NoAutoClose : Popup.CloseOnEscape
        CopyText {
            text: qsTr("Remove “%1” and its archived copies from Linkwarden?").arg(removeSheet.targetName)
            Layout.fillWidth: true
        }
        RowLayout {
            Layout.alignment: Qt.AlignRight
            ActionButton {
                text: qsTr("Keep bookmark")
                enabled: !client.writing
                onClicked: removeSheet.close()
            }
            ActionButton {
                objectName: "confirmDelete"
                text: qsTr("Remove")
                glyph: "trash"
                danger: true
                enabled: !client.writing
                onClicked: client.deleteLink(removeSheet.targetId)
            }
        }
    }
    Sheet {
        id: discard
        heading: qsTr("Discard your changes?")
        RowLayout {
            Layout.alignment: Qt.AlignRight
            ActionButton {
                text: qsTr("Keep editing")
                onClicked: discard.close()
            }
            ActionButton {
                text: qsTr("Discard")
                danger: true
                onClicked: {
                    discard.close();
                    editor.abandon();
                    if (win.quitAfterDiscard)
                        win.close();
                }
            }
        }
    }
    Sheet {
        id: help
        heading: qsTr("Keyboard shortcuts")
        CopyText {
            text: qsTr("Ctrl+K or Ctrl+F    Search\nCtrl+N    Add bookmark\nCtrl+E    Edit selected bookmark\nCtrl+R    Refresh library\n↑ / ↓    Select bookmark in list\nEnter or Space    Show details\nDelete    Remove selected bookmark in list\nCtrl+,    Connection\nCtrl+Q    Quit")
            lineHeight: 1.5
            Layout.fillWidth: true
        }
        ActionButton {
            text: qsTr("Done")
            Layout.alignment: Qt.AlignRight
            onClicked: help.close()
        }
    }
    Sheet {
        id: errorPopup
        objectName: "errorSheet"
        heading: qsTr("Linkledge")
        z: 1000
        CopyText {
            id: errorText
            Layout.fillWidth: true
        }
        ActionButton {
            text: qsTr("OK")
            primary: true
            Layout.alignment: Qt.AlignRight
            onClicked: errorPopup.close()
        }
    }
    Popup {
        id: toast
        parent: Overlay.overlay
        x: (parent.width - width) / 2
        y: parent.height - height - 20
        padding: 12
        closePolicy: Popup.NoAutoClose
        background: Rectangle {
            color: appTheme.colors.toast
            radius: appTheme.radius
            border.color: appTheme.colors.toastBorder
        }
        contentItem: CopyText {
            id: toastText
        }
    }
    Timer {
        id: toastTimer
        interval: 2300
        onTriggered: toast.close()
    }
}
