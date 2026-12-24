#pragma once
#include "library.h"
#include "archive.h"
#include <QNetworkAccessManager>
#include <QSettings>
#include <QUrlQuery>
#include <functional>

class Client : public QObject {
    Q_OBJECT
    friend class Archive;
    Q_PROPERTY(Archive *archive READ archive CONSTANT)
    Q_PROPERTY(QString server READ server NOTIFY stateChanged)
    Q_PROPERTY(bool connected READ connected NOTIFY stateChanged)
    Q_PROPERTY(bool connecting READ connecting NOTIFY stateChanged)
    Q_PROPERTY(bool syncing READ syncing NOTIFY stateChanged)
    Q_PROPERTY(bool writing READ writing NOTIFY stateChanged)
    Q_PROPERTY(bool thinking READ thinking NOTIFY stateChanged)
    Q_PROPERTY(QVariantList collections READ collections NOTIFY collectionsChanged)
    Q_PROPERTY(QString modelBase READ modelBase NOTIFY modelChanged)
    Q_PROPERTY(QString model READ model NOTIFY modelChanged)
  public:
    explicit Client(Library &library, QObject *parent = nullptr);
    Archive *archive() { return &archiveService; }
    QString server() const { return base; }
    bool connected() const { return !token.isEmpty(); }
    bool connecting() const { return authBusy; }
    bool syncing() const { return syncBusy; }
    bool writing() const { return writeBusy; }
    bool thinking() const { return aiBusy; }
    QVariantList collections() const { return folders; }
    QString modelBase() const { return aiBase; }
    QString model() const { return aiModel; }
    void restore();
    Q_INVOKABLE void login(QString url, QString password, bool remember);
    Q_INVOKABLE void logout();
    Q_INVOKABLE void refresh();
    Q_INVOKABLE void saveLink(int id, QString url, QString title, QString desc, int collection,
                              QStringList tags);
    Q_INVOKABLE void deleteLink(int id);
    Q_INVOKABLE void createCollection(QString name);
    Q_INVOKABLE void discover(QString url, QString key);
    Q_INVOKABLE QString modelKeyFor(const QString &endpoint) const;
    Q_INVOKABLE void configureModel(QString url, QString name, QString key);
    Q_INVOKABLE void suggest(int id, QString url, QString name, QString description, QStringList tags,
                             bool pageText);
    Q_INVOKABLE void cancelAI();
    Q_INVOKABLE QStringList browserArguments(const QString &url) const;
    Q_INVOKABLE void openUrl(QString url);
  signals:
    void stateChanged();
    void collectionsChanged();
    void modelChanged();
    void modelsFound(QStringList names);
    void suggestion(QVariantMap draft);
    void saved(int id);
    void notice(QString message);
    void problem(QString message);
    void signedIn();
    void signedOut();
    void modelConfigured();

  private:
    using Callback = std::function<void(QJsonObject, QString)>;
    Library &library;
    QSettings settings;
    Archive archiveService;
    QNetworkAccessManager network;
    QString base, token, aiBase, aiModel, aiKey;
    QVariantList folders;
    bool authBusy = false, syncBusy = false, writeBusy = false, aiBusy = false;
    int session = 0, aiGeneration = 0;
    QNetworkReply *aiReply = nullptr;
    QNetworkReply *request(QString endpoint, QString credential, QByteArray verb, QJsonObject body,
                           Callback cb, int timeout = 30000);
    void authenticate(QString url, QString password, bool remember, bool restoring);
    void api(QString path, QByteArray verb, QJsonObject body, Callback cb);
    void readPages(int cursor, QSet<int> cursors, std::shared_ptr<QJsonArray> staging, bool firstLoad);
    void updateFolders(QJsonArray list);
    void mutation(QString path, QByteArray verb, QJsonObject body,
                  std::function<void(QJsonObject)> done);
    static QString endpointBase(QString url, bool model);
};
