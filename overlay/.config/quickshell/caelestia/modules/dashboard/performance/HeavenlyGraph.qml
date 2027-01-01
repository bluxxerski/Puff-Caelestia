pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.Scheme
import qs.components

StyledRect {
    id: card
    required property string title
    required property string subtitle
    required property string icon
    required property real usage
    required property string detail
    property var history: []
    readonly property int sampleLimit: 60
    implicitWidth: 340
    implicitHeight: Math.max(392, body.implicitHeight + 40)
    radius: Tokens.rounding.extraLarge
    color: Colours.tPalette.surfaceContainer
    function sample(): void {
        if (!isFinite(usage) || usage < 0) return;
        const next = history.slice(-sampleLimit + 1);
        next.push(Math.min(1, Math.max(0, usage)));
        history = next;
        plot.requestPaint();
    }
    Component.onCompleted: sample()
    Timer { interval: 1000; running: card.visible; repeat: true; onTriggered: card.sample() }
    ColumnLayout {
        id: body
        anchors.fill: parent
        anchors.margins: 20
        spacing: 9
        RowLayout {
            Layout.fillWidth: true
            MaterialIcon { text: card.icon; fontStyle: Tokens.font.icon.large; color: Colours.palette.primary }
            StyledText { text: card.title; font: Tokens.font.title.large; color: Colours.palette.onSurface }
            Item { Layout.fillWidth: true }
            StyledText { text: "● LIVE"; font: Tokens.font.body.small; color: Colours.palette.outline }
        }
        StyledText {
            Layout.fillWidth: true
            text: card.subtitle || "Detecting..."
            color: Colours.palette.onSurfaceVariant
            font: Tokens.font.body.small
            elide: Text.ElideRight
        }
        RowLayout {
            Layout.fillWidth: true
            StyledText {
                text: isFinite(card.usage) ? Math.round(card.usage * 100) + "%" : "—"
                font: Tokens.font.headline.builders.large.scale(1.35).weight(Font.DemiBold).build()
                color: Colours.palette.primary
            }
            Item { Layout.fillWidth: true }
            StyledText { text: card.detail; color: Colours.palette.onSurfaceVariant; font: Tokens.font.body.medium }
        }
        Canvas {
            id: plot
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 100
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                const w = width - 2, h = height - 4;
                if (w < 2 || h < 2) return;
                ctx.lineWidth = 1;
                ctx.strokeStyle = Qt.rgba(1,1,1,0.10);
                for (let i = 0; i < 5; i++) {
                    const y = 2 + i * h / 4;
                    ctx.beginPath(); ctx.moveTo(0,y); ctx.lineTo(w,y); ctx.stroke();
                }
                const a = card.history;
                if (!a.length) return;
                const step = w / (card.sampleLimit - 1);
                const x = i => w - (a.length - 1 - i) * step;
                const y = i => 2 + (1 - a[i]) * h;
                if (a.length > 1) {
                    ctx.beginPath(); ctx.moveTo(x(0), h+2); ctx.lineTo(x(0), y(0));
                    for (let i=1; i<a.length; i++) ctx.lineTo(x(i),y(i));
                    ctx.lineTo(w,h+2); ctx.closePath();
                    const gradient = ctx.createLinearGradient(0,0,0,h);
                    gradient.addColorStop(0, Qt.rgba(1,1,1,0.24));
                    gradient.addColorStop(1, Qt.rgba(1,1,1,0.025));
                    ctx.fillStyle=gradient; ctx.fill();
                    ctx.beginPath(); ctx.moveTo(x(0),y(0));
                    for (let i=1;i<a.length;i++) ctx.lineTo(x(i),y(i));
                    ctx.strokeStyle="white"; ctx.lineWidth=2.1; ctx.lineJoin="round"; ctx.stroke();
                }
                ctx.beginPath(); ctx.arc(w-2,y(a.length-1),3,0,2*Math.PI); ctx.fillStyle="white"; ctx.fill();
            }
        }
        RowLayout {
            Layout.fillWidth: true
            StyledText { text: "LAST 60 S"; color: Colours.palette.outline; font: Tokens.font.body.small }
            Item { Layout.fillWidth: true }
            StyledText { text: "NOW"; color: Colours.palette.outline; font: Tokens.font.body.small }
        }
    }
}
