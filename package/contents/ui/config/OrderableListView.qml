/*
*  SPDX-FileCopyrightText: 2018 Michail Vourlakos <mvourlakos@gmail.com>
*
*  This file is part of applet-window-buttons
*
*  SPDX-License-Identifier: GPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

import "../../code/tools.js" as ModelTools
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.appletdecoration as AppletDecoration

Rectangle {
    /*Rectangle{
        anchors.fill: parent
        color: "transparent"
        border.color: "red"
        border.width: 1
    }*/

    id: listContent

    property int orientation
    property double itemWidth
    property double itemHeight
    property int buttonSize: 100
    property int buttonsFirstMargin: 0
    property int buttonsLastMargin: 0
    property int buttonsSpacing: 0
    property string buttonsStr
    property string selectedScheme: ""
    property string defaultSchemeFile: ""
    property string currentPlugin: ""
    property var plasmaTheme: null
    property var decorationBridge: null
    property var sharedDecoration: null
    property var auroraeTheme: null
    property var tasksPreparedArray: []
    readonly property int margin: 0
    readonly property double iconHeight: itemHeight * (buttonSize / 100) - margin * 2
    readonly property string appliedScheme: {
        if (selectedScheme === "_plasmatheme_")
            return plasmaTheme ? plasmaTheme.colors.schemeFile : "";
        else if (selectedScheme === "kdeglobals")
            return defaultSchemeFile;
        return selectedScheme;
    }

    signal coordinatesChanged()
    signal modelOrderChanged()
    signal buttonsOrderUpdated(string buttons)

    function initButtons() {
        if (!buttonsRecreator.running)
            buttonsRecreator.start();

    }

    function initializeControlButtonsModel() {
        if ((!auroraeTheme || !auroraeTheme.isEnabled) && sharedDecoration)
            sharedDecoration.createDecoration();

        const buttonsList = buttonsStr.split('|');
        ModelTools.initializeControlButtonsModel(buttonsList, tasksPreparedArray, controlButtonsModel, false);
        listView.splitterIndex = ModelTools.indexOfSplitter(controlButtonsModel);
        coordinatesTimer.start();
    }

    function buttonsListStr() {
        let str = "";
        for (let i = 0; i < controlButtonsModel.count; ++i) {
            str = str + String(controlButtonsModel.get(i).buttonType);
            if (i !== controlButtonsModel.count - 1)
                str = str + "|";

        }
        return str;
    }

    function triggerUpdateFromPlasma() {
        if (plasmaTheme && plasmaTheme.isActive)
            listContent.initButtons();

    }

    radius: 4
    anchors.margins: margin
    Layout.minimumWidth: width
    Layout.preferredWidth: Layout.minimumWidth
    Layout.maximumWidth: Layout.maximumWidth
    Layout.minimumHeight: height
    Layout.preferredHeight: Layout.minimumHeight
    Layout.maximumHeight: Layout.maximumHeight
    width: listView.childrenRect.width + 2 * margin //(itemWidth+listView.spacing) * (orientation == ListView.Vertical ? 1 : controlButtonsModel.count) + 2 * margin
    height: listView.childrenRect.height + 2 * margin //(itemHeight+listView.spacing) * (orientation == ListView.Horizontal ? 1 : controlButtonsModel.count)
    onCurrentPluginChanged: listContent.initButtons()
    Component.onCompleted: {
        initButtons();
        coordinatesChanged();
    }

    Connections {
        function onThemeChanged() {
            listContent.triggerUpdateFromPlasma();
        }

        target: listContent.plasmaTheme
    }

    ListModel {
        id: controlButtonsModel
    }

    SystemPalette {
        id: systemPalette
    }

    ListView {
        id: listView

        property int splitterIndex: -1

        width: childrenRect.width
        height: itemHeight
        model: controlButtonsModel
        orientation: listContent.orientation
        delegate: (listContent.auroraeTheme && listContent.auroraeTheme.isEnabled) ? auroraeButtonComponent : pluginButtonComponent
        currentIndex: loc.initIndex
        onWidthChanged: coordinatesTimer.start()

        moveDisplaced: Transition {
            NumberAnimation {
                properties: "x"
                duration: 150
                easing.type: Easing.Linear
            }

        }

        move: Transition {
            NumberAnimation {
                properties: "x"
                duration: 75
                easing.type: Easing.Linear
            }

        }

    }

    MouseArea {
        id: loc

        property int initButton: -1 // Original button in model
        property int initIndex: -1 // Original position in model
        property int index: listView.indexAt(mouseX, mouseY) // Item underneath cursor
        readonly property bool buttonIsDragged: initButton !== -1 || initIndex !== -1

        anchors.fill: parent
        pressAndHoldInterval: 200
        cursorShape: Qt.DragMoveCursor
        onPressAndHold: {
            initIndex = listView.indexAt(mouseX, mouseY);
            initButton = controlButtonsModel.get(initIndex).buttonType;
        }
        onReleased: {
            initIndex = -1;
            initButton = -1;
        }
        onPositionChanged: {
            if (containsPress && initIndex !== -1 && index !== -1 && index !== initIndex) {
                controlButtonsModel.move(initIndex, index, 1);
                initIndex = index;
                listContent.buttonsOrderUpdated(listContent.buttonsListStr());
                listView.splitterIndex = ModelTools.indexOfSplitter(controlButtonsModel);
            }
        }
    }

    ///START Components
    Component {
        id: pluginButtonComponent

        Rectangle {
            id: decorationButton

            required property int index
            required property var model

            readonly property int itemButtonType: model.buttonType
            readonly property bool isVisibleButton: index >= 0 && index < listView.splitterIndex
            readonly property bool isFirstVisibleButton: index === 0 && listView.splitterIndex > 0
            readonly property bool isLastVisibleButton: index >= 0 && index === listView.splitterIndex - 1
            readonly property bool isButtonSplitter: index >= 0 && index === listView.splitterIndex
            property int leftMargin: 0
            property int rightMargin: 0

            y: (listContent.itemHeight - listContent.iconHeight) / 2
            width: isButtonSplitter && !loc.buttonIsDragged ? Math.min(listContent.iconHeight / 2, 6 + listContent.buttonsLastMargin) : listContent.iconHeight + leftMargin + rightMargin
            height: listContent.iconHeight + 2 * listContent.margin
            color: {
                if (listView.currentIndex === index) {
                    if (index !== listView.splitterIndex)
                        return systemPalette.highlight;
                    else
                        return "#25ff0000";
                }
                return "transparent";
            }

            Binding {
                target: decorationButton
                property: "leftMargin"
                value: {
                    if (loc.buttonIsDragged)
                        return listContent.buttonsSpacing / 2;

                    if (decorationButton.isFirstVisibleButton)
                        return listContent.buttonsFirstMargin;
                    else if (decorationButton.isVisibleButton)
                        return listContent.buttonsSpacing;
                    return listContent.margin;
                }
            }

            Binding {
                target: decorationButton
                property: "rightMargin"
                value: {
                    if (loc.buttonIsDragged)
                        return listContent.buttonsSpacing / 2;

                    if (decorationButton.isLastVisibleButton)
                        return listContent.buttonsLastMargin;

                    return listContent.margin;
                }
            }

            AppletDecoration.Button {
                id: cButton

                function updateCoordinates() {
                    const translated = cButton.mapToItem(listView, 0, 0);
                    cButton.localX = translated.x;
                    cButton.localY = translated.y;
                }

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: decorationButton.leftMargin
                opacity: listView.splitterIndex !== -1 && listView.splitterIndex < decorationButton.index ? 0.4 : 1
                width: decorationButton.isButtonSplitter ? decorationButton.width : listContent.iconHeight
                height: decorationButton.isButtonSplitter ? decorationButton.height : listContent.iconHeight
                bridge: listContent.decorationBridge
                sharedDecoration: listContent.sharedDecoration
                type: decorationButton.itemButtonType
                isOnAllDesktops: false
                isMaximized: false
                scheme: listContent.appliedScheme
                visible: decorationButton.itemButtonType !== AppletDecoration.Types.Custom

                Connections {
                    function onCoordinatesChanged() {
                        cButton.updateCoordinates();
                    }

                    target: listContent
                }

            }

            Rectangle {
                height: decorationButton.height - listContent.margin
                width: 4
                border.width: 1
                anchors.left: parent.left
                color: systemPalette.highlight
                border.color: systemPalette.highlight
                visible: decorationButton.itemButtonType === AppletDecoration.Types.Custom
                opacity: 0.75
            }

            Behavior on leftMargin {
                NumberAnimation {
                    duration: 50
                    easing.type: Easing.Linear
                }

            }

            Behavior on rightMargin {
                NumberAnimation {
                    duration: 50
                    easing.type: Easing.Linear
                }

            }

        }

    }

    Component {
        id: auroraeButtonComponent

        Rectangle {
            id: auroraeButton

            required property int index
            required property var model

            readonly property int itemButtonType: model.buttonType
            readonly property bool isVisibleButton: index >= 0 && index < listView.splitterIndex
            readonly property bool isFirstVisibleButton: index === 0 && listView.splitterIndex > 0
            readonly property bool isLastVisibleButton: index >= 0 && index === listView.splitterIndex - 1
            readonly property bool isButtonSplitter: index >= 0 && index === listView.splitterIndex
            property int leftMargin: 0
            property int rightMargin: 0

            y: (listContent.itemHeight - listContent.iconHeight) / 2
            width: isButtonSplitter && !loc.buttonIsDragged ? Math.min(listContent.iconHeight / 2, 6 + listContent.buttonsLastMargin) : (listContent.auroraeTheme ? listContent.auroraeTheme.buttonRatio : 1.0) * listContent.iconHeight + leftMargin + rightMargin
            height: listContent.iconHeight + 2 * listContent.margin
            color: {
                if (listView.currentIndex === index) {
                    if (index !== listView.splitterIndex)
                        return systemPalette.highlight;
                    else
                        return "#25ff0000";
                }
                return "transparent";
            }

            Binding {
                target: auroraeButton
                property: "leftMargin"
                value: {
                    if (loc.buttonIsDragged)
                        return listContent.buttonsSpacing / 2;

                    if (auroraeButton.isFirstVisibleButton)
                        return listContent.buttonsFirstMargin;
                    else if (auroraeButton.isVisibleButton)
                        return listContent.buttonsSpacing;
                    return listContent.margin;
                }
            }

            Binding {
                target: auroraeButton
                property: "rightMargin"
                value: {
                    if (loc.buttonIsDragged)
                        return listContent.buttonsSpacing / 2;

                    if (auroraeButton.isLastVisibleButton)
                        return listContent.buttonsLastMargin;

                    return listContent.margin;
                }
            }

            AppletDecoration.AuroraeButton {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: auroraeButton.leftMargin
                opacity: listView.splitterIndex !== -1 && listView.splitterIndex < auroraeButton.index ? 0.4 : 1
                width: (listContent.auroraeTheme ? listContent.auroraeTheme.buttonRatio : 1.0) * height
                height: listContent.iconHeight
                isOnAllDesktops: false
                isMaximized: false
                buttonType: auroraeButton.itemButtonType
                auroraeTheme: listContent.auroraeTheme
                visible: auroraeButton.itemButtonType !== AppletDecoration.Types.Custom
            }

            Rectangle {
                anchors.left: parent.left
                height: auroraeButton.height
                width: 4
                border.width: 1
                color: systemPalette.highlight
                border.color: systemPalette.highlight
                visible: auroraeButton.itemButtonType === AppletDecoration.Types.Custom
                opacity: 0.75
            }

            Behavior on leftMargin {
                NumberAnimation {
                    duration: 50
                    easing.type: Easing.Linear
                }

            }

            Behavior on rightMargin {
                NumberAnimation {
                    duration: 50
                    easing.type: Easing.Linear
                }

            }

        }

    }
    ///END Components

    //! this timer is used in order to not call too many times the recreation
    //! of buttons with no reason.
    Timer {
        id: buttonsRecreator

        interval: 200
        onTriggered: {
            listContent.initializeControlButtonsModel();
        }
    }

    //! this timer is used in order to call the relative coordinates updater at the end
    //! of the buttons moving
    Timer {
        id: coordinatesTimer

        interval: 350
        onTriggered: {
            listContent.coordinatesChanged();
        }
    }

}
