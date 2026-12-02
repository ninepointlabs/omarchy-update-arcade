// Headless compile check, run by tests/qml/run.sh from a staged copy.
// Builds Service.qml, Game.qml and Sounds.qml without a window, checks every sound
// loaded, and prints OK/FAIL lines. Quickshell has no clean exit from QML, so
// run.sh stops it once the verdict is printed.
import QtQuick
import Quickshell
import "Asteroids.js" as Asteroids

ShellRoot {
  id: shell

  Loader { id: game; source: "Game.qml"; width: 640; height: 480 }
  Loader { id: sounds; source: "Sounds.qml" }
  // A second playfield on its title screen for the About overlay: the game
  // has to hold still while About is up, and move again once it closes.
  Loader { id: aboutGame; source: "Game.qml"; width: 640; height: 480 }
  property real aboutTime: -1
  property real aboutClosedTime: -1
  Timer {
    interval: 900; running: true
    onTriggered: { aboutGame.item.running = true; aboutOpenTimer.start() }
  }
  Timer {
    id: aboutOpenTimer; interval: 300
    onTriggered: {
      aboutGame.item.keyPressed({ key: Qt.Key_F1, text: "", isAutoRepeat: false })
      shell.aboutTime = aboutGame.item.state.time
      aboutCloseTimer.start()
    }
  }
  Timer {
    id: aboutCloseTimer; interval: 500
    onTriggered: {
      shell.aboutClosedTime = aboutGame.item.aboutOpen ? aboutGame.item.state.time : -2
      aboutGame.item.keyPressed({ key: Qt.Key_Escape, text: "", isAutoRepeat: false })
    }
  }
  // Needs qs.Commons, which run.sh stages from the installed Omarchy shell.
  Loader { id: service; source: "Service.qml" }

  // Regression: sound has to come on when a round starts from the title
  // screen, with no pause in between (it once stayed silent until one).
  property bool soundOnTitle: true
  property bool soundInRound: false
  Timer {
    interval: 1200; running: true
    onTriggered: { game.item.running = true; roundTimer.start() }
  }
  Timer {
    id: roundTimer; interval: 400
    onTriggered: {
      shell.soundOnTitle = game.item.soundOn
      Asteroids.start(game.item.state)
      checkRound.start()
    }
  }
  Timer {
    id: checkRound; interval: 400
    onTriggered: shell.soundInRound = game.item.soundOn
  }

  Timer {
    interval: 2500
    running: true
    onTriggered: {
      console.log(game.status === Loader.Ready ? "OK Game.qml" : "FAIL Game.qml status " + game.status)
      console.log(service.status === Loader.Ready ? "OK Service.qml" : "FAIL Service.qml status " + service.status)
      var ag = aboutGame.item
      console.log(ag && ag.aboutView ? "OK AboutView.qml" : "FAIL AboutView.qml not built")
      console.log(shell.aboutTime > 0 && shell.aboutClosedTime === shell.aboutTime
                  ? "OK game holds still under About" : "FAIL game moved under About (" + shell.aboutTime + " -> " + shell.aboutClosedTime + ")")
      console.log(ag && !ag.aboutOpen && ag.state.time > shell.aboutTime
                  ? "OK game moves again once About closes" : "FAIL game did not move after About closed")
      if (service.item && service.item.updating) console.log("NOTE an omarchy update is running")
      if (sounds.status !== Loader.Ready) {
        console.log("FAIL Sounds.qml status " + sounds.status)
        return
      }
      console.log("OK Sounds.qml")
      console.log(!shell.soundOnTitle ? "OK quiet on the title screen" : "FAIL sound on during the title screen")
      console.log(shell.soundInRound ? "OK sound on once a round starts" : "FAIL sound still off after a round started")
      var pools = sounds.item.pools
      var bad = []
      var count = 0
      for (var name in pools) {
        for (var v = 0; v < pools[name].length; v++) {
          count++
          // SoundEffect.Ready === 2
          if (pools[name][v].status !== 2) bad.push(name + "=" + pools[name][v].status)
        }
      }
      console.log(bad.length ? "FAIL sounds not ready: " + bad.join(", ") : "OK all " + count + " sound voices loaded")
      console.log("DONE")
    }
  }
}
