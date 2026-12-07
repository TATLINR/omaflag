pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell.Io
import qs.Commons as Commons
import qs.Ui as Ui

// omaflag bar widget: pick the flag that waves inside the Omarchy wordmark on
// the Plymouth unlock screen. Installing needs root, so the widget only opens
// a visible terminal running omaflag.sh; the shell itself never runs sudo.
Ui.Panel {
  id: root

  // `omarchy-shell io.github.tatlinr.omaflag toggle` opens the panel, e.g.
  // from a Hyprland keybinding.
  ipcTarget: "io.github.tatlinr.omaflag"

  // Injected by the bar host. fixedEdge says which side of the slot stays put
  // while the widget resizes; the icon button handles vertical bars itself.
  property string fixedEdge: "center"
  // Third-party widgets receive the capability-scoped PluginBarApi facade.
  readonly property Ui.PluginBarApi api: root.bar as Ui.PluginBarApi
  readonly property bool vertical: api ? api.vertical : false
  readonly property bool underFullscreen: false

  readonly property string pluginDir: {
    const url = String(Qt.resolvedUrl("."))
    return decodeURIComponent(url.replace(/^file:\/\//, "")).replace(/\/$/, "")
  }
  readonly property string script: pluginDir + "/omaflag.sh"
  readonly property bool turkish: Commons.I18n.language === "tr"

  readonly property var flags: parseFlags(flagTable.text())
  readonly property string activeFlag: themeName(plymouthConfig.text()) === "omaflag"
    ? String(activeFile.text() || "").trim() : ""
  // One row per flag plus the "stock Omarchy" row at the end.
  readonly property int rowCount: flags.length + 1
  readonly property int resetIndex: flags.length

  property int selectedIndex: 0
  property bool cursorActive: false

  readonly property color foreground: barForeground
  readonly property color dim: Qt.darker(foreground, 1.55)
  readonly property string fontFamily: api && api.fontFamily !== "" ? api.fontFamily : Commons.Style.font.family // qmllint disable missing-property
  readonly property ListView flagList: panel.loadedContent ? panel.loadedContent.flagList : null // qmllint disable missing-property

  function tr(turkishText, englishText) {
    return turkish ? turkishText : englishText
  }

  function parseFlags(text) {
    const out = []
    const lines = String(text || "").split("\n")
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i]
      if (!line || line.charAt(0) === "#") continue
      const cols = line.split("\t")
      if (cols.length < 3 || !/^[a-z]{2}(-[a-z]{3})?$/.test(cols[0])) continue
      out.push({ id: cols[0], tr: cols[1], en: cols[2] })
    }
    return out
  }

  function themeName(text) {
    const lines = String(text || "").split("\n")
    for (let i = 0; i < lines.length; i++) {
      const match = lines[i].match(/^\s*Theme\s*=\s*([^\s#]+)/)
      if (match) return match[1]
    }
    return ""
  }

  function runInTerminal(args) {
    if (!root.api) return
    root.api.run(Commons.Util.shellQuote(root.script) + " terminal " + args)
    root.close()
  }

  function applyFlag(index) {
    if (index < 0 || index >= flags.length) return
    runInTerminal("apply " + Commons.Util.shellQuote(flags[index].id))
  }

  function resetFlag() {
    runInTerminal("reset")
  }

  function activate(index) {
    if (index === resetIndex) resetFlag()
    else applyFlag(index)
  }

  function pointAt(index) {
    cursorActive = true
    selectedIndex = Math.max(0, Math.min(rowCount - 1, index))
    if (flagList) flagList.positionViewAtIndex(selectedIndex, ListView.Contain)
  }

  onOpenedChanged: {
    if (!opened) return
    for (let i = 0; i < flags.length; i++) {
      if (flags[i].id === activeFlag) { selectedIndex = i; return }
    }
    selectedIndex = activeFlag ? 0 : resetIndex
  }

  FileView {
    id: flagTable
    path: root.pluginDir + "/flags/flags.tsv"
    blockLoading: true
    printErrors: false
  }

  FileView {
    id: plymouthConfig
    path: "/etc/plymouth/plymouthd.conf"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
  }

  FileView {
    id: activeFile
    path: "/usr/share/plymouth/themes/omaflag/flag"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
  }

  component PText: Text {
    textFormat: Text.PlainText
    color: root.foreground
    font.family: root.fontFamily
    font.pixelSize: Commons.Style.font.body // qmllint disable missing-property
    renderType: Text.NativeRendering
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Ui.BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰈻"
    tooltipText: root.activeFlag !== ""
      ? root.tr("Kilit ekranı bayrağı: ", "Unlock flag: ") + root.activeFlag.toUpperCase()
      : root.tr("Kilit ekranı bayrağı", "Unlock screen flag")
    onPressed: function(which) {
      if (which === Qt.RightButton) root.resetFlag()
      else root.toggle()
    }
  }

  Ui.KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Commons.Style.space(340))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Commons.Style.space(640))

    content: Ui.PanelKeyCatcher {
      id: keyCatcher
      property alias flagList: list
      implicitHeight: column.implicitHeight
      anchors.fill: parent

      onMoveRequested: function(dx, dy) {
        if (!root.cursorActive) { root.pointAt(root.selectedIndex); return }
        root.pointAt(root.selectedIndex + dy)
      }
      onActivateRequested: root.activate(root.selectedIndex)
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: column
        anchors.fill: parent
        spacing: Commons.Style.space(5)

        PText {
          width: parent.width
          text: root.tr("Kilit ekranı bayrağı", "Unlock screen flag")
          font.pixelSize: Commons.Style.font.title // qmllint disable missing-property
          font.bold: true
        }

        PText {
          width: parent.width
          text: root.tr("Omarchy yazısının içinde dalgalanan bayrak",
                        "A flag waving inside the Omarchy wordmark")
          color: root.dim
          font.pixelSize: Commons.Style.font.caption // qmllint disable missing-property
          wrapMode: Text.Wrap
        }

        ListView {
          id: list
          width: parent.width
          height: Math.min(contentHeight, Commons.Style.space(480))
          clip: true
          model: root.rowCount
          spacing: Commons.Style.space(2)
          boundsBehavior: Flickable.StopAtBounds
          interactive: contentHeight > height
          ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

          delegate: Rectangle {
            id: row
            required property int index
            readonly property bool isReset: index === root.resetIndex
            readonly property var flag: isReset ? null : root.flags[index]
            readonly property bool active: isReset ? root.activeFlag === "" : (flag && flag.id === root.activeFlag)
            readonly property bool current: root.cursorActive && root.selectedIndex === index

            width: ListView.view ? ListView.view.width : 0
            height: Commons.Style.space(34)
            radius: Commons.Style.space(4)
            color: current ? Commons.Style.selectedFillFor(root.foreground, Commons.Color.accent) : "transparent"
            border.width: 1
            border.color: current ? Commons.Color.accent : "transparent"

            Image {
              id: thumb
              x: Commons.Style.space(8)
              anchors.verticalCenter: parent.verticalCenter
              width: Commons.Style.space(28)
              height: Commons.Style.space(21)
              visible: !row.isReset
              source: row.flag ? Commons.Util.fileUrl(root.pluginDir + "/flags/" + row.flag.id + ".svg") : ""
              sourceSize.width: Math.round(width * 2)
              sourceSize.height: Math.round(height * 2)
              fillMode: Image.PreserveAspectFit
              smooth: true
              asynchronous: true
            }

            PText {
              anchors.verticalCenter: parent.verticalCenter
              anchors.left: row.isReset ? parent.left : thumb.right
              anchors.leftMargin: row.isReset ? Commons.Style.space(10) : Commons.Style.space(10)
              anchors.right: stateText.left
              anchors.rightMargin: Commons.Style.space(8)
              text: row.isReset
                ? root.tr("Varsayılan Omarchy kilidi", "Stock Omarchy unlock")
                : (row.flag ? (root.turkish ? row.flag.tr : row.flag.en) : "")
              font.pixelSize: Commons.Style.font.subtitle // qmllint disable missing-property
              elide: Text.ElideRight
            }

            PText {
              id: stateText
              anchors.verticalCenter: parent.verticalCenter
              anchors.right: parent.right
              anchors.rightMargin: Commons.Style.space(10)
              text: row.active ? root.tr("Aktif", "Active") : (row.isReset ? root.tr("Geri al", "Restore") : root.tr("Uygula", "Apply"))
              color: row.active ? Commons.Color.accent : root.dim
              font.pixelSize: Commons.Style.font.caption // qmllint disable missing-property
            }

            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              onEntered: root.pointAt(row.index)
              onClicked: root.activate(row.index)
            }
          }
        }

        PText {
          width: parent.width
          text: root.tr("Seçim bir terminalde sudo ile uygulanır; sonraki açılışta görünür.",
                        "Applied with sudo in a terminal; shows on the next boot.")
          color: root.dim
          font.pixelSize: Commons.Style.font.caption // qmllint disable missing-property
          wrapMode: Text.Wrap
          topPadding: Commons.Style.space(3)
        }
      }
    }
  }
}
