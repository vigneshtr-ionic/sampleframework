Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail.corp");

SkilltronUI.view.skilldetail.corp.SelfPacedActivityComboSelection = React.createClass({
    propTypes: {
        user: React.PropTypes.object, 
        activities: React.PropTypes.array,
        onSelection: React.PropTypes.func,
        onClose: React.PropTypes.func,
        isDraggable: React.PropTypes.bool,
        activitiesForLiveClass: React.PropTypes.bool,
        toAllowImportActivities: React.PropTypes.bool,
        onImport: React.PropTypes.func
    },
    getDefaultProps: function () {
        return {
            activities: [],
            onSelection: Utils.emptyFn,
            onClose: Utils.emptyFn,
            isDraggable: true,
            activitiesForLiveClass: false,
            toAllowImportActivities: false,
            onImport: Utils.emptyFn
        }
    },
    getInitialState: function () {
        return {
            activeActivity: null,
            selectedActivities: []
        }
    },
    render: function () {
        var containerCls = (this.props.isDraggable) ? "" : "single-selection";
        var headingText = (this.props.isDraggable) ? S.getLocaleText("moduleDetailedView.activitySelection.dragandDropTocreateCombo").format(S.getLocaleText("common.activities"))
            : S.getLocaleText("moduleDetailedView.activitySelection.selectAnyActivity").format(S.getLocaleText("common.activity"));

        var corporateImport = "";
        if (this.props.toAllowImportActivities) {
            corporateImport =
                <AppButton buttonLabel="skillDetailedView.creation.importActivitiesBtnLabel"
                           buttonCls="add-activity-btn"
                           clickHandler={this.props.onImport}/>
        }
        return (
            <div className={"combo-activity-selection-container " + containerCls}>
                <div className="content-title-section">
                    <div className="content-title">
                        {headingText}
                    </div>
                    <AppButton buttonIconCls="corp-cross-icon-36"
                               buttonIconCtrCls="close-icon"
                               isNewIcon={true}
                               clickHandler={this.props.onClose}/>
                </div>
                <div className="content-container">
                    <Scrollbars>
                        <div className="cards-listing-and-droppable-container">
                            {this.renderCardsListing()}
                            {this.renderDroppableContainer()}
                        </div>
                    </Scrollbars>
                </div>
                <div className="buttons-container">
                    {(this.props.isDraggable) &&
                    <AppButton ctrCls="clear-btn" buttonLabel={S.getLocaleText("common.clear")}
                               buttonCls={"secondary-button"}
                               clickHandler={this.clearSelectedActivities}/>}
                    <AppButton ctrCls="next-btn" buttonLabel={S.getLocaleText("common.nextButton")}
                               disabled={this.state.selectedActivities.length === 0}
                               clickHandler={this.confirmSelection}/>
                    {corporateImport}
                </div>
            </div>
        )
    },

    confirmSelection: function () {
        this.props.onSelection(this.state.selectedActivities.map(function (activity) {
            return new Skilltron.model.Activity({
                name: activity.title,
                activityType: activity.activityType,
                isConsumed: false,
                contentLanguage: this.props.user.getDefaultLanguage()
            });
        }, this));
    },

    clearSelectedActivities: function () {
        this.setState({
            selectedActivities: []
        });
    },
    renderCardsListing: function () {
        var activities = this.props.activities;
        var liveActivities = [Skilltron.model.Activity.ActivityTypes.WEBLINK, Skilltron.model.Activity.ActivityTypes.QUIZ, Skilltron.model.Activity.ActivityTypes.INTERACTIVE, Skilltron.model.Activity.ActivityTypes.ASSIGNMENT, Skilltron.model.Activity.ActivityTypes.FLASHCARD];
        if (this.props.activitiesForLiveClass) {
            activities = activities.filter(function (activity) {
                return liveActivities.contains(activity.activityType);
            });
        }
        if(!this.props.user.isFlashCardFeatureEnabled()){
            activities = activities.filter(function(activity){
                return activity.activityType != Skilltron.model.Activity.ActivityTypes.FLASHCARD
            })
        }
        
        if(!this.props.user.isQuizV2Enabled()){
            activities = activities.filter(function(activity){
                return activity.activityType != Skilltron.model.Activity.ActivityTypes.QUIZ_V2
            })
        }

        var activityCardsToRender = activities.map(function (activity) {
            var isActive = this.state.activeActivity === activity.activityType;
            var me = this;
            return (<SkilltronUI.view.skilldetail.corp.SelfPacedActivityCard
                key={activity.activityType}
                user={this.props.user}
                activityData={activity}
                isActive={isActive}
                renderTickOnActive={false}
                onClick={this.setSelectedActivity.bind(null, activity)}
                isDraggable={true}
                onDragStart={function (e) {
                    me.onActivityDrag(e, activity);
                }}
            />);
        }, this);

        return (
            <div className="cards-listing">
                {activityCardsToRender}
            </div>
        )
    },

    setSelectedActivity: function (activity) {
        this.setState({
            activeActivity: activity.activityType
        }, function () {
            if (!this.props.isDraggable) {
                var selectedActivities = [];
                selectedActivities.push(activity);
                this.setState({
                    selectedActivities: selectedActivities
                });
            }
        });
    },

    renderDroppableContainer: function () {
        var toRender = "";
        if (this.props.isDraggable) {
            var me = this;
            var displayMsgWithIcon = (
                <div className="droppable-area-no-content">
                    <AppIcon iconCls="" isNew={false}/>
                    <div className="message">
                        {S.getLocaleText("moduleDetailedView.activitySelection.dragandDropActivities").format(S.getLocaleText("common.activities"))}
                    </div>
                </div>
            );
            var contentToRender = this.state.selectedActivities.length > 0 ? this.renderSelectedActivities() : displayMsgWithIcon;
            toRender = (
                <div className="droppable-container" onDragOver={function (e) {
                    me.onDragOver(e)
                }} onDrop={this.onDrop}>
                    {contentToRender}
                </div>
            )
        }
        return toRender;
    },
    onActivityDrag: function (e, activity) {
        e.dataTransfer.setData("activityId", activity.activityType);
    },
    onDragOver: function (e) {
        e.preventDefault();
    },
    onDrop: function (e) {
        var selectedActivities = this.state.selectedActivities;
        var droppedActivityType = parseInt(e.dataTransfer.getData("activityId"));
        var droppedActivity = this.props.activities.find(function (activity) {
            return activity.activityType === droppedActivityType
        });
        selectedActivities.push(droppedActivity);
        this.setState({
            selectedActivities: selectedActivities
        });

    },
    renderSelectedActivities: function () {
        var me = this;
        var renderActivity = function (activity, key) {
            return (
                <li className="activity-item" key={key}>
                    <div className="activity-order-num">{key + 1}.</div>
                    <div className="activity-icon-container">
                        <AppIcon ctrCls="combo-activity-icon" iconCls={activity.createComboIconCls}
                                 isNewIcon={activity.isNewIcon}/>
                    </div>
                    <div className="combo-activity-label">{activity.title}</div>
                    <AppButton buttonCls="remove-activity-btn" buttonIconCls="corp-cross-icon-36"
                               buttonIconCtrCls="activity-remove-icon hidden" isNewIcon={true}
                               clickHandler={me.removeActivityFromSelectedList.bind(null, key)}/>
                </li>
            )
        };
        var activities = this.state.selectedActivities.map(function (activity, index) {
            return renderActivity(activity, index);
        });

        return (
            <Scrollbars>
                <div className="selected-activities">
                    <ul className="activity-combo">
                        {activities}
                    </ul>
                </div>
            </Scrollbars>
        );

    },
    removeActivityFromSelectedList: function (activityIndex) {
        var selectedActivities = Object.assign([], this.state.selectedActivities);
        selectedActivities.splice(activityIndex, 1);
        this.setState({
            selectedActivities: selectedActivities
        });
    }
});