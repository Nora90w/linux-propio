/* Nora's Build: pantalla durante la instalación, con tiempo transcurrido y estimado. */
import QtQuick 2.0;
import calamares.slideshow 1.0;

Presentation
{
    id: presentation
    property int segundos: 0

    Timer {
        interval: 1000; running: presentation.activatedInCalamares; repeat: true
        onTriggered: presentation.segundos++
    }

    Slide {
        Rectangle { anchors.fill: parent; color: "#111114" }
        Image {
            id: fondo
            source: "slide1.png"
            width: parent.width; height: parent.height * 0.82
            fillMode: Image.PreserveAspectFit
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
        }
        Text {
            anchors.top: fondo.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            color: "#E6E6E6"; font.pixelSize: 18
            text: (Qt.locale().name.substring(0,2) === "es"
                   ? "Instalando sin internet · " + Math.floor(presentation.segundos/60) + " min " + (presentation.segundos%60) + " s · suele tardar entre 5 y 15 minutos"
                   : "Installing offline · " + Math.floor(presentation.segundos/60) + " min " + (presentation.segundos%60) + " s · usually takes 5 to 15 minutes")
        }
    }

    function onActivate() { presentation.currentSlide = 0; }
    function onLeave() { }
}
