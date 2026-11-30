#pragma once

#include <QJsonArray>
#include <QNetworkReply>
#include <QPointer>
#include <QTemporaryFile>
#include <QVariantList>
#include <functional>
#include <memory>

class Client;

class Archive : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool busy READ busy NOTIFY changed)
    Q_PROPERTY(QString status READ status NOTIFY changed)
    Q_PROPERTY(QVariantList results READ results NOTIFY resultsChanged)
    Q_PROPERTY(QStringList passages READ passages NOTIFY articleChanged)
    Q_PROPERTY(QVariantList points READ points NOTIFY pointsChanged)
    Q_PROPERTY(QUrl fileUrl READ fileUrl NOTIFY articleChanged)
    Q_PROPERTY(QString embeddingModel READ embeddingModel NOTIFY changed)
  public:
    explicit Archive(Client &client);
    bool busy() const { return working; }
    QString status() const { return message; }
    QVariantList results() const { return hits; }
    QStringList passages() const { return article; }
    QVariantList points() const { return citations; }
    QUrl fileUrl() const;
    QString embeddingModel() const;
    Q_INVOKABLE void findModels();
    Q_INVOKABLE void search(QString query, bool semantic, QString model);
    Q_INVOKABLE void read(int id, int format);
    Q_INVOKABLE void summarize();
    Q_INVOKABLE void cancel();
    Q_INVOKABLE void stop();
    Q_INVOKABLE void closeReader();
    void reset();
  signals:
    void changed();
    void resultsChanged();
    void modelsFound(QStringList models);
    void articleChanged();
    void pointsChanged();

  private:
    using RawCallback = std::function<void(QByteArray, QString)>;
    using Vector = QList<float>;
    using VectorCallback = std::function<void(QList<Vector>, QString)>;
    struct Document {
        QStringList text;
        QList<Vector> vectors;
    };
    Client &client;
    QHash<int, Document> documents;
    QPointer<QNetworkReply> active;
    std::unique_ptr<QTemporaryFile> file;
    bool working = false;
    int generation = 0;
    QString message;
    QStringList article;
    QVariantList hits, citations;
    QList<int> pending;
    int scanned = 0, failures = 0;
    QVector<float> queryVector;
    QString searchText, vectorModel, vectorEndpoint, lastFailure;
    QStringList terms;
    void finish(QString status);
    void download(int id, int format, RawCallback cb);
    void nextDocument();
    void scoreDocument(int id);
    void embedDocument(int id, int offset);
    void embeddings(QStringList inputs, VectorCallback cb);
    void summarizeGroup(int offset);
    static QStringList splitArticle(const QByteArray &data, int format, QString &error);
};
