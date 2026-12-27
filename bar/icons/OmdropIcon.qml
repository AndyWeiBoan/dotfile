import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Commons as Commons

// Local replacement for Omdrop's own icon: the AirDrop mark, three rings open
// at the bottom around a dot. The properties and the drift are upstream's.
Item {
  id: root

  property color color: Commons.Color.foreground
  property real iconSize: Style.font.icon
  property bool crossed: false

  // Drifting, while the radio gate runs. It sways and sinks rather than
  // spinning: the wait is 15-60s and a spinner that long reads as a hang,
  // where drift reads as travel.
  property bool drifting: false

  implicitWidth: iconSize
  implicitHeight: iconSize

  Item {
    property real sway: 0
    property real tilt: 0

    anchors.centerIn: parent
    anchors.verticalCenterOffset: Style.reduceMotion ? 0 : sway
    rotation: Style.reduceMotion ? 0 : tilt
    width: 24
    height: 24
    scale: root.iconSize / 24

    // verticalCenterOffset, not y: the item is anchored with centerIn, and an
    // animation on y silently loses to the anchor. Two loops of different
    // length, so they never resolve together and it reads as drift. Each loop
    // ends back at rest, because alwaysRunToEnd finishes the loop in progress
    // when drifting stops: a loop ending at its far swing left the icon
    // tilted in the panel for as long as it stayed open.
    SequentialAnimation on sway {
      running: root.drifting && !Style.reduceMotion
      loops: Animation.Infinite
      alwaysRunToEnd: true
      NumberAnimation { to: 1.6; duration: 750; easing.type: Easing.OutSine }
      NumberAnimation { to: -1.6; duration: 1500; easing.type: Easing.InOutSine }
      NumberAnimation { to: 0; duration: 750; easing.type: Easing.InSine }
    }

    SequentialAnimation on tilt {
      running: root.drifting && !Style.reduceMotion
      loops: Animation.Infinite
      alwaysRunToEnd: true
      NumberAnimation { to: 4; duration: 950; easing.type: Easing.OutSine }
      NumberAnimation { to: -4; duration: 1900; easing.type: Easing.InOutSine }
      NumberAnimation { to: 0; duration: 950; easing.type: Easing.InSine }
    }

    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        strokeColor: root.color
        fillColor: "transparent"
        strokeWidth: 1.8
        capStyle: ShapePath.RoundCap
        PathSvg { path: "M16.81 21.94A10.6 10.6 0 1 0 7.19 21.94" }
      }

      ShapePath {
        strokeColor: root.color
        fillColor: "transparent"
        strokeWidth: 1.8
        capStyle: ShapePath.RoundCap
        PathSvg { path: "M15.60 18.74A7.2 7.2 0 1 0 8.40 18.74" }
      }

      ShapePath {
        strokeColor: root.color
        fillColor: "transparent"
        strokeWidth: 1.8
        capStyle: ShapePath.RoundCap
        PathSvg { path: "M14.44 15.41A3.8 3.8 0 1 0 9.56 15.41" }
      }

      ShapePath {
        strokeWidth: 0
        strokeColor: "transparent"
        fillColor: root.color
        PathSvg { path: "M10.4 12.5a1.6 1.6 0 1 0 3.2 0a1.6 1.6 0 1 0 -3.2 0z" }
      }

      // Struck through while the radio support is missing. Kept as its own
      // path with a real `d` at all times -- an empty path string takes the
      // whole Shape down with it.
      ShapePath {
        strokeColor: root.crossed ? root.color : "transparent"
        fillColor: "transparent"
        strokeWidth: 1.7
        capStyle: ShapePath.RoundCap
        PathSvg { path: "M3 21 21 3" }
      }
    }
  }
}
