import QtQuick 2.0
import calamares.slideshow 1.0

Presentation {
    id: presentation

    Timer {
        interval: 8000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    Slide {
        Rectangle { anchors.fill: parent; color: "#16181d" }
        Column {
            anchors.centerIn: parent; spacing: 16
            Image { source: "logo.svg"; width: 96; height: 96; anchors.horizontalCenter: parent.horizontalCenter }
            Text { text: "Welcome to RelixOS"; color: "#d8dee9"; font.pixelSize: 26; anchors.horizontalCenter: parent.horizontalCenter }
            Text { text: "Arch Linux with the MangoWC Wayland compositor."; color: "#aab2c0"; font.pixelSize: 15; anchors.horizontalCenter: parent.horizontalCenter }
        }
    }
    Slide {
        Rectangle { anchors.fill: parent; color: "#16181d" }
        Text {
            anchors.centerIn: parent; color: "#d8dee9"; font.pixelSize: 16; horizontalAlignment: Text.AlignHCenter
            text: "<b style='color:#5eead4'>Keyboard first</b><br/><br/>SUPER+Enter  terminal<br/>SUPER+D  launcher<br/>SUPER+1…9  tags<br/>SUPER+N  cycle layouts"
        }
    }
    Slide {
        Rectangle { anchors.fill: parent; color: "#16181d" }
        Text {
            anchors.centerIn: parent; color: "#d8dee9"; font.pixelSize: 16; horizontalAlignment: Text.AlignHCenter
            text: "<b style='color:#5eead4'>Rolling release</b><br/><br/>Packages come straight from Arch Linux.<br/>Update with: sudo pacman -Syu"
        }
    }

    function onActivate() { presentation.currentSlide = 0 }
    function onLeave() {}
}
