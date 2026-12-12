import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import QtQuick

PanelWindow {
    id: root

    implicitWidth: Math.max(560, Math.ceil(root.apps.length / 2) * 132 + 82)
    implicitHeight: root.managerOpen ? 500 : 124

    anchors { left: true; bottom: true }
    margins { left: (screen.width - implicitWidth) / 2; bottom: 0 }

    exclusionMode: ExclusionMode.Ignore
    focusable: root.managerOpen
    color: "transparent"

    property real hoverX: -1
    property int iconSize: 48
    property real maxZoom: 1.40
    property real zoomRadius: 198

    property var apps: []
    property var catalog: []
    property bool managerOpen: false
    property string searchText: ""
    property bool dockVisible: true
    property bool dragActive: false
    property bool dragMoved: false
    property string draggedAppName: ""
    property string draggedIcon: ""
    property real dragX: 0
    property real dragY: 0

    ListModel { id: dockModel }


    Timer {
        id: hideDockTimer
        interval: 300
        repeat: false
        running: false
        onTriggered: if (!root.managerOpen) root.dockVisible = false
    }

    onManagerOpenChanged: {
        if (root.managerOpen) {
            hideDockTimer.stop()
            root.dockVisible = true
        } else {
            hideDockTimer.restart()
        }
    }

    function iconSource(icon) {
        if (!icon) return ""
        return icon.startsWith("/") ? "file://" + icon : Quickshell.iconPath(icon)
    }

    property int appsRevision: 0

    function saveApps() {
        appsFile.setText(JSON.stringify(root.apps, null, 2))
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

        if (sourceModelIndex < 0)
            return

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
        if (!root.dragActive)
            return

        let bestIndex = -1
        let bestDistance = Number.MAX_VALUE

        for (let i = 0; i < dockRepeater.count; i++) {
            let slot = dockRepeater.itemAt(i)

            if (!slot || !slot.isAppSlot)
                continue

            let center = slot.x + slot.width / 2
            let distance = Math.abs(pointerX - center)

            if (distance < bestDistance) {
                bestDistance = distance
                bestIndex = slot.appIndex
            }
        }

        let currentIndex = root.apps.findIndex(
            item => item.name === root.draggedAppName
        )

        if (currentIndex >= 0 && bestIndex >= 0 && currentIndex !== bestIndex)
            root.previewMoveApp(currentIndex, bestIndex)
    }
    function moveApp(from, to) {
        let list = root.apps.slice()

        if (from < 0 || to < 0 ||
            from >= list.length || to >= list.length || from === to)
            return

        let item = list.splice(from, 1)[0]
        list.splice(to, 0, item)

        root.apps = list
        root.syncDockModel()
        root.appsRevision++
        root.saveApps()
    }

    function removeApp(index) {
        let list = root.apps.slice()
        list.splice(index, 1)

        root.apps = list
        root.syncDockModel()
        root.appsRevision++
        root.saveApps()
    }

    function addApp(app) {
        if (root.apps.some(item => item.name === app.name))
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

    FileView {
        id: catalogFile
        path: Qt.resolvedUrl("./apps-catalog.json")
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
        path: Qt.resolvedUrl("./apps.json")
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
    }

    Rectangle {
        id: triggerZone
        anchors.bottom: parent.bottom
        width: parent.width
        height: 5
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

    Item {
        id: dockContainer
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: dockRow.width + 30
        height: 100
        
        anchors.bottomMargin: root.dockVisible ? 0 : -124
        Behavior on anchors.bottomMargin {
            NumberAnimation { duration: 150; easing.type: Easing.OutQuad }
        }

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 76
            radius: 25
            color: "#D9161928"
            border.width: 2
            border.color: "#B84DFF"
        }

        Item {
            id: addButton
            z: 10
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.leftMargin: 8
            width: 52
            height: 100

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 0
                width: 38
                height: 38
                radius: 19
                color: "#CC25283A"
                border.width: 1
                border.color: "#39FF9C"

                Text {
                    anchors.centerIn: parent
                    text: "+"
                    color: "#39FF9C"
                    font.pixelSize: 25
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.managerOpen = !root.managerOpen
                }
            }
        }

        Item {
            id: dockRow
            property int leftAppCount: Math.ceil(root.apps.length / 2)
            property int rightAppCount: root.apps.length - leftAppCount
            property int sideSlots: Math.max(leftAppCount, rightAppCount)
            property real leftSlotWidth: leftAppCount > 0 ? (sideSlots * 66) / leftAppCount : 66
            property real rightSlotWidth: rightAppCount > 0 ? (sideSlots * 66) / rightAppCount : 66
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8
            anchors.horizontalCenter: parent.horizontalCenter
            width: sideSlots * 132 + 52
            height: 100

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

                    width: isLauncherButton ? 52 : (index < launcherIndex ? dockRow.leftSlotWidth : dockRow.rightSlotWidth)
                    height: 100
                    x: {
                        let centerX = (dockRow.width - 52) / 2
                        if (isLauncherButton) return centerX
                        if (index < launcherIndex) return centerX - launcherIndex * dockRow.leftSlotWidth + index * dockRow.leftSlotWidth
                        return centerX + 52 + (index - launcherIndex - 1) * dockRow.rightSlotWidth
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

                    Item {
                        id: iconContainer
                        visible: dockItem.isAppSlot && !(root.dragActive && dockItem.appName === root.draggedAppName)
                        width: root.iconSize
                        height: root.iconSize
                        x: (parent.width - width) / 2
                        y: 44 - (dockItem.magnification - 1) * 30
                        scale: dockItem.magnification
                        transformOrigin: Item.Bottom

                        Behavior on scale { NumberAnimation { duration: 50; easing.type: Easing.OutQuad } }
                        Behavior on y { NumberAnimation { duration: 50; easing.type: Easing.OutQuad } }

                        IconImage {
                            anchors.fill: parent
                            // CORRECCIÓN AQUÍ: Evita el error de "undefined"
                            source: root.apps[dockItem.appIndex] ? root.iconSource(root.apps[dockItem.appIndex].icon) : ""
                            asynchronous: true
                            mipmap: true
                        }
                    }

                    Rectangle {
                        id: appTooltip
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 0
                        width: tooltipText.implicitWidth + 20
                        height: 26
                        radius: 8
                        color: "#F01B1D2B"
                        border.width: 1
                        border.color: "#665F4B8B"
                        
                        opacity: hoverArea.containsMouse ? 1 : 0
                        visible: dockItem.isAppSlot && opacity > 0

                        Text {
                            id: tooltipText
                            anchors.centerIn: parent
                            // CORRECCIÓN AQUÍ: Evita el error de "undefined"
                            text: root.apps[dockItem.appIndex] ? root.apps[dockItem.appIndex].name : ""
                            color: "#FFFFFF"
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
                            onTriggered: {
                                let cmd = root.apps[dockItem.appIndex].command
                                let app = cmd[0].split("/").pop()

                                Quickshell.execDetached([
                                    "/bin/bash",
                                    Qt.resolvedUrl("./minato-action.sh").toString().replace("file://", ""),
                                    app, ...cmd
                                ])
                            }
                        }

                        onPressed: function(mouse) {
                            pressX = mouse.x
                            pressY = mouse.y
                            root.dragMoved = false
                            singleClickTimer.stop()
                        }

                        onPositionChanged: function(mouse) {
                            if (!pressed)
                                return

                            if (!root.dragActive) {
                                if (!dockItem.isAppSlot || dockItem.appIndex < 0)
                                    return

                                let dx = mouse.x - pressX
                                let dy = mouse.y - pressY

                                if (dx * dx + dy * dy < 100)
                                    return

                                let app = root.apps[dockItem.appIndex]
                                if (!app)
                                    return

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
                            if (root.dragActive)
                                root.saveApps()

                            root.dragActive = false
                            root.draggedAppName = ""
                            root.draggedIcon = ""
                        }

                        onCanceled: {
                            if (root.dragActive)
                                root.saveApps()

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

                    Item {
                        anchors.fill: parent
                        visible: dockItem.isLauncherButton

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
anchors.verticalCenter: parent.verticalCenter
anchors.verticalCenterOffset: 20
                            width: 38
                            height: 38
                            radius: 19
                            color: "#302D4B75"
                            border.width: 1
                            border.color: "#8872CFFF"

                            Text {
                                anchors.centerIn: parent
                                text: "◉"
                                color: "#68D9FF"
                                font.pixelSize: 23
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: Quickshell.execDetached([
                                "/bin/bash",
                                Qt.resolvedUrl("./minato-kickoff-toggle.sh").toString().replace("file://", "")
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
            width: root.iconSize
            height: root.iconSize
            x: root.dragX - width / 2
            y: root.dragY - height / 2
            scale: 1.08

            IconImage {
                anchors.fill: parent
                source: root.iconSource(root.draggedIcon)
                asynchronous: true
                mipmap: true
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
                root.hoverX = point.position.x - (dockContainer.width - dockRow.width) / 2
            }
        }
    }

    Rectangle {
        id: appManagerPanel
        visible: root.managerOpen
        z: 20
        anchors.horizontalCenter: parent.horizontalCenter
        y: 12
        width: 520
        height: 370
        radius: 22
        color: "#F0161928"
        border.width: 1
        border.color: "#665F4B8B"

        Text { x: 22; y: 18; text: "Aplicaciones"; color: "white"; font.pixelSize: 19; font.weight: Font.DemiBold }
        Text { x: 22; y: 45; text: "Selecciona las aplicaciones que quieras añadir"; color: "#AEB4C8"; font.pixelSize: 11 }

        Rectangle {
            anchors.right: parent.right; anchors.top: parent.top
            anchors.rightMargin: 16; anchors.topMargin: 16
            width: 32; height: 32; radius: 10; color: "#332D3448"
            Text { anchors.centerIn: parent; text: "×"; color: "white"; font.pixelSize: 21 }
            MouseArea { anchors.fill: parent; onClicked: root.managerOpen = false }
        }

        Rectangle {
            id: searchBox
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.leftMargin: 16; anchors.rightMargin: 16; anchors.topMargin: 70
            height: 34; radius: 10; color: "#332D3448"; border.width: 1; border.color: "#445F4B8B"

            TextInput {
                id: appSearchInput
                focus: root.managerOpen
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter
                color: "#FFFFFF"; font.pixelSize: 12
                onTextChanged: root.searchText = text
            }

            Text {
                anchors.left: parent.left; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter
                visible: appSearchInput.text.length === 0
                text: "Buscar aplicación..."; color: "#8992A8"; font.pixelSize: 12
            }
        }

        ListView {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom
            anchors.leftMargin: 16; anchors.rightMargin: 16; anchors.topMargin: 116; anchors.bottomMargin: 14
            clip: true; spacing: 4
            model: root.catalog.filter(function(app) {
                return String(app.name).toLowerCase().indexOf(root.searchText.toLowerCase()) !== -1
            })

            delegate: Item {
                width: ListView.view.width; height: 46
                property bool alreadyAdded: { const rev = root.appsRevision; return root.apps.some(item => item.name === modelData.name) }
                property int dockIndex: root.apps.findIndex(item => item.name === modelData.name)

                Row {
                    anchors.fill: parent; spacing: 10
                    IconImage { anchors.verticalCenter: parent.verticalCenter; width: 30; height: 30; source: root.iconSource(modelData.icon) }
                    Text { anchors.verticalCenter: parent.verticalCenter; width: 210; text: modelData.name; color: "#F0F2FA"; font.pixelSize: 12; elide: Text.ElideRight }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter; width: 76; height: 30; radius: 9
                        color: alreadyAdded ? "#263B4658" : "#1830FF80"; opacity: alreadyAdded ? 0.65 : 1
                        border.width: 1
                        border.color: alreadyAdded ? "#536B7B8D" : "#39FF9C"
                        Text { anchors.centerIn: parent; text: alreadyAdded ? "Añadida" : "AÑADIR"; color: alreadyAdded ? "#AEB4C8" : "#39FF9C"; font.pixelSize: 11; font.bold: true }
                        MouseArea { anchors.fill: parent; enabled: !alreadyAdded; onClicked: root.addApp(modelData) }
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 86
                        height: 30
                        radius: 9
                        color: "#30202D45"
                        border.width: 1
                        border.color: "#FF315A"

                        Text {
                            anchors.centerIn: parent
                            text: "ELIMINAR"
                            color: "#FF315A"
                            font.pixelSize: 10
                            font.bold: true
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: alreadyAdded
                            onClicked: root.removeApp(dockIndex)
                        }
                    }
                }
            }
        }
    }
}
