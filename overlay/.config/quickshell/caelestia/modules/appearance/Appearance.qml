pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Caelestia.Config
import Caelestia.Scheme
import Caelestia.Models
import Caelestia.Services
import qs.components
import qs.components.filedialog as Picker
import qs.services

Scope {
    id: root
    property bool opened: false
    property bool customOpen: false
    property bool galleryMore: false
    property string statusText: "Changes live"
    property string hex: "#79aaff"
    property string selected: Colours.scheme === "puff" ? Colours.flavour : "white"
    readonly property bool light: Colours.mode === ColoursImpl.Light
    readonly property color accent: Colours.palette.primary
    readonly property color fg: Colours.palette.onSurface
    readonly property color sub: Colours.palette.onSurfaceVariant
    readonly property color surface: Colours.palette.surfaceContainer
    readonly property color bg: Colours.palette.surface
    readonly property color tile: Colours.palette.surfaceContainerHigh
    readonly property string fontFamily: Tokens.font.body.medium.family
    readonly property var display: Screens.screens.find(s=>Hypr.monitorFor(s)?.focused) || Screens.screens[0]
    property var onScreen: display
    property real progress: opened ? 1 : 0
    readonly property var choices: [
        {name:"Custom",id:"custom",colour:"#79aaff"},
        {name:"Red",id:"red",colour:"#e47777"},
        {name:"Orange",id:"orange",colour:"#f1a263"},
        {name:"Yellow",id:"yellow",colour:"#eac865"},
        {name:"Green",id:"green",colour:"#80ce8c"},
        {name:"Blue",id:"blue",colour:"#79aaff"},
        {name:"Purple",id:"purple",colour:"#c3a1ff"},
        {name:"White",id:"white",colour:"#eeeeee"}
    ]
    readonly property var walls: [
        {name:"Wisps",file:"Heavenly-Little-Guy-Wisps.mp4"},
        {name:"Filaments",file:"Heavenly-Little-Guy-Filaments.mp4"},
        {name:"Flow",file:"Heavenly-Little-Guy-Flow.mp4"},
        {name:"Still",file:"Heavenly-Little-Guy.png"},
        {name:"Orbit",file:"Heavenly-Little-Guy-Orbit.mp4"},
        {name:"Plasma",file:"Heavenly-Little-Guy-Plasma.mp4"}
    ]
    readonly property string wallDir: Quickshell.env("HOME") + "/Pictures/Wallpapers/"
    function toggle():void {if(opened)close();else{onScreen=display;opened=true;statusText="Changes live"}}
    function close():void {customOpen=false;opened=false}
    function apply(mode, name, customHex):void {
        if(engine.running)return
        statusText="Applying…"
        let cmd=[Quickshell.shellPath("modules/appearance/theme-engine"),"apply",mode,name]
        if(name==="custom" && customHex)cmd.push(customHex)
        engine.command=cmd
        engine.running=true
    }
    function choose(name):void {
        if(name==="custom"){customOpen=true;return}
        apply(light?"light":"dark",name,"")
    }
    function setWall(path):void {
        if(!path)return
        Wallpapers.setWallpaper(path)
        statusText="Wallpaper changed"
    }
    Behavior on progress {NumberAnimation{duration:root.opened?420:300;easing.type:Easing.OutCubic}}
    Process{
        id:engine
        stdout:StdioCollector{}
        stderr:StdioCollector{id:engineError}
        onExited:(code,status)=>{
            root.statusText=code===0?"Changes saved":"Couldn't apply theme"
            if(code!==0)console.warn("Appearance engine:",engineError.text)
        }
    }
    IpcHandler{
        target:"appearance"
        function toggle():void {root.toggle()}
        function openMenu():void {if(!root.opened)root.toggle()}
        function hide():void {root.close()}
        function status():string {return JSON.stringify({open:root.opened,mode:root.light?"light":"dark",scheme:Colours.scheme,colour:root.selected,wallpaper:Wallpapers.current,accent:String(root.accent),busy:engine.running})}
        function apply(mode:string,colour:string):void {
            if((mode==="light"||mode==="dark")&&root.choices.some(x=>x.id===colour))root.apply(mode,colour,"")
        }
    }
    PanelWindow{
        id:win
        screen:root.onScreen
        visible:root.opened||root.progress>.001
        anchors {top:true;bottom:true;left:true;right:true}
        exclusionMode:ExclusionMode.Ignore
        color:"transparent"
        WlrLayershell.namespace:"caelestia-appearance"
        WlrLayershell.layer:WlrLayer.Top
        WlrLayershell.keyboardFocus: root.opened ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        contentItem.Config.screen: root.onScreen?.name ?? ""
        contentItem.Tokens.screen: root.onScreen?.name ?? ""
        readonly property real uiScale:Math.min(width/720,height/600,width>=2560?1.25:1.1)
        Rectangle{anchors.fill:parent;color:"#55000000";opacity:root.progress}
        MouseArea{anchors.fill:parent;onClicked:root.close()}
        Item {
            id:panel
            width:652;height:510
            anchors.centerIn:parent
            opacity:root.progress
            scale:win.uiScale*(.83+.17*root.progress)
            focus:true
            Keys.onEscapePressed:root.close()
            onVisibleChanged:if(visible)forceActiveFocus()
            Rectangle{
                anchors.fill:parent;radius:32;color:Qt.alpha(root.bg,.96)
                Behavior on color{ColorAnimation{duration:250}}
                layer.enabled:true
                layer.effect:MultiEffect{shadowEnabled:true;shadowColor:"#c9000000";shadowBlur:.8;shadowVerticalOffset:6;blurMax:28}
            }
            MouseArea{anchors.fill:parent}
            Text{x:29;y:12;text:"Appearance";font.family:root.fontFamily;font.pixelSize:28;font.weight:Font.Medium;color:root.fg}
            Text{x:610;y:12;text:"×";font.family:root.fontFamily;font.pixelSize:29;color:root.sub;MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:root.close()}}
            Text{x:29;y:65;text:"MODE";font.family:root.fontFamily;font.pixelSize:13;font.weight:Font.Medium;color:root.sub}
            Rectangle{
                x:29;y:86;width:594;height:55;radius:25;color:root.tile
                Behavior on color{ColorAnimation{duration:250}}
                Rectangle{x:6+(root.light?294:0);y:6;width:288;height:43;radius:21;color:root.accent
                    Behavior on x{NumberAnimation{duration:280;easing.type:Easing.OutCubic}}
                    Behavior on color{ColorAnimation{duration:250}}
                }
                Text{text:"☾  Dark";anchors.verticalCenter:parent.verticalCenter;horizontalAlignment:Text.AlignHCenter; width:288;x:6;font.family:root.fontFamily;font.pixelSize:18;font.weight:Font.Medium;color:root.light?root.fg:Colours.palette.onPrimary}
                Text{anchors.verticalCenter:parent.verticalCenter;width:288;x:300;horizontalAlignment:Text.AlignHCenter;text:"☀ Light";font.family:root.fontFamily;font.pixelSize:18;font.weight:Font.Medium;color:root.light?Colours.palette.onPrimary:root.fg}
                MouseArea{x:0;width:297;height:parent.height;cursorShape:Qt.PointingHandCursor;onClicked:if(root.light)root.apply("dark",root.selected,"")}
                MouseArea{x:297;width:297;height:parent.height;cursorShape:Qt.PointingHandCursor;onClicked:if(!root.light)root.apply("light",root.selected,"")}
            }
            Text{x:29;y:164;text:"ACCENT COLOR";font.family:root.fontFamily;font.pixelSize:13;font.weight:Font.Medium;color:root.sub}
            Repeater{
                model:root.choices
                delegate:Rectangle{
                    id:swatch
                    required property var modelData
                    required property int index
                    x:29+index*75;y:186;width:68;height:82;radius:18
                    color:root.selected===modelData.id?root.tile:"transparent"
                    Behavior on color{ColorAnimation{duration:190}}
                    Rectangle{x:15;y:6;width:38;height:38;radius:19;color:swatch.modelData.id==="custom"?root.hex:swatch.modelData.colour
                        Text{anchors.centerIn:parent;text:root.selected===swatch.modelData.id?"✓":swatch.modelData.id==="custom"?"+":"";font.family:root.fontFamily;font.pixelSize:21;color:"#171717"}
                    }
                    Text{anchors.horizontalCenter:parent.horizontalCenter;y:53;text:swatch.modelData.name;font.family:root.fontFamily;font.pixelSize:13;color:root.fg}
                    MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:root.choose(swatch.modelData.id)}
                }
            }
            Text{x:29;y:285;text:"WALLPAPER";font.family:root.fontFamily;font.pixelSize:13;font.weight:Font.Medium;color:root.sub}
            Text{x:438;y:283;text:"More  ›";font.family:root.fontFamily;font.pixelSize:14;color:root.sub;MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:root.galleryMore=!root.galleryMore}}
            Text{x:521;y:283;text:"Browse files ›";font.family:root.fontFamily;font.pixelSize:14;color:root.fg;MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:picker.open()}}
            Repeater{
                model:root.galleryMore?root.walls.slice(2):root.walls.slice(0,4)
                delegate:Item{
                    id:thumb
                    required property int index
                    required property var modelData
                    x:29+index*149;y:308;width:139;height:111
                    Rectangle{
                        id:thumbRect
                        width:139;height:85;radius:15;color:"#0b0b0b";clip:true
                        Image{anchors.fill:parent;source:Quickshell.shellPath("modules/appearance/thumbs/"+thumb.modelData.name+".jpg");fillMode:Image.PreserveAspectCrop}
                        Rectangle{x:106;y:7;width:26;height:26;radius:13;color:root.accent;visible:Wallpapers.current.endsWith(thumb.modelData.file)
                            Text{anchors.centerIn:parent;text:"✓";font.pixelSize:17;color:Colours.palette.onPrimary}
                        }
                    }
                    Text{anchors.horizontalCenter:parent.horizontalCenter;y:90;text:thumb.modelData.name;font.family:root.fontFamily;font.pixelSize:15;color:root.fg}
                    MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:root.setWall(root.wallDir+thumb.modelData.file)}
                }
            }
            Rectangle{
                x:29;y:436;width:594;height:47;radius:22;color:root.tile
                Text{x:18;anchors.verticalCenter:parent.verticalCenter;text:"Preview";color:root.sub;font.family:root.fontFamily;font.pixelSize:15}
                Rectangle{x:126;y:9;width:139;height:29;radius:15;color:root.accent;Behavior on color{ColorAnimation{duration:250}}
                    Text{anchors.centerIn:parent;text:"Accent";font.family:root.fontFamily;font.pixelSize:15;color:Colours.palette.onPrimary}
                }
                Text{anchors.right:parent.right;anchors.rightMargin:19;anchors.verticalCenter:parent.verticalCenter;text:root.statusText;font.family:root.fontFamily;font.pixelSize:14;color:root.sub}
            }
            Picker.FileDialog{
                id:picker
                title:"Select a wallpaper"
                filters: FileSystemModel.Images | FileSystemModel.Videos
                onAccepted:path=>root.setWall(path)
            }
            Rectangle {
                visible:root.customOpen
                anchors.centerIn:parent;width:420;height:302;radius:28;color:root.tile
                MouseArea{anchors.fill:parent}
                Text{x:22;y:14;text:"Custom accent";font.family:root.fontFamily;font.pixelSize:24;color:root.fg;font.weight:Font.Medium}
                Text{x:375;y:13;text:"×";font.pixelSize:25;color:root.sub;MouseArea{anchors.fill:parent;onClicked:root.customOpen=false}}
                Rectangle{x:22;y:55;width:55;height:55;radius:18;color:root.hex}
                TextField{
                    id:hexField;x:91;y:58;width:291;height:49
                    text:root.hex;placeholderText:"#RRGGBB";font.family:root.fontFamily;font.pixelSize:20;color:root.fg
                    background:Rectangle{radius:16;color:root.surface}
                    onTextEdited:if(/^#[0-9a-fA-F]{6}$/.test(text))root.hex=text
                }
                Repeater{model:["Red","Green","Blue"];delegate:Item{
                    required property int index;required property string modelData
                    x:22;y:120+index*43;width:376;height:41
                    Text{x:0;anchors.verticalCenter:parent.verticalCenter;text:parent.modelData;font.family:root.fontFamily;font.pixelSize:15;color:root.fg}
                    Slider{x:65;width:310;anchors.verticalCenter:parent.verticalCenter;from:0;to:255;stepSize:1;value:parseInt(root.hex.slice(1+parent.index*2,3+parent.index*2),16)
                        onMoved:{const i=1+parent.index*2;root.hex=root.hex.slice(0,i)+Math.round(value).toString(16).padStart(2,"0")+root.hex.slice(i+2);hexField.text=root.hex}
                    }
                }}
                Rectangle{x:22;y:255;width:376;height:31;radius:15;color:root.accent
                    Text{anchors.centerIn:parent;text:"Apply custom color";font.family:root.fontFamily;font.pixelSize:16;color:Colours.palette.onPrimary}
                    MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:if(/^#[a-fA-F0-9]{6}$/.test(root.hex)){root.apply(root.light?"light":"dark","custom",root.hex);root.customOpen=false}}
                }
            }
        }
    }
}
