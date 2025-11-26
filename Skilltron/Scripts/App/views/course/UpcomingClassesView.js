Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.courses");

SkilltronUI.view.courses.UpcomingClassesView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        programId: React.PropTypes.number,
        user: React.PropTypes.object.isRequired
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    getInitialState: function () {
        return {
            upcomingLiveClassCollection:[]
        };
    },

    componentDidMount: function () {
        var me = this;
        var getUpcomingLiveClassesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/getUpcomingLiveClasses/{0}"
                .format(this.props.programId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (responseText) {
                var upcomingLiveClassCollection = JSON.parse(responseText);
                me.setState({
                    loadingState: upcomingLiveClassCollection.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    upcomingLiveClassCollection: upcomingLiveClassCollection
                });
            }
        });
        getUpcomingLiveClassesOperation.submitRequest();
    },

    showEmptyData: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"upcoming-classes-view light-background " + this.props.ctrCls}
                                            iconCls="icon-whiteboard"
                                            displayMsg={"No classes have been scheduled!"}/>);
    },

    showFetchingMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"upcoming-classes-view light-background " + this.props.ctrCls}
                                            iconCls="icon-whiteboard"
                                            displayMsg={"Loading your upcoming classes..."}/>);
    },

    showData: function () {
        var toRender = [];
        var now = moment();
        var upcomingLiveClassGroupedCollection = this.state.upcomingLiveClassCollection.groupBy(function(item){
            var scheduleDate = moment(item.scheduleDetails.sessionStartDate).startOf('day');
            var isToday = scheduleDate.isSame(now,'d');
            if(isToday){
                return 0;// today
            }else {
                var isTommorrow = scheduleDate.diff(now,'days');
                if(isTommorrow === 0){
                    return 1; // tomorrow
                }else{
                    return 2; // later
                }
            }
        });
        upcomingLiveClassGroupedCollection.forEach(function(scheduledLiveClassGroup,i){
            var label;
            //group by returns key in string format
            switch (scheduledLiveClassGroup.key) {
                case "0":
                    label = "Today";
                    break;
                case "1":
                    label = "Tomorrow";
                    break;
                case "2":
                    label = "Later";
                    break;
                default:
                    label = "";
            }
            toRender.push(<li className={"day-heading {0}".format(label)} key={label}>{label}</li>);
            scheduledLiveClassGroup.values.forEach(function(scheduledLiveClass,j){
                var scheduleDate = moment(scheduledLiveClass.scheduleDetails.sessionStartDate);
                var ctrCls = "";
                if(j > 0){
                    ctrCls = "invisible";
                }
                var dateValue = (
                    <div className={"session-date " + ctrCls}>
                        <div className="day">
                            {scheduleDate.format("D")}
                        </div>
                        <div className="month text-uppercase">
                            {scheduleDate.format("MMM")}
                        </div>
                    </div>
                );

                toRender.push(
                    <li key={"{0}-{1}".format(scheduledLiveClassGroup.key,j)} className="upcoming-live-class-item">
                        {dateValue}
                        <div className="upcoming-class-details">
                            <div className="class-name">{scheduledLiveClass.courseName}</div>
                            {scheduledLiveClass.classDescription}
                        </div>
                        <div className="session-time">
                            {"{0} - {1}".format(scheduleDate.format("h:mm a"),scheduleDate.add(scheduledLiveClass.scheduleDetails.sessionDuration,"minutes").format("h:mm a"))}
                        </div>
                    </li>
                );
            });
        });
        return(
            <ul className={"upcoming-classes-view {0}".format(this.props.ctrCls)}>{toRender}</ul>
        )
    }

});
