import QtQuick
Item {
    id: root
    property bool thinking: false
    property bool happy: false
    property bool motion: true
    property real pose: thinking ? 17 : 0
    property real bob: 0
    property bool blinking: false
    Behavior on pose { NumberAnimation { duration:600; easing.type:Easing.Linear } }
    SequentialAnimation on bob {
        loops:Animation.Infinite;running:root.motion
        NumberAnimation{from:0;to:-3;duration:1400;easing.type:Easing.InOutSine}
        NumberAnimation{from:-3;to:0;duration:1400;easing.type:Easing.InOutSine}
    }
    Timer{interval:4900;repeat:true;running:root.motion&&!root.thinking;onTriggered:{root.blinking=true;blinkEnd.restart()}}
    Timer{id:blinkEnd;interval:110;onTriggered:root.blinking=false}
    Item {
        anchors.centerIn:parent
        width:Math.min(root.width,root.height);height:width
        transform:Translate{y:root.bob}
        Item {
            width:112;height:112;anchors.centerIn:parent;scale:parent.width/112
            // Keep the exact original GIF frame outline and eyes. Only RGB was inverted.
            Canvas {
                anchors.fill:parent
                onPaint:{
                    let c=getContext("2d");c.reset();c.clearRect(0,0,width,height);
                    c.save();c.translate(56,63);c.rotate(-0.40);
                    c.beginPath();c.ellipse(-51,-15,102,30);c.fillStyle="#000";c.fill();c.strokeStyle="#fff";c.lineWidth=5;c.stroke();c.restore()
                }
            }
            Image {
                x:12;y:8;width:88;height:88;fillMode:Image.PreserveAspectFit
                smooth:true;cache:true
                source: {
                    if(!root.thinking && root.pose<0.3 && root.blinking)return "original-frames/blink.png"
                    if(!root.thinking && root.pose<0.3 && root.happy)return "original-frames/happy.png"
                    let n=Math.max(1,Math.min(18,Math.round(root.pose)+1))
                    return "original-frames/frame-"+String(n).padStart(3,"0")+".png"
                }
            }
            Canvas {
                anchors.fill:parent
                onPaint:{
                    let c=getContext("2d");c.reset();c.clearRect(0,0,width,height);
                    c.save();c.translate(56,63);c.rotate(-0.40)
                    c.beginPath();c.moveTo(-51,0);c.bezierCurveTo(-51,10,-26,17,0,17);c.bezierCurveTo(26,17,51,10,51,0)
                    c.bezierCurveTo(53,23,26,26,0,26);c.bezierCurveTo(-26,26,-53,23,-51,0);c.closePath()
                    c.fillStyle="#000";c.fill();c.strokeStyle="#fff";c.lineJoin="round";c.lineWidth=5;c.stroke();c.restore()
                }
            }
        }
    }
}

