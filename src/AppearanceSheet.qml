import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Sheet {
    id: sheet
    heading: qsTr("Appearance")
    desiredWidth: 440
    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: 12
        rowSpacing: 12
        Repeater {
            model: [
                {
                    key: "olive",
                    label: qsTr("Olive")
                },
                {
                    key: "dark",
                    label: qsTr("Dark")
                },
                {
                    key: "light",
                    label: qsTr("Light")
                },
                {
                    key: "oled",
                    label: qsTr("OLED Black")
                }
            ]
            AbstractButton {
                id: choice
                required property var modelData
                readonly property var swatch: appTheme.paletteFor(modelData.key)
                readonly property bool selected: appTheme.mode === modelData.key
                objectName: "theme-" + modelData.key
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 94
                padding: 10
                text: modelData.label
                Accessible.role: Accessible.RadioButton
                Accessible.checked: selected
                Accessible.checkable: true
                focusPolicy: Qt.StrongFocus
                onClicked: appTheme.mode = modelData.key
                background: Rectangle {
                    radius: appTheme.radius
                    color: choice.hovered ? appTheme.colors.hover : appTheme.colors.button
                    border.color: choice.selected || choice.activeFocus ? appTheme.controlAccent : appTheme.colors.border
                    border.width: choice.activeFocus ? 3 : choice.selected ? 2 : 1
                }
                contentItem: ColumnLayout {
                    spacing: 6
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        color: choice.swatch.window
                        border.color: choice.swatch.border
                        Row {
                            anchors.fill: parent
                            anchors.margins: 1
                            Rectangle {
                                width: parent.width * 0.24
                                height: parent.height
                                color: choice.swatch.sidebar
                                Rectangle {
                                    anchors.right: parent.right
                                    width: 1
                                    height: parent.height
                                    color: choice.swatch.line
                                }
                            }
                            Column {
                                width: parent.width * 0.76
                                anchors.verticalCenter: parent.verticalCenter
                                padding: 7
                                spacing: 5
                                Rectangle {
                                    width: parent.width * .52
                                    height: 3
                                    color: choice.swatch.text
                                }
                                Rectangle {
                                    width: parent.width * .69
                                    height: 2
                                    color: choice.swatch.muted
                                }
                            }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        CopyText {
                            text: choice.text
                            color: appTheme.colors.text
                            Layout.fillWidth: true
                        }
                        Glyph {
                            visible: choice.selected
                            kind: "check"
                            size: 16
                            color: appTheme.controlAccent
                        }
                    }
                }
            }
        }
    }
    ActionButton {
        text: qsTr("Done")
        primary: true
        Layout.alignment: Qt.AlignRight
        onClicked: sheet.close()
    }
}
