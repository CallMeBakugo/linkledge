#pragma once
#include <QAbstractListModel>
#include <QJsonArray>
#include <QJsonObject>
#include <QSet>

class Library : public QAbstractListModel {
    Q_OBJECT
    Q_PROPERTY(int total READ total NOTIFY changed)
    Q_PROPERTY(int count READ count NOTIFY changed)
    Q_PROPERTY(QStringList tags READ tags NOTIFY tagsChanged)
  public:
    explicit Library(QObject *parent = nullptr) : QAbstractListModel(parent) {}
    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override { return {{Qt::UserRole, "bookmark"}}; }
    int total() const { return entries.size(); }
    int count() const { return visible.size(); }
    QStringList tags() const { return allTags; }
    Q_INVOKABLE void filter(QString query, int collection, QString tag, int order);
    Q_INVOKABLE QVariantMap at(int row) const;
    Q_INVOKABLE int rowForId(int id) const;
    Q_INVOKABLE QList<int> ids() const { return entries.keys(); }
    Q_INVOKABLE QVariantMap byId(int id) const;
    void replace(const QJsonArray &rows);
    void append(const QJsonArray &rows);
    void put(const QJsonObject &row);
    void remove(int id);
  signals:
    void changed();
    void tagsChanged();

  private:
    struct Entry {
        QVariantMap value;
        QString index;
    };
    QHash<int, Entry> entries;
    QList<int> visible;
    QStringList words, allTags;
    int collectionId = 0, sortOrder = 0;
    QString selectedTag;
    void insert(const QJsonObject &row);
    void rebuild(bool tagsToo);
};
