import QtQuick

Connections {
    target: client
    required property list<QtObject> fields

    function forget(field) {
        // clear() is undoable. Assigning identical text also leaves Qt's undo stack intact.
        if (!field.text && (field.canUndo || field.canRedo))
            field.text = " ";
        field.text = "";
    }
    function onSignedOut() {
        for (const field of fields)
            forget(field);
    }
}
