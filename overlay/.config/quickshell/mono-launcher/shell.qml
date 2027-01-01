pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Caelestia.Scheme
ShellRoot {
    id: root
    readonly property bool lightMode: Colours.mode === ColoursImpl.Light
    readonly property color uiText: Colours.palette.onSurface
    readonly property color uiSub: Colours.palette.onSurfaceVariant
    readonly property color uiAccent: Colours.palette.primary
    readonly property color uiOnAccent: Colours.palette.onPrimary
    readonly property color uiBg: lightMode ? Qt.alpha(Colours.palette.surfaceContainer,.96) : "#f2131313"
    readonly property color uiTile: lightMode ? Colours.palette.surfaceContainerHigh : "#292929"
    readonly property color uiHover: lightMode ? Colours.palette.surfaceContainerHighest : "#3e3e3e"
    function iconPath(name, dark) {
        return "icons/"+name+(dark?"-dark":"")+".svg"
    }
    property bool opened: false
    property string screenName: ""
    property string query: ""
    property int selection: 0
    property real progress: opened ? 1 : 0
    property real searchMix: query.trim().length > 0 ? 1 : 0
    readonly property var targetScreen: Quickshell.screens.find(s=>s.name===screenName) || Quickshell.screens[0]
    readonly property var entries: DesktopEntries.applications.values
    function entryFor(id) { return entries.find(e=>e.id===id || e.id===id+".desktop") }
    function make(id,label,icon,command) {return {id:id,name:label,icon:icon,entry:entryFor(id),command:command||[],description:label==="Terminal"?"Foot terminal emulator":label}}
    readonly property var pins: [
       make("firefox","Firefox","firefox"),
       make("foot","Terminal","terminal"),
       make("thunar","Files","files"),
       make("com.saivert.pwvucontrol","Audio","settings"),
       make("littleguy","Little Guy","little-guy"),
       make("spotify","Spotify","spotify"),
       make("qalc","Calculator","calculator",["foot","qalc"]),
       make("micro","Editor","editor",["foot","micro"])
    ].filter(p=>p.entry||p.command.length)
    readonly property var results: {
        if (!query.trim()) return pins
        const q=query.trim().toLowerCase()
        let all=pins.slice()
        for (const e of entries) {
            if (all.some(p=>p.entry && p.entry.id===e.id)) continue
            all.push({id:e.id,name:e.name,icon:"grid",entry:e,command:[],description:e.genericName||e.comment||"Application"})
        }
        function score(p) {
            const name=p.name.toLowerCase(), description=String(p.description||"").toLowerCase()
            const id=p.id.toLowerCase()
            if(name===q) return 0
            if(name.startsWith(q)) return 1
            if(name.includes(q)) return 2
            if(id.includes(q)) return 3
            if(description.includes(q)) return 4
            return 999
        }
        return all.filter(p=>score(p)<999).sort((a,b)=>score(a)-score(b)||a.name.localeCompare(b.name)).slice(0,4)
    }
    function launch(p) {
        if(!p)return
        close()
        if(p.command.length)Quickshell.execDetached({command:p.command})
        else if(p.entry.runInTerminal)Quickshell.execDetached({command:["foot",...p.entry.command],workingDirectory:p.entry.workingDirectory})
        else p.entry.execute()
    }
    function open(name) {
        if(name)screenName=name
        query="";selection=0;opened=true
        Qt.callLater(()=>search.forceActiveFocus())
    }
    function close() {opened=false}
    function toggle(name) {if(opened)close();else open(name)}
    function step(n) {if(results.length>0)selection=(selection+n+results.length)%results.length}
    onQueryChanged:selection=0
    Behavior on progress { NumberAnimation {duration: root.opened?470:310;easing.type:root.opened?Easing.OutCubic:Easing.InOutCubic} }
    Behavior on searchMix { NumberAnimation {duration:240;easing.type:Easing.InOutCubic} }
    IpcHandler {
        target:"launcher"
        function toggle(screen:string):void {root.toggle(screen)}
        function show(screen:string):void {root.open(screen)}
        function hide():void {root.close()}
        function searchFor(q:string):void {root.query=q}
        function status():string {return JSON.stringify({opened:root.opened,screen:root.targetScreen?root.targetScreen.name:"",query:root.query,apps:root.entries.length,pins:root.pins.map(p=>p.name),matches:root.results.map(p=>p.name)})}
    }
    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            required property var modelData
            screen: modelData
            visible: (root.opened || root.progress > 0.001) && modelData !== root.targetScreen
            color: "transparent"
            anchors { left: true; right: true; top: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "mono-launcher"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            Rectangle {
                anchors.fill: parent
                color: "#66000000"
                opacity: root.progress
            }
            MouseArea { anchors.fill: parent; onClicked: root.close() }
        }
    }
    PanelWindow {
        id: win
        screen:root.targetScreen
        visible: root.opened||root.progress>0.001
        color:"transparent"
        anchors {left:true;right:true;top:true;bottom:true}
        exclusionMode:ExclusionMode.Ignore
        WlrLayershell.namespace:"mono-launcher"
        WlrLayershell.layer:WlrLayer.Top
        WlrLayershell.keyboardFocus:root.opened?WlrKeyboardFocus.Exclusive:WlrKeyboardFocus.None
        readonly property real uiScale: Math.min(width/720,height/580,width>=2560?1.35:1.15)
        Rectangle {anchors.fill:parent;color:"#66000000";opacity:root.progress}
        MouseArea {anchors.fill:parent;onClicked:root.close()}
        Rectangle {
            id: panel
            readonly property real p:root.progress
            width:(100+550*p)*win.uiScale
            height:(45+468*p)*win.uiScale
            x:(win.width-width)/2
            y:(win.height-75*win.uiScale-height/2)*(1-p)+(win.height-height)/2*p
            radius:Math.min(height/2,32*win.uiScale)
            color:root.uiBg; border.color:root.lightMode?Colours.palette.outlineVariant:"#686868";border.width:1
            clip:true
            MouseArea {anchors.fill:parent}
            Item {
                id: content
                width:650;height:513
                anchors.centerIn:parent
                transformOrigin:Item.Center
                scale:win.uiScale
                opacity:Math.max(0,Math.min(1,(panel.p-.62)/.38))
                visible:opacity>0.001
                Text {x:24;y:10;text:"Applications";font.family:"Rubik";font.pixelSize:26;font.weight:Font.Medium;color:root.uiText}
                Text {x:590;y:22;text:"ESC";font.family:"Rubik";font.pixelSize:13;color:root.uiSub;MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:root.close()}}
                Rectangle {
                    x:23;y:52;width:604;height:60;radius:25;color:root.uiTile;border.color:"#777777";border.width:1
                    Image {x:18;y:17;width:26;height:26;source:root.iconPath("search",root.lightMode);sourceSize.width:52;sourceSize.height:52}
                    TextField {
                        id:search
                        x:60;y:0;width:520;height:60
                        text:root.query
                        onTextEdited:root.query=text
                        placeholderText:"Search anything..."
                        placeholderTextColor:root.uiSub;color:root.uiText
                        font.family:"Rubik";font.pixelSize:19
                        padding:0;selectByMouse:true
                        background:Item{}
                        Keys.priority:Keys.BeforeItem
                        Keys.onPressed:event=>{
                            if(event.key===Qt.Key_Escape){root.close();event.accepted=true}
                            else if(event.key===Qt.Key_Up||event.key===Qt.Key_Backtab){root.step(-1);event.accepted=true}
                            else if(event.key===Qt.Key_Down||event.key===Qt.Key_Tab){root.step(1);event.accepted=true}
                            else if(event.key===Qt.Key_Left&&!root.query){root.step(-1);event.accepted=true}
                            else if(event.key===Qt.Key_Right&&!root.query){root.step(1);event.accepted=true}
                            else if(event.key===Qt.Key_Return||event.key===Qt.Key_Enter){root.launch(root.results[root.selection]);event.accepted=true}
                        }
                    }
                }
                Item {
                    opacity:1-root.searchMix;visible:opacity>0.001;enabled:!root.query.trim()
                    anchors.fill:parent
                    Text{x:25;y:129;text:"PINNED";color:root.uiSub;font.family:"Rubik";font.pixelSize:13;font.weight:Font.Medium}
                    Repeater {
                        model:root.pins
                        delegate: Rectangle {
                            id: tile
                            required property var modelData
                            required property int index
                            x:23+(index%4)*153
                            property real appear:0
                            y:159+Math.floor(index/4)*110+15*(1-appear)-(hover.hovered?4:0)
                            width:145;height:100;radius:21
                            opacity:appear
                            color:hover.hovered?root.uiHover:root.uiTile
                            border.color:hover.hovered||root.selection===index?root.uiAccent:Colours.palette.outlineVariant
                            border.width:1
                            Behavior on y {NumberAnimation{duration:160;easing.type:Easing.OutCubic}}
                            Behavior on color {ColorAnimation{duration:140}}
                            Behavior on appear {NumberAnimation{duration:280;easing.type:Easing.OutCubic}}
                            Timer {id:stagger;interval:180+tile.index*36;onTriggered:tile.appear=1}
                            Connections {target:root;function onOpenedChanged(){if(root.opened){tile.appear=0;stagger.restart()}else{stagger.stop();tile.appear=0}}}
                            Component.onCompleted:if(root.opened)stagger.start()
                            Image {anchors.horizontalCenter:parent.horizontalCenter;y:13;width:39;height:39;source:root.iconPath(tile.modelData.icon,root.lightMode);sourceSize.width:78;sourceSize.height:78}
                            Text {anchors.horizontalCenter:parent.horizontalCenter;y:62;text:tile.modelData.name;font.family:"Rubik";font.pixelSize:16;color:root.uiText}
                            HoverHandler{id:hover;cursorShape:Qt.PointingHandCursor}
                            TapHandler{onTapped:root.launch(tile.modelData)}
                        }
                    }
                }
                Item {
                    anchors.fill:parent
                    opacity:root.searchMix
                    visible:opacity>0.001;enabled:root.query.trim().length>0
                    Text{x:25;y:129;text:root.results.length?"BEST MATCH":"NO MATCHES";font.family:"Rubik";font.pixelSize:13;font.weight:Font.Medium;color:root.uiSub}
                    Rectangle {
                        id:best
                        x:23;y:159+12*(1-root.searchMix);width:604;height:91;radius:23
                        visible:root.results.length>0
                        color:root.selection===0?root.uiAccent:root.uiTile
                        Behavior on color{ColorAnimation{duration:150}}
                        Rectangle {x:18;y:17;width:57;height:57;radius:17;color:root.selection===0?Qt.tint(root.uiAccent,Qt.alpha(root.uiOnAccent,.14)):root.uiHover
                            Image {anchors.centerIn:parent;width:35;height:35;source:root.iconPath(root.results[0]?.icon||"grid",root.selection===0?!root.lightMode:root.lightMode);sourceSize.width:70;sourceSize.height:70}
                        }
                        Text{x:92;y:15;width:440;text:root.results[0]?.name||"";elide:Text.ElideRight;font.family:"Rubik";font.pixelSize:21;font.weight:Font.Medium;color:root.selection===0?root.uiOnAccent:root.uiText}
                        Text{x:92;y:46;width:440;text:root.results[0]?.description||"";elide:Text.ElideRight;font.family:"Rubik";font.pixelSize:15;color:root.selection===0?Qt.alpha(root.uiOnAccent,.78):root.uiSub}
                        Text{x:565;y:30;text:"↵";font.pixelSize:22;color:root.selection===0?root.uiOnAccent:root.uiText}
                        MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:root.launch(root.results[0])}
                    }
                    Text{x:25;y:272;visible:root.results.length>0;text:root.results.length>1?"OTHER RESULTS":"QUICK ACTIONS";font.family:"Rubik";font.pixelSize:13;font.weight:Font.Medium;color:root.uiSub}
                    Repeater {
                        model:root.results.slice(1,4)
                        delegate:Rectangle {
                            required property int index
                            required property var modelData
                            x:23;y:295+index*37;width:604;height:33;radius:12
                            color:root.selection===index+1?root.uiAccent:root.uiTile
                            Text{x:15;anchors.verticalCenter:parent.verticalCenter;text:parent.modelData.name;font.family:"Rubik";font.pixelSize:15;color:root.selection===parent.index+1?root.uiOnAccent:root.uiText}
                            MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:root.launch(parent.modelData)}
                        }
                    }
                    Rectangle {
                        x:23;y:295;width:604;height:57;radius:19;color:root.uiTile;border.color:"#383838";visible:root.results.length===1
                        Image{x:20;y:15;width:27;height:27;source:root.iconPath(root.results[0]?.icon||"grid",root.lightMode)}
                        Text{x:62;anchors.verticalCenter:parent.verticalCenter;text:"Open application";font.family:"Rubik";font.pixelSize:17;color:root.uiText}
                        MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:root.launch(root.results[0])}
                    }
                    Text {x:25;y:185;visible:!root.results.length;text:"Try another search.";font.pixelSize:18;color:root.uiSub;font.family:"Rubik"}
                }
                Rectangle{x:23;y:405;width:604;height:1;color:Colours.palette.outlineVariant}
                Text{x:25;y:423;text:"↑ ↓  Navigate";font.family:"Rubik";font.pixelSize:14;color:root.uiSub}
                Text{x:210;y:423;text:"↵  Launch";font.family:"Rubik";font.pixelSize:14;color:root.uiSub}
                Text{x:550;y:423;text:"Esc  Close";font.family:"Rubik";font.pixelSize:14;color:root.uiSub}
                onVisibleChanged:if(visible&&root.opened)Qt.callLater(()=>search.forceActiveFocus())
            }
            Item {
                anchors.centerIn:parent;width:100*win.uiScale;height:45*win.uiScale
                opacity:Math.max(0,1-panel.p*1.6)
                Image{x:14*win.uiScale;y:10*win.uiScale;width:25*win.uiScale;height:25*win.uiScale;source:root.iconPath("grid",root.lightMode)}
                Text{x:46*win.uiScale;anchors.verticalCenter:parent.verticalCenter;text:"Apps";font.family:"Rubik";font.pixelSize:17*win.uiScale;color:root.uiText}
            }
        }
    }
}
