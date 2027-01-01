#include <QCoreApplication>
#include <QFile>
#include <QDir>
#include <QSaveFile>
#include <QTextStream>
#include <QJsonDocument>
#include <QFileInfo>
#include <QMap>
#include <caelestia/scheme/scheme.hpp>
#include <caelestia/theme/theme.hpp>
#include <caelestia/config/paths.hpp>
#include <stdexcept>
#include <cstdlib>
using namespace caelestia::scheme;
static const QMap<QString,QString> seeds={{"red","#e47777"},{"orange","#f1a263"},{"yellow","#eac865"},{"green","#80ce8c"},{"blue","#79aaff"},{"purple","#c3a1ff"},{"white","#eeeeee"},{"custom","#79aaff"}};
static void writeScheme(const SchemeData& data) {
    const QString dir=caelestia::config::ConfigPaths::customSchemesDir()+"/puff/"+data.flavour;
    QDir().mkpath(dir);
    QSaveFile f(dir+"/"+modeName(data.mode)+".txt");
    if (!f.open(QIODevice::WriteOnly|QIODevice::Text)) throw std::runtime_error("Cannot write palette");
    QTextStream out(&f);
    for(const auto& entry:namedColours(data.colours)) out<<entry.name<<" "<<entry.colour.name(QColor::HexRgb).mid(1)<<"\n";
    out.flush();
    if(!f.commit())throw std::runtime_error("Cannot commit palette");
}
static SchemeData build(const QString& colour, Mode mode,QColor seed,const QString& original) {
    if(colour=="white" && mode==Mode::Dark){
        QFile f(original);
        if(!f.open(QIODevice::ReadOnly))throw std::runtime_error("Original palette missing");
        auto data=fromJson(QJsonDocument::fromJson(f.readAll()).object());
        if(!data)throw std::runtime_error("Original palette invalid");
        data->name="puff";data->flavour="white";data->mode=mode;return *data;
    }
    auto base=Scheme::forColour(mode==Mode::Dark?"dynamic-black":"dynamic",seed);
    if(!base)throw std::runtime_error("Colour engine unavailable");
    auto flavour=base->flavour(colour=="white"?"monochrome":"vibrant");
    if(!flavour)throw std::runtime_error("Palette unavailable");
    auto data=flavour->data(mode).result();
    data.name="puff";data.flavour=colour;return data;
}
int main(int argc,char**argv){
    QCoreApplication app(argc,argv);
    const auto args=app.arguments();
    try {
        const QString original=QCoreApplication::applicationDirPath()+"/original-white-dark.json";
        if(args.size()==2 && args[1]=="prepare"){
            for(auto it=seeds.begin();it!=seeds.end();++it)
                for(auto mode:{Mode::Dark,Mode::Light})
                    writeScheme(build(it.key(),mode,QColor(it.value()),original));
            QTextStream(stdout)<<"Prepared 16 palettes"<<Qt::endl;std::_Exit(0);
        }
        if(args.size()<4||args[1]!="apply")throw std::runtime_error("Usage: theme-engine apply dark|light colour [#RRGGBB]");
        const auto mode=args[2]=="light"?Mode::Light:Mode::Dark;
        const auto colour=args[3];
        if(!seeds.contains(colour)||!(args[2]=="light"||args[2]=="dark"))throw std::runtime_error("Invalid theme");
        if(colour=="custom"&&args.size()>=5){
            QColor seed(args[4]);
            if(!seed.isValid()||args[4].size()!=7)throw std::runtime_error("Invalid hex color");
            for(auto m:{Mode::Dark,Mode::Light})writeScheme(build(colour,m,seed,original));
        }
        auto scheme=Scheme::forName("puff").result();
        if(!scheme)throw std::runtime_error("Puff palette missing");
        auto flavour=scheme->flavour(colour);
        if(!flavour)throw std::runtime_error("Accent not found");
        auto data=flavour->data(mode).result();
        caelestia::theme::Theme(data).apply().waitForFinished();
        QTextStream(stdout)<<"Applied "<<colour<<" "<<modeName(mode)<<Qt::endl;
        std::_Exit(0);
    }catch(const std::exception&e){QTextStream(stderr)<<e.what()<<"\n";return 1;}
}
