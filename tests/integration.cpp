#include <QtTest>
#include <QSslConfiguration>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QQuickItem>
#include <QTemporaryDir>
#include "client.h"
#include "theme.h"
#include "translator.h"

static QQuickItem *visualChild(QQuickItem *root, const QString &name) {
    if (root->objectName() == name)
        return root;
    for (auto *child : root->childItems())
        if (auto *found = visualChild(child, name))
            return found;
    return nullptr;
}

class Integration : public QObject {
    Q_OBJECT
  private slots:
    void nativeWorkflow() {
        QTemporaryDir temp;
        QSettings::setPath(QSettings::NativeFormat, QSettings::UserScope, temp.path());
        QProcess fixture;
        fixture.setProcessChannelMode(QProcess::ForwardedErrorChannel);
        fixture.start("python3", {FIXTURE_PATH, temp.path()});
        QVERIFY(fixture.waitForReadyRead());
        auto port = fixture.readLine().trimmed().toInt();
        QVERIFY(port);
        auto ssl = QSslConfiguration::defaultConfiguration();
        ssl.addCaCertificates(QSslCertificate::fromPath(temp.filePath("tls.crt")));
        QSslConfiguration::setDefaultConfiguration(ssl);
        QString url = "https://127.0.0.1:" + QString::number(port);
        QSettings().setValue("server", url);
        Theme theme(temp.path());
        Library lib;
        Client client(lib);
        QSignalSpy rejected(&client, &Client::problem);
        client.login("http://127.0.0.1:" + QString::number(port), "fixture-token", false);
        QCOMPARE(rejected.count(), 1);
        Translator translator(temp.filePath("language"));
        qApp->installTranslator(&translator);
        QQmlApplicationEngine engine;
        connect(&translator, &Translator::changed, &engine, &QQmlEngine::retranslate);
        for (auto pair : QList<QPair<QString, QObject *>>{{"appTheme", &theme},
                                                          {"client", &client},
                                                          {"library", &lib},
                                                          {"translator", &translator}})
            engine.rootContext()->setContextProperty(pair.first, pair.second);
        engine.load(QUrl("qrc:/Main.qml"));
        QVERIFY(!engine.rootObjects().isEmpty());
        auto win = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
        QVERIFY(win);
        auto control = [&](const char *name) {
            auto object = win->findChild<QObject *>(name);
            if (!object)
                qFatal("Missing control %s", name);
            return object;
        };
        auto click = [&](const char *name) {
            auto item = visualChild(win->contentItem(), name);
            QVERIFY(item && item->isVisible() && item->isEnabled());
            const auto pos = item->mapToScene(item->boundingRect().center()).toPoint();
            QTest::mouseClick(win, Qt::LeftButton, {}, pos);
            QCoreApplication::processEvents();
        };
        const QString captureDir = qEnvironmentVariable("LINKLEDGE_THEME_CAPTURES");
        auto capture = [&](const QString &view) {
            if (!captureDir.isEmpty()) {
                QTest::qWait(120);
                QVERIFY(win->grabWindow().save(captureDir + "/" + view + "-" + theme.mode() + ".png"));
            }
        };
        const QStringList modes{"olive", "dark", "light", "oled"};
        QCOMPARE(theme.mode(), QString("olive"));
        QTest::qWait(120);
        click("welcomeAppearance");
        QTRY_VERIFY(control("appearanceSheet")->property("opened").toBool());
        for (const auto &mode : modes) {
            click(qPrintable("theme-" + mode));
            QCOMPARE(theme.mode(), mode);
            QCOMPARE(win->color(), QColor(theme.colors().value("window").toString()));
            Theme relaunched(temp.path());
            QCOMPARE(relaunched.mode(), mode);
        }
        QCOMPARE(win->color(), QColor(Qt::black));
        capture("picker");
        QMetaObject::invokeMethod(control("appearanceSheet"), "close");
        QTRY_VERIFY(!control("appearanceSheet")->property("visible").toBool());
        QSignalSpy errors(&client, &Client::problem), saves(&client, &Client::saved);
        auto host = control("serverField");
        auto access = control("tokenField");
        // A visually empty field can still restore the previous user's text.
        QStringList retained;
        auto checkForgotten = [&](QObject *field, const QString &step) {
            if (!field->property("text").toString().isEmpty() || field->property("canUndo").toBool() ||
                field->property("canRedo").toBool())
                retained << field->objectName() + " " + step;
        };
        QCOMPARE(host->property("text").toString(), url);
        access->setProperty("text", "bad");
        click("connectButton");
        QTRY_COMPARE(errors.size(), 1);
        QVERIFY(!client.connected());
        QMetaObject::invokeMethod(control("errorSheet"), "close");
        QCOMPARE(access->property("text").toString(), QString("bad"));
        host->setProperty("text", "https://other.example");
        checkForgotten(access, "host change");
        QVERIFY(access->property("text").toString().isEmpty());
        QVERIFY(!control("connectButton")->property("enabled").toBool());
        auto verifyForgotten = [](QObject *field) {
            QVERIFY(field->property("text").toString().isEmpty());
            QVERIFY(!field->property("canUndo").toBool());
            QVERIFY(!field->property("canRedo").toBool());
        };
        verifyForgotten(access);
        access->setProperty("text", "fresh");
        QVERIFY(control("connectButton")->property("enabled").toBool());
        host->setProperty("text", url);
        access->setProperty("text", "test-token");
        client.login(url, "test-token", false);
        QTRY_VERIFY(client.connected() && !client.syncing());
        checkForgotten(access, "login");
        QCOMPARE(lib.total(), 7);
        const QString plain = "https://example.org/page";
        QCOMPARE(client.browserArguments(plain), QStringList{plain});
        for (auto suffix : {"?signature=test", "#private", "?a=1#b", "?", "#"})
            QVERIFY(client.browserArguments(plain + suffix).isEmpty());
        const auto original = win->property("record");
        const QString sensitive = plain + "?signature=test#private";
        win->setProperty("record", QVariantMap{{"id", 1}, {"url", sensitive}});
        auto action = control("originalAction");
        QVERIFY(action->property("manual").toBool());
        QMetaObject::invokeMethod(action, "clicked");
        QCOMPARE(control("originalAddress")->property("selectedText").toString(), sensitive);
        win->setProperty("record", original);
        QTest::qWait(240);
        if (qEnvironmentVariableIsSet("LINKLEDGE_SCREENSHOT"))
            QVERIFY(win->grabWindow().save(qEnvironmentVariable("LINKLEDGE_SCREENSHOT")));
        click("libraryAppearance");
        QTRY_VERIFY(control("appearanceSheet")->property("opened").toBool());
        click("theme-light");
        QMetaObject::invokeMethod(control("appearanceSheet"), "close");
        QTRY_VERIFY(!control("appearanceSheet")->property("visible").toBool());
        for (const auto &mode : modes) {
            theme.setMode(mode);
            capture("library");
        }
        auto search = control("searchField");
        search->setProperty("text", "typography reference");
        QTRY_COMPARE(lib.count(), 2);
        search->setProperty("text", "");
        QTRY_COMPARE(lib.count(), 7);
        lib.filter("", 1, "Research", 0);
        QCOMPARE(lib.count(), 1);
        lib.filter("", 0, "", 0);
        QSignalSpy models(&client, &Client::modelsFound);
        client.configureModel(url, "test-model", "model-token");
        auto sheet = control("modelSheet");
        auto endpoint = control("modelBaseField");
        auto key = control("modelTokenField");
        QMetaObject::invokeMethod(sheet, "open");
        QTRY_VERIFY(sheet->property("opened").toBool());
        QCOMPARE(key->property("text").toString(), QString("model-token"));
        QVERIFY(client.modelKeyFor(url + "/other/v1").isEmpty());
        endpoint->setProperty("text", "https://other.example/v1");
        checkForgotten(key, "model change");
        QVERIFY(key->property("text").toString().isEmpty());
        verifyForgotten(key);
        key->setProperty("text", "unsaved-token");
        QMetaObject::invokeMethod(sheet, "close");
        QTRY_VERIFY(!sheet->property("visible").toBool());
        checkForgotten(key, "cancel");
        QVERIFY(key->property("text").toString().isEmpty());
        QMetaObject::invokeMethod(sheet, "open");
        QTRY_VERIFY(sheet->property("opened").toBool());
        QCOMPARE(endpoint->property("text").toString(), url + "/v1");
        QCOMPARE(key->property("text").toString(), QString("model-token"));
        click("discoverButton");
        QTRY_COMPARE(models.size(), 1);
        QCOMPARE(models.first().first().toStringList(), QStringList({"test-model", "local-embedding"}));
        QMetaObject::invokeMethod(sheet, "close");
        QTRY_VERIFY(!sheet->property("visible").toBool());
        click("newLink");
        QTRY_VERIFY(control("editor")->property("opened").toBool());
        for (const auto &mode : modes) {
            theme.setMode(mode);
            capture("editor");
        }
        control("bookmarkUrl")->setProperty("text", "https://native.example/qt");
        control("bookmarkTitle")->setProperty("text", "Native bookmark");
        control("tagInput")->setProperty("text", "Existing");
        click("saveBookmark");
        QTRY_COMPARE(saves.size(), 1);
        QCOMPARE(lib.total(), 8);
        int id = saves.last().first().toInt();
        QCOMPARE(lib.byId(id)["tags"].toStringList(), QStringList{"Existing"});
        QTRY_VERIFY(!control("editor")->property("visible").toBool());
        QTest::keyClick(win, Qt::Key_E, Qt::ControlModifier);
        QTRY_VERIFY(control("editor")->property("opened").toBool());
        control("excerpt")->setProperty("checked", true);
        click("suggestButton");
        QTRY_VERIFY(control("editor")->property("draft").value<QJSValue>().isObject() ||
                    !control("editor")->property("draft").toMap().isEmpty());
        QTRY_VERIFY(control("useSuggestions")->property("visible").toBool());
        if (qEnvironmentVariableIsSet("LINKLEDGE_EDITOR_SCREENSHOT")) {
            QTest::qWait(180);
            QVERIFY(win->grabWindow().save(qEnvironmentVariable("LINKLEDGE_EDITOR_SCREENSHOT")));
        }
        QCOMPARE(lib.byId(id)["description"].toString(), QString());
        // Applying a suggestion edits the form; only saving commits the result.
        QMetaObject::invokeMethod(control("useSuggestions"), "clicked");
        QCOMPARE(lib.byId(id)["description"].toString(), QString());
        QMetaObject::invokeMethod(control("saveBookmark"), "clicked");
        QTRY_COMPARE(saves.size(), 2);
        QCOMPARE(lib.byId(id)["description"].toString(), QString("A reviewed description."));
        QCOMPARE(lib.byId(id)["collectionId"].toInt(), 2);
        QCOMPARE(lib.byId(id)["tags"].toStringList(), QStringList({"Existing", "Native Qt"}));
        client.saveLink(id, "https://native.example/qt", "Edited", "", 1, {"Existing"});
        QTRY_COMPARE(saves.size(), 3);
        QCOMPARE(lib.byId(id)["tags"].toStringList(), QStringList{"Existing"});
        client.createCollection("New collection");
        QTRY_COMPARE(saves.size(), 4);
        QCOMPARE(client.collections().last().toMap()["name"].toString(), QString("New collection"));
        QTRY_VERIFY(!win->property("dialogs").toBool());
        QVERIFY(win->property("canWrite").toBool());
        QCOMPARE(win->property("selectedId").toInt(), id);
        QMetaObject::invokeMethod(win, "trash");
        QTRY_VERIFY(control("removeSheet")->property("opened").toBool());
        QCOMPARE(lib.total(), 8);
        click("confirmDelete");
        QTRY_COMPARE(saves.size(), 5);
        QCOMPARE(lib.total(), 7);
        QCOMPARE(errors.size(), 1);
        // Exercise review, search, citation navigation and both binary formats in the actual panels.
        auto archive = client.archive();
        auto panelOpen = [&](const char *name) { return control(name)->property("opened").toBool(); };
        auto closePanel = [&](const char *name) {
            QMetaObject::invokeMethod(control(name), "close");
            QTRY_VERIFY(!control(name)->property("visible").toBool());
        };
        QTRY_VERIFY(!win->property("dialogs").toBool());
        lib.filter("", 1, "Research", 0);
        QCOMPARE(lib.count(), 1);
        click("openFiling");
        QTRY_VERIFY(panelOpen("filingRoom"));
        auto room = control("filingRoom");
        auto scope = control("filingScope");
        auto selectScope = [&](int index) {
            scope->setProperty("currentIndex", index);
            QMetaObject::invokeMethod(room, "populate");
            QMetaObject::invokeMethod(control("selectFiling"), "clicked");
            return room->property("selectedIds").value<QJSValue>().toVariant().toList();
        };
        QCOMPARE(scope->property("currentIndex").toInt(), 0);
        QCOMPARE(selectScope(1), QVariantList{3});
        QCOMPARE(selectScope(2), QVariantList{7});
        QCOMPARE(selectScope(0), QVariantList({2, 1}));
        QCOMPARE(lib.count(), 1);
        lib.filter("", 0, "", 0);
        click("suggestFiling");
        QTRY_VERIFY(control("acceptFiling")->property("enabled").toBool());
        QCOMPARE(lib.byId(2)["collectionName"].toString(), QString("Unorganized"));
        control("filingTag")->setProperty("text", "Reviewed");
        capture("filing-review");
        click("acceptFiling");
        QTRY_COMPARE(lib.byId(2)["collectionName"].toString(), QString("Field notes"));
        QVERIFY(lib.byId(2)["tags"].toStringList().contains("Reviewed"));
        QCOMPARE(lib.byId(2)["description"].toString(), QString("Notes on mapping the night sky."));
        click("skipFiling");
        QTRY_COMPARE(control("filingRoom")->property("stage").toString(), QString("done"));
        QCOMPARE(lib.byId(1)["collectionName"].toString(), QString("Unorganized"));
        closePanel("filingRoom");

        click("openArchiveSearch");
        QTRY_VERIFY(panelOpen("archiveSearch"));
        control("archiveQuery")->setProperty("text", "television");
        click("runArchiveSearch");
        QTRY_VERIFY(!archive->busy());
        QCOMPARE(archive->results().size(), 1);
        QCOMPARE(archive->results().first().toMap()["passage"].toInt(), 1);
        control("archiveQuery")->setProperty("text", "quiet living room");
        control("archiveSearchMode")->setProperty("currentIndex", 1);
        click("findEmbeddingModels");
        QTRY_COMPARE(control("embeddingModelName")->property("text").toString(),
                     QString("local-embedding"));
        click("runArchiveSearch");
        QTRY_VERIFY(!archive->busy());
        QCOMPARE(archive->results().size(), 3);
        QCOMPARE(archive->results().first().toMap()["id"].toInt(), 7);
        capture("archive-search");
        click("archiveHit-7");
        QTRY_VERIFY(panelOpen("archiveReader") && !archive->busy());
        QCOMPARE(archive->passages().size(), 2);
        QCOMPARE(control("archiveReader")->property("highlighted").toInt(), 1);
        click("summarizeArchive");
        QTRY_VERIFY(!archive->busy());
        QCOMPARE(archive->points().size(), 1);
        QCOMPARE(archive->points().first().toMap()["quote"].toString(), archive->passages()[1]);
        capture("archive-summary");
        click("citation-1");
        QVERIFY(!control("archiveReader")->property("showSummary").toBool());
        QCOMPARE(control("archiveReader")->property("highlighted").toInt(), 1);
        auto selector = control("archiveFormat");
        selector->setProperty("currentIndex", 1);
        QMetaObject::invokeMethod(selector, "activated", Q_ARG(int, 1));
        QTRY_VERIFY(!archive->busy());
        QTRY_COMPARE(control("savedPdf")->property("pageCount").toInt(), 1);
        QTRY_COMPARE(control("savedPdfPage")->property("status").toInt(), 1);
        QString tempPdf = archive->fileUrl().toLocalFile();
        selector->setProperty("currentIndex", 2);
        QMetaObject::invokeMethod(selector, "activated", Q_ARG(int, 2));
        QTRY_VERIFY(!archive->busy());
        QTRY_COMPARE(control("savedImage")->property("status").toInt(), 1);
        QVERIFY(!QFileInfo::exists(tempPdf));
        closePanel("archiveReader");
        closePanel("archiveSearch");
        archive->read(6, 4);
        QTRY_VERIFY(!archive->busy());
        QCOMPARE(archive->passages(), QStringList{"Variable fonts have adjustable axes."});
        archive->closeReader();
        archive->search("television", false, {});
        archive->cancel();
        QVERIFY(!archive->busy());
        if (qEnvironmentVariableIsSet("LINKLEDGE_TEST_LOCAL_MODEL")) {
            client.configureModel("http://127.0.0.1:1234/v1",
                                  qEnvironmentVariable("LINKLEDGE_TEST_LOCAL_MODEL"), {});
            QSignalSpy proposals(&client, &Client::suggestion);
            client.suggest(7, "https://notebook.example/notes/7", "Designing a personal reading index",
                           "Organizing reading notes and finding related ideas.", {"Research"}, true);
            QTRY_VERIFY_WITH_TIMEOUT(!client.thinking(), 200000);
            if (proposals.isEmpty() && errors.size() > 1)
                qWarning() << errors.last();
            QCOMPARE(proposals.size(), 1);
            QVERIFY(proposals.first().first().toMap()["usedExcerpt"].toBool());
            archive->read(7, 3);
            QTRY_VERIFY(!archive->busy());
            archive->summarize();
            QTRY_VERIFY_WITH_TIMEOUT(!archive->busy(), 200000);
            QVERIFY2(!archive->points().isEmpty(), qPrintable(archive->status()));
            archive->closeReader();
            if (qEnvironmentVariableIsSet("LINKLEDGE_TEST_EMBEDDING")) {
                archive->search("Keeping a smart TV offline for privacy", true,
                                qEnvironmentVariable("LINKLEDGE_TEST_EMBEDDING"));
                QTRY_VERIFY_WITH_TIMEOUT(!archive->busy(), 200000);
                QVERIFY2(!archive->results().isEmpty(), qPrintable(archive->status()));
                QCOMPARE(archive->results().first().toMap()["id"].toInt(), 7);
            }
        }
        // A second client changes a bookmark while the first has an old copy.
        Library otherLibrary;
        Client other(otherLibrary);
        other.login(url, "test-token", false);
        QTRY_VERIFY(other.connected() && !other.syncing());
        other.saveLink(7, "https://notebook.example/notes/7", "Edited elsewhere", "", 1, {"External"});
        QTRY_VERIFY(!other.writing());
        auto beforeErrors = errors.size();
        client.saveLink(7, "https://notebook.example/notes/7", "Old draft", "", 1, {"Research"});
        QTRY_COMPARE(errors.size(), beforeErrors + 1);
        QVERIFY(errors.last().first().toString().contains("changed on the server"));
        client.refresh();
        QTRY_VERIFY(!client.syncing());
        QCOMPARE(lib.byId(7)["name"].toString(), QString("Edited elsewhere"));
        QMetaObject::invokeMethod(control("errorSheet"), "close");
        QFile localeFile(temp.filePath("language"));
        QVERIFY(localeFile.open(QIODevice::WriteOnly));
        localeFile.write("da");
        localeFile.close();
        QTRY_COMPARE(translator.language(), QString("da"));
        QCOMPARE(control("newLink")->property("text").toString(), QString("Tilføj bogmærke"));
        win->resize(730, 530);
        QTest::qWait(160);
        if (qEnvironmentVariableIsSet("LINKLEDGE_SMALL_SCREENSHOT"))
            QVERIFY(win->grabWindow().save(qEnvironmentVariable("LINKLEDGE_SMALL_SCREENSHOT")));
        client.configureModel(url, "test-model", "model-token");
        QMetaObject::invokeMethod(sheet, "open");
        QTRY_VERIFY(sheet->property("opened").toBool());
        QCOMPARE(key->property("text").toString(), QString("model-token"));
        search->setProperty("text", "private search");
        control("newCollectionName")->setProperty("text", "private collection");
        auto tag = control("tagInput");
        tag->setProperty("text", "private tag");
        QMetaObject::invokeMethod(tag, "clear"); // Already empty, but still undoable.
        client.logout();
        verifyForgotten(key);
        QVERIFY(key->property("text").toString().isEmpty());
        client.login(url, "second-token", false);
        QTRY_VERIFY(client.connected() && !client.syncing());
        QVERIFY(client.modelKeyFor(url + "/v1").isEmpty());
        for (auto field : {search, tag, control("newCollectionName"), control("archiveQuery"),
                           control("filingTag"), control("bookmarkUrl"), control("description")})
            verifyForgotten(field);
        fixture.terminate();
        fixture.waitForFinished();
        QVERIFY2(retained.isEmpty(), qPrintable(retained.join(", ")));
    }
};
int main(int argc, char **argv) {
    // Keep the logout test away from the desktop keyring.
    qputenv("DBUS_SESSION_BUS_ADDRESS", "unix:path=/dev/null");
    QGuiApplication app(argc, argv);
    app.setApplicationName("linkledge-test");
    app.setOrganizationName("linkledge-test");
    QQuickStyle::setStyle("Material");
    Integration test;
    return QTest::qExec(&test, argc, argv);
}
#include "integration.moc"
