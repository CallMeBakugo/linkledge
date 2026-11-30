import QtQuick
import QtQuick.Controls.impl

IconImage {
    property string kind
    property int size: 18
    source: "qrc:/icons/" + kind + ".svg"
    sourceSize.width: size
    sourceSize.height: size
    width: size
    height: size
    color: appTheme.colors.icon
}
