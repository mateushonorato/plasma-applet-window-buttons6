/*
*  SPDX-FileCopyrightText: 2018 Michail Vourlakos <mvourlakos@gmail.com>
*  SPDX-FileCopyrightText: 2026 Mateus Honorato <mateush.honorato@gmail.com>
*
*  This file is part of applet-window-buttons
*
*  SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQml.Models
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager

Item {
    id: plasmaTasksItem

    property bool filterByScreen: true
    property bool perScreenActive: (typeof plasmoid !== "undefined" && plasmoid) ? plasmoid.configuration.perScreenActive : false
    property rect screenGeometry: (typeof plasmoid !== "undefined" && plasmoid && plasmoid.containment) ? plasmoid.containment.screenGeometry : Qt.rect(0, 0, 0, 0)
    readonly property var ignoredClassesList: {
        const raw = (typeof plasmoid !== "undefined" && plasmoid) ? (plasmoid.configuration.ignoredWindowClasses || "") : "";
        const lines = raw.split(/\r?\n/);
        const list = [];
        for (let i = 0; i < lines.length; ++i) {
            const trimmed = lines[i].trim();
            if (trimmed.length > 0)
                list.push(trimmed);

        }
        return list;
    }
    readonly property bool existsWindowActive: tasksRepeater.count > 0 && ((activeTaskItem && activeTaskItem.isActive) || (perScreenActive && targetTaskItem && !rawActiveTaskItem))
    readonly property bool existsWindowShown: shownTaskItem && tasksRepeater.count > 0
    readonly property bool hasTrackedWindow: tasksRepeater.count > 0
    property bool existsMaximizedWindow: false
    readonly property bool targetWindowIsActive: targetTaskItem && existsWindowShown && targetTaskItem.isActive
    readonly property bool hasActiveTask: rawActiveTaskItem && rawActiveTaskItem.isActive
    readonly property bool focusOutsideTaskModel: hasTrackedWindow && (!hasActiveTask || (rawActiveTaskItem && rawActiveTaskItem.isIgnored)) && !targetTaskItem
    readonly property bool targetObscuredByTrackedWindow: targetTaskItem && existsWindowShown && !targetWindowIsActive && hasActiveTask && rawActiveTaskItem !== targetTaskItem
    readonly property bool activeFloatingWithoutMaximizedTarget: targetTaskItem && existsWindowShown && !existsMaximizedWindow && targetWindowIsActive
    readonly property Item lastActiveTaskItem: targetTaskItem
    property Item rawActiveTaskItem: null
    property Item activeTaskItem: null
    property Item lastMaximizedTaskItem: null
    property Item lastBorderlessTaskItem: null
    property Item shownTaskItem: null
    property Item targetTaskItem: null

    function isAppIgnored(appId, appName) {
        if (!ignoredClassesList || ignoredClassesList.length === 0)
            return false;

        const id = (appId || "");
        const name = (appName || "");
        const idLower = id.toLowerCase();
        const nameLower = name.toLowerCase();
        for (let i = 0; i < ignoredClassesList.length; ++i) {
            const pattern = ignoredClassesList[i];
            if (pattern === "$blank") {
                if (id === "" && name === "")
                    return true;

                continue;
            }
            if (pattern.length >= 2 && pattern.startsWith("/") && pattern.endsWith("/")) {
                const regexStr = pattern.slice(1, -1);
                if (regexStr.length > 0) {
                    try {
                        const regex = new RegExp(regexStr, "i");
                        if (regex.test(id) || regex.test(name))
                            return true;

                    } catch (_e) {
                    }
                }
                continue;
            }
            const patLower = pattern.toLowerCase();
            if (idLower === patLower || nameLower === patLower)
                return true;

            if (idLower === patLower + ".desktop" || (patLower.endsWith(".desktop") && idLower === patLower.slice(0, -8)))
                return true;

        }
        return false;
    }

    function isBetterTask(task, currentBest) {
        if (!currentBest)
            return true;

        if (task.isActive && !currentBest.isActive)
            return true;

        if (!task.isActive && currentBest.isActive)
            return false;

        if (task.isKeepAbove && !currentBest.isKeepAbove)
            return true;

        if (!task.isKeepAbove && currentBest.isKeepAbove)
            return false;

        if (task.stackingOrder !== currentBest.stackingOrder)
            return task.stackingOrder > currentBest.stackingOrder;

        return task.lastActivated > currentBest.lastActivated;
    }

    function bestShownTaskItem() {
        let bestTask = null;
        for (let i = 0; i < tasksRepeater.count; ++i) {
            const task = tasksRepeater.itemAt(i);
            if (!task || task.isMinimized || task.isIgnored)
                continue;

            if (isBetterTask(task, bestTask))
                bestTask = task;

        }
        return bestTask;
    }

    function maximizedTaskItem() {
        let bestTask = null;
        for (let i = 0; i < tasksRepeater.count; ++i) {
            const task = tasksRepeater.itemAt(i);
            if (!task || !task.isMaximized || task.isMinimized || task.isIgnored)
                continue;

            if (isBetterTask(task, bestTask))
                bestTask = task;

        }
        return bestTask;
    }

    function borderlessTaskItem(maximizedOnly) {
        let bestTask = null;
        for (let i = 0; i < tasksRepeater.count; ++i) {
            const task = tasksRepeater.itemAt(i);
            if (!task || !task.hasNoBorder || task.isMinimized || task.isIgnored || (maximizedOnly && !task.isMaximized))
                continue;

            if (isBetterTask(task, bestTask))
                bestTask = task;

        }
        return bestTask;
    }

    function topmostMaximizedTaskItem() {
        let bestTask = null;
        for (let i = 0; i < tasksRepeater.count; ++i) {
            const task = tasksRepeater.itemAt(i);
            if (!task || !task.isMaximized || task.isMinimized)
                continue;

            if (isBetterTask(task, bestTask))
                bestTask = task;

        }
        return bestTask;
    }

    function updateWindowState() {
        shownTaskItem = bestShownTaskItem();
        lastMaximizedTaskItem = maximizedTaskItem();
        lastBorderlessTaskItem = borderlessTaskItem(false);
        existsMaximizedWindow = lastMaximizedTaskItem !== null;
        const topMax = topmostMaximizedTaskItem();
        if (topMax && topMax.isIgnored) {
            targetTaskItem = null;
            return ;
        }
        if (activeTaskItem && activeTaskItem.hasNoBorder && !activeTaskItem.isMinimized) {
            targetTaskItem = activeTaskItem;
            return ;
        }
        const borderlessMaximizedTaskItem = borderlessTaskItem(true);
        if (borderlessMaximizedTaskItem) {
            targetTaskItem = borderlessMaximizedTaskItem;
            return ;
        }
        if (lastBorderlessTaskItem) {
            targetTaskItem = lastBorderlessTaskItem;
            return ;
        }
        if (activeTaskItem && activeTaskItem.isMaximized && !activeTaskItem.isMinimized) {
            targetTaskItem = activeTaskItem;
            return ;
        }
        targetTaskItem = lastMaximizedTaskItem || activeTaskItem || shownTaskItem;
    }

    function activeTask() {
        for (let i = 0; i < tasksRepeater.count; ++i) {
            const task = tasksRepeater.itemAt(i);
            if (task && task.isActive && !task.isIgnored)
                return task;

        }
        return null;
    }

    function rawActiveTask() {
        for (let i = 0; i < tasksRepeater.count; ++i) {
            const task = tasksRepeater.itemAt(i);
            if (task && task.isActive)
                return task;

        }
        return null;
    }

    function actionTargetTaskItem() {
        updateWindowState();
        return targetTaskItem;
    }

    function toggleMaximized() {
        const task = actionTargetTaskItem();
        if (task)
            task.toggleMaximized();

    }

    function toggleMinimized() {
        const task = actionTargetTaskItem();
        if (task)
            task.toggleMinimized();

    }

    function toggleClose() {
        const task = actionTargetTaskItem();
        if (task)
            task.toggleClose();

    }

    function togglePinToAllDesktops() {
        const task = actionTargetTaskItem();
        if (task)
            task.togglePinToAllDesktops();

    }

    function toggleKeepAbove() {
        const task = actionTargetTaskItem();
        if (task)
            task.toggleKeepAbove();

    }

    onIgnoredClassesListChanged: updateWindowState()

    // To get current activity name
    TaskManager.ActivityInfo {
        id: activityInfo
    }

    // To get virtual desktop name
    TaskManager.VirtualDesktopInfo {
        id: virtualDesktopInfo
    }

    TaskManager.TasksModel {
        id: tasksModel

        sortMode: TaskManager.TasksModel.SortVirtualDesktop
        groupMode: TaskManager.TasksModel.GroupDisabled
        screenGeometry: plasmaTasksItem.screenGeometry
        activity: activityInfo.currentActivity
        virtualDesktop: virtualDesktopInfo.currentDesktop
        filterByScreen: plasmaTasksItem.filterByScreen
        filterByVirtualDesktop: true
        filterByActivity: true
    }

    Repeater {
        id: tasksRepeater

        model: DelegateModel {
            model: tasksModel

            delegate: Item {
                id: task

                required property int index
                required property var model

                readonly property string title: model.display ?? ""
                readonly property string appId: model.AppId ? model.AppId : ""
                readonly property string appName: model.AppName ? model.AppName : ""
                readonly property bool isIgnored: plasmaTasksItem.isAppIgnored(appId, appName)
                readonly property bool isMinimized: model.IsMinimized === true
                readonly property bool isMaximized: model.IsMaximized === true
                readonly property bool isActive: model.IsActive === true
                readonly property bool hasNoBorder: model.HasNoBorder === true
                readonly property bool isOnAllDesktops: model.IsOnAllVirtualDesktops === true
                readonly property bool isKeepAbove: model.IsKeepAbove === true
                readonly property bool isClosable: model.IsClosable === true
                readonly property bool isMinimizable: model.IsMinimizable === true
                readonly property bool isMaximizable: model.IsMaximizable === true
                readonly property bool isVirtualDesktopsChangeable: model.IsVirtualDesktopsChangeable === true
                readonly property double lastActivated: {
                    // WaylandTasksModel updates LastActivated internally without emitting
                    // LastActivated in dataChanged roles; re-query when active/stack changes.
                    const deps = [isActive, stackingOrder, model.LastActivated];
                    let la = index >= 0 ? tasksModel.data(modelIndex(), TaskManager.AbstractTasksModel.LastActivated) : deps[2];
                    if (la === undefined || la === null)
                        la = deps[2];

                    if (!la)
                        return 0;

                    if (la instanceof Date)
                        return la.getTime();

                    if (typeof la.getTime === "function")
                        return la.getTime();

                    const n = Number(la);
                    return isNaN(n) ? 0 : n;
                }
                readonly property int stackingOrder: typeof model.StackingOrder === "number" ? model.StackingOrder : -1

                function modelIndex() {
                    return tasksModel.makeModelIndex(index);
                }

                function toggleMaximized() {
                    tasksModel.requestToggleMaximized(modelIndex());
                }

                function toggleMinimized() {
                    tasksModel.requestToggleMinimized(modelIndex());
                }

                function toggleClose() {
                    tasksModel.requestClose(modelIndex());
                }

                function togglePinToAllDesktops() {
                    tasksModel.requestVirtualDesktops(modelIndex(), isOnAllDesktops ? [virtualDesktopInfo.currentDesktop] : []);
                }

                function toggleKeepAbove() {
                    tasksModel.requestToggleKeepAbove(modelIndex());
                }

                onIsActiveChanged: {
                    plasmaTasksItem.rawActiveTaskItem = isActive ? task : plasmaTasksItem.rawActiveTask();
                    plasmaTasksItem.activeTaskItem = (isActive && !isIgnored) ? task : plasmaTasksItem.activeTask();
                    plasmaTasksItem.updateWindowState();
                }
                onIsIgnoredChanged: {
                    if (isActive)
                        plasmaTasksItem.activeTaskItem = !isIgnored ? task : null;

                    plasmaTasksItem.updateWindowState();
                }
                onIsMinimizedChanged: plasmaTasksItem.updateWindowState()
                onIsMaximizedChanged: plasmaTasksItem.updateWindowState()
                onHasNoBorderChanged: plasmaTasksItem.updateWindowState()
                onLastActivatedChanged: plasmaTasksItem.updateWindowState()
                onStackingOrderChanged: plasmaTasksItem.updateWindowState()
                Component.onCompleted: {
                    if (isActive) {
                        plasmaTasksItem.rawActiveTaskItem = task;
                        if (!isIgnored)
                            plasmaTasksItem.activeTaskItem = task;

                    }
                    plasmaTasksItem.updateWindowState();
                }
                Component.onDestruction: {
                    if (plasmaTasksItem.rawActiveTaskItem === task)
                        plasmaTasksItem.rawActiveTaskItem = null;

                    if (plasmaTasksItem.activeTaskItem === task)
                        plasmaTasksItem.activeTaskItem = null;

                    if (plasmaTasksItem.lastMaximizedTaskItem === task)
                        plasmaTasksItem.lastMaximizedTaskItem = null;

                    if (plasmaTasksItem.lastBorderlessTaskItem === task)
                        plasmaTasksItem.lastBorderlessTaskItem = null;

                    if (plasmaTasksItem.shownTaskItem === task)
                        plasmaTasksItem.shownTaskItem = null;

                    if (plasmaTasksItem.targetTaskItem === task)
                        plasmaTasksItem.targetTaskItem = null;

                    Qt.callLater(plasmaTasksItem.updateWindowState);
                }
            }

        }

    }

}
