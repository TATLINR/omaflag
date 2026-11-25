import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Bar button + popup for choosing which waving flag fills the Omarchy wordmark
// on the Plymouth unlock screen. Applying a flag needs root, so the plugin only
// launches a visible terminal; it never runs sudo from the shell process.
Panel {
  id: root
  moduleName: "flags.plymouth"
  ipcTarget: "flags.plymouth"
  manageIpc: false

  readonly property string pluginDir: Quickshell.env("HOME")
    + "/.config/omarchy/plugins/flags.plymouth"

  property int selectedIndex: 0
  property string currentTheme: ""
  property bool cursorActive: false

  readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
  readonly property color dim: Qt.darker(foreground, 1.55)
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family
  readonly property int rowCount: 9  // 8 flags + the stock row

  function themeFor(country) {
    return country === "turkey" ? "omarchy-tr" : "omarchy-" + country
  }

  function isActive(country) {
    return currentTheme === themeFor(country)
  }

  function parseTheme(text) {
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
      var match = lines[i].match(/^\s*Theme\s*=\s*([^\s#]+)/)
      if (match) return match[1]
    }
    return ""
  }

  function applyFlag(index) {
    var ids = ["turkey", "india", "germany", "france", "usa", "ukraine", "russia", "italy"]
    var country = ids[index]
    if (!country || !root.bar) return
    root.bar.run("omarchy-launch-floating-terminal-with-presentation sudo bash "
      + Util.shellQuote(pluginDir + "/apply-flag.sh") + " " + Util.shellQuote(country))
    root.close()
  }

  function resetFlag() {
    if (!root.bar) return
    root.bar.run("omarchy-launch-floating-terminal-with-presentation sudo bash "
      + Util.shellQuote(pluginDir + "/reset-flag.sh"))
    root.close()
  }

  function moveCursor(delta) {
    cursorActive = true
    if (delta === 0) return
    selectedIndex = Math.max(0, Math.min(rowCount - 1, selectedIndex + delta))
  }

  function activateCursor() {
    if (selectedIndex === 8) resetFlag()
    else applyFlag(selectedIndex)
  }

  FileView {
    id: plymouthConfig
    path: "/etc/plymouth/plymouthd.conf"
    watchChanges: true
    printErrors: false
    onLoaded: root.currentTheme = root.parseTheme(text())
  }

  component PText: Text {
    textFormat: Text.PlainText
    color: root.foreground
    font.family: root.fontFamily
    font.pixelSize: Style.font.body
    renderType: Text.NativeRendering
  }

  component MenuRow: Rectangle {
    required property int rowIndex
    required property string label
    required property string flagId
    required property bool isActive
    required property bool isReset

    width: parent ? parent.width : 0
    height: Style.space(54)
    radius: Style.space(4)
    color: root.cursorActive && root.selectedIndex === rowIndex
      ? Style.selectedFillFor(root.foreground, Commons.Color.accent)
      : "transparent"
    border.width: 1
    border.color: root.cursorActive && root.selectedIndex === rowIndex
      ? Commons.Color.accent
      : "transparent"

    Image {
      id: thumb
      x: Style.space(8)
      y: (parent.height - height) / 2
      width: Style.space(84)
      height: Style.space(20)
      visible: !isReset
      source: isReset ? "" : Util.fileUrl(root.pluginDir + "/themes/" + flagId + "/logo-00.png")
      sourceSize.width: Math.round(width * 2)
      sourceSize.height: Math.round(height * 2)
      fillMode: Image.PreserveAspectFit
      smooth: true
      asynchronous: true
    }

    PText {
      anchors.verticalCenter: parent.verticalCenter
      anchors.left: isReset ? parent.left : thumb.right
      anchors.leftMargin: isReset ? Style.space(14) : Style.space(10)
      text: label
      font.pixelSize: Style.font.subtitle
      elide: Text.ElideRight
      width: Math.min(Style.space(150), parent.width - thumb.width - Style.space(70))
    }

    PText {
      anchors.verticalCenter: parent.verticalCenter
      anchors.right: parent.right
      anchors.rightMargin: Style.space(10)
      text: isReset ? "Varsayılan" : (isActive ? "Aktif" : "Uygula")
      color: isReset || !isActive ? root.dim : Commons.Color.accent
      font.pixelSize: Style.font.caption
    }

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      onEntered: {
        root.cursorActive = true
        root.selectedIndex = rowIndex
      }
      onClicked: {
        root.cursorActive = true
        root.selectedIndex = rowIndex
        isReset ? root.resetFlag() : root.applyFlag(rowIndex)
      }
    }
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰈻"
    onPressed: function(which) {
      if (which === Qt.RightButton) root.resetFlag()
      else root.toggle()
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(360))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Style.space(620))

    content: PanelKeyCatcher {
      id: keyCatcher
      implicitHeight: mainColumn.implicitHeight
      anchors.fill: parent

      onMoveRequested: function(dx, dy) { root.moveCursor(dy) }
      onActivateRequested: root.activateCursor()
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: mainColumn
        anchors.fill: parent
        spacing: Style.space(6)

        PText {
          width: parent.width
          text: "Kilit ekranı bayrağı"
          font.pixelSize: Style.font.title
          font.bold: true
        }

        PText {
          width: parent.width
          text: "Omarchy yazısının içinde dalgalanan bayrak"
          color: root.dim
          font.pixelSize: Style.font.caption
          wrapMode: Text.Wrap
        }

        MenuRow {
          rowIndex: 0; label: "Türkiye";   flagId: "turkey";   isActive: root.isActive("turkey");   isReset: false
        }
        MenuRow {
          rowIndex: 1; label: "Hindistan"; flagId: "india";    isActive: root.isActive("india");    isReset: false
        }
        MenuRow {
          rowIndex: 2; label: "Almanya";   flagId: "germany";  isActive: root.isActive("germany");  isReset: false
        }
        MenuRow {
          rowIndex: 3; label: "Fransa";    flagId: "france";   isActive: root.isActive("france");   isReset: false
        }
        MenuRow {
          rowIndex: 4; label: "ABD";       flagId: "usa";      isActive: root.isActive("usa");      isReset: false
        }
        MenuRow {
          rowIndex: 5; label: "Ukrayna";   flagId: "ukraine";  isActive: root.isActive("ukraine");  isReset: false
        }
        MenuRow {
          rowIndex: 6; label: "Rusya";     flagId: "russia";   isActive: root.isActive("russia");   isReset: false
        }
        MenuRow {
          rowIndex: 7; label: "İtalya";    flagId: "italy";    isActive: root.isActive("italy");    isReset: false
        }
        MenuRow {
          rowIndex: 8; label: "Varsayılan Omarchy kilidi"; flagId: ""; isActive: false; isReset: true
        }

        PText {
          width: parent.width
          text: "Seçim bir terminalde sudo ile uygulanır; sonraki açılışta görünür."
          color: root.dim
          font.pixelSize: Style.font.caption
          wrapMode: Text.Wrap
          topPadding: Style.space(4)
        }
      }
    }
  }
}
