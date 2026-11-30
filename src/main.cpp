#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include "client.h"
#include "theme.h"
#include "translator.h"

int main(int argc, char **argv) {
    QGuiApplication app(argc, argv);
    app.setOrganizationName("Linkledge");
    app.setApplicationName("linkledge");
    app.setApplicationDisplayName("Linkledge");
    app.setApplicationVersion("0.2.0");
    app.setDesktopFileName("linkledge");
    app.setWindowIcon(QIcon(":/mark.svg"));
    QQuickStyle::setStyle("Material");
    Translator translator;
    app.installTranslator(&translator);
    Theme theme;
    Library library;
    Client client(library);
    QQmlApplicationEngine engine;
    QObject::connect(&translator, &Translator::changed, &engine, &QQmlEngine::retranslate);
    engine.rootContext()->setContextProperty("translator", &translator);
    engine.rootContext()->setContextProperty("appTheme", &theme);
    engine.rootContext()->setContextProperty("library", &library);
    engine.rootContext()->setContextProperty("client", &client);
    engine.load(QUrl("qrc:/Main.qml"));
    if (engine.rootObjects().isEmpty())
        return 1;
    QTimer::singleShot(0, &client, &Client::restore);
    return app.exec();
}
