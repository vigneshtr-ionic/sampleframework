var FC = Fullcalendar; // a reference to FullCalendar's root namespace
var View = FC.View;      // the class that all views must inherit from
var Grid = FC.Grid;
var Scroller = FC.Scroller;
var customView = View.extend({

    grid: null,
    scroller: null,

    initialize: function () {
        this.grid = new ListViewGrid(this);
        this.scroller = new Scroller({
            overflowX: 'hidden',
            overflowY: 'auto'
        });
    },

    setRange: function (range) {
        View.prototype.setRange.call(this, range); // super

        this.grid.setRange(range); // needs to process range-related options
    },

    renderSkeleton: function () {
        this.el.addClass(
            'fc-list-view ' +
            this.widgetContentClass
        );

        this.scroller.render();
        this.scroller.el.appendTo(this.el);

        this.grid.setElement(this.scroller.scrollEl);
    },

    unrenderSkeleton: function () {
        this.scroller.destroy(); // will remove the Grid too
    },

    setHeight: function (totalHeight, isAuto) {
        this.scroller.setHeight(this.computeScrollerHeight(totalHeight));
    },

    computeScrollerHeight: function (totalHeight) {
        return totalHeight -
            this.subtractInnerElHeight(this.el, this.scroller.el); // everything that's NOT the scroller
    },

    renderEvents: function (events) {
        this.grid.renderEvents(events);
    },

    unrenderEvents: function () {
        this.grid.unrenderEvents();
    },

    isEventResizable: function (event) {
        return false;
    },

    isEventDraggable: function (event) {
        return false;
    },
    subtractInnerElHeight: function (outerEl, innerEl) {
        var both = outerEl.add(innerEl);
        var diff;

        // effin' IE8/9/10/11 sometimes returns 0 for dimensions. this weird hack was the only thing that worked
        both.css({
            position: 'relative', // cause a reflow, which will force fresh dimension recalculation
            left: -1 // ensure reflow in case the el was already relative. negative is less likely to cause new scroll
        });
        diff = outerEl.outerHeight() - innerEl.outerHeight(); // grab the dimensions
        both.css({position: '', left: ''}); // undo hack

        return diff;
    }

});

/*
 Responsible for event rendering and user-interaction.
 Its "el" is the inner-content of the above view's scroller.
 */
var ListViewGrid = Grid.extend({

    segSelector: '.training-module-item', // which elements accept event actions
    hasDayInteractions: false, // no day selection or day clicking

    // slices by day
    spanToSegs: function (span) {
        var view = this.view;
        var dayStart = view.start.clone();
        var dayEnd;
        var seg;
        var segs = [];

        while (dayStart < view.end) {
            dayEnd = dayStart.clone().add(1, 'day');
            seg = this.intersectRanges(span, {
                start: dayStart,
                end: dayEnd
            });
            if (seg) {
                segs.push(seg);
            }
            dayStart = dayEnd;
        }

        return segs;
    },

    // like "4:00am"
    computeEventTimeFormat: function () {
        return this.view.opt('mediumTimeFormat');
    },

    // for events with a url, the whole <tr> should be clickable,
    // but it's impossible to wrap with an <a> tag. simulate this.
    handleSegClick: function (seg, ev) {
        var url;

        Grid.prototype.handleSegClick.apply(this, arguments); // super. might prevent the default action

        // not clicking on or within an <a> with an href
        if (!$(ev.target).closest('a[href]').length) {
            url = seg.event.url;
            if (url && !ev.isDefaultPrevented()) { // jsEvent not cancelled in handler
                window.location.href = url; // simulate link click
            }
        }
    },

    // returns list of foreground segs that were actually rendered
    renderFgSegs: function (segs) {
        segs = this.renderFgSegEls(segs); // might filter away hidden events

        return this.renderSegList(segs);
    },

    // render the event segments in the view. returns the mutated array.
    renderSegList: function (segs) {
        var tableEl = $('<table class="fc-list-table"><tbody/></table>');
        var tbodyEl = tableEl.find('tbody');
        var i, seg;

        var dayDate;
        var dayDates = [];

        var date = this.start.clone();
        while (date.isBefore(this.end)) { // loop each day from start to end
            dayDates.push(date.clone());
            date.add(1, 'days');
        }
        this.sortEventSegs(segs);

        for (i = 0; i < dayDates.length; i++) {
            dayDate = dayDates[i];
            tbodyEl.append(this.renderSegmentHtml(dayDate, segs));
        }

        this.el.empty().append(tableEl);

        return segs; // return the sorted list
    },

    // generates the HTML for the day headers that live amongst the event rows
    renderSegmentHtml: function (dayDate, segs) {
        var view = this.view;
        var mainFormat = view.opt('listDayFormat');
        var altFormat = view.opt('listDayAltFormat');

        var dayRowHtml = ['<tr class="fc-list-heading" data-date="{0}">'.format(dayDate.format('YYYY-MM-DD')),
                                '<td class="{0}">'.format(view.widgetHeaderClass),
                                    (altFormat ?
                                    '<div class="fc-list-heading-alt">{0}</div>'.format(this.htmlEscape(dayDate.format(altFormat))) :
                                        ''),
                                    (mainFormat ?
                                    '<div class="fc-list-heading-main">{0}</div>'.format(this.htmlEscape(dayDate.format(mainFormat))) :
                                        ''),
                                '</td >',
                                '<td class="fc-event-container">',
                                '</td >',
                            '</tr>'
                        ].join('');

        var dayRowEl = $(dayRowHtml);

        for (j = 0; j < segs.length; j++) {
            var cseg = segs[j];
            var startDate = cseg.start.clone().stripTime();
            if (startDate.isSame(dayDate.stripTime())) {
                dayRowEl.find('.fc-event-container').append(cseg.el);
            }
        }
        return dayRowEl;
    },


    fgSegHtml: function(seg) {
        var view = this.view;
        var classes = [ 'fc-list-item' ].concat(this.getSegCustomClasses(seg));
        var bgColor = this.getSegBackgroundColor(seg);
        var event = seg.event;
        var url = event.url;
        var timeHtml;

        if (!seg.start.hasTime()) {
            if (this.displayEventTime) {
                timeHtml = view.getAllDayHtml();
            }
        }
        else {
            timeHtml = this.htmlEscape(this.getEventTimeText(event)); // might return empty
        }

        if (url) {
            classes.push('fc-has-url');
        }

        return '<tr class="' + classes.join(' ') + '">' +
            (timeHtml ?
            '<td class="fc-list-item-time ' + view.widgetContentClass + '">' +
            timeHtml +
            '</td>' :
                '') +
            '<td class="fc-list-item-marker ' + view.widgetContentClass + '">' +
            '<span class="fc-event-dot"' +
            (bgColor ?
            ' style="background-color:' + bgColor + '"' :
                '') +
            '></span>' +
            '</td>' +
            '<td class="fc-list-item-title ' + view.widgetContentClass + '">' +
            '<a' + (url ? ' href="' + this.htmlEscape(url) + '"' : '') + '>' +
            this.htmlEscape(seg.event.title) +
            '</a>' +
            '</td>' +
            '</tr>';
    },
    intersectRanges: function (subjectRange, constraintRange) {
        var subjectStart = subjectRange.start;
        var subjectEnd = subjectRange.end;
        var constraintStart = constraintRange.start;
        var constraintEnd = constraintRange.end;
        var segStart, segEnd;
        var isStart, isEnd;

        if (subjectEnd > constraintStart && subjectStart < constraintEnd) { // in bounds at all?

            if (subjectStart >= constraintStart) {
                segStart = subjectStart.clone();
                isStart = true;
            }
            else {
                segStart = constraintStart.clone();
                isStart = false;
            }

            if (subjectEnd <= constraintEnd) {
                segEnd = subjectEnd.clone();
                isEnd = true;
            }
            else {
                segEnd = constraintEnd.clone();
                isEnd = false;
            }

            return {
                start: segStart,
                end: segEnd,
                isStart: isStart,
                isEnd: isEnd
            };
        }
    },
    htmlEscape: function (s) {
        return (s + '').replace(/&/g, '&amp;')
            .replace(/</g, '&lt;')
            .replace(/>/g, '&gt;')
            .replace(/'/g, '&#039;')
            .replace(/"/g, '&quot;')
            .replace(/\n/g, '<br />');
    }

});
var CustomWeek = {
    type: 'custom',
    duration: { weeks: 1 },
    defaults: {
        listDayFormat: 'ddd', // day-of-week is more important
        listDayAltFormat: 'MMM DD'
    }
};
window.Fullcalendar.views.custom = customView; // register our class with the view system
window.Fullcalendar.views.customweek = CustomWeek;
//return customView;
