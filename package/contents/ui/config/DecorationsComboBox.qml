/*
 *  SPDX-FileCopyrightText: 2018 Michail Vourlakos <mvourlakos@gmail.com>
 *  SPDX-FileCopyrightText: 2026 Mateus Honorato <mateush.honorato@gmail.com>
 *
 *  This file is part of applet-window-buttons
 *
 *  SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ComboBox {
    id: combobox

    property bool useCurrent: false
    property string selectedPlugin: ""
    property string selectedTheme: ""

    signal decorationSelected(bool isUseCurrent, string plugin, string theme)

    function selectIndex(index) {
        if (index < 0 || index >= combobox.count || !combobox.model)
            return ;

        if (index === 0) {
            combobox.decorationSelected(true, "", "");
            return ;
        }
        const idx = combobox.model.index(index, 0);
        const plugin = combobox.model.data(idx, Qt.UserRole + 4) ?? "";
        const theme = combobox.model.data(idx, Qt.UserRole + 5) ?? "";
        combobox.decorationSelected(false, plugin, theme);
    }

    textRole: "display"
    popup.width: Math.max(combobox.width, popup.implicitWidth)
    popup.height: Math.min(Kirigami.Units.gridUnit * 20, Math.max(popup.implicitHeight, popup.contentHeight))
    popup.onAboutToShow: {
        if (popup.contentItem)
            popup.contentItem.interactive = true;

    }
    onActivated: function(index) {
        selectIndex(index);
    }
    onUseCurrentChanged: {
        if (combobox.useCurrent && combobox.currentIndex !== 0)
            combobox.currentIndex = 0;

    }
    Component.onCompleted: {
        if (combobox.useCurrent) {
            currentIndex = 0;
        } else if (combobox.model) {
            currentIndex = combobox.model.indexOf(combobox.selectedPlugin, combobox.selectedTheme);
        }
    }

    delegate: ItemDelegate {
        id: itemDelegate

        required property int index
        required property var model

        visible: !(parent && parent.contentItem !== undefined)
        width: ListView.view ? ListView.view.width : (parent ? parent.width : implicitWidth)
        text: model.display
        highlighted: combobox.highlightedIndex === index
        onClicked: {
            combobox.currentIndex = index;
            selectIndex(index);
            combobox.popup.close();
        }
    }

}
