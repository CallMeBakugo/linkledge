import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

AbstractButton {
    id: btn
    property string glyph: "folder"
    property bool selected: false
    property string trailing: ""
    implicitHeight: 34
    background: Rectangle {
        color: btn.selected ? appTheme.colors.selected : btn.hovered ? appTheme.colors.hover : "transparent"
        radius: appTheme.radius
        border.width: btn.activeFocus ? 1 : 0
        border.color: appTheme.controlAccent
        Rectangle {
            visible: btn.selected
            width: 2
            height: 15
            color: appTheme.controlAccent
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    contentItem: RowLayout {
        spacing: 10
        Item {
            width: 3
        }
        Glyph {
            kind: btn.glyph
            size: 16
            color: btn.selected ? appTheme.controlAccent : appTheme.colors.icon
        }
        Text {
            text: btn.text
            Layout.fillWidth: true
            color: btn.selected ? appTheme.colors.text : appTheme.colors.body
            elide: Text.ElideRight
            font.family: "Inter"
            font.pixelSize: 13
            textFormat: Text.PlainText
        }
        Text {
            text: btn.trailing
            color: appTheme.colors.muted
            font.pixelSize: 11
        }
        Item {
            width: 3
        }
    }
}
