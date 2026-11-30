import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

AbstractButton {
    id: control
    property string glyph: ""
    property bool primary: false
    property bool subtle: false
    property string hint: ""
    property bool danger: false
    readonly property color ink: danger ? appTheme.colors.danger : primary ? appTheme.accentForeground : appTheme.colors.text
    implicitWidth: Math.max(text ? 62 : 34, contentItem.implicitWidth + (text ? 24 : 12))
    implicitHeight: 36
    focusPolicy: Qt.StrongFocus
    Accessible.name: text || hint
    ToolTip.visible: hovered && hint.length > 0
    ToolTip.text: hint
    ToolTip.delay: 450
    opacity: enabled ? 1 : 0.4
    background: Rectangle {
        color: control.primary ? appTheme.accent : control.down ? appTheme.colors.pressed : control.hovered ? appTheme.colors.hover : control.subtle ? "transparent" : appTheme.colors.button
        radius: appTheme.radius
        border.width: control.activeFocus || (!control.primary && !control.subtle) ? 1 : 0
        border.color: control.activeFocus ? appTheme.controlAccent : appTheme.colors.border
    }
    contentItem: RowLayout {
        spacing: 7
        Item {
            Layout.fillWidth: true
        }
        Glyph {
            visible: control.glyph !== ""
            kind: control.glyph || "link"
            color: control.ink
            size: 16
        }
        Text {
            visible: !!control.text
            text: control.text
            textFormat: Text.PlainText
            color: control.ink
            font.family: "Inter"
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Item {
            Layout.fillWidth: true
        }
    }
}
