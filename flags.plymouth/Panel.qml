import QtQuick
import QtQuick.Controls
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

  // Panel content is built lazily; reach the list through loadedContent.
  readonly property ListView flagList: panel.loadedContent ? panel.loadedContent.flagList : null
  readonly property int resetIndex: flagModel.count - 1

  readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
  readonly property color dim: Qt.darker(foreground, 1.55)
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

  ListModel {
    id: flagModel
    ListElement { flagId: "turkey";      label: "Türkiye" }
    ListElement { flagId: "india";       label: "Hindistan" }
    ListElement { flagId: "germany";     label: "Almanya" }
    ListElement { flagId: "france";      label: "Fransa" }
    ListElement { flagId: "usa";         label: "ABD" }
    ListElement { flagId: "ukraine";     label: "Ukrayna" }
    ListElement { flagId: "russia";      label: "Rusya" }
    ListElement { flagId: "italy";       label: "İtalya" }
    ListElement { flagId: "china";       label: "Çin" }
    ListElement { flagId: "spain";       label: "İspanya" }
    ListElement { flagId: "brazil";      label: "Brezilya" }
    ListElement { flagId: "venezuela";   label: "Venezuela" }
    ListElement { flagId: "cuba";        label: "Küba" }
    ListElement { flagId: "northkorea";  label: "Kuzey Kore" }
    ListElement { flagId: "indonesia";   label: "Endonezya" }
    ListElement { flagId: "argentina";   label: "Arjantin" }
    ListElement { flagId: "iran";        label: "İran" }
    ListElement { flagId: "denmark";     label: "Danimarka" }
    ListElement { flagId: "austria";     label: "Avusturya" }
    ListElement { flagId: "netherlands"; label: "Hollanda" }
    ListElement { flagId: "england";     label: "İngiltere" }
    ListElement { flagId: "southafrica"; label: "Güney Afrika" }
    ListElement { flagId: "pakistan";    label: "Pakistan" }
    ListElement { flagId: "switzerland"; label: "İsviçre" }
    ListElement { flagId: "malaysia";    label: "Malezya" }
    ListElement { flagId: "vietnam";     label: "Vietnam" }
    ListElement { flagId: "philippines"; label: "Filipinler" }
    ListElement { flagId: "mexico";      label: "Meksika" }
    ListElement { flagId: "chile";       label: "Şili" }
    ListElement { flagId: "colombia";    label: "Kolombiya" }
    ListElement { flagId: "peru";        label: "Peru" }
    ListElement { flagId: "";            label: "Varsayılan Omarchy kilidi" }
  }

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
    var country = flagModel.get(index).flagId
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
    selectedIndex = Math.max(0, Math.min(flagModel.count - 1, selectedIndex + delta))
    if (root.flagList) root.flagList.positionViewAtIndex(selectedIndex, ListView.Contain)
  }

  function pointAt(index) {
    cursorActive = true
    selectedIndex = index
    if (root.flagList) root.flagList.positionViewAtIndex(index, ListView.Contain)
  }

  function activateCursor() {
    if (selectedIndex === root.resetIndex) resetFlag()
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
    required property int index
    required property string flagId
    required property string label
    property bool isReset: false

    width: ListView.view ? ListView.view.width : 0
    height: Style.space(48)
    radius: Style.space(4)
    color: root.cursorActive && root.selectedIndex === index
      ? Style.selectedFillFor(root.foreground, Commons.Color.accent)
      : "transparent"
    border.width: 1
    border.color: root.cursorActive && root.selectedIndex === index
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
      width: Math.min(Style.space(160), parent.width - thumb.width - Style.space(70))
    }

    PText {
      anchors.verticalCenter: parent.verticalCenter
      anchors.right: parent.right
      anchors.rightMargin: Style.space(10)
      text: isReset ? "Varsayılan" : (root.isActive(flagId) ? "Aktif" : "Uygula")
      color: isReset || !root.isActive(flagId) ? root.dim : Commons.Color.accent
      font.pixelSize: Style.font.caption
    }

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      onEntered: root.pointAt(index)
      onClicked: {
        root.pointAt(index)
        isReset ? root.resetFlag() : root.applyFlag(index)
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
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Style.space(700))

    content: PanelKeyCatcher {
      id: keyCatcher
      property alias flagList: flagList
      implicitHeight: mainColumn.implicitHeight
      anchors.fill: parent

      onMoveRequested: function(dx, dy) { root.moveCursor(dy) }
      onActivateRequested: root.activateCursor()
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: mainColumn
        anchors.fill: parent
        spacing: Style.space(5)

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

        ListView {
          id: flagList
          width: parent.width
          height: Math.min(contentHeight, Style.space(500))
          clip: true
          model: flagModel
          spacing: Style.space(3)
          boundsBehavior: Flickable.StopAtBounds
          interactive: contentHeight > height
          ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
          }

          delegate: MenuRow {
            isReset: flagId === ""
          }
        }

        PText {
          width: parent.width
          text: "Seçim bir terminalde sudo ile uygulanır; sonraki açılışta görünür."
          color: root.dim
          font.pixelSize: Style.font.caption
          wrapMode: Text.Wrap
          topPadding: Style.space(3)
        }
      }
    }
  }
}
