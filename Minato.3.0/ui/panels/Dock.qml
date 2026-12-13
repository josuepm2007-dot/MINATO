import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import QtQuick

PanelWindow {
    id: root

    implicitWidth: Math.max(root.managerOpen ? 680 : 620, dockContainer.width + 64)
    implicitHeight: root.managerOpen ? 580 : 126

    anchors { left: true; bottom: true }
    margins { left: (screen.width - implicitWidth) / 2; bottom: 0 }

    exclusionMode: ExclusionMode.Ignore
    focusable: root.managerOpen
    color: "transparent"

    property real hoverX: -1
    property int iconSize: 40
    property real maxZoom: 1.24
    property real zoomRadius: 165

    property var apps: []
    property var catalog: []
    property bool managerOpen: false
    property bool searchOpen: false
    property string searchText: ""
    property string selectedCategory: "Todas"
    property var categoryOrder: [
        "Todas", "Internet", "Multimedia", "Desarrollo",
        "Gráficos", "Oficina", "Juegos", "Utilidades",
        "Sistema", "Educación", "Otros"
    ]
    property var availableCategories: ["Todas"]
    property bool refreshingCatalog: false
    property int catalogRevision: 0

    property bool dockVisible: true
        property bool dragActive: false
    property bool dragMoved: false
    property string draggedAppName: ""
    property string draggedIcon: ""
    property real dragX: 0
    property real dragY: 0
    property int appsRevision: 0

    property bool pointerInsideManagerZone: panelHover.hovered || dockHover.hovered || gapHover.hovered

    ListModel { id: dockModel }
    ListModel { id: catalogModel }

    Timer {
        id: hideDockTimer
        interval: 320
        repeat: false
        running: false
        onTriggered: if (!root.managerOpen) root.dockVisible = false
    }

    Timer {
        id: autoCloseManagerTimer
        interval: 380
        repeat: false
        running: false
        onTriggered: {
            if (root.managerOpen && !root.pointerInsideManagerZone)
                root.managerOpen = false
        }
    }

    onPointerInsideManagerZoneChanged: {
        if (!root.managerOpen)
            return
        if (root.pointerInsideManagerZone)
            autoCloseManagerTimer.stop()
        else
            autoCloseManagerTimer.restart()
    }

    onManagerOpenChanged: {
        if (root.managerOpen) {
            hideDockTimer.stop()
            autoCloseManagerTimer.stop()
            root.dockVisible = true
            if (!root.refreshingCatalog) {
                root.refreshingCatalog = true
                refreshCatalogProcess.running = true
            }
        } else {
            autoCloseManagerTimer.stop()
            root.searchOpen = false
            appSearchInput.text = ""
            hideDockTimer.restart()
        }
    }

    function iconSource(icon) {
        if (!icon) return ""
        return icon.startsWith("/") ? "file://" + icon : Quickshell.iconPath(icon)
    }

    function saveApps() {
        appsFile.setText(JSON.stringify(root.apps, null, 2))
    }

    function launchApp(appObj) {
        if (!appObj) return
        let cmd = Array.isArray(appObj.command) ? appObj.command : []
        let df = appObj.desktopFile || ""
        let wc = appObj.wmClass || ""
        let isTerm = !!appObj.terminal

        if (!df && root.catalog && root.catalog.length > 0) {
            let match = root.catalog.find(c => c.name === appObj.name || c.originalName === appObj.name)
            if (match) {
                df = match.desktopFile || ""
                wc = wc || match.wmClass || ""
                if (!appObj.terminal) isTerm = !!match.terminal
            }
        }

        let appBin = cmd.length > 0 ? String(cmd[0]).split("/").pop() : String(appObj.name || "")
        Quickshell.execDetached([
            "/bin/bash",
            Qt.resolvedUrl("../../services/desktop/minato-action.sh").toString().replace("file://", ""),
            "--desktop", df,
            "--wmclass", wc,
            "--terminal", isTerm ? "1" : "0",
            appBin, ...cmd
        ])
    }

    function syncDockModel() {
        dockModel.clear()
        let center = Math.ceil(root.apps.length / 2)

        for (let i = 0; i <= root.apps.length; i++) {
            if (i === center)
                dockModel.append({ launcher: true, appName: "" })

            if (i < root.apps.length)
                dockModel.append({
                    launcher: false,
                    appName: String(root.apps[i].name)
                })
        }
    }

    function rebuildCatalogModel() {
        let counts = {}
        for (let i = 0; i < root.catalog.length; i++) {
            let cat = root.catalog[i].category || "Otros"
            counts[cat] = (counts[cat] || 0) + 1
        }

        let cats = ["Todas"]
        for (let i = 1; i < root.categoryOrder.length; i++) {
            let c = root.categoryOrder[i]
            if (counts[c] > 0) cats.push(c)
        }
        root.availableCategories = cats
        if (cats.indexOf(root.selectedCategory) === -1)
            root.selectedCategory = "Todas"

        let q = root.searchText.trim().toLowerCase()
        let filtered = []
        for (let i = 0; i < root.catalog.length; i++) {
            let item = root.catalog[i]
            let cat = item.category || "Otros"
            if (root.selectedCategory !== "Todas" && cat !== root.selectedCategory)
                continue
            if (q.length > 0) {
                let hay = (
                    String(item.name || "") + " " +
                    String(item.originalName || "") + " " +
                    cat + " " +
                    String(item.keywords || "") + " " +
                    String(item.source || "")
                ).toLowerCase()
                if (hay.indexOf(q) === -1) continue
            }
            filtered.push({ idx: i, item: item })
        }

        catalogModel.clear()
        for (let i = 0; i < filtered.length; i++) {
            let it = filtered[i].item
            let src = it.source && it.source !== "Sistema" ? it.source : ""
            let orig = it.originalName && it.originalName !== it.name ? it.originalName : ""
            let sub = [orig, it.category, src].filter(Boolean).join(" · ")
            catalogModel.append({
                catalogIdx: filtered[i].idx,
                name: String(it.name || ""),
                icon: String(it.icon || "application-x-executable"),
                category: String(it.category || "Otros"),
                desktopFile: String(it.desktopFile || ""),
                subtitle: sub
            })
        }
        root.catalogRevision++
    }

    onSearchTextChanged: rebuildCatalogModel()
    onSelectedCategoryChanged: rebuildCatalogModel()
    onCatalogChanged: rebuildCatalogModel()

    function previewMoveApp(from, to) {
        if (from < 0 || to < 0 ||
            from >= root.apps.length || to >= root.apps.length ||
            from === to)
            return

        let list = root.apps.slice()
        let moved = list.splice(from, 1)[0]
        list.splice(to, 0, moved)

        let sourceModelIndex = -1
        for (let i = 0; i < dockModel.count; i++) {
            let row = dockModel.get(i)
            if (!row.launcher && row.appName === moved.name) {
                sourceModelIndex = i
                break
            }
        }

        let center = Math.ceil(list.length / 2)
        let targetModelIndex = to < center ? to : to + 1
        if (sourceModelIndex < 0) return

        dockModel.move(sourceModelIndex, targetModelIndex, 1)

        let launcherPosition = -1
        for (let i = 0; i < dockModel.count; i++) {
            if (dockModel.get(i).launcher) {
                launcherPosition = i
                break
            }
        }
        if (launcherPosition >= 0 && launcherPosition !== center)
            dockModel.move(launcherPosition, center, 1)

        root.apps = list
        root.appsRevision++
    }

    function updateDragTarget(pointerX) {
        if (!root.dragActive) return

        let bestIndex = -1
        let bestDistance = Number.MAX_VALUE

        for (let i = 0; i < dockRepeater.count; i++) {
            let slot = dockRepeater.itemAt(i)
            if (!slot || !slot.isAppSlot) continue
            let center = slot.x + slot.width / 2
            let distance = Math.abs(pointerX - center)
            if (distance < bestDistance) {
                bestDistance = distance
                bestIndex = slot.appIndex
            }
        }

        let currentIndex = root.apps.findIndex(item => item.name === root.draggedAppName)
        if (currentIndex >= 0 && bestIndex >= 0 && currentIndex !== bestIndex)
            root.previewMoveApp(currentIndex, bestIndex)
    }

    function removeApp(index) {
        if (index < 0 || index >= root.apps.length) return
        let list = root.apps.slice()
        list.splice(index, 1)
        root.apps = list
        root.syncDockModel()
        root.appsRevision++
        root.saveApps()
    }

    function addApp(app) {
        if (!app) return
        if (root.apps.some(item => item.name === app.name || (app.desktopFile && item.desktopFile === app.desktopFile)))
            return

        let list = root.apps.slice()
        let leftCount = Math.ceil(list.length / 2)
        let rightCount = list.length - leftCount

        if (leftCount <= rightCount)
            list.splice(leftCount, 0, app)
        else
            list.push(app)

        root.apps = list
        root.syncDockModel()
        root.appsRevision++
        root.saveApps()
    }

    Process {
        id: refreshCatalogProcess
        command: [
            "python3",
            Qt.resolvedUrl("../../services/desktop/dock-manager.py").toString().replace("file://", "")
        ]
        onExited: {
            root.refreshingCatalog = false
            catalogFile.reload()
        }
    }

    FileView {
        id: catalogFile
        path: Qt.resolvedUrl("../../data/applications/apps-catalog.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { root.catalog = JSON.parse(text()) } catch (e) {}
        }
    }

    function loadApps() {
        try {
            let loadedApps = JSON.parse(appsFile.text())
            if (Array.isArray(loadedApps)) {
                root.apps = loadedApps
                root.appsRevision++
                root.syncDockModel()
                hideDockTimer.start()
            }
        } catch (e) {}
    }

    FileView {
        id: appsFile
        path: Qt.resolvedUrl("../../data/applications/apps.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.loadApps()
    }

    Component.onCompleted: root.syncDockModel()

    Rectangle {
        id: fullWindowMask
        anchors.fill: parent
        visible: root.managerOpen
        color: "transparent"

        MouseArea {
            anchors.fill: parent
            onClicked: root.managerOpen = false
        }
    }

    Rectangle {
        id: triggerZone
        anchors.bottom: parent.bottom
        width: parent.width
        height: 6
        color: "transparent"
        HoverHandler {
            onHoveredChanged: {
                if (hovered) {
                    root.dockVisible = true
                    hideDockTimer.stop()
                }
            }
        }
    }

    mask: Region {
        item: root.managerOpen ? fullWindowMask : (root.dockVisible ? dockContainer : triggerZone)
    }

    // Puente invisible entre el panel superior y el dock para que mover el ratón entre ambos no cierre el panel
    Item {
        id: gapBridge
        visible: root.managerOpen
        z: 10
        anchors.horizontalCenter: parent.horizontalCenter
        y: appManagerPanel.y + appManagerPanel.height - 6
        width: Math.max(appManagerPanel.width, dockContainer.width)
        height: 44
        HoverHandler { id: gapHover }
    }

    // =================== DOCK INFERIOR NEON GLASS ===================
    Item {
        id: dockContainer
        z: 15
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: dockRow.width + 88
        height: 100

        anchors.bottomMargin: root.dockVisible ? 4 : -132
        Behavior on anchors.bottomMargin {
            NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
        }

        // Fondo de cristal oscuro con borde degradado cian -> violeta
        Rectangle {
            id: dockBg
            anchors.bottom: parent.bottom
            width: parent.width
            height: 70
            radius: 18
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#E6171C2B" }
                GradientStop { position: 1.0; color: "#EE0E121E" }
            }
            border.width: 1
            border.color: "#5568D9FF"

            Canvas {
                anchors.fill: parent
                onPaint: {
                    let ctx = getContext("2d")
                    ctx.reset()
                    let w = width, h = height, r = 18
                    let grad = ctx.createLinearGradient(0, 0, w, 0)
                    grad.addColorStop(0.0, "#AA3FE8FF")
                    grad.addColorStop(0.5, "#667A6BFF")
                    grad.addColorStop(1.0, "#AAC84DFF")

                    ctx.strokeStyle = grad
                    ctx.lineWidth = 1.5
                    ctx.beginPath()
                    ctx.roundedRect(1, 1, w - 2, h - 2, r, r)
                    ctx.stroke()

                    // Reflejo sutil superior
                    let topGlow = ctx.createLinearGradient(0, 0, w, 0)
                    topGlow.addColorStop(0.0, "rgba(63,232,255,0)")
                    topGlow.addColorStop(0.3, "rgba(104,217,255,0.22)")
                    topGlow.addColorStop(0.7, "rgba(200,77,255,0.22)")
                    topGlow.addColorStop(1.0, "rgba(200,77,255,0)")
                    ctx.strokeStyle = topGlow
                    ctx.lineWidth = 1
                    ctx.beginPath()
                    ctx.moveTo(22, 2.5)
                    ctx.lineTo(w - 22, 2.5)
                    ctx.stroke()
                }
            }
        }

        // Botón + circular a la izquierda
        Item {
            id: addButton
            z: 10
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.leftMargin: 14
            width: 44
            height: 70

            Rectangle {
                anchors.centerIn: parent
                width: 38
                height: 38
                radius: 19
                color: root.managerOpen ? "#303FE8FF" : (addMouse.containsMouse ? "#2839FF9C" : "#22273B")
                border.width: 1.5
                border.color: root.managerOpen ? "#4AE8FF" : "#39FF9C"

                Text {
                    anchors.centerIn: parent
                    text: root.managerOpen ? "−" : "+"
                    color: root.managerOpen ? "#68E8FF" : "#39FF9C"
                    font.pixelSize: 22
                    font.weight: Font.Medium
                }

                MouseArea {
                    id: addMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.managerOpen = !root.managerOpen
                }
            }
        }

        // Divisor izquierdo
        Rectangle {
            id: leftDivider
            anchors.left: parent.left
            anchors.leftMargin: 64
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 15
            width: 1
            height: 40
            color: "#387890B8"
        }

        // Fila central de aplicaciones
        Item {
            id: dockRow
            property int leftAppCount: Math.ceil(root.apps.length / 2)
            property int rightAppCount: root.apps.length - leftAppCount
            property int sideSlots: Math.max(1, Math.max(leftAppCount, rightAppCount))
            property real slotW: 60
            property real leftSlotWidth: leftAppCount > 0 ? (sideSlots * slotW) / leftAppCount : slotW
            property real rightSlotWidth: rightAppCount > 0 ? (sideSlots * slotW) / rightAppCount : slotW

            x: 72
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 4
            width: sideSlots * (slotW * 2) + 56
            height: 96

            Repeater {
                id: dockRepeater
                model: dockModel
                delegate: Item {
                    id: dockItem
                    required property int index
                    required property bool launcher
                    required property string appName

                    property int launcherIndex: Math.ceil(root.apps.length / 2)
                    property bool isLauncherButton: launcher
                    property int appIndex: isLauncherButton ? -1 : root.apps.findIndex(item => item.name === appName)
                    property bool isAppSlot: !isLauncherButton && appIndex >= 0 && appIndex < root.apps.length

                    width: isLauncherButton ? 56 : (index < launcherIndex ? dockRow.leftSlotWidth : dockRow.rightSlotWidth)
                    height: 96
                    x: {
                        let centerX = (dockRow.width - 56) / 2
                        if (isLauncherButton) return centerX
                        if (index < launcherIndex) return centerX - launcherIndex * dockRow.leftSlotWidth + index * dockRow.leftSlotWidth
                        return centerX + 56 + (index - launcherIndex - 1) * dockRow.rightSlotWidth
                    }

                    Behavior on x { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                    Behavior on width { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }

                    property real magnification: {
                        if (root.hoverX < 0) return 1.0
                        let center = dockItem.x + dockItem.width / 2
                        let distance = Math.abs(root.hoverX - center)
                        let influence = Math.max(0, 1 - distance / root.zoomRadius)
                        return 1 + (root.maxZoom - 1) * influence
                    }

                    // Tile de cristal redondeado alrededor de cada icono (estilo imagen referencia)
                    Item {
                        id: iconContainer
                        visible: dockItem.isAppSlot && !(root.dragActive && dockItem.appName === root.draggedAppName)
                        width: 46
                        height: 46
                        x: (parent.width - width) / 2
                        y: 38 - (dockItem.magnification - 1) * 24
                        scale: dockItem.magnification
                        transformOrigin: Item.Bottom

                        Behavior on scale { NumberAnimation { duration: 55; easing.type: Easing.OutQuad } }
                        Behavior on y { NumberAnimation { duration: 55; easing.type: Easing.OutQuad } }

                        Rectangle {
                            anchors.fill: parent
                            radius: 12
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: hoverArea.containsMouse ? "#45293A5C" : "#30202840" }
                                GradientStop { position: 1.0; color: hoverArea.containsMouse ? "#381B253D" : "#28151B2C" }
                            }
                            border.width: 1
                            border.color: hoverArea.containsMouse ? "#B04AE8FF" : "#3A6B7CA8"

                            IconImage {
                                anchors.fill: parent
                                anchors.margins: 7
                                source: root.apps[dockItem.appIndex] ? root.iconSource(root.apps[dockItem.appIndex].icon) : ""
                                asynchronous: true
                                mipmap: true
                            }
                        }

                        // Punto indicador inferior iluminado
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: -5
                            width: hoverArea.containsMouse ? 14 : 4
                            height: 3
                            radius: 1.5
                            color: hoverArea.containsMouse ? "#4AE8FF" : "#667A8CB0"
                            Behavior on width { NumberAnimation { duration: 120 } }
                        }
                    }

                    Rectangle {
                        id: appTooltip
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -2
                        width: tooltipText.implicitWidth + 20
                        height: 24
                        radius: 8
                        color: "#F0141828"
                        border.width: 1
                        border.color: "#884AE8FF"

                        opacity: hoverArea.containsMouse ? 1 : 0
                        visible: dockItem.isAppSlot && opacity > 0

                        Text {
                            id: tooltipText
                            anchors.centerIn: parent
                            text: root.apps[dockItem.appIndex] ? root.apps[dockItem.appIndex].name : ""
                            color: "#F4F7FF"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: hoverArea
                        visible: dockItem.isAppSlot
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton

                        property real pressX: 0
                        property real pressY: 0

                        Timer {
                            id: singleClickTimer
                            interval: 0
                            repeat: false
                            onTriggered: root.launchApp(root.apps[dockItem.appIndex])
                        }

                        onPressed: function(mouse) {
                            pressX = mouse.x
                            pressY = mouse.y
                            root.dragMoved = false
                            singleClickTimer.stop()
                        }

                        onPositionChanged: function(mouse) {
                            if (!pressed) return
                            if (!root.dragActive) {
                                if (!dockItem.isAppSlot || dockItem.appIndex < 0) return
                                let dx = mouse.x - pressX
                                let dy = mouse.y - pressY
                                if (dx * dx + dy * dy < 100) return
                                let app = root.apps[dockItem.appIndex]
                                if (!app) return
                                root.draggedAppName = app.name
                                root.draggedIcon = app.icon
                                root.dragActive = true
                                root.dragMoved = true
                            }
                            let point = hoverArea.mapToItem(dockContainer, mouse.x, mouse.y)
                            root.dragX = point.x
                            root.dragY = point.y
                            let rowPoint = hoverArea.mapToItem(dockRow, mouse.x, mouse.y)
                            root.updateDragTarget(rowPoint.x)
                        }

                        onReleased: {
                            if (root.dragActive) root.saveApps()
                            root.dragActive = false
                            root.draggedAppName = ""
                            root.draggedIcon = ""
                        }

                        onCanceled: {
                            if (root.dragActive) root.saveApps()
                            root.dragActive = false
                            root.dragMoved = false
                            root.draggedAppName = ""
                            root.draggedIcon = ""
                        }

                        onClicked: {
                            if (root.dragMoved) {
                                root.dragMoved = false
                                return
                            }
                            singleClickTimer.start()
                        }

                        onDoubleClicked: singleClickTimer.stop()
                    }

                    // Botón central brillante estilo nodo cian
                    Item {
                        anchors.fill: parent
                        visible: dockItem.isLauncherButton

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.verticalCenterOffset: 13
                            width: 44
                            height: 44
                            radius: 22
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: launcherMouse.containsMouse ? "#454AE8FF" : "#303FE8FF" }
                                GradientStop { position: 1.0; color: "#201B3C58" }
                            }
                            border.width: 1.5
                            border.color: launcherMouse.containsMouse ? "#7AF0FF" : "#4AE8FF"

                            Rectangle {
                                anchors.centerIn: parent
                                width: 20
                                height: 20
                                radius: 10
                                color: "#334AE8FF"
                                border.width: 1.5
                                border.color: "#7AF0FF"

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 8
                                    height: 8
                                    radius: 4
                                    color: "#7AF0FF"
                                }
                            }
                        }

                        MouseArea {
                            id: launcherMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: Quickshell.execDetached([
                                "/bin/bash",
                                Qt.resolvedUrl("../../services/desktop/minato-kickoff-toggle.sh").toString().replace("file://", "")
                            ])
                        }
                    }
                }
            }
        }


        Item {
            id: dragPreview
            z: 1000
            visible: root.dragActive
            width: 46
            height: 46
            x: root.dragX - width / 2
            y: root.dragY - height / 2
            scale: 1.08

            Rectangle {
                anchors.fill: parent
                radius: 12
                color: "#44283656"
                border.width: 1.5
                border.color: "#4AE8FF"

                IconImage {
                    anchors.fill: parent
                    anchors.margins: 7
                    source: root.iconSource(root.draggedIcon)
                    asynchronous: true
                    mipmap: true
                }
            }
        }

        HoverHandler {
            id: dockHover
            onHoveredChanged: {
                if (hovered) {
                    hideDockTimer.stop()
                } else {
                    if (!root.managerOpen) hideDockTimer.restart()
                    root.hoverX = -1
                }
            }
            onPointChanged: {
                root.hoverX = point.position.x - dockRow.x
            }
        }
    }

    // =================== LAUNCHER SUPERIOR POR CATEGORÍAS ===================
    Item {
        id: appManagerPanel
        visible: root.managerOpen
        z: 20
        anchors.horizontalCenter: parent.horizontalCenter
        y: 10
        width: 620
        height: 452
        focus: root.managerOpen

        Keys.onEscapePressed: {
            if (root.searchOpen) {
                root.searchOpen = false
                appSearchInput.text = ""
            } else {
                root.managerOpen = false
            }
        }

        Keys.onPressed: function(event) {
            if (!root.searchOpen && event.text && event.text.trim().length > 0 && event.key !== Qt.Key_Escape) {
                root.searchOpen = true
                appSearchInput.text += event.text
                appSearchInput.forceActiveFocus()
                event.accepted = true
            }
        }

        HoverHandler { id: panelHover }

        // Fondo glass oscuro + marco HUD degradado cian/magenta + esquinas tech
        Rectangle {
            anchors.fill: parent
            radius: 18
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#EC101727" }
                GradientStop { position: 0.55; color: "#F00C1220" }
                GradientStop { position: 1.0; color: "#F20A0F1C" }
            }
        }

        Canvas {
            anchors.fill: parent
            onPaint: {
                let ctx = getContext("2d")
                ctx.reset()
                let w = width, h = height, r = 18

                // Resplandor exterior suave
                let glowGrad = ctx.createLinearGradient(0, 0, w, h)
                glowGrad.addColorStop(0.0, "rgba(63, 232, 255, 0.25)")
                glowGrad.addColorStop(0.5, "rgba(130, 95, 255, 0.16)")
                glowGrad.addColorStop(1.0, "rgba(210, 77, 255, 0.28)")
                ctx.strokeStyle = glowGrad
                ctx.lineWidth = 4
                ctx.beginPath()
                ctx.roundedRect(2, 2, w - 4, h - 4, r, r)
                ctx.stroke()

                // Borde principal nítido cian -> violeta -> magenta
                let borderGrad = ctx.createLinearGradient(0, 0, w, h)
                borderGrad.addColorStop(0.0, "#4AE8FF")
                borderGrad.addColorStop(0.45, "#6E7BFF")
                borderGrad.addColorStop(1.0, "#D84DFF")
                ctx.strokeStyle = borderGrad
                ctx.lineWidth = 1.5
                ctx.beginPath()
                ctx.roundedRect(2, 2, w - 4, h - 4, r, r)
                ctx.stroke()

                // Soportes HUD en las 4 esquinas
                ctx.lineWidth = 2.5
                ctx.strokeStyle = "#62F2FF"
                // Sup izq
                ctx.beginPath()
                ctx.moveTo(4, 34); ctx.lineTo(4, 18)
                ctx.arcTo(4, 4, 18, 4, 14)
                ctx.lineTo(54, 4)
                ctx.stroke()
                // Inf izq
                ctx.beginPath()
                ctx.moveTo(4, h - 34); ctx.lineTo(4, h - 18)
                ctx.arcTo(4, h - 4, 18, h - 4, 14)
                ctx.lineTo(54, h - 4)
                ctx.stroke()

                ctx.strokeStyle = "#E066FF"
                // Sup der
                ctx.beginPath()
                ctx.moveTo(w - 54, 4); ctx.lineTo(w - 18, 4)
                ctx.arcTo(w - 4, 4, w - 4, 18, 14)
                ctx.lineTo(w - 4, 34)
                ctx.stroke()
                // Inf der
                ctx.strokeStyle = "#5CE8FF"
                ctx.beginPath()
                ctx.moveTo(w - 54, h - 4); ctx.lineTo(w - 18, h - 4)
                ctx.arcTo(w - 4, h - 4, w - 4, h - 18, 14)
                ctx.lineTo(w - 4, h - 34)
                ctx.stroke()
            }
        }

        // Cabecera
        Column {
            x: 24
            y: 18
            spacing: 2

            Text {
                text: "Minato Launcher"
                color: "#6BEBFF"
                font.pixelSize: 21
                font.bold: true
            }

            Text {
                text: {
                    const rev = root.catalogRevision
                    return catalogModel.count + " aplicaciones" + (root.selectedCategory !== "Todas" ? " en " + root.selectedCategory : " · Detectadas automáticamente")
                }
                color: "#9AA8C7"
                font.pixelSize: 11
            }
        }

        // Botones circulares superiores: Buscar, Actualizar, Cerrar
        Row {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: 22
            anchors.topMargin: 20
            spacing: 10

            // Lupa (Buscar)
            Rectangle {
                width: 34
                height: 34
                radius: 17
                color: root.searchOpen ? "#344AE8FF" : "#222A3D"
                border.width: 1.5
                border.color: root.searchOpen ? "#6BEBFF" : "#446D7FA6"

                Canvas {
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    onPaint: {
                        let ctx = getContext("2d")
                        ctx.reset()
                        ctx.strokeStyle = "#CBE8FF"
                        ctx.lineWidth = 1.8
                        ctx.beginPath()
                        ctx.arc(6.5, 6.5, 4.5, 0, Math.PI * 2)
                        ctx.stroke()
                        ctx.beginPath()
                        ctx.moveTo(10, 10)
                        ctx.lineTo(14, 14)
                        ctx.stroke()
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        root.searchOpen = !root.searchOpen
                        if (root.searchOpen) {
                            appSearchInput.forceActiveFocus()
                        } else {
                            appSearchInput.text = ""
                        }
                    }
                }
            }

            // Actualizar catálogo
            Rectangle {
                width: 34
                height: 34
                radius: 17
                color: "#223FE8FF"
                border.width: 1.5
                border.color: root.refreshingCatalog ? "#39FF9C" : "#4AE8FF"

                Text {
                    anchors.centerIn: parent
                    text: root.refreshingCatalog ? "…" : "↻"
                    color: "#7AF0FF"
                    font.pixelSize: 17
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: !root.refreshingCatalog
                    onClicked: {
                        root.refreshingCatalog = true
                        refreshCatalogProcess.running = true
                    }
                }
            }

            // Cerrar
            Rectangle {
                width: 34
                height: 34
                radius: 17
                color: "#28D84DFF"
                border.width: 1.5
                border.color: "#D84DFF"

                Text {
                    anchors.centerIn: parent
                    text: "×"
                    color: "#F3D4FF"
                    font.pixelSize: 20
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.managerOpen = false
                }
            }
        }

        // Buscador desplegable limpio
        Rectangle {
            id: searchBox
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 24
            anchors.rightMargin: 24
            anchors.topMargin: 66
            height: root.searchOpen ? 34 : 0
            opacity: root.searchOpen ? 1 : 0
            visible: height > 2
            clip: true
            radius: 10
            color: "#281D253B"
            border.width: 1
            border.color: "#774AE8FF"

            Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 140 } }

            TextInput {
                id: appSearchInput
                focus: root.searchOpen
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 32
                verticalAlignment: TextInput.AlignVCenter
                color: "#FFFFFF"
                font.pixelSize: 12
                onTextChanged: root.searchText = text
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                visible: appSearchInput.text.length === 0
                text: "Buscar aplicación por nombre o categoría..."
                color: "#8996B5"
                font.pixelSize: 12
            }

            Text {
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                visible: appSearchInput.text.length > 0
                text: "×"
                color: "#AEB9D4"
                font.pixelSize: 16
                MouseArea {
                    anchors.fill: parent
                    onClicked: appSearchInput.text = ""
                }
            }
        }

        // Barra de categorías estilo píldoras glass
        Flickable {
            id: categoryBar
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: searchBox.bottom
            anchors.leftMargin: 24
            anchors.rightMargin: 24
            anchors.topMargin: root.searchOpen ? 10 : 6
            height: 32
            contentWidth: categoryRow.implicitWidth
            contentHeight: 32
            clip: true
            flickableDirection: Flickable.HorizontalFlick

            Row {
                id: categoryRow
                spacing: 8
                height: 32

                Repeater {
                    model: root.availableCategories
                    delegate: Rectangle {
                        required property string modelData
                        property bool active: root.selectedCategory === modelData
                        height: 29
                        width: catText.implicitWidth + 22
                        radius: 8
                        color: active ? "#2B24FF9E" : "#2822293C"
                        border.width: 1.2
                        border.color: active ? "#39FF9C" : "#446D7EA8"

                        Text {
                            id: catText
                            anchors.centerIn: parent
                            text: modelData
                            color: active ? "#5BFFB3" : "#CED7EC"
                            font.pixelSize: 11
                            font.weight: active ? Font.DemiBold : Font.Normal
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.selectedCategory = modelData
                        }
                    }
                }
            }
        }

        // Lista por secciones
        ListView {
            id: catalogListView
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: categoryBar.bottom
            anchors.bottom: parent.bottom
            anchors.leftMargin: 24
            anchors.rightMargin: 24
            anchors.topMargin: 12
            anchors.bottomMargin: 18
            clip: true
            spacing: 6
            model: catalogModel

            section.property: "category"
            section.criteria: ViewSection.FullString
            section.delegate: Item {
                required property string section
                width: ListView.view.width
                height: 26

                Row {
                    anchors.fill: parent
                    anchors.topMargin: 4
                    spacing: 10

                    Text {
                        id: secLabel
                        anchors.verticalCenter: parent.verticalCenter
                        text: section.toUpperCase()
                        color: "#DF75FF"
                        font.pixelSize: 10
                        font.bold: true
                        font.letterSpacing: 1.0
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(40, parent.width - secLabel.implicitWidth - 12)
                        height: 1
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: "#88C84DFF" }
                            GradientStop { position: 0.5; color: "#444AE8FF" }
                            GradientStop { position: 1.0; color: "#004AE8FF" }
                        }
                    }
                }
            }

            delegate: Item {
                required property int catalogIdx
                required property string name
                required property string icon
                required property string category
                required property string desktopFile
                required property string subtitle

                width: ListView.view.width
                height: 48

                property bool alreadyAdded: {
                    const rev = root.appsRevision
                    return root.apps.some(item => item.name === name || (desktopFile !== "" && item.desktopFile === desktopFile))
                }
                property int dockIndex: {
                    const rev = root.appsRevision
                    return root.apps.findIndex(item => item.name === name || (desktopFile !== "" && item.desktopFile === desktopFile))
                }

                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    color: rowHover.containsMouse ? "#24222D48" : "transparent"
                    border.width: rowHover.containsMouse ? 1 : 0
                    border.color: "#334AE8FF"
                }

                MouseArea {
                    id: rowHover
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    spacing: 10

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 36
                        height: 36
                        radius: 10
                        color: "#2224314A"
                        border.width: 1
                        border.color: "#306E86B8"

                        IconImage {
                            anchors.fill: parent
                            anchors.margins: 5
                            source: root.iconSource(icon)
                            asynchronous: true
                            mipmap: true
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 282
                        spacing: 1

                        Text {
                            width: parent.width
                            text: name
                            color: "#F4F7FF"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            visible: subtitle.length > 0
                            text: subtitle
                            color: "#8D9AB8"
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }
                    }

                    // Botón circular ▶ Abrir
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 32
                        height: 32
                        radius: 16
                        color: playHover.containsMouse ? "#384AE8FF" : "#223FE8FF"
                        border.width: 1.5
                        border.color: "#4AE8FF"

                        Canvas {
                            anchors.centerIn: parent
                            width: 12
                            height: 12
                            onPaint: {
                                let ctx = getContext("2d")
                                ctx.reset()
                                ctx.fillStyle = "#8CF3FF"
                                ctx.beginPath()
                                ctx.moveTo(3, 1.5)
                                ctx.lineTo(10.5, 6)
                                ctx.lineTo(3, 10.5)
                                ctx.closePath()
                                ctx.fill()
                            }
                        }

                        MouseArea {
                            id: playHover
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.launchApp(root.catalog[catalogIdx])
                        }
                    }

                    // Píldora AÑADIR / AÑADIDA
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 86
                        height: 30
                        radius: 15
                        color: alreadyAdded ? "#1C2A3B48" : "#2024FF9E"
                        opacity: alreadyAdded ? 0.65 : 1
                        border.width: 1.5
                        border.color: alreadyAdded ? "#52697D91" : "#39FF9C"

                        Text {
                            anchors.centerIn: parent
                            text: alreadyAdded ? "AÑADIDA" : "AÑADIR"
                            color: alreadyAdded ? "#AEB9D0" : "#5BFFB3"
                            font.pixelSize: 10
                            font.bold: true
                            font.letterSpacing: 0.6
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: !alreadyAdded
                            onClicked: root.addApp(root.catalog[catalogIdx])
                        }
                    }

                    // Píldora ELIMINAR
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 86
                        height: 30
                        radius: 15
                        color: "#22FF315A"
                        opacity: alreadyAdded ? 1 : 0.40
                        border.width: 1.5
                        border.color: "#FF3B6B"

                        Text {
                            anchors.centerIn: parent
                            text: "ELIMINAR"
                            color: "#FF6B8E"
                            font.pixelSize: 10
                            font.bold: true
                            font.letterSpacing: 0.6
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: alreadyAdded && dockIndex >= 0
                            onClicked: root.removeApp(dockIndex)
                        }
                    }
                }
            }
        }
    }
}
