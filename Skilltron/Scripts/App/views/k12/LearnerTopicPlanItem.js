Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.LearnerTopicPlanItem = React.createClass({
    propTypes: {
        topicItem: React.PropTypes.object.isRequired,
        topicId: React.PropTypes.number,
        onTopicItemSelection: React.PropTypes.func,
        ctrCls: React.PropTypes.string,
        isLiveNow:React.PropTypes.bool,
        deliveryModel:React.PropTypes.number,
        user: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            topicId: 0,
            onTopicItemSelection: Utils.emptyFn,
            ctrCls: "",
            isLiveNow:false
        };
    },

    render: function () {
        var displayConfig = this.props.topicItem.getDisplayConfig(this.isOnlineEducationUsecase());
        var elementContainerClass = this.props.topicItem.isLiveClass() ? "topic-class " : "";
        var completionDetails = "",toolTipTitleValueForIcon="";

        if (!this.props.topicItem.isLiveClass()) {
            if (this.props.topicItem.isInclassActivity()) {
                toolTipTitleValueForIcon = "In-class Activity";
            } else {
                toolTipTitleValueForIcon = "Home Activity";
            }
        } else {
            if(this.isOnlineEducationUsecase()) {
                toolTipTitleValueForIcon = "Live Class";
            }else{

                toolTipTitleValueForIcon = "Whiteboard";
            }
        }

        if (this.props.topicItem.isLiveClass()) {
            var liveClassObject = this.props.topicItem.topicItemObject;
            if(!this.props.topicItem.isLiveClassLaunched()){
                var scheduleDate = moment(liveClassObject.getScheduleDate()).format("MMM Do, YYYY");
                completionDetails = (
                    <div className="completion-container">
                        <AppIcon iconCls="icon-correct" ctrCls="topic-element-completion-icon"/>
                        <div className="summary-text action">
                            {"Scheduled On {0}".format(scheduleDate)}
                        </div>
                    </div>);
            }else{
                if (liveClassObject.didAttendLiveClass) {
                    var attendedOn = moment(liveClassObject.getAttendedDate()).format("MMM Do, YYYY");
                    completionDetails = (
                        <div className="completion-container">
                            <AppIcon iconCls="icon-correct" ctrCls="topic-element-completion-icon"/>
                            <div className="summary-text action">
                                {"Attended On {0}".format(attendedOn)}
                            </div>
                        </div>);
                } else {
                    var commencedOn = moment(liveClassObject.getClassCommencedDate()).format("MMM Do, YYYY");
                    completionDetails = (
                        <div className="completion-container">
                            <AppIcon iconCls="icon-wrong" ctrCls="topic-element-completion-icon"/>
                            <div className="summary-text secondary-button">
                                {"Missed On {0}".format(commencedOn)}
                            </div>
                        </div>);
                }
            }


        } else {
            if (this.props.topicItem.isCompleted()) {
                var completionDate = moment(this.props.topicItem.getCompletionDate()).format("MMM Do, YYYY");
                completionDetails = (
                    <div className="completion-container">
                        <AppIcon iconCls="icon-correct" ctrCls="topic-element-completion-icon"/>
                        <div className="summary-text">
                            {"Completed on {0}".format(completionDate)}
                        </div>
                    </div>);
            } else {
                var dueDate = this.props.topicItem.getDueDate();
                if (dueDate) {
                    completionDetails = (
                        <SkilltronUI.util.DueDateStatusDisplay ctrCls="module-stats-item"
                                                               dueDate={dueDate}/>
                    );
                }else{
                    completionDetails = (
                        <div className="completion-container no-due-date">
                            <div className="summary-text">
                                No due date applicable
                            </div>
                        </div>);
                }
            }
        }
        if (this.props.isLiveNow){
            completionDetails = (
                <div className="live-class-inprogress-notification">
                    <AppIcon iconCls="icon-class-in-progress"/>
                    <div className="inprogress-text">
                        Live Class in Progress
                    </div>
                </div>);
        }

        return (
            <div className={"topic-element " + elementContainerClass + this.props.ctrCls}
                 onClick={this.triggerSelection}>
                <div className="topic-element-details">
                    <AppIcon iconCls={displayConfig.iconCls} ctrCls="topic-element-home-icon"/>
                    <div className="topic-text">
                        <div className="topic-description">{displayConfig.name}</div>
                        <div className="topic-title text-uppercase">{toolTipTitleValueForIcon}</div>
                    </div>
                </div>
                { /*commented below div for hidding item type*?
                    /*
                    <div data-toggle="tooltip" data-placement="auto-left"
                         title={toolTipTitleValueForIcon}>
                         <AppIcon ctrCls="topic-element-home-icon" iconCls={displayConfig.itemTypeCls}/>
                    </div>
                    */
                }

                <div className="topic-element-completion-details">
                    {completionDetails}
                </div>
            </div>);
    },
    isOnlineEducationUsecase: function(){
        return this.props.deliveryModel === Skilltron.model.Program.DeliveryModels.ONLINE_EDU;
    },
    triggerSelection: function () {
        this.props.onTopicItemSelection(this.props.topicId, this.props.topicItem);

        if(this.props.topicItem.isLiveClass() && this.props.isLiveNow && this.props.user.canAttendLiveClasses()){
            var me = this;
            var confirmParticipantJoin = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/joinClass/{0}"
                    .format(this.props.topicItem.topicItemObject.liveSessionId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    if(me.props.topicItem.isLiveClassLaunched()){
                        me.props.topicItem.topicItemObject.markAsAttended();
                    }
                }
            });
            confirmParticipantJoin.submitRequest();
        }
    }
});
