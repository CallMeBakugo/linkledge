// clear() is undoable, even for password fields. Assigning different text
// discards both histories, including when the user already deleted the text.
function forget(field) {
    if (!field.length && (field.canUndo || field.canRedo))
        field.text = " ";
    field.text = "";
}
