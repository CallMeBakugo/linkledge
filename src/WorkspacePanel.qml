import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

Popup {
    id: panel
    property string heading
    property string glyph: "books"
    property bool canClose: true
    default property alias contents: body.data
    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(850, parent.width - 32)
    height: Math.min(720, parent.height - 32)
    modal: true
    focus: true
    padding: 20
    closePolicy: canClose ? Popup.CloseOnEscape : Popup.NoAutoClose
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
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            Glyph {
                kind: panel.glyph
                color: appTheme.colors.link
                size: 22
            }
            CopyText {
                text: panel.heading
                color: appTheme.colors.text
                font.pixelSize: 23
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }
            ActionButton {
                glyph: "close"
                hint: qsTr("Close")
                subtle: true
                enabled: panel.canClose
                onClicked: panel.close()
            }
        }
        ColumnLayout {
            id: body
            spacing: 10
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}
