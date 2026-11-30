import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Controls.Material

Popup {
    id: sheet
    parent: Overlay.overlay
    anchors.centerIn: parent
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape
    property string heading
    property int desiredWidth: 510
    default property alias fields: body.data
    function revealEnd() {
        scroll.contentItem.contentY = Math.max(0, scroll.contentHeight - scroll.availableHeight);
    }
    onAboutToShow: scroll.contentItem.contentY = 0
    width: Math.min(parent.width - 32, desiredWidth)
    height: Math.min(implicitHeight, parent.height - 28)
    implicitHeight: body.implicitHeight + headline.implicitHeight + 64
    padding: 0
    Material.theme: appTheme.mode === "light" ? Material.Light : Material.Dark
    Material.background: appTheme.colors.sheet
    Material.accent: appTheme.controlAccent
    Overlay.modal: Rectangle {
        color: appTheme.colors.scrim
    }
    background: Rectangle {
        color: appTheme.colors.sheet
        border.color: appTheme.colors.border
        radius: appTheme.radius
    }
    contentItem: ColumnLayout {
        spacing: 0
        Text {
            id: headline
            text: sheet.heading
            color: appTheme.colors.text
            font.family: "Inter"
            font.pixelSize: 23
            font.weight: Font.DemiBold
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.topMargin: 21
            Layout.bottomMargin: 14
            wrapMode: Text.Wrap
        }
        ScrollView {
            id: scroll
            clip: true
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            contentHeight: body.implicitHeight + 24
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ColumnLayout {
                id: body
                x: 24
                width: scroll.availableWidth - 48
                spacing: 11
            }
        }
    }
}
