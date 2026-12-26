import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Astro.js" as Astro
import "Model.js" as Model
import "Observances.js" as Observances

// Native clock popout, restyled only with Omarchy's own palette and metrics.
Panel {
    id: root
    moduleName: "lun.patro"
    ipcTarget: "lun.patro"
    manageIpc: false

    Commons.Translations {
        id: strings
        directory: Qt.resolvedUrl("i18n")
    }

    PatroTheme {
        id: theme
    }

    property var anchorItem: null
    property var hostWidget: null
    readonly property var barIdentity: hostWidget || root
    property date today: new Date()
    property string activeMode: String(setting("calendarMode", "bs")).toLowerCase() === "ad" ? "ad" : "bs"
    readonly property bool bsMode: activeMode === "bs"
    // BS is written in Nepali throughout this view. AD deliberately retains
    // Arabic numerals, as it is the Gregorian/English alternative.
    readonly property bool nepaliDigits: bsMode
    readonly property var todayBs: Model.bsDateFor(today)
    readonly property string todayKey: bsMode && todayBs ? Model.bsKey(todayBs.year, todayBs.month, todayBs.day) : Model.keyForDate(today)
    readonly property color contentForeground: theme.foreground
    readonly property string contentFontFamily: bar ? bar.fontFamily : Style.font.family
    // Omarchy's monospace fonts have no Devanagari, which leaves the Nepali view
    // to an arbitrary fallback. Name a proper face for it.
    readonly property string calendarFontFamily: bsMode ? "Noto Sans Devanagari" : contentFontFamily
    // Devanagari digits sit smaller in their em than Latin ones.
    readonly property int dayFontSize: bsMode ? Style.font.heading : Style.font.title
    // Spacing would break the headline that joins Devanagari letters.
    readonly property real labelSpacing: bsMode ? 0 : 1
    readonly property int weekStart: bsMode ? 0 : Model.normalizedWeekStart(setting("weekStartDay", null), Qt.locale(Commons.I18n.formatLocale).firstDayOfWeek)
    readonly property var weekdays: bsMode ? [0, 1, 2, 3, 4, 5, 6] : Model.weekdayOrder(weekStart)
    readonly property var adLocale: Qt.locale("en_US")
    readonly property var bsWeekdayNames: ["आइतबार", "सोमबार", "मंगलबार", "बुधबार", "बिहीबार", "शुक्रबार", "शनिबार"]

    // A wheel notch steps one month; a touchpad's smaller deltas add up to one.
    property real wheelAccumulator: 0
    property int viewYear: today.getFullYear()
    property int viewMonth: today.getMonth()
    property int selectedBsDay: todayBs ? todayBs.day : 1
    property int hoveredBsDay: 0
    property bool selectedBsDayPinned: false
    property int selectedAdDay: today.getDate()
    property int hoveredAdDay: 0
    property bool selectedAdDayPinned: false
    readonly property bool viewingCurrentMonth: bsMode && todayBs ? viewYear === todayBs.year && viewMonth === todayBs.month : viewYear === today.getFullYear() && viewMonth === today.getMonth()
    readonly property var weeks: bsMode ? Model.bsMonthGrid(viewYear, viewMonth, todayKey) : Model.monthGrid(viewYear, viewMonth, weekStart, todayKey)
    readonly property var holidayMarks: buildHolidayMarks()
    readonly property int summaryBsDay: hoveredBsDay > 0 ? hoveredBsDay : (selectedBsDayPinned ? selectedBsDay : 0)
    readonly property var summaryBsAd: bsMode && summaryBsDay > 0 ? Model.bsToAd(viewYear, viewMonth, summaryBsDay) : null
    readonly property var summaryObservances: summaryBsDay > 0 ? holidayMarks[Model.bsKey(viewYear, viewMonth, summaryBsDay)] || [] : []
    readonly property bool summarySaturday: summaryBsAd ? summaryBsAd.getUTCDay() === 6 : false
    readonly property bool summaryPublicHoliday: summarySaturday || Observances.isHoliday(summaryObservances)
    readonly property string summaryObservanceText: summaryBsDayText()
    readonly property int summaryAdDay: hoveredAdDay > 0 ? hoveredAdDay : (selectedAdDayPinned ? selectedAdDay : 0)
    readonly property var summaryAdDate: !bsMode && summaryAdDay > 0 ? new Date(viewYear, viewMonth, summaryAdDay, 12) : null
    readonly property var summaryAdObservances: summaryAdDay > 0 ? holidayMarks[Model.dateKey(viewYear, viewMonth, summaryAdDay)] || [] : []
    readonly property bool summaryAdSaturday: summaryAdDate ? summaryAdDate.getDay() === 6 : false
    readonly property bool summaryAdPublicHoliday: summaryAdSaturday || Observances.isHoliday(summaryAdObservances)
    readonly property string summaryAdObservanceText: summaryAdDayText()

    // Pinned to today, not to the month being browsed.
    readonly property real yearDone: bsMode && todayBs ? Model.bsYearProgress(todayBs.year, todayBs.month, todayBs.day) : Model.yearProgress(today.getFullYear(), today.getMonth(), today.getDate())
    // The same settings as omarchy.clock: a Gregorian birth year and a life
    // expectancy. Without a birth year the life rail stays hidden.
    readonly property int birthYear: Model.parseBirthYear(setting("birthYear", 0), today.getFullYear())
    readonly property int lifeExpectancy: Model.parseLifeExpectancy(setting("lifeExpectancy", 0))
    readonly property int age: Model.ageFromBirthYear(birthYear, today.getFullYear())
    property bool editingLife: false

    readonly property int cellWidth: Style.space(56)
    readonly property int cellHeight: Style.space(34)
    readonly property int cellSpacing: Style.space(2)
    readonly property int weekColumnWidth: Style.space(32)
    readonly property int weekGutterWidth: Style.space(10)
    readonly property int gridWidth: weekColumnWidth + weekGutterWidth + cellSpacing + 7 * cellWidth + 6 * cellSpacing
    property bool _opened: false
    property bool opened: _opened

    function buildHolidayMarks() {
        var marks = {};
        for (var w = 0; w < root.weeks.length; w++) {
            for (var d = 0; d < root.weeks[w].days.length; d++) {
                var cell = root.weeks[w].days[d];
                if (!cell.inMonth)
                    continue;
                var gregorian, bikram;
                if (root.bsMode) {
                    var ad = Model.bsToAd(cell.year, cell.month, cell.day);
                    if (!ad)
                        continue;
                    gregorian = { year: ad.getUTCFullYear(), month: ad.getUTCMonth() + 1, day: ad.getUTCDate() };
                    bikram = { year: cell.year, month: cell.month + 1, day: cell.day };
                } else {
                    gregorian = { year: cell.year, month: cell.month + 1, day: cell.day };
                    var bs = Model.bsDateFor(new Date(cell.year, cell.month, cell.day, 12));
                    bikram = bs ? { year: bs.year, month: bs.month + 1, day: bs.day } : null;
                }
                var tithi = Astro.tithiForDate(gregorian.year, gregorian.month, gregorian.day);
                var entries = Observances.forDate(bikram, gregorian, tithi);
                if (entries.length)
                    marks[cell.key] = entries;
            }
        }
        return marks;
    }

    function summaryBsDayText() {
        if (!root.summaryBsAd)
            return "";
        var labels = [];
        if (root.summarySaturday)
            labels.push("शनिबार (साप्ताहिक बिदा)");
        var summary = Observances.summary(root.summaryObservances, "Nepali");
        if (summary)
            labels.push(summary);
        return labels.join(" · ");
    }

    function summaryAdDayText() {
        if (!root.summaryAdDate)
            return "";
        var labels = [];
        if (root.summaryAdSaturday)
            labels.push("Weekly holiday");
        var summary = Observances.summary(root.summaryAdObservances, "English");
        if (summary)
            labels.push(summary);
        return labels.join(" · ");
    }

    function holidayMarkColor(entries, weekday) {
        if (weekday === 6 || Observances.isHoliday(entries))
            return theme.urgent;
        for (var i = 0; i < entries.length; i++)
            if (entries[i].kind === Observances.OBSERVANCE)
                return theme.accent;
        return theme.dim;
    }

    function persistSettings(values) {
        var entry = {
            id: root.moduleName
        };
        for (var existing in root.settings)
            if (existing !== "id")
                entry[existing] = root.settings[existing];
        for (var key in values)
            entry[key] = values[key];
        root.settings = entry;
        if (root.hostWidget && "settings" in root.hostWidget)
            root.hostWidget.settings = entry;
        if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
            root.bar.shell.updateEntryInline(root.moduleName, entry);
    }

    function setMode(mode) {
        var next = mode === "ad" ? "ad" : "bs";
        if (next === root.activeMode)
            return;
        root.activeMode = next;
        root.hoveredBsDay = 0;
        root.hoveredAdDay = 0;
        root.selectedBsDayPinned = false;
        root.selectedAdDayPinned = false;
        root.persistSettings({
            calendarMode: next
        });
        root.goToToday();
        gridColumn.opacity = 0.35;
    }

    function goToToday() {
        root.hoveredBsDay = 0;
        root.hoveredAdDay = 0;
        root.selectedBsDayPinned = false;
        root.selectedAdDayPinned = false;
        if (root.bsMode && root.todayBs) {
            root.viewYear = root.todayBs.year;
            root.viewMonth = root.todayBs.month;
            root.selectedBsDay = root.todayBs.day;
        } else {
            root.viewYear = root.today.getFullYear();
            root.viewMonth = root.today.getMonth();
            root.selectedAdDay = root.today.getDate();
        }
    }

    function moveMonth(delta) {
        root.hoveredBsDay = 0;
        root.hoveredAdDay = 0;
        root.selectedBsDayPinned = false;
        root.selectedAdDayPinned = false;
        if (root.bsMode) {
            var nextBs = Model.stepBsMonth(viewYear, viewMonth, delta);
            if (nextBs) {
                viewYear = nextBs.year;
                viewMonth = nextBs.month;
                selectedBsDay = Math.min(selectedBsDay, Model.bsDaysInMonth(nextBs.year, nextBs.month));
            }
        } else {
            var nextAd = Model.stepMonth(viewYear, viewMonth, delta);
            viewYear = nextAd.year;
            viewMonth = nextAd.month;
        }
    }

    // BS weeks always start on Sunday, so this only applies to the AD calendar.
    function toggleWeekStart() {
        if (root.bsMode)
            return;
        root.persistSettings({
            weekStartDay: Model.weekStartSettingName(Model.toggledWeekStart(root.weekStart))
        });
    }

    function startEditingLife() {
        root.editingLife = true;
        bornField.text = root.birthYear > 0 ? String(root.birthYear) : "";
        expectancyField.text = String(root.lifeExpectancy);
        Qt.callLater(function () {
            bornField.selectAll();
            bornField.forceActiveFocus();
        });
    }

    function stopEditingLife() {
        if (!root.editingLife)
            return;
        root.editingLife = false;
        keyCatcher.forceActiveFocus();
    }

    // An empty birth year puts the life rail away again.
    function commitLife() {
        var born = Model.parseBirthYear(bornField.text, root.today.getFullYear());
        var span = Model.parseLifeExpectancy(expectancyField.text);
        if (born !== root.birthYear || span !== root.lifeExpectancy)
            root.persistSettings({
                birthYear: born,
                lifeExpectancy: span
            });
        root.stopEditingLife();
    }

    // Tab hops to the other field, Enter saves the pair, Escape drops it.
    function handleLifeKey(event, other) {
        if (event.key === Qt.Key_Escape)
            root.stopEditingLife();
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            root.commitLife();
        else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            other.selectAll();
            other.forceActiveFocus();
        } else
            return;
        event.accepted = true;
    }

    function percentText(fraction) {
        return root.dayText(Math.round(fraction * 100)) + "%";
    }

    function weekdayLabel(day) {
        return root.bsMode ? root.bsWeekdayNames[day] : String(root.adLocale.dayName(day, Locale.ShortFormat)).toUpperCase();
    }

    function dayText(day) {
        return root.nepaliDigits && root.bsMode ? Model.toDevanagari(day) : String(day);
    }

    function todayText() {
        if (root.bsMode && root.todayBs) {
            return root.dayText(root.todayBs.day) + " " + Model.NEPALI_MONTHS_NP[root.todayBs.month] + " " + (root.nepaliDigits ? Model.toDevanagari(root.todayBs.year) : root.todayBs.year);
        }
        return Qt.formatDate(root.today, "MMMM d, yyyy");
    }

    function monthText() {
        if (root.bsMode) {
            return Model.NEPALI_MONTHS_NP[viewMonth] + " " + (root.nepaliDigits ? Model.toDevanagari(viewYear) : viewYear);
        }
        return root.adLocale.monthName(viewMonth, Locale.ShortFormat);
    }

    function open() {
        refresh();
        _opened = true;
        popup.open = true;
        root.controller.show();
        Qt.callLater(function () {
            if (_opened)
                setCenterHoverRevealSuppressed(true);
        });
    }

    // KeyboardPanel dismisses through its owner. Keep that path pointed at
    // the panel controller itself so an outside click cannot get lost in the
    // bar-widget wrapper.
    function dismissPopup() {
        stopEditingLife();
        _opened = false;
        popup.open = false;
        setCenterHoverRevealSuppressed(false);
        root.controller.hide();
    }

    function close() {
        _opened = false;
        popup.open = false;
        root.dismissPopup();
    }

    function toggle() {
        if (opened)
            close();
        else
            open();
    }

    function refresh() {
        today = new Date();
        goToToday();
    }

    function resync() {
        clock.resync();
    }

    function switchPanel(direction) {
        return bar && typeof bar.switchPanelFrom === "function" ? bar.switchPanelFrom(barIdentity, direction) : false;
    }

    function setCenterHoverRevealSuppressed(value) {
        if (bar && "centerHoverRevealSuppressed" in bar)
            bar.centerHoverRevealSuppressed = value;
    }

    Component.onCompleted: goToToday()

    WallClock {
        id: clock
        onDateChanged: {
            // Only a new day matters here. Going back to today on every tick
            // would drop the hovered or selected day once a minute.
            if (Model.keyForDate(clock.date) === Model.keyForDate(root.today))
                return;
            var followed = root.viewingCurrentMonth;
            root.today = clock.date;
            if (followed && !root.selectedBsDayPinned && !root.selectedAdDayPinned)
                root.goToToday();
        }
    }

    KeyboardPanel {
        id: popup
        anchorItem: root.anchorItem
        owner: root.barIdentity
        bar: root.bar
        open: false   // We control open state via our _opened property and open()/close() functions
        centerOnBar: true
        focusTarget: keyCatcher
        contentWidth: popup.fittedContentWidth(Style.space(560))
        contentHeight: popup.fittedContentHeight(calendarColumn.implicitHeight)

        PanelKeyCatcher {
            id: keyCatcher
            anchors.fill: parent
            blocked: root.editingLife
            onMoveRequested: function (dx, dy) {
                if (dx !== 0)
                    root.moveMonth(dx);
                if (dy !== 0)
                    root.moveMonth(dy * 12);
            }
            onActivateRequested: root.goToToday()
            onCloseRequested: root.dismissPopup()
            onTabRequested: function (direction) {
                root.switchPanel(direction);
            }
            onTextKey: function (t) {
                if (t === "[")
                    root.moveMonth(-1);
                else if (t === "]")
                    root.moveMonth(1);
                else if (t === "{")
                    root.moveMonth(-12);
                else if (t === "}")
                    root.moveMonth(12);
                else if (t === "w" || t === "W")
                    root.toggleWeekStart();
                else if (t === "t" || t === "T")
                    root.goToToday();
                else if (t === "b" || t === "B")
                    root.setMode("bs");
                else if (t === "a" || t === "A")
                    root.setMode("ad");
            }

            Flickable {
                id: calendarScroll
                anchors.fill: parent
                contentWidth: calendarColumn.width
                contentHeight: calendarColumn.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height || contentWidth > width

                Column {
                    id: calendarColumn
                    // The viewport is narrower than the card by its padding, so follow
                    // it to stay centered, but scroll rather than clip the grid. Never
                    // bind this to contentWidth, which would loop.
                    width: Math.max(calendarScroll.width, root.gridWidth)
                    spacing: Style.space(10)

                    Item {
                        width: parent.width
                        height: Style.space(72)

                        Column {
                            anchors.centerIn: parent
                            spacing: Style.space(4)

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                textFormat: Text.PlainText
                                text: root.todayText()
                                color: root.contentForeground
                                font.family: root.calendarFontFamily
                                font.pixelSize: 34
                                font.bold: true
                            }

                            // The calendar's name, and beside it the holiday of
                            // the hovered or selected day.
                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter

                                Text {
                                    id: calendarName
                                    textFormat: Text.PlainText
                                    text: root.bsMode ? strings.t("mode.headerBs") : strings.t("mode.headerAd")
                                    color: theme.dim
                                    font.family: root.calendarFontFamily
                                    font.pixelSize: Style.font.subtitle
                                    font.letterSpacing: root.labelSpacing
                                }

                                Text {
                                    readonly property string holiday: root.bsMode ? root.summaryObservanceText : root.summaryAdObservanceText
                                    width: Math.min(implicitWidth, root.gridWidth - calendarName.width)
                                    visible: holiday !== ""
                                    textFormat: Text.PlainText
                                    text: " - " + holiday
                                    color: (root.bsMode ? root.summaryPublicHoliday : root.summaryAdPublicHoliday) ? theme.urgent : theme.accent
                                    font.family: root.calendarFontFamily
                                    font.pixelSize: Style.font.subtitle
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: modeControl
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Style.space(132)
                        height: Style.space(28)
                        radius: Style.cornerRadius > 0 ? height / 2 : 0
                        color: Qt.alpha(theme.accent, 0.12)
                        border.width: Style.spacing.hairline
                        border.color: Qt.alpha(theme.accent, 0.4)

                        Rectangle {
                            width: parent.width / 2
                            height: parent.height - Style.spacing.hairline * 2
                            y: Style.spacing.hairline
                            x: root.bsMode ? Style.spacing.hairline : parent.width / 2 - Style.spacing.hairline
                            radius: parent.radius
                            color: theme.accent
                            Behavior on x {
                                NumberAnimation {
                                    duration: Style.duration(160)
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }

                        Row {
                            anchors.fill: parent

                            Repeater {
                                model: ["BS", "AD"]

                                Item {
                                    required property string modelData
                                    width: modeControl.width / 2
                                    height: modeControl.height

                                    Text {
                                        anchors.centerIn: parent
                                        textFormat: Text.PlainText
                                        text: strings.t("mode." + parent.modelData.toLowerCase())
                                        color: (parent.modelData === "BS") === root.bsMode ? theme.textOn(theme.accent) : theme.dim
                                        font.family: root.contentFontFamily
                                        font.pixelSize: Style.font.caption
                                        font.bold: true
                                        font.letterSpacing: 1
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.setMode(parent.modelData.toLowerCase())
                                    }
                                }
                            }
                        }
                    }

                    Item {
                        width: parent.width
                        height: gridColumn.height

                        WheelHandler {
                            onWheel: function (event) {
                                var wheel = Util.wheelSteps(root.wheelAccumulator, event.angleDelta.y);
                                root.wheelAccumulator = wheel.remainder;
                                if (wheel.steps !== 0)
                                    root.moveMonth(-wheel.steps);
                            }
                        }

                        Column {
                            id: gridColumn
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: Style.space(3)
                            opacity: 1
                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Style.duration(180)
                                    easing.type: Easing.OutCubic
                                }
                            }
                            onOpacityChanged: if (opacity < 1)
                                Qt.callLater(function () {
                                    opacity = 1;
                                })

                            Row {
                                spacing: root.cellSpacing

                                Text {
                                    width: root.weekColumnWidth
                                    height: Style.space(16)
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    text: "W"
                                    color: theme.faint
                                    font.family: root.contentFontFamily
                                    font.pixelSize: Style.font.caption
                                    font.bold: true
                                }

                                Item {
                                    width: root.weekGutterWidth
                                    height: Style.space(16)
                                }

                                Repeater {
                                    model: root.weekdays

                                    Text {
                                        required property var modelData
                                        width: root.cellWidth
                                        height: Style.space(16)
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        textFormat: Text.PlainText
                                        text: root.weekdayLabel(modelData)
                                        color: root.bsMode && modelData === 6 ? theme.urgent : theme.dim
                                        font.family: root.calendarFontFamily
                                        font.pixelSize: Style.font.bodySmall
                                        font.bold: true
                                        font.letterSpacing: root.labelSpacing
                                    }
                                }
                            }

                            Repeater {
                                model: root.weeks

                                Row {
                                    required property var modelData
                                    spacing: root.cellSpacing

                                    Text {
                                        width: root.weekColumnWidth
                                        height: root.cellHeight
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        textFormat: Text.PlainText
                                        text: root.dayText(modelData.week)
                                        color: theme.faint
                                        font.family: root.calendarFontFamily
                                        font.pixelSize: Style.font.caption
                                    }

                                    Item {
                                        width: root.weekGutterWidth
                                        height: root.cellHeight
                                    }

                                    Repeater {
                                        model: modelData.days

                                        Rectangle {
                                            required property var modelData
                                            readonly property var observances: root.holidayMarks[modelData.key] || []
                                            readonly property bool weeklyHoliday: modelData.weekday === 6
                                            readonly property bool publicHoliday: weeklyHoliday || Observances.isHoliday(observances)
                                            readonly property color markColor: root.holidayMarkColor(observances, modelData.weekday)
                                            width: root.cellWidth
                                            height: root.cellHeight
                                            radius: Style.cornerRadius
                                            color: "transparent"
                                            border.width: modelData.today || (root.bsMode && modelData.inMonth && modelData.day === root.selectedBsDay) || (!root.bsMode && root.selectedAdDayPinned && modelData.inMonth && modelData.day === root.selectedAdDay) ? Style.spacing.hairline : 0
                                            border.color: Style.normalBorderFor(root.contentForeground, theme.accent)

                                            TapHandler {
                                                enabled: parent.modelData.inMonth
                                                onTapped: {
                                                    if (root.bsMode) {
                                                        root.selectedBsDay = parent.modelData.day;
                                                        root.selectedBsDayPinned = true;
                                                    } else {
                                                        root.selectedAdDay = parent.modelData.day;
                                                        root.selectedAdDayPinned = true;
                                                    }
                                                }
                                            }

                                            HoverHandler {
                                                enabled: parent.modelData.inMonth
                                                onHoveredChanged: {
                                                    if (root.bsMode) {
                                                        if (hovered)
                                                            root.hoveredBsDay = parent.modelData.day;
                                                        else if (root.hoveredBsDay === parent.modelData.day)
                                                            root.hoveredBsDay = 0;
                                                    } else {
                                                        if (hovered)
                                                            root.hoveredAdDay = parent.modelData.day;
                                                        else if (root.hoveredAdDay === parent.modelData.day)
                                                            root.hoveredAdDay = 0;
                                                    }
                                                }
                                            }

                                            Text {
                                                anchors.centerIn: parent
                                                textFormat: Text.PlainText
                                                text: root.dayText(modelData.day)
                                                color: parent.publicHoliday ? theme.urgent : modelData.inMonth ? (modelData.weekend ? theme.dim : root.contentForeground) : theme.faint
                                                font.family: root.calendarFontFamily
                                                font.pixelSize: root.dayFontSize
                                                font.bold: modelData.today || (root.bsMode && modelData.inMonth && modelData.day === root.selectedBsDay) || (!root.bsMode && root.selectedAdDayPinned && modelData.inMonth && modelData.day === root.selectedAdDay) || parent.publicHoliday
                                            }

                                            Rectangle {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                anchors.bottom: parent.bottom
                                                anchors.bottomMargin: Style.space(3)
                                                width: Style.space(3)
                                                height: width
                                                radius: width / 2
                                                color: parent.markColor
                                                visible: modelData.inMonth && parent.observances.length > 0
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ---- Year progress, and a lifetime below it once a birth
                    //      year is set. Double-clicking either one edits it.
                    Column {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: root.gridWidth
                        spacing: Style.space(6)

                        ProgressRail {
                            id: yearRail
                            width: parent.width
                            visible: !root.editingLife
                            label: root.dayText(root.bsMode && root.todayBs ? root.todayBs.year : root.today.getFullYear())
                            valueText: root.percentText(root.yearDone)
                            progress: root.yearDone
                            labelColor: theme.dim
                            valueColor: theme.foreground
                            barColor: theme.accent
                            fontFamily: root.calendarFontFamily
                            onDoubleClicked: root.startEditingLife()

                            PanelToolTip {
                                visible: yearRail.hovered && root.birthYear === 0
                                text: strings.t("tooltip.setLife")
                                fontFamily: root.contentFontFamily
                            }
                        }

                        ProgressRail {
                            width: parent.width
                            visible: !root.editingLife && root.birthYear > 0
                            label: root.bsMode ? strings.t("life.labelBs") : strings.t("life.label")
                            valueText: root.percentText(progress)
                            progress: Model.lifeProgress(root.age, root.lifeExpectancy)
                            labelColor: theme.dim
                            valueColor: theme.foreground
                            barColor: theme.accent
                            fontFamily: root.calendarFontFamily
                            onDoubleClicked: root.startEditingLife()
                        }

                        Row {
                            visible: root.editingLife
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: Style.space(10)

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                textFormat: Text.PlainText
                                text: strings.t("life.born")
                                color: theme.dim
                                font.family: root.contentFontFamily
                                font.pixelSize: Style.font.bodySmall
                            }

                            TextField {
                                id: bornField
                                width: Style.space(70)
                                anchors.verticalCenter: parent.verticalCenter
                                placeholderText: strings.t("life.year")
                                foreground: root.contentForeground
                                font.family: root.contentFontFamily
                                inputMethodHints: Qt.ImhDigitsOnly
                                Keys.onPressed: function (event) {
                                    root.handleLifeKey(event, expectancyField);
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                textFormat: Text.PlainText
                                text: strings.t("life.liveTo")
                                color: theme.dim
                                font.family: root.contentFontFamily
                                font.pixelSize: Style.font.bodySmall
                            }

                            TextField {
                                id: expectancyField
                                width: Style.space(60)
                                anchors.verticalCenter: parent.verticalCenter
                                placeholderText: "90"
                                foreground: root.contentForeground
                                font.family: root.contentFontFamily
                                inputMethodHints: Qt.ImhDigitsOnly
                                Keys.onPressed: function (event) {
                                    root.handleLifeKey(event, bornField);
                                }
                            }
                        }
                    }

                    Item {
                        width: parent.width
                        height: monthNav.height

                        Item {
                            id: monthNav
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: root.gridWidth
                            height: monthLabel.implicitHeight + Style.space(10)

                            Text {
                                id: monthLabel
                                anchors.centerIn: parent
                                width: Style.space(190)
                                horizontalAlignment: Text.AlignHCenter
                                textFormat: Text.PlainText
                                text: root.monthText()
                                color: theme.dim
                                font.family: root.calendarFontFamily
                                font.pixelSize: Style.font.title
                                font.letterSpacing: root.labelSpacing
                            }

                            PanelActionButton {
                                anchors.left: parent.left
                                anchors.leftMargin: -Style.space(8)
                                anchors.verticalCenter: parent.verticalCenter
                                iconText: "󰅁"
                                tooltipText: strings.t("tooltip.previousMonth")
                                foreground: root.contentForeground
                                fontFamily: root.contentFontFamily
                                onClicked: root.moveMonth(-1)
                            }

                            PanelActionButton {
                                anchors.right: parent.right
                                anchors.rightMargin: -Style.space(8)
                                anchors.verticalCenter: parent.verticalCenter
                                iconText: "󰅂"
                                tooltipText: strings.t("tooltip.nextMonth")
                                foreground: root.contentForeground
                                fontFamily: root.contentFontFamily
                                onClicked: root.moveMonth(1)
                            }
                        }
                    }
                }
            }
        }
    }
}
