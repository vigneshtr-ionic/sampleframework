Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.TopicPlanItem = React.createClass({
    propTypes: {
        topicItem: React.PropTypes.object.isRequired,
        topicId: React.PropTypes.number,
        onSaveActivity: React.PropTypes.func,
        onSaveClass: React.PropTypes.func,
        removeActivity: React.PropTypes.func,
        displayDeleteIcon: React.PropTypes.bool,
        displayReorderIcon: React.PropTypes.bool,
        displayEditIcon: React.PropTypes.bool,
        onTopicItemSelection: React.PropTypes.func,
        ctrCls: React.PropTypes.string,
        onTopicItemRemove: React.PropTypes.func,
        clickable: React.PropTypes.bool,
        user: React.PropTypes.object.isRequired,
        isTopicPersonalized: React.PropTypes.bool,
        deliveryModel: React.PropTypes.number,
        unscheduleBatchName: React.PropTypes.string, // Used to display batch name in un-schedule confirmation overlay
        showUnScheduleConfirmation: React.PropTypes.bool,
        onUnScheduleLiveClass: React.PropTypes.func,
        onCancelUnSchdule: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            topicId: 0,
            onSaveActivity: Utils.emptyFn,
            onSaveClass: Utils.emptyFn,
            removeActivity: Utils.emptyFn,
            displayDeleteIcon: false,
            displayReorderIcon: false,
            displayEditIcon: false,
            onTopicItemSelection: Utils.emptyFn,
            ctrCls: "",
            onTopicItemRemove: Utils.emptyFn,
            clickable: true,
            isTopicPersonalized: false,
            unscheduleBatchName: null,
            onUnScheduleLiveClass: Utils.emptyFn,
            onCancelUnSchdule: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            deliverIndicatorsListing: [],
            isAlertShown: false, // to denote whether alert for access restriction to Whiteboard item, is displayed or not,
            editMode: this.props.topicItem.isEditMode(),
            deleteConfirmationVisible: false
        };
    },

    componentWillReceiveProps: function (nextProps) {
        if (!nextProps.displayEditIcon) {
            // if user is done with editing and topic item  is still in edit mode
            if (this.state.editMode) {
                this.setState({editMode: false});
            }
        }
    },


    render: function () {
        var displayConfig = this.props.topicItem.getDisplayConfig(this.isOnlineEducationUsecase());
        var moveIconCls = (this.props.displayReorderIcon) ? "" : "hide";
        var trashIconCls = (this.props.displayDeleteIcon) ? "" : "hide";
        var editIconCls = (this.props.displayEditIcon) ? "" : "hide";
        var toolTipTitleValue = "", toolTipTitleValueForIcon = "";

        if (this.props.clickable) {
            if (!this.props.topicItem.isLiveClass()) {
                toolTipTitleValue = S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.openActivityTooltip");
                if (this.props.topicItem.isInclassActivity()) {
                    toolTipTitleValueForIcon = S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.inClassActivityInformation");
                } else {
                    toolTipTitleValueForIcon = S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.homeActivityInformation");
                }
            } else {
                toolTipTitleValue = S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.prepareClassTooltip");
                if (this.isOnlineEducationUsecase()) {
                    toolTipTitleValueForIcon = S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.liveClassInformation");
                } else {

                    toolTipTitleValueForIcon = S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.whiteboardInformation");
                }
            }
        }

        var ctrCls = "topic-element " + this.props.ctrCls;
        if (this.props.topicItem.isLiveClass()) {
            ctrCls += " topic-class";
        }

        var reorderIcon = "";
        if (this.props.topicItem.canReorder()) {
            reorderIcon = (
                <AppButton buttonIconCls="icon-drag" buttonCls={"move-icon " + moveIconCls}
                           clickHandler={function (e) {
                               e.stopPropagation();
                           }}/>);
        }

        var personalizedItemIndicator = "";
        if (this.props.topicItem.isPersonalized) {
            personalizedItemIndicator = <div className="personal-item-indicator">{"P"}</div>;
        }
        if (this.state.editMode) {
            ctrCls += " edit-mode";
        }

        return (
            <div className={ctrCls} onClick={this.triggerSelection} data-placement="auto-right"
                 title={toolTipTitleValue}>
                <div className="topic-element-details position-relative">
                    <AppIcon iconCls={displayConfig.iconCls} ctrCls="topic-element-home-icon"/>
                    <div className="topic-text">
                        {
                            (this.state.editMode) ?
                                <SkilltronUI.view.TopicPlanItemEditView
                                    onOkay={this.onOkay}
                                    topicItemName={displayConfig.name}
                                    onCancel={this.cancelTopicItem}/>
                                :
                                <div className="topic-description">{displayConfig.name}</div>
                        }
                        <div className="topic-item-indicator">
                            <AppIcon iconCls={displayConfig.itemTypeCls} ctrCls="topic-element-activity-type"/>
                            <div className="topic-title text-uppercase">{toolTipTitleValueForIcon}</div>
                        </div>
                    </div>
                    {personalizedItemIndicator}
                </div>
                {reorderIcon}
                <AppButton buttonIconCls="icon-trash" buttonCls={"trash-icon " + trashIconCls}
                           clickHandler={this.addDeleteConfirmation}/>
                <AppButton buttonIconCls="icon-edit" buttonCls={"edit-icon " + editIconCls}
                           clickHandler={this.editTopicItem}/>
                {/*commented below div to hide TOPIC ITEM TYPE ICON*/
                    /*
                    <div data-toggle="tooltip" data-placement="auto-left"
                         title={toolTipTitleValueForIcon}>
                        <AppIcon ctrCls="topic-element-home-icon" iconCls={displayConfig.itemTypeCls}/>
                    </div>
                    */
                }
                {this.displayOverlayForDeliverItemMobile()}
                {this.displayAlert()}
                {this.displayDeleteConfirmation()}
                {this.renderUnscheduleConfirmationOverlay()}
            </div>);
    },

    renderUnscheduleConfirmationOverlay: function () {
        var confirmationOverlay = "";
        if (this.props.showUnScheduleConfirmation) {
            confirmationOverlay = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="unschedule-overlay">
                    <div className="module-buttons-container">
                        <div className="heading-text">
                            {S.getLocaleText("lessonPlanningView.batchLevelOnlineLiveClassLaunch.unscheduleConfirmationMessage").format(this.props.unscheduleBatchName)}
                        </div>
                        <AppButton buttonLabel="common.yesButton"
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.unScheduleLiveClass}/>
                        <AppButton buttonLabel="common.noButton"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.cancelUnSchdule}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return confirmationOverlay;
    },

    unScheduleLiveClass: function (e) {
        e.stopPropagation();
        this.setState({
            showUnScheduleConfirmation: false
        }, function () {
            this.props.onUnScheduleLiveClass();
        });
    },

    cancelUnSchdule: function (e) {
        e.stopPropagation();
        this.props.onCancelUnSchdule();
    },

    addDeleteConfirmation: function (e) {
        if (e) {
            e.stopPropagation();
        }
        this.setState({deleteConfirmationVisible: true});
    },

    removeDeleteConfirmation: function (e) {
        if (e) {
            e.stopPropagation();
        }
        this.setState({deleteConfirmationVisible: false});
    },

    onOkay: function (description) {
        if (!this.props.topicItem.topicItemId) { // This is a new topic item
            if (this.props.topicItem.isLiveClass()) {
                this.props.onSaveClass(this.props.topicItem, description);
            } else {
                this.props.onSaveActivity(this.props.topicItem, description);
            }
        } else { // topic item update
            if (this.props.topicItem.isLiveClass()) {
                this.updateClass(description);
            } else {
                this.updateActivity(description);
            }
        }
    },

    cancelTopicItem: function () {
        if (!this.props.topicItem.topicItemId) { // This is a new topic item and needs to be removed on UI
            // Nothing to delete on server-side
            this.props.onTopicItemRemove(this.props.topicItem);
        } else {
            this.removeEditMode();
        }
    },

    removeEditMode: function () {
        this.setState({editMode: false});
    },

    removeTopicItem: function (e) {
        if (e) {
            e.stopPropagation();
        }
        this.removeDeleteConfirmation(e);
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.deleteTopicItemInProgress")
        });
        var me = this;
        var deleteActivity = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/deleteActivityClass/{0}/{1}"
                .format(this.props.topicItem.getPlanItemId(), this.props.isTopicPersonalized)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.onTopicItemRemove(me.props.topicItem);
            }
        });
        deleteActivity.submitRequest();
    },

    triggerSelection: function () {
        // only preview in mobile device
        this.onTopicItemPreview();
        // if (Heuristix.support.isMobilePhone()) {
        //     var me = this;
        //     if (this.props.user.canDeliverLessons()) {
        //         this.props.onMoreOptionSelection(this.props.topicItem, function (deliverIndicatorsListing) {
        //             me.setState({deliverIndicatorsListing: deliverIndicatorsListing})
        //         });
        //     }
        // } else {
        //     this.onTopicItemPreview();
        // }
    },

    onTopicItemPreview: function (e) {
        if (e) {
            e.stopPropagation();
        }
        if (this.props.topicItem.isLiveClass()) {
            if (this.props.user.canEditActivity({isPersonalized: this.props.topicItem.topicItemObject.isClassPersonalised()})) {
                this.props.onTopicItemSelection(this.props.topicId, this.props.topicItem);
            } else {
                this.setState({isAlertShown: true});
            }
        } else {
            this.props.onTopicItemSelection(this.props.topicId, this.props.topicItem);
        }
    },

    displayOverlayForDeliverItemMobile: function () {
        var toRender = "", batchGrid = [];
        if (this.state.deliverIndicatorsListing.length > 0) {
            batchGrid.push(
                <AppButton key={0} buttonCls="deliver-mobile-row text-uppercase"
                           buttonLabel={"common.preview"} clickHandler={this.onTopicItemPreview}/>);
            this.state.deliverIndicatorsListing.map(function (batchItem) {
                batchGrid.push(batchItem);
            }, this);

            toRender = (
                <div className="mobile-deliver-wrapper-ctr" onClick={function (e) {
                    e.stopPropagation();
                }}>
                    <div className="mobile-deliver-container share-container">
                        {batchGrid}
                    </div>
                    <AppButton buttonCls="close-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.removeOverlayForDeliverItemMobile}/>
                </div>);
        }
        return toRender;
    },

    removeOverlayForDeliverItemMobile: function () {
        this.setState({
            deliverIndicatorsListing: []
        });
    },

    displayAlert: function () {
        if (!this.state.isAlertShown) {
            return;
        }
        var deliveryModelLabel = (this.props.deliveryModel === Skilltron.model.Program.DeliveryModels.ONLINE_EDU) ?
            S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.liveClassLabel") : (this.props.deliveryModel === Skilltron.model.Program.DeliveryModels.TEACHER_LED) ?
                S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.whiteboardLabel") : S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.collaborativeWhiteboardLabel");

        var alertMessage = S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.prepareOrViewAlert").format(deliveryModelLabel);
        var toRender = (
            <SkilltronUI.util.LocalizedOverlay ctrCls="alert-container">
                <div className="module-buttons-container">
                    <div className="heading-text">
                        {alertMessage}
                    </div>
                    <AppButton buttonLabel="common.okayButton"
                               buttonCls="text-uppercase secondary-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.removeAlert}/>
                </div>
            </SkilltronUI.util.LocalizedOverlay>);
        return toRender;
    },

    isOnlineEducationUsecase: function () {
        return this.props.deliveryModel === Skilltron.model.Program.DeliveryModels.ONLINE_EDU;
    },

    removeAlert: function (e) {
        if (e) {
            e.stopPropagation();
        }
        this.setState({isAlertShown: false});
    },

    editTopicItem: function (e) {
        if (e) {
            e.stopPropagation();
        }
        this.setState({editMode: true});
    },
    updateActivity: function (activityName) {
        Skilltron.app.AppHelper.showLoadingMask({text: "Updating your Activity..."});

        var activityObject = {
            activityId: this.props.topicItem.topicItemId,
            name: activityName
        };

        var me = this;
        var updateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/update"),
            parameterString: JSON.stringify(activityObject),
            callback: function (responseId) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.topicItem.topicItemObject.setName(activityName);
                me.removeEditMode();
            }
        });
        updateOperation.submitRequest();
    },


    updateClass: function (className) {
        Skilltron.app.AppHelper.showLoadingMask({text: "Updating your Class..."});

        var classObject = {
            classId: this.props.topicItem.topicItemId,
            classDescription: className
        };

        var me = this;
        var updateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/updateClass"),
            parameterString: JSON.stringify(classObject),
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.topicItem.topicItemObject.setName(className);
                me.removeEditMode();
            }
        });
        updateOperation.submitRequest();
    },
    displayDeleteConfirmation: function () {
        var toRender = "";
        if (this.state.deleteConfirmationVisible) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div className="heading-text">{S.getLocaleText("common.areYouSure")}</div>
                        <AppButton buttonLabel="common.yesButton"
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.removeTopicItem}/>
                        <AppButton buttonLabel="common.noButton"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.removeDeleteConfirmation}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },


});
