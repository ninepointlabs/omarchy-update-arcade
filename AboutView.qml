import QtQuick
import Quickshell
import Quickshell.Io
import "About.js" as About
import "Asteroids.js" as Asteroids

// About Update Arcade: who made it, its version and license, where to get
// help, and what it does with your data. Game.qml lays it over the playfield
// (F1 or ? on the title, game-over and pause screens) and pauses the game
// while it is up. It draws nothing into the game's canvas and takes no keys
// itself: Game.qml routes Esc (close) and the scroll keys here.
Rectangle {
  id: root

  property color ink: "white"
  property color accent: "white"
  property color backdrop: "black"
  property string fontFamily: "monospace"
  // Sounds.qml loaded, i.e. Qt Multimedia is there.
  property bool multimedia: false
  property bool showLicense: false
  property string notice: ""

  signal closeRequested()

  readonly property string pluginDir: {
    var text = String(Qt.resolvedUrl("."))
    return text.indexOf("file://") === 0 ? decodeURIComponent(text.slice(7)).replace(/\/$/, "") : text
  }
  // Read from the plugin's own files once shown, so neither can drift.
  FileView { id: manifestFile; path: root.visible ? root.pluginDir + "/manifest.json" : ""; printErrors: false }
  FileView { id: licenseFile; path: root.visible ? root.pluginDir + "/LICENSE" : ""; printErrors: false }

  readonly property string version: About.manifestVersion(manifestFile.loaded ? manifestFile.text() : "")
  readonly property string licenseText: licenseFile.loaded ? licenseFile.text() : ""
  readonly property var versions: ({
    quickshell: About.probedVersion(function(a, b) { return Quickshell.hasVersion(a, b) }, 0),
    qt: About.probedVersion(function(a, b) { return Quickshell.hasQtVersion(a, b) }, 6),
    multimedia: root.multimedia
  })
  readonly property string details: About.details(root.version, root.versions,
    (Quickshell.env("XDG_CURRENT_DESKTOP") || "unknown desktop") + ", " + Qt.platform.pluginName)

  readonly property color dim: Qt.rgba(ink.r, ink.g, ink.b, 0.62)
  readonly property color line: Qt.rgba(ink.r, ink.g, ink.b, 0.22)
  readonly property int body: 14
  readonly property int small: 12

  function copy(text, what) {
    Quickshell.clipboardText = text
    root.notice = what + " copied"
    noticeTimer.restart()
  }

  // Up/Down/PgUp/PgDn/Home/End from Game.qml: the license when it is open,
  // otherwise the whole card when it is taller than the playfield.
  function scroll(step) {
    var view = root.showLicense ? licenseView : card
    var top = Math.max(0, view.contentHeight - view.height)
    view.contentY = Math.max(0, Math.min(top, step === Infinity ? top : step === -Infinity ? 0 : view.contentY + step))
  }

  color: Qt.rgba(backdrop.r, backdrop.g, backdrop.b, 0.9)
  // Opening About starts with the license folded away, like Dogear.
  onVisibleChanged: {
    root.showLicense = false
    root.notice = ""
    card.contentY = 0
  }

  // Bring the license pane into view when the card has to scroll.
  onShowLicenseChanged: if (showLicense) revealLicense.restart()
  Timer { id: revealLicense; interval: 30; onTriggered: card.contentY = Math.max(0, card.contentHeight - card.height) }

  Timer { id: noticeTimer; interval: 2500; onTriggered: root.notice = "" }

  // Swallow clicks so nothing underneath reacts.
  MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

  component AboutButton: Rectangle {
    id: button
    property string text: ""
    property bool primary: false
    signal clicked()
    implicitWidth: buttonLabel.implicitWidth + 18
    implicitHeight: buttonLabel.implicitHeight + 8
    radius: 3
    color: buttonArea.containsMouse ? root.accent : "transparent"
    border.width: primary ? 1 : 0
    border.color: root.accent
    Text {
      id: buttonLabel
      anchors.centerIn: parent
      textFormat: Text.PlainText
      text: button.text
      color: buttonArea.containsMouse ? root.backdrop : root.accent
      font.family: root.fontFamily
      font.pixelSize: root.small
      font.bold: true
    }
    MouseArea {
      id: buttonArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: button.clicked()
    }
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: root.dim
    font.family: root.fontFamily
    font.pixelSize: root.small
  }

  component Value: Text {
    textFormat: Text.PlainText
    color: root.ink
    font.family: root.fontFamily
    font.pixelSize: root.body
  }

  Rectangle {
    id: frame
    anchors.centerIn: parent
    width: Math.min(parent.width - 32, 640)
    // Clear of the Show update button in the top-right corner.
    height: Math.min(parent.height - 96, content.implicitHeight + 40)
    color: root.backdrop
    border.width: 1
    border.color: root.accent

    Flickable {
      id: card
      anchors.fill: parent
      anchors.margins: 20
      clip: true
      contentHeight: content.implicitHeight
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: content
        width: card.width
        spacing: 14

        Row {
          width: parent.width
          spacing: 16

          // The ship, in the playfield's own vector style.
          Canvas {
            id: shipIcon
            width: 48
            height: 48
            anchors.verticalCenter: parent.verticalCenter
            onPaint: {
              var ctx = getContext("2d")
              ctx.reset()
              var pts = Asteroids.shipPoints(1.6)
              ctx.translate(width / 2, height / 2 + 2)
              ctx.lineWidth = 2.4
              ctx.lineJoin = "round"
              ctx.strokeStyle = root.accent
              ctx.beginPath()
              ctx.moveTo(pts[0][0], pts[0][1])
              for (var i = 1; i < pts.length; i++) ctx.lineTo(pts[i][0], pts[i][1])
              ctx.closePath()
              ctx.stroke()
            }
            Connections { target: root; function onAccentChanged() { shipIcon.requestPaint() } }
          }

          Column {
            width: parent.width - shipIcon.width - parent.spacing
            spacing: 3
            anchors.verticalCenter: parent.verticalCenter

            Value { text: About.NAME; font.pixelSize: 22; font.bold: true }
            Value {
              width: parent.width
              wrapMode: Text.WordWrap
              text: About.TAGLINE
              color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.85)
            }
            Label { objectName: "aboutVersion"; text: "Version " + (root.version || "unknown") }
          }
        }

        Rectangle { width: parent.width; height: 1; color: root.line }

        Grid {
          id: facts
          width: parent.width
          columns: 2
          columnSpacing: 14
          rowSpacing: 8
          verticalItemAlignment: Grid.AlignVCenter
          readonly property real labelWidth: 78
          readonly property real valueWidth: width - labelWidth - columnSpacing

          Label { width: facts.labelWidth; text: "Made by" }
          Value { text: About.ORGANIZATION }

          Label { width: facts.labelWidth; text: "Created" }
          Value { text: About.CREATED }

          Label { width: facts.labelWidth; text: "License" }
          Row {
            spacing: 8
            Value {
              objectName: "aboutLicenseSummary"
              anchors.verticalCenter: parent.verticalCenter
              text: About.licenseSummary(root.licenseText) || "MIT License"
            }
            AboutButton {
              objectName: "aboutLicense"
              text: root.showLicense ? "Hide" : "Read it"
              onClicked: root.showLicense = !root.showLicense
            }
          }

          Label { width: facts.labelWidth; text: "Support" }
          Row {
            spacing: 8
            Value { anchors.verticalCenter: parent.verticalCenter; text: About.SUPPORT_EMAIL }
            AboutButton {
              objectName: "aboutEmail"
              text: "Email"
              onClicked: Qt.openUrlExternally(About.mailto(root.version, root.details))
            }
            AboutButton {
              objectName: "aboutCopyEmail"
              text: "Copy"
              onClicked: root.copy(About.SUPPORT_EMAIL, "Address")
            }
          }

          Label { width: facts.labelWidth; height: privacyText.height; verticalAlignment: Text.AlignTop; text: "Privacy" }
          Value {
            id: privacyText
            objectName: "aboutPrivacy"
            width: facts.valueWidth
            wrapMode: Text.WordWrap
            font.pixelSize: root.small + 1
            text: About.PRIVACY
          }

          Label { width: facts.labelWidth; text: "Built with" }
          Value {
            objectName: "aboutBuiltWith"
            width: facts.valueWidth
            wrapMode: Text.WordWrap
            font.pixelSize: root.small + 1
            color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.85)
            text: About.builtWith(root.versions)
          }
        }

        Rectangle {
          width: parent.width
          height: 170
          visible: root.showLicense
          color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.05)
          border.width: 1
          border.color: root.line

          Flickable {
            id: licenseView
            anchors.fill: parent
            anchors.margins: 10
            clip: true
            contentHeight: licenseBody.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Text {
              id: licenseBody
              objectName: "aboutLicenseText"
              width: licenseView.width
              wrapMode: Text.WordWrap
              textFormat: Text.PlainText
              text: About.licenseBody(root.licenseText) || "LICENSE could not be read from the plugin folder."
              color: root.dim
              font.family: root.fontFamily
              font.pixelSize: root.small
            }
          }
        }

        Row {
          width: parent.width - 1 // the Close border stays inside the clip
          spacing: 10
          layoutDirection: Qt.RightToLeft

          AboutButton {
            objectName: "aboutClose"
            text: "Close  (Esc)"
            primary: true
            onClicked: root.closeRequested()
          }
          AboutButton {
            objectName: "aboutCopyDetails"
            text: "Copy version details"
            onClicked: root.copy(root.details, "Version details")
          }
          Label {
            anchors.verticalCenter: parent.verticalCenter
            text: root.notice
          }
        }
      }
    }
  }
}
