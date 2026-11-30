#include "library.h"
#include <QRegularExpression>
#include <QUrl>
#include <algorithm>

int Library::rowCount(const QModelIndex &parent) const { return parent.isValid() ? 0 : count(); }
QVariant Library::data(const QModelIndex &i, int role) const {
    return role == Qt::UserRole ? at(i.row()) : QVariant();
}
QVariantMap Library::at(int row) const {
    return row >= 0 && row < count() ? byId(visible[row]) : QVariantMap{};
}
int Library::rowForId(int id) const { return visible.indexOf(id); }
QVariantMap Library::byId(int id) const {
    const auto found = entries.constFind(id);
    return found == entries.cend() ? QVariantMap{} : found->value;
}
void Library::insert(const QJsonObject &row) {
    int id = row["id"].toInt();
    if (id <= 0)
        return;
    const auto coll = row["collection"].toObject();
    QStringList tags;
    for (const auto &tag : row["tags"].toArray())
        tags << tag.toObject()["name"].toString();
    const QString title = row["name"].toString(), url = row["url"].toString();
    const QString desc = row["description"].toString(), collection = coll["name"].toString();
    const QString host = QUrl(url).host();
    QVariantMap value{
        {"id", id},
        {"name", title},
        {"url", url},
        {"description", desc},
        {"domain", host},
        {"collectionId", coll["id"].toInt(row["collectionId"].toInt())},
        {"collectionName", collection},
        {"tags", tags},
        {"createdAt", row["createdAt"].toString()},
        {"type", row["type"].toString("url")},
        {"displayTitle", title.isEmpty() ? (url.isEmpty() ? tr("Untitled link") : url) : title}};
    QVariantList formats;
    auto available = [&](const char *key) {
        const QString path = row[key].toString();
        return !path.isEmpty() && path != "unavailable" && path != "pending";
    };
    if (available("readable"))
        formats << 3;
    if (available("monolith"))
        formats << 4;
    if (available("pdf"))
        formats << 2;
    if (available("image"))
        formats << (row["image"].toString().endsWith("png", Qt::CaseInsensitive) ? 0 : 1);
    value["formats"] = formats;
    entries.insert(
        id, {value, QStringList{title, url, desc, collection, tags.join(' ')}.join(' ').toCaseFolded()});
}
void Library::replace(const QJsonArray &rows) {
    entries.clear();
    append(rows);
}
void Library::append(const QJsonArray &rows) {
    for (const auto &v : rows)
        insert(v.toObject());
    rebuild(true);
}
void Library::put(const QJsonObject &row) {
    insert(row);
    rebuild(true);
}
void Library::remove(int id) {
    entries.remove(id);
    rebuild(true);
}
void Library::filter(QString query, int collection, QString tag, int order) {
    words = query.simplified().toCaseFolded().split(' ', Qt::SkipEmptyParts);
    collectionId = collection;
    selectedTag = tag;
    sortOrder = order;
    rebuild(false);
}
void Library::rebuild(bool tagsToo) {
    QList<int> next;
    QSet<QString> tags;
    for (auto it = entries.cbegin(); it != entries.cend(); ++it) {
        const auto &v = it->value;
        const auto names = v.value("tags").toStringList();
        if (tagsToo)
            for (const auto &s : names)
                tags.insert(s);
        if (collectionId && v.value("collectionId").toInt() != collectionId)
            continue;
        if (!selectedTag.isEmpty() && !names.contains(selectedTag))
            continue;
        if (!std::all_of(words.cbegin(), words.cend(),
                         [&](const auto &w) { return it->index.contains(w); }))
            continue;
        next << it.key();
    }
    std::sort(next.begin(), next.end(), [&](int a, int b) {
        if (sortOrder == 2) {
            auto cmp = QString::localeAwareCompare(
                entries.constFind(a)->value.value("displayTitle").toString(),
                entries.constFind(b)->value.value("displayTitle").toString());
            if (cmp)
                return cmp < 0;
        }
        return sortOrder == 1 ? a < b : a > b;
    });
    beginResetModel();
    visible = std::move(next);
    endResetModel();
    if (tagsToo) {
        auto sorted = tags.values();
        sorted.sort(Qt::CaseInsensitive);
        if (sorted != allTags) {
            allTags = sorted;
            emit tagsChanged();
        }
    }
    emit changed();
}
