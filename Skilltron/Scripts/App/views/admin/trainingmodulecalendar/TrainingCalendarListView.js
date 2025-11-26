Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.TrainingCalendarListView = React.createClass({
    propTypes: {
        trainingModuleItems: React.PropTypes.array.isRequired,
        trainingModuleItemClickHandler: React.PropTypes.func,
        ctrCls: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            trainingModuleItemClickHandler: Utils.emptyFn
        };
    },

    render: function () {
        var monthlyGroup = this.props.trainingModuleItems.groupBy(function (trainingModuleItem) {
            var startOfDate = moment(trainingModuleItem.start).startOf('day');
            return moment(startOfDate).startOf('month');
        });

        var calendarGroupElements = [];
        if (this.props.trainingModuleItems.length > 0) {
            calendarGroupElements = monthlyGroup.sort(function (a, b) {
                var firstValue = b.values[0].start.getTime();
                var nextValue = a.values[0].start.getTime();
                if (firstValue < nextValue) {
                    return -1;
                }
                if (firstValue > nextValue) {
                    return 1;
                }
                // names must be equal
                return 0;
            }).map(function (categoryGroup, index) {
                var moduleItems = categoryGroup.values.map(function (trainingModuleItem, itemIndex) {
                    return (
                        <SkilltronUI.view.admin.TrainingModuleCalendarListItem key={"{0}-{1}".format(index,itemIndex)}
                                                                               selectable={this.props.userContext != Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR}
                                                                               trainingModuleItem={trainingModuleItem}
                                                                               clickHandler={this.props.trainingModuleItemClickHandler}/>);
                }, this);

                return (<div className="training-module-list-group" key={index}>
                    <div className="category-name">
                        {moment(categoryGroup.values[0].start).format("MMM YYYY")}
                    </div>

                    {moduleItems}
                </div>);
            }, this);
        }
        return (<div className={"{0} training-module-list".format(this.props.ctrCls)}>
            {calendarGroupElements.length == 0 ? S.getLocaleText("admin.trainingCalendar.listView.emptyMessage") : calendarGroupElements}
        </div>)
    }
});
