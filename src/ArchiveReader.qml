import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Pdf

WorkspacePanel {
    id: reader
    heading: qsTr("Saved copy")
    readonly property var archive: client.archive
    property var record: ({})
    property int format: -1
    property int highlighted: -1
    property string expectedText: ""
    signal setupModel
    property bool showSummary: false
    property bool loading: false
    property string passageNotice: ""
    function formatName(f) {
        switch (f) {
        case 3:
            return qsTr("Readable article");
        case 4:
            return qsTr("Webpage text");
        case 2:
            return qsTr("PDF");
        default:
            return qsTr("Screenshot");
        }
    }
    function display(r, preferred, index, expected) {
        record = r;
        expectedText = expected || "";
        highlighted = index;
        passageNotice = "";
        const formats = Array.from(r.formats || []);
        let i = formats.indexOf(preferred);
        selector.currentIndex = i >= 0 ? i : 0;
        open();
        load(formats[selector.currentIndex]);
    }
    function load(f) {
        showSummary = false;
        format = f;
        loading = true;
        archive.read(record.id, f);
    }
    function jump(i) {
        showSummary = false;
        highlighted = i;
        Qt.callLater(function () {
            pages.positionViewAtIndex(i, ListView.Beginning);
        });
    }
    onClosed: {
        archive.closeReader();
        record = {};
        format = -1;
        expectedText = "";
        highlighted = -1;
    }
    Connections {
        target: archive
        function onArticleChanged() {
            if (!reader.visible || !archive.passages.length || !reader.loading)
                return;
            reader.loading = false;
            let i = reader.highlighted;
            if (reader.expectedText && archive.passages[i] !== reader.expectedText) {
                i = archive.passages.indexOf(reader.expectedText);
                if (i < 0)
                    reader.passageNotice = qsTr("The saved copy changed since this search. Showing the current text.");
            }
            reader.expectedText = "";
            if (i >= 0)
                reader.jump(i);
        }
    }
    CopyText {
        text: reader.record.displayTitle || ""
        Layout.fillWidth: true
        color: appTheme.colors.text
        font.pixelSize: 20
        font.weight: Font.DemiBold
        maximumLineCount: 2
        elide: Text.ElideRight
    }
    RowLayout {
        Layout.fillWidth: true
        ComboBox {
            id: selector
            objectName: "archiveFormat"
            Layout.fillWidth: true
            Accessible.name: qsTr("Saved format")
            model: Array.from(reader.record.formats || []).map(f => reader.formatName(f))
            onActivated: {
                reader.highlighted = -1;
                reader.expectedText = "";
                reader.passageNotice = "";
                reader.load(reader.record.formats[currentIndex]);
            }
        }
        ActionButton {
            text: archive.busy ? qsTr("Stop") : client.model ? qsTr("Summarize") : qsTr("Set up LM Studio")
            glyph: "spark"
            objectName: "summarizeArchive"
            visible: reader.format === 3 || reader.format === 4
            enabled: archive.busy || archive.passages.length > 0
            onClicked: {
                if (archive.busy)
                    archive.stop();
                else if (!client.model)
                    reader.setupModel();
                else {
                    reader.showSummary = true;
                    archive.summarize();
                }
            }
        }
        ActionButton {
            visible: reader.showSummary || archive.points.length > 0
            text: reader.showSummary ? qsTr("Article") : qsTr("Summary")
            onClicked: reader.showSummary = !reader.showSummary
        }
    }
    CopyText {
        text: archive.status || reader.passageNotice
        visible: !!text
        Layout.fillWidth: true
        font.pixelSize: 12
    }
    CopyText {
        visible: (reader.format === 3 || reader.format === 4) && !archive.busy && archive.passages.length > 0 && !reader.showSummary
        text: qsTr("Summaries send this saved text to %1.").arg(client.modelBase)
        Layout.fillWidth: true
        font.pixelSize: 12
    }
    ListView {
        id: pages
        objectName: "readerPassages"
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !reader.showSummary && (reader.format === 3 || reader.format === 4)
        model: archive.passages
        clip: true
        spacing: 5
        ScrollBar.vertical: ScrollBar {}
        delegate: Rectangle {
            required property int index
            required property string modelData
            width: ListView.view.width
            height: paragraph.implicitHeight + 24
            color: index === reader.highlighted ? appTheme.colors.selected : "transparent"
            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 12
                Caption {
                    text: index + 1
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: 32
                }
                CopyText {
                    id: paragraph
                    text: modelData
                    textFormat: Text.PlainText
                    color: appTheme.colors.text
                    Layout.fillWidth: true
                    font.pixelSize: 17
                    lineHeight: 1.28
                }
            }
        }
    }
    ListView {
        id: outline
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: reader.showSummary
        clip: true
        model: archive.points
        spacing: 8
        ScrollBar.vertical: ScrollBar {}
        delegate: ItemDelegate {
            required property var modelData
            objectName: "citation-" + modelData.index
            width: ListView.view.width
            padding: 14
            contentItem: ColumnLayout {
                CopyText {
                    text: modelData.text
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                    color: appTheme.colors.text
                }
                CopyText {
                    text: "“" + modelData.quote + "”"
                    Layout.fillWidth: true
                }
                CopyText {
                    text: qsTr("Go to passage %1").arg(modelData.index + 1)
                    color: appTheme.colors.link
                    Layout.fillWidth: true
                }
            }
            background: Rectangle {
                color: appTheme.colors.button
                radius: appTheme.radius
            }
            onClicked: reader.jump(modelData.index)
        }
    }
    Image {
        id: picture
        objectName: "savedImage"
        visible: reader.format === 0 || reader.format === 1
        Layout.fillWidth: true
        Layout.fillHeight: true
        asynchronous: true
        fillMode: Image.PreserveAspectFit
        cache: false
        source: visible ? archive.fileUrl : ""
    }
    CopyText {
        visible: picture.visible && picture.status === Image.Error
        text: qsTr("This saved image could not be decoded.")
    }
    Loader {
        active: reader.format === 2 && !!archive.fileUrl.toString()
        visible: active
        Layout.fillWidth: true
        Layout.fillHeight: true
        sourceComponent: ColumnLayout {
            PdfDocument {
                id: pdf
                objectName: "savedPdf"
                Component.onCompleted: source = archive.fileUrl
            }
            PdfPageImage {
                objectName: "savedPdfPage"
                document: pdf
                currentFrame: Math.max(0, pdfPage.value - 1)
                asynchronous: true
                fillMode: Image.PreserveAspectFit
                sourceSize.width: Math.max(1, width * Screen.devicePixelRatio)
                Layout.fillWidth: true
                Layout.fillHeight: true
            }
            SpinBox {
                id: pdfPage
                visible: pdf.pageCount > 1
                from: 1
                to: Math.max(1, pdf.pageCount)
                Accessible.name: qsTr("PDF page")
                Layout.alignment: Qt.AlignHCenter
            }
            CopyText {
                visible: pdf.status === PdfDocument.Error
                text: qsTr("This saved PDF could not be opened.")
            }
        }
    }
    ActionButton {
        visible: !archive.busy && !archive.passages.length && !archive.fileUrl.toString() && !!archive.status
        text: qsTr("Retry opening saved copy")
        onClicked: reader.load(reader.format)
    }
}
