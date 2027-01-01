import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root
    property string bridge: Quickshell.shellDir + "/bridge.py"
    property var prefs: ({ model: "qwen2.5:1.5b", screen: "", corner: "bottom-left", size: 110, motion: true })
    property var threads: []
    property string activeId: ""
    property bool opened: false
    property bool hidden: false
    property bool setting: false
    property bool history: false
    property bool loaded: false
    property bool dirty: false
    property bool online: false
    property bool busy: false
    property bool happy: false
    property bool stopping: false
    property var models: []
    property string streamText: ""
    property string errorText: ""
    property string pendingJson: ""
    readonly property bool isLeft: prefs.corner.endsWith("left")
    readonly property bool isTop: prefs.corner.startsWith("top")
    readonly property var displayScreen: Quickshell.screens.find(s=>s.name===prefs.screen) || Quickshell.screens[0]
    readonly property bool sideBySide: !!displayScreen && displayScreen.height < prefs.size + 630
    readonly property var activeThread: threads.find(t=>t.id===activeId) || null
    readonly property var activeMessages: activeThread ? activeThread.messages : []
    readonly property var displayMessages: busy ? activeMessages.concat([{role:"assistant",content:streamText || "Thinking…"}]) : activeMessages
    function newChat() {
        if (busy) return
        const t={id:Date.now().toString()+Math.random().toString(36).slice(2,7), title:"New chat", messages:[]}
        threads=[t].concat(threads).slice(0,100)
        activeId=t.id;errorText="";history=false;setting=false;saveSoon()
    }
    function updatePrefs(key,val) {
        let p=Object.assign({},prefs); p[key]=val;prefs=p;saveSoon()
    }
    function append(role,content) {
        threads=threads.map(t=>{
            if(t.id!==activeId)return t
            let title=t.title
            if(role==="user" && t.messages.length===0)title=content.slice(0,48)
            return {id:t.id,title:title,messages:t.messages.concat([{role:role,content:content}])}
        })
        saveSoon()
    }
    function saveSoon(){ if(!loaded)return; dirty=true; saveTimer.restart() }
    function saveNow(){ if(!loaded||!dirty||saveProc.running)return;dirty=false;saveProc.running=true }
    function refresh(){ if(!modelsProc.running)modelsProc.running=true }
    function toggle(){ hidden=false; opened=!opened; if(opened)refresh() }
    function send(content) {
        const s=content.trim()
        if(!s||busy)return
        if(!online||models.length===0){errorText="Start Ollama and install an AI model, then tap Refresh.";return}
        if(models.indexOf(prefs.model)<0){errorText="Choose an installed model in Settings.";return}
        if(!activeThread)newChat()
        errorText="";streamText="";stopping=false;happy=false
        append("user",s)
        pendingJson=JSON.stringify({model:prefs.model,messages:activeMessages})
        busy=true;chatProc.running=true
    }
    function received(line) {
        try {
            let e=JSON.parse(line)
            if(e.type==="delta")streamText+=e.content
            if(e.type==="done"){
                append("assistant",e.content);busy=false;streamText="";happy=true;happyTimer.restart()
            }
            if(e.type==="error"){errorText=e.message;busy=false;streamText=""}
        }catch(e){errorText="Unexpected model response."}
    }
    Component.onCompleted: {loadProc.running=true;refresh()}
    Timer { id: saveTimer; interval: 250; onTriggered: root.saveNow() }
    Timer { id: happyTimer; interval: 2400; onTriggered: root.happy=false }
    Timer { interval: 10000; running: root.opened; repeat:true; onTriggered:root.refresh() }
    Process {
        id:loadProc
        command:["python",root.bridge,"load"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let d=JSON.parse(text)
                    if(d.prefs)root.prefs=Object.assign({},root.prefs,d.prefs)
                    if(Array.isArray(d.threads))root.threads=d.threads
                    if(typeof d.activeId==="string")root.activeId=d.activeId
                }catch(e){root.errorText="Could not read the saved chat history."}
                root.loaded=true
                if(!root.activeThread)root.newChat()
                root.refresh()
            }
        }
    }
    Process {
        id:saveProc
        command:["python",root.bridge,"save"]
        stdinEnabled:true
        onStarted:write(JSON.stringify({prefs:root.prefs,threads:root.threads,activeId:root.activeId})+"\n")
        onExited: (code,status)=>{if(code!==0)root.errorText="Couldn't save chat history.";if(root.dirty)saveTimer.restart()}
        stdout: StdioCollector {}
    }
    Process {
        id:modelsProc
        command:["python",root.bridge,"models"]
        stdout:StdioCollector {
            onStreamFinished:{
                try {
                    const d=JSON.parse(text);root.online=!!d.online;root.models=d.models||[]
                    if(root.models.length>0 && root.models.indexOf(root.prefs.model)<0){
                        root.updatePrefs("model",root.models.indexOf("qwen3.5:9b")>=0?"qwen3.5:9b":root.models[0])
                    }
                }catch(e){root.online=false;root.models=[]}
            }
        }
    }
    Process {
        id:chatProc
        command:["python",root.bridge,"chat"]
        stdinEnabled:true
        onStarted:write(root.pendingJson+"\n")
        stdout:SplitParser { onRead:data=>root.received(data) }
        onExited:(code,status)=>{
            if(root.busy){root.busy=false;root.streamText="";if(!root.stopping)root.errorText="The model connection ended before replying."}
            root.stopping=false
        }
    }

    IpcHandler {
        target:"littleguy"
        function toggle():void {root.toggle()}
        function toggleMascot():void {root.hidden=!root.hidden;if(root.hidden)root.opened=false}
        function show():void {root.hidden=false;root.opened=true;root.refresh()}
        function hide():void {root.opened=false;root.hidden=true}
        function closeChat():void {root.opened=false}
        function status():string {return JSON.stringify({online:root.online,models:root.models,model:root.prefs.model,screen:root.displayScreen?root.displayScreen.name:"",corner:root.prefs.corner,opened:root.opened,busy:root.busy,loaded:root.loaded})}
        function setCorner(c:string):void {if(["top-left","top-right","bottom-left","bottom-right"].indexOf(c)>=0)root.updatePrefs("corner",c)}
        function setScreen(s:string):void {if(Quickshell.screens.some(v=>v.name===s))root.updatePrefs("screen",s)}
    }
    PanelWindow {
        id:mascotWin
        screen: root.displayScreen
        visible: !root.hidden && !!root.displayScreen
        color:"transparent"
        implicitWidth:root.prefs.size+12;implicitHeight:root.prefs.size+16
        anchors.left:root.isLeft;anchors.right:!root.isLeft;anchors.top:root.isTop;anchors.bottom:!root.isTop
        margins.left:root.isLeft?18:0;margins.right:root.isLeft?0:18
        margins.top:root.isTop?16:0;margins.bottom:root.isTop?0:16
        exclusionMode:ExclusionMode.Ignore
        WlrLayershell.layer:WlrLayer.Top
        WlrLayershell.namespace:"littleguy-mascot"
        WlrLayershell.keyboardFocus:WlrKeyboardFocus.None
        Mascot {anchors.fill:parent;anchors.margins:6;thinking:root.busy;happy:root.happy;motion:root.prefs.motion}
        MouseArea {anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:root.toggle()}
    }
    PanelWindow {
        id:chatWin
        screen:root.displayScreen
        visible:root.opened&&!root.hidden&&!!root.displayScreen
        color:"transparent"
        implicitWidth:440;implicitHeight:570
        anchors.left:root.isLeft;anchors.right:!root.isLeft;anchors.top:root.isTop;anchors.bottom:!root.isTop
        margins.left:root.isLeft?(root.sideBySide?root.prefs.size+36:18):0;margins.right:root.isLeft?0:(root.sideBySide?root.prefs.size+36:18)
        margins.top:root.isTop?(root.sideBySide?16:root.prefs.size+36):0;margins.bottom:root.isTop?0:(root.sideBySide?16:root.prefs.size+36)
        exclusionMode:ExclusionMode.Ignore
        WlrLayershell.layer:WlrLayer.Top
        WlrLayershell.namespace:"littleguy-chat"
        WlrLayershell.keyboardFocus:WlrKeyboardFocus.OnDemand
        Rectangle {
            anchors.fill:parent; radius:28; color:"#f2161616";border.color:"#555555";border.width:1
            clip:true
            ColumnLayout {
                anchors.fill:parent;anchors.margins:18;spacing:10
                RowLayout {
                    Layout.fillWidth:true;spacing:10
                    Mascot {Layout.preferredWidth:48;Layout.preferredHeight:48;thinking:root.busy;happy:root.happy;motion:false}
                    ColumnLayout {
                        spacing:1; Layout.fillWidth:true
                        Text{text:"Little Guy";color:"#ffffff";font.pixelSize:22;font.bold:true}
                        Text{text:root.busy?"Thinking…":(root.online?(root.models.length?root.prefs.model:"Ollama online · no model"):"Ollama offline");color:"#bdbdbd";font.pixelSize:12;elide:Text.ElideRight;Layout.fillWidth:true}
                    }
                    NiceButton {text:"＋";onClicked:root.newChat();enabled:!root.busy}
                    NiceButton {text:"☰";onClicked:{root.history=!root.history;root.setting=false}}
                    NiceButton {text:"⚙";onClicked:{root.setting=!root.setting;root.history=false;root.refresh()}}
                    NiceButton {text:"×";onClicked:root.opened=false}
                }
                Rectangle {Layout.fillWidth:true;height:1;color:"#444444"}
                ColumnLayout {
                    visible:root.setting
                    Layout.fillHeight:true;Layout.fillWidth:true;spacing:10
                    Text{text:"Settings";font.bold:true;font.pixelSize:22;color:"white"}
                    Text{text:"AI model";color:"#dedede";font.pixelSize:15}
                    ComboBox {
                        id:modelCombo;Layout.fillWidth:true
                        model:root.models.length?root.models:[root.prefs.model]
                        currentIndex:Math.max(0,model.indexOf(root.prefs.model))
                        onActivated:root.updatePrefs("model",currentText)
                        palette.base:"#202020";palette.button:"#282828";palette.text:"white";palette.buttonText:"white";palette.highlight:"#626262";palette.highlightedText:"white"
                    }
                    NiceButton{text:"Refresh installed models";Layout.fillWidth:true;onClicked:root.refresh()}
                    Text{text:root.online?(root.models.length?"Local models only. No cloud AI.":"Run ollama pull qwen3.5:9b"):"Start Ollama using ollama serve";color:"#b4b4b4";font.pixelSize:13;wrapMode:Text.Wrap;Layout.fillWidth:true}
                    Text{text:"Monitor";color:"#dedede";font.pixelSize:15}
                    ComboBox {
                        Layout.fillWidth:true
                        model:Quickshell.screens.map(s=>s.name)
                        currentIndex:Math.max(0,model.indexOf(root.prefs.screen))
                        onActivated:root.updatePrefs("screen",currentText)
                        palette.base:"#202020";palette.button:"#282828";palette.text:"white";palette.buttonText:"white"
                    }
                    Text{text:"Corner";color:"#dedede";font.pixelSize:15}
                    ComboBox {
                        Layout.fillWidth:true
                        model:["bottom-left","bottom-right","top-left","top-right"]
                        currentIndex:Math.max(0,model.indexOf(root.prefs.corner))
                        onActivated:root.updatePrefs("corner",currentText)
                        palette.base:"#202020";palette.button:"#282828";palette.text:"white";palette.buttonText:"white"
                    }
                    Text{text:"Mascot size: "+root.prefs.size+" px";color:"#dedede";font.pixelSize:15}
                    Slider {Layout.fillWidth:true;from:76;to:700;stepSize:2;value:root.prefs.size;onMoved:root.updatePrefs("size",Math.round(value))}
                    CheckBox {text:"Idle animations and blinking";checked:root.prefs.motion;onToggled:root.updatePrefs("motion",checked);palette.windowText:"white";palette.text:"white"}
                    Item{Layout.fillHeight:true}
                    NiceButton{text:"Back to chat";Layout.fillWidth:true;onClicked:root.setting=false}
                }
                ColumnLayout {
                    visible:root.history
                    Layout.fillWidth:true;Layout.fillHeight:true
                    Text{text:"Chat history";color:"white";font.pixelSize:22;font.bold:true}
                    ListView {
                        Layout.fillWidth:true;Layout.fillHeight:true;clip:true;spacing:7
                        model:root.threads
                        delegate:NiceButton {
                            required property var modelData
                            width:ListView.view.width
                            text:modelData.title
                            enabled:!root.busy
                            onClicked:{root.activeId=modelData.id;root.history=false;root.errorText="";root.saveSoon()}
                        }
                    }
                    NiceButton{text:"New chat";Layout.fillWidth:true;enabled:!root.busy;onClicked:root.newChat()}
                }
                ColumnLayout {
                    visible:!root.setting&&!root.history
                    Layout.fillWidth:true;Layout.fillHeight:true;spacing:8
                    ListView {
                        id:messages
                        Layout.fillWidth:true;Layout.fillHeight:true;clip:true;spacing:10;boundsBehavior:Flickable.StopAtBounds
                        model:root.displayMessages
                        onCountChanged:Qt.callLater(positionViewAtEnd)
                        onContentHeightChanged:Qt.callLater(positionViewAtEnd)
                        delegate:Item {
                            required property var modelData
                            width:ListView.view.width
                            height:bubble.implicitHeight+3
                            Rectangle {
                                id:bubble
                                anchors.right:modelData.role==="user"?parent.right:undefined
                                anchors.left:modelData.role==="assistant"?parent.left:undefined
                                width:Math.min(parent.width-12,Math.max(100,body.implicitWidth+24))
                                implicitHeight:body.height+22;radius:18
                                color:modelData.role==="user"?"#e8e8e8":"#303030"
                                Text {
                                    id:body
                                    width:parent.width-24;x:12;y:11
                                    text:modelData.content;textFormat:Text.PlainText;wrapMode:Text.Wrap
                                    color:modelData.role==="user"?"#101010":"#ffffff"
                                    font.pixelSize:16
                                }
                            }
                        }
                        Text {
                            anchors.centerIn:parent;visible:messages.count===0
                            text:"Hey! I'm Little Guy :D\nAsk me anything.";color:"#bfbfbf";horizontalAlignment:Text.AlignHCenter;font.pixelSize:19
                        }
                    }
                    Text {text:root.errorText;visible:text.length>0;color:"#f3c0c0";font.pixelSize:13;wrapMode:Text.Wrap;Layout.fillWidth:true}
                    RowLayout {
                        Layout.fillWidth:true;spacing:8
                        TextArea {
                            id:input
                            Layout.fillWidth:true;Layout.preferredHeight:68
                            color:"white";font.pixelSize:16;placeholderText:"Message Little Guy…";placeholderTextColor:"#aaaaaa";wrapMode:TextEdit.Wrap
                            background:Rectangle{color:"#252525";radius:16;border.color:"#565656"}
                            Keys.onReturnPressed:event=>{if(!(event.modifiers&Qt.ShiftModifier)){event.accepted=true;let s=text;if(root.online&&root.models.length&&!root.busy&&s.trim()){root.send(s);text=""}else if(s.trim())root.send(s)}}
                        }
                        NiceButton {
                            text:root.busy?"Stop":"Send"
                            onClicked:{
                                if(root.busy){root.stopping=true;chatProc.running=false;return}
                                let s=input.text;if(s.trim()&&root.online&&root.models.length){root.send(s);input.text=""}else root.send(s)
                            }
                        }
                    }
                    Text{text:"Private · only your typed messages go to local Ollama.";font.pixelSize:11;color:"#858585";Layout.fillWidth:true}
                }
            }
        }
        component NiceButton: Button {
            id:b
            padding:10
            implicitHeight:40
            implicitWidth:Math.max(38,label.implicitWidth+20)
            contentItem:Text{id:label;text:b.text;font.pixelSize:15;color:b.enabled?"white":"#888888";horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter;elide:Text.ElideRight}
            background:Rectangle{radius:14;color:b.down?"#4d4d4d":b.hovered?"#393939":"#292929";border.color:"#4a4a4a";border.width:1}
        }
    }
}

