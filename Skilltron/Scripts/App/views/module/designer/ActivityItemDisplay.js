import { connect } from "react-redux";
import { LAUNCH_ACTIVITY } from "../../livev2/GameinarActionTypes";
import BetaTag from "../../../components/BetaTag";
import { isActivityBeta } from "../../../helpers/ActivityHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.module");

SkilltronUI.view.module.ActivityItemDisplay = React.createClass({
    mixins: [SkilltronUI.mixin.ProgressExportMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        editable: React.PropTypes.bool.isRequired,
        activityData: React.PropTypes.object.isRequired,
        onActivitySelection: React.PropTypes.func,
        isConciseView: React.PropTypes.bool,
        isSelected: React.PropTypes.bool,
        canReorder: React.PropTypes.bool,
        index: React.PropTypes.number,
        moduleType: React.PropTypes.number,
        ctrlCls: React.PropTypes.string,
        availableLangCount: React.PropTypes.number,
        isRestrictedAdmin: React.PropTypes.bool,
        moveIcon: React.PropTypes.string,
        moduleId: React.PropTypes.number,
        canShowMandatoryTag: React.PropTypes.bool,
        updateActivityName: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            isConciseView: false,
            isSelected: false,
            ctrlCls: "",
            canReorder: false,
            availableLangCount: 1,
            isRestrictedAdmin: false,
            moveIcon: "",
            canShowMandatoryTag: false,
            updateActivityName: false
        }
    },

    getInitialState: function () {
        return {
            activityData: this.props.activityData,
            markedForRemoval: false,
            isAnalyticsOpen: false,
            isFetchingAnalytics: false,
            startedCount: 0,
            completedCount: 0,
            moduleType: this.props.moduleType || Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED,
            canSelect: true,
            stateUpdateKey: new Date().valueOf(),
            canShowDownloadPopup: false
        };
    },
    render: function () {
        var activityDisplayMeta = this.state.activityData.getActivityTypeDisplayMeta();
        var optionalRibbon = this.state.activityData.isMandatory ? "" : (
            <div className="ribbon-box">
                <div className="ribbon-text text-uppercase">{S.getLocaleText("common.optional")}</div>
            </div>);
        var isClassRoomModule = this.props.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
        var isBeta = isActivityBeta(this.state.activityData.activityType, this.props.user);
        var activityNameDisplay = (!this.props.editable || this.props.isConciseView) ?
            <div className="activity-name" title={this.state.activityData.name}>
                {this.state.activityData.name}
                {isBeta && <BetaTag tagCls="activity-beta-tag" />}
            </div> :
            <SkilltronUI.util.EditableExpandingTextAreaControl rows="1" value={this.state.activityData.name}
                showSpinnerPostEdit={true}
                mandatory={true}
                isNewIcon={true}
                defaultDisplayMode={(this.state.canSelect) ? 1 : 2}
                onEditMode={this.stopActivitySelection}
                onEditCompleteWithoutTextChange={this.enableSelect}
                onEditCancel={this.enableSelect}
                placeholder={S.getLocaleText("moduleDetailedView.activityItemDisplay.activityDescriptionPlaceholder")}
                onEditComplete={this.onNameUpdate}
                canShowBeta={isBeta} />;

        var deleteActivityButton = this.renderDeleteButtonBasedOnType();

        var moveBtn = (this.props.canReorder) && <AppButton buttonCls="move-icon"
            buttonIconCls={this.props.moveIcon === "" ? "corp-icon-move-18" : this.props.moveIcon}
            isNewIcon={true} />;


        var deleteConfirmation = "", extraCls = this.props.ctrlCls, analyticsBtn = "", analyticsRow = "",
            onActivitySelection = (this.state.canSelect) ? this.navigateToActivity.bind(null, false) : Utils.emptyFn;
        if (this.state.markedForRemoval) {
            extraCls = " not-clickable";
            onActivitySelection = Utils.emptyFn;
            deleteConfirmation = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="delete-confirmation">
                        <div
                            className="confirmation-text">{S.getLocaleText("moduleDetailedView.activityItemDisplay.confirmationText")}</div>
                        <AppButton buttonIconCls="icon-correct"
                            buttonIconCtrCls={"tick-icon"}
                            buttonCls="action" clickHandler={this.proceedWithActivityDeletion} />
                        <AppButton buttonIconCls="corp-cross-icon-36"
                            isNewIcon={true}
                            buttonIconCtrCls={"close-icon"}
                            buttonCls="secondary-button" clickHandler={this.cancelDelete} />
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }

        extraCls += this.props.isConciseView ? " concise-view " : "";
        extraCls += this.props.isSelected ? " selected " : "";
        extraCls += " activity-type-{0}".format(this.props.activityData.activityType); // Adding CSS selector to denote activity type
        extraCls += isClassRoomModule ? " classroom-activity" : "";

        if ((!this.props.editable && !this.props.isConciseView) && (!this.props.isRestrictedAdmin)) {
            analyticsBtn = (this.state.isFetchingAnalytics ?
                <div className="show-hide-analytics loading-spinner" /> :
                <AppButton buttonIconCls="corp-analytics-icon-18" isNewIcon={true}
                    buttonCls="show-hide-analytics"
                    clickHandler={this.showMinimalActivityAnalytics} />);
        }

        if (this.state.isAnalyticsOpen) {
            var detailedViewBtn = "";
            var isNonClickableActivity = (this.state.activityData.activityType === Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO || this.state.activityData.activityType === Skilltron.model.Activity.ActivityTypes.WEBLINK || (this.state.activityData.activityType === Skilltron.model.Activity.ActivityTypes.VIDEO && this.state.startedCount === 0));
            var disableAnalyticsCls = (isNonClickableActivity) ? " disabled" : "";
            analyticsRow = (
                <div className={"col-xs-12 activity-analytics-row " + disableAnalyticsCls}
                    onClick={this.navigateToActivity.bind(null, true)}>
                    <SkilltronUI.util.ScalarDisplay
                        caption={S.getLocaleText("skillDetailedView.activitiesListingView.activityStarted")}
                        isLinear={true}
                        displayValue={this.state.startedCount}
                        clsName="icon-athlete" />
                    <SkilltronUI.util.ScalarDisplay
                        caption={S.getLocaleText("skillDetailedView.activitiesListingView.activityCompleted")}
                        isLinear={true}
                        displayValue={this.state.completedCount}
                        ctrCls="completed-display"
                        clsName="icon-winner" />
                    {detailedViewBtn}
                </div>);
        }

        var availableLanguagesText = this.props.availableLangCount > 1 ? <div
            className={"available-lang-txt"}>{S.getLocaleText("skillDetailedView.activitiesListingView.activityLangCount").format(this.props.availableLangCount)}</div> : "";
        var index = (this.props.index) ? <div className={"activity-index"}>{this.props.index}</div> : "";

        return (
            <li className={"activity-details list-item activity-list-item clearfix " + extraCls}
                onClick={onActivitySelection} key={this.state.stateUpdateKey}>
                {index}
                {/*{optionalRibbon}*/}
                {moveBtn}
                <div className="activity-type-info activity-type-image text-center">
                    <AppIcon ctrCls="activity-type-icon" iconCls={activityDisplayMeta.iconCls} />
                </div>
                <div className={"activity-name-container"}>
                    <div className="activity-info activity-description-detail clearfix">
                        {activityNameDisplay}
                    </div>
                    {availableLanguagesText}
                    {this.renderActivityUploadStatusText()}
                    {this.getActivityVolumeInformation()}

                </div>
                {analyticsBtn}
                {analyticsRow}
                {deleteActivityButton}
                {deleteConfirmation}
                {this.state.canShowDownloadPopup && this.renderDownloadJourneyMsg()}
            </li>);
    },

    renderActivityUploadStatusText: function () {
        const activityUploadStatusText = this.getActivityUploadStatusText();
        const textColorClass = this.getActivityUploadStatusTextColorClass();
        if (!(this.state.activityData.isActivityValid() && !this.props.isConciseView)) {
            return <span className={`warning-indicator ${textColorClass}`}>
                {activityUploadStatusText}
            </span>;
        }
    },

    getActivityUploadStatusText: function () {
        const { activityType, conversionStatus } = this.state.activityData;
        const { QUEUED, NOT_STARTED, IN_PROGRESS } = Skilltron.model.document.FileProcessResponse.ConversionStatus
        let textKey = "skillDetailedView.activitiesListingView.emptyMsg";
        if (activityType === Skilltron.model.Activity.ActivityTypes.INTERACTIVE) {
            switch (conversionStatus) {
                case QUEUED:
                case IN_PROGRESS:
                    textKey = "skillDetailedView.activitiesListingView.inProgressMessage";
                    break;
                case NOT_STARTED:
                    textKey = "skillDetailedView.activitiesListingView.emptyMsg";
                    break;
            }
        }
        return S.getLocaleText(textKey);
    },

    getActivityUploadStatusTextColorClass: function () {
        const { conversionStatus } = this.state.activityData;
        const { NOT_STARTED } = Skilltron.model.document.FileProcessResponse.ConversionStatus
        if (conversionStatus !== NOT_STARTED) {
            return "in-progress"
        }
        return ""
    },

    stopActivitySelection: function () {
        this.setState({
            canSelect: false,
            stateUpdateKey: new Date().valueOf()
        });
    },


    enableSelect: function () {
        this.setState({
            canSelect: true,
            stateUpdateKey: new Date().valueOf()
        });
    },

    renderDeleteButtonBasedOnType: function () {
        var deleteBtn = "";
        if (!this.props.editable || this.props.isConciseView) {
            return "";
        } else {
            deleteBtn = (
                <AppButton buttonIconCls={"icon-trash"} clickHandler={this.deleteActivity} />);
        }
        return (
            <div className="activity-action-buttons">
                {deleteBtn}
            </div>
        );
    },

    showDetailedActivityAnalytics: function (e) {
        e.stopPropagation();
        this.props.onActivitySelection(this.state.activityData, true);
    },

    showMinimalActivityAnalytics: function (e) {
        e.stopPropagation();
        var me = this;
        if (!this.state.isAnalyticsOpen) {
            this.setState({
                isFetchingAnalytics: true
            });
            var getActivityCompletionBreakUp = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getActivitiesCompletionBreakUp?activityId={0}&activityType={1}".format(this.state.activityData.activityId, this.state.activityData.activityType)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    data = JSON.parse(data);
                    me.setState({
                        completedCount: data.completedUsersCount,
                        startedCount: data.startedUsersCount,
                        isAnalyticsOpen: !me.state.isAnalyticsOpen,
                        isFetchingAnalytics: false
                    });
                }
            });
            getActivityCompletionBreakUp.submitRequest();
        } else {
            this.setState({
                isAnalyticsOpen: !me.state.isAnalyticsOpen
            });
        }
    },


    getActivityEstimatedTimeInformation: function () {
        var activityDisplayMeta = this.state.activityData.getActivityTypeDisplayMeta(), toRender = "";
        if (!activityDisplayMeta.estimatedTime || activityDisplayMeta.estimatedTime < 0) {

        } else if (this.props.isConciseView) {
            toRender = (
                <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.minutes")} isLinear={true}
                    displayValue={activityDisplayMeta.estimatedTime}
                    ctrCls=""
                    clsName="icon-timer" />);
        } else {
            toRender = (
                <div>
                    <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.minutes")} isLinear={true}
                        displayValue={activityDisplayMeta.estimatedTime}
                        ctrCls="hidden-sm hidden-md hidden-lg"
                        clsName="icon-timer" />
                    <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.minutes")}
                        displayValue={activityDisplayMeta.estimatedTime}
                        ctrCls="hidden-xs" clsName="icon-timer" />
                </div>);
        }

        return toRender;
    },

    getActivityVolumeInformation: function () {
        var activityDisplayMeta = this.state.activityData.getActivityTypeDisplayMeta(),
            activityTimeData = this.state.activityData.getActivityTypeDisplayMeta(), toRender = "",
            { isMandatory, activityType } = this.state.activityData,
            { canShowMandatoryTag } = this.props;
        if (!this.state.activityData.isActivityValid()) {
            return <div className={"activity-information status-info"}>
                <SkilltronUI.util.AppTag title={S.getLocaleText("skillDetailedView.listing.draft")}
                    ctrCls={"draft-tag"} />
            </div>
        }
        if (activityDisplayMeta.status) {
            toRender = <div className={"activity-status activity-information"}>
                {activityDisplayMeta.status}
            </div>
        } else {
            var isUntimedActivity = activityType === Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO || 
                        activityType === Skilltron.model.Activity.ActivityTypes.VIDEO;
            var isUntimed = !activityDisplayMeta.estimatedTime || activityDisplayMeta.estimatedTime < 0 || isUntimedActivity,
                minutesText = (activityDisplayMeta.estimatedTime === 1) ? S.getLocaleText("common.minute") : S.getLocaleText("common.minutes");
            toRender = <div className={"activity-information volume-duration-information"}>
                {isMandatory && canShowMandatoryTag && this.getMandatoryTag()}
                <div className={"info-text volume-display {0}".format(isUntimed ? "unbordered" : "")}>
                    <span className={"volume-text"}>{activityDisplayMeta.volumeDisplay}</span>
                    {activityDisplayMeta.unit}
                </div>
                {!isUntimed ? <div className={"info-text duration-display"}>
                    <span className={"duration-text"}>{activityTimeData.estimatedTime}</span>
                    {minutesText}
                </div> : ""}
            </div>
        }
        return toRender;
    },

    getMandatoryTag: function () {
        return <SkilltronUI.util.AppTag ctrCls={"mandatory-tag"} title={S.getLocaleText("common.required")} iconCls={"icon-mandatory-star"} isNewIcon={true} />
    },

    onNameUpdate: function (newText, onUpdateComplete) {
        var activityData = JSON.parse(JSON.stringify(this.state.activityData));
        activityData.name = newText;
        var me = this;
        var updateActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/update"),
            parameterString: JSON.stringify(activityData),
            callback: function (data) {
                var currentActivity = me.state.activityData;
                currentActivity.setName(newText);
                me.setState({
                    activityData: currentActivity,
                    canSelect: true,
                    stateUpdateKey: new Date().valueOf()
                }, () => {
                    onUpdateComplete();
                    if (me.props.updateActivityName) {
                        Skilltron.app.AppHelper.fire("corporateflow:onActivityNameChange", currentActivity);
                    }
                });
                console.log("Activity has been updated.");
            }
        });
        updateActivityOperation.submitRequest({
            errorHandler: function () {
                me.setState({
                    canSelect: false,
                    stateUpdateKey: new Date().valueOf()
                }, onUpdateComplete);
            }
        });
    },

    deleteActivity: function (e) {
        e.stopPropagation();

        this.setState({
            markedForRemoval: true
        });
    },

    proceedWithActivityDeletion: function (e) {
        e.stopPropagation();
        this.setState({
            markedForRemoval: false
        });

        Skilltron.app.AppHelper.showLoadingMask({ text: S.getLocaleText("moduleDetailedView.activityItemDisplay.removeActivityInProgress").format(this.state.activityData.name) });

        var me = this, activityId = this.state.activityData.activityId;
        var deleteActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/delete/{0}?isGroupDelete=true".format(activityId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.onDeleteActivity(activityId, true);
            }
        });
        deleteActivityOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                if (response.errorCode === "MODULE_MAPPED_IN_STANDARD_JOURNEY") {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.setState({
                        canShowDownloadPopup: true,
                        canSelect: false
                    })
                }

            }
        });
    },

    renderDownloadJourneyMsg: function () {

        var me = this;
        var popupContent = <div className="popup-content">
            {S.getLocaleText("skillDetailedView.journey.deleteActivityMapedToJourneyAlertWithLink")}
            <span className={"download-link {0}".format(this.state.isDownloading ? "disabled" : "")}
                onClick={this.state.isDownloading
                    ? Utils.emptyFn
                    : this.downloadModuleMapedToJourneyList}>
                {S.getLocaleText("skillDetailedView.journey.downloadLink")}
            </span>
        </div>


        return <SkilltronUI.util.LocalizedOverlay ctrCls={"module-journey-map-overlay"}>
            <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"module-journey-map-popup"}
                yesButtonText={"common.okay"}
                displayNoButton={false}
                onSubmit={function () {
                    me.setState({
                        canShowDownloadPopup: false,
                        canSelect: true
                    })
                }}
                messageText={
                    <div className="journey-list-msg">
                        <div className="popup-header">
                            {S.getLocaleText("common.confirmButton")}
                        </div>
                        {popupContent}
                    </div>
                }
            />
        </SkilltronUI.util.LocalizedOverlay>
    },

    downloadModuleMapedToJourneyList: function () {

        var request = Utils.extend({});
        request.workSheetName = S.getLocaleText("skillDetailedView.journey.analyticsView.journeyModuleWorksheetName");
        request.moduleId = this.props.moduleId;
        request.timezoneOffsetInMins = new Date().getTimezoneOffset();
        request.fileName = "{0}-{1}.xlsx".format("Module-associated-with-Journeys", moment().format('YYYY-MM-DD'));
        this.getExcelExport("exportModuleMappedToJourneysList", request);
    },

    cancelDelete: function (e) {
        e.stopPropagation();

        this.setState({
            markedForRemoval: false
        });
    },

    navigateToActivity: function (defaultToActivity, e) {
        e.stopPropagation();
        var preventedActivityList = [Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO,
        Skilltron.model.Activity.ActivityTypes.WEBLINK,
        Skilltron.model.Activity.ActivityTypes.QUIZ_V2,
        Skilltron.model.Activity.ActivityTypes.VIDEO
        ]
        if ((preventedActivityList.contains(this.state.activityData.activityType) && this.state.startedCount === 0 && this.state.completedCount === 0) && defaultToActivity) {
            e.preventDefault();
        } else {

            /* var activityData = Utils.extend({}, this.state.activityData);
             Skilltron.app.AppHelper.fire("appflow:activitychosen", new Skilltron.model.Activity(activityData));*/

            /*var url = "/activity/{0}/{1}".format(this.state.activityData.activityType, this.state.activityData.activityId);
             if (this.state.activityData.isNew()) {
             url = "{0}/true".format(url)
             }
             Skilltron.app.AppHelper.navigateToUrl(url);
             var activityDetail = {
             activityType: this.state.activityData.activityType,
             activityId: this.state.activityData.activityId,
             isNew: this.state.activityData.isNew()
             };*/
            this.props.onActivitySelection(this.state.activityData, defaultToActivity);
        }

    }
});
