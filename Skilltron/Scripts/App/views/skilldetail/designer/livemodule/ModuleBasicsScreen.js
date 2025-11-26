import getErrorMessage from "../../../../errors/baseErrorCode";
import {setRefreshModule} from "../../../../redux/actions/module/ModuleActions";
import {setRefreshSkill} from "../../../../redux/actions/skill/SkillActions";
import {connect} from "react-redux";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

const ModuleBasicsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        moduleData: React.PropTypes.any,
        user: React.PropTypes.object,
        skillId: React.PropTypes.number,
        userContext: React.PropTypes.number,
        onModuleBasicsComplete: React.PropTypes.func,
        backToModulesListing: React.PropTypes.func,
        onStateUpdate: React.PropTypes.func,
        isExternalProvider: React.PropTypes.bool,
        canDeliverLiveModule: React.PropTypes.bool,
        isSurveyAvailableWithQuestion: React.PropTypes.bool,
        onSurveyEdit: React.PropTypes.func, 
    },
    getDefaultProps: function () {
        return {
            backToModulesListing: Utils.emptyFn,
            onModuleBasicsComplete: Utils.emptyFn,
            onStateUpdate: Utils.emptyFn,
            isExternalProvider: false,
            canDeliverLiveModule: false,
            isSurveyAvailableWithQuestion: false,
            onSurveyEdit: Utils.emptyFn,
        }
    },

    getInitialState: function () {
        var metaInfo = this.props.moduleData.metaInformation ? JSON.parse(this.props.moduleData.metaInformation) : {};
        var scheduledTo = moment(metaInfo.scheduledDate).add(metaInfo.sessionDuration, "minutes");

        //by default setting av checkbox and recording disabled
        var recordSession = (this.props.moduleData.isLiveV2() && this.props.moduleData.isNotValidModuleProviderId() || this.props.moduleData.isMSTeams())  ? false : metaInfo.recordSession;
        var avEnabled = this.props.moduleData.isNotValidModuleProviderId() ? false:  metaInfo.avEnabled;
        var disableRecordSession = this.props.moduleData.isLiveV2() && (this.props.moduleData.isNotValidModuleProviderId() || !recordSession);

        //if settings is off we setting AV and Recording to false always
        if(this.props.moduleData.isLiveV2() && this.props.user.isGameinarAVDisabled()){
            recordSession = false;
            avEnabled = false;
            disableRecordSession = true;
        }
        return {
            moduleData: this.props.moduleData,
            scheduledDateFrom: metaInfo.scheduledDate ? moment(metaInfo.scheduledDate).format("YYYY-MM-DD") : null,
            scheduledTimeFrom: metaInfo.scheduledDate ? moment(metaInfo.scheduledDate).diff(moment(metaInfo.scheduledDate).startOf("day"), "minutes") : null,
            scheduledTimeTo: metaInfo.scheduledDate ? scheduledTo.diff(moment(metaInfo.scheduledDate).startOf("day"), "minutes") : null,
            scheduledTimeFromValue: metaInfo.scheduledDate ? moment(metaInfo.scheduledDate).format("HH:mm") : null,
            scheduledTimeToValue: metaInfo.scheduledDate ? scheduledTo.format("HH:mm") : null,
            sessionDuration: metaInfo.sessionDuration,
            sessionPresenterId: metaInfo.sessionPresenterId ? metaInfo.sessionPresenterId : (this.props.canDeliverLiveModule ? this.props.user.userId : null),
            sessionPresenterUserName: metaInfo.sessionPresenterUserName ? metaInfo.sessionPresenterUserName : this.props.user.userName,
            sessionPresenterName: metaInfo.sessionPresenterName ? metaInfo.sessionPresenterName : this.props.user.getFullName(),
            moderatorCount: metaInfo.moderators ? metaInfo.moderators.length : 0,
            moderators: metaInfo.moderators ? metaInfo.moderators : [],
            recordSession: recordSession,
            terminateSessionAt: metaInfo.terminateSessionAt ? moment(metaInfo.terminateSessionAt).format("YYYY-MM-DD HH:mm") : null,
            allowGuests: metaInfo.allowGuest,
            guestUrl: metaInfo.guestUrl,
            avEnabled: avEnabled,
            fetchingInProgress: false,
            isReplayAccessible: (typeof metaInfo.isReplayAccessible === "undefined") ? true : metaInfo.isReplayAccessible,
            viewMode: 1,
            participants: [],
            disableRecordSession: disableRecordSession,
            learnerCount: metaInfo.learnerCount ? metaInfo.learnerCount : 0,
            isPresenterCanCreateMeating: !this.props.isExternalProvider,
            gameinarDetails: metaInfo.gameinarDetails || {
                gameinarSessionId: null,
                joinUrl: "",
                isDelivered: false
            }
        }
    },
    componentDidMount: function () {
        if (this.state.learnerCount > 0) {
            var me = this;
            // Get all learners invited for this live module at present
            var getLiveClassInvitees = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getLearnersForModule/{0}"
                    .format(this.props.moduleData.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var learnerList = JSON.parse(data), participants = [];
                    learnerList.forEach(function (learner) {
                        if (me.state.sessionPresenterId !== learner.userId) {
                            participants.push(new Skilltron.model.User(learner));
                        } else {
                            // Ignore the learner, who may be presenter
                        }
                    });
                    me.setState({
                        participants: participants,
                        isPresenterCanCreateMeating: true, // Since presenter already created module
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    });
                }
            });
            getLiveClassInvitees.submitRequest();
        }
        else if (this.props.isExternalProvider && this.state.sessionPresenterId !== null) {
            this.checkPresenterCanCreateMeeting();
        }
        else {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            });
        }
    },
    checkPresenterCanCreateMeeting: function () {
        var me = this;
        var canPresenterCreateMeeting = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/livemodule/canPresenterCreateMeeting?moduleId={0}&userId={1}&providerType={2}"
                .format(this.props.moduleData.moduleId, this.state.sessionPresenterId,this.props.moduleData.moduleCourseType)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var isPresenterCanCreateMeating = JSON.parse(data);
                me.setState({
                    isPresenterCanCreateMeating: isPresenterCanCreateMeating,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }
        });
        canPresenterCreateMeeting.submitRequest({
            errorHandler: function (status, statusText, responseText) {               
                var response = JSON.parse(responseText);
                var errorMessage = response.errorcode;
                try {
                    let {Message="",ErrorCode=""} = JSON.parse(response.message);
                    errorMessage = getErrorMessage(ErrorCode) ?? Message;
                    if (ErrorCode === "JS_MsTeams_004" || ErrorCode === "JS_Zoom_210" ){
                        errorMessage += Message;
                    }
                } catch (error) {
                    errorMessage = response.message
                }

                var previousurl = "/t/trainerskilldetailsview/"+me.props.skillId+"/modules" ;              
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                        <SkilltronUI.util.CorporateUserConfirmationAlert
                            messageText={errorMessage}
                            yesButtonText = "common.okayButton"
                            onSubmit={()=>{
                                Skilltron.app.AppHelper.hideUserAlert()
                                Skilltron.app.AppHelper.navigateToUrl(previousurl)
                            }}
                            displayNoButton ={false}/>
                    </SkilltronUI.util.LocalizedOverlay>)
                });
            }
        });
    },
    showEmptyData: function () {
        var infoFetchMessage = S.getLocaleText("skillDetailedView.liveModuleItem.noInviteesLabel");
        return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 class-room-view"
                                               iconCls="icon-module2"
                                               displayMsg={infoFetchMessage}
                                               displayAddBtn={false}/>;
    },
    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay("col-xs-12 v-span-viewport-below-top-bar data-input-form module-details-input-form module-creation live-module-creation",
            S.getLocaleText("skillDetailedView.liveModuleItem.fetchinglearnerDetails"), true);
    },
    showData: function () {
        var ctrCls = "col-xs-12 col-lg-offset-1 col-lg-10 data-input-form module-details-input-form module-creation live-module "
            + this.props.componentCls;

        var formHeading,
            saveButtonText = this.state.moduleData.isDraft() && this.state.moduleData.isNotValidModuleProviderId() ? "common.createButton" : "common.saveAndContinue",
        disableEditing = !this.state.moduleData.isDraft(), disableTerminateSession = disableEditing || (this.state.scheduledTimeTo == null);
        var moderatorCount = this.state.moderatorCount,
            moderatorsButtonLabel = moderatorCount === 0 ? S.getLocaleText("skillDetailedView.liveModuleItem.addModerator") :
                "{0} {1}".format(moderatorCount, moderatorCount === 1 ? S.getLocaleText("common.moderator") : S.getLocaleText("common.moderators"));
        var selectedTodayDate = moment(this.state.scheduledDateFrom).isSame(moment().format("MM/DD/YYYY"));
        var toRender;
        switch (this.state.viewMode) {
            case 1:
                var timeDropdownFromOptions = [], startOfDay = moment().startOf("day"), toDropdown, fromDropdown;
                var tempMoment = moment(startOfDay);
                // if(this.state.scheduledDateFrom && moment(this.state.scheduledDateFrom).isSame(moment(), "day") ){
                //     startOfDay = moment(new Date());
                //     var roundToFive = (5 - new Date().getMinutes()%5);
                //     tempMoment = moment(startOfDay).add(roundToFive, "minutes"); // adding to nearest 5th minute values.
                // }
                for (var hour = startOfDay.hour(); hour <= 23; hour++) {
                    for (var timeslots = 1; timeslots <= 12; timeslots++) {
                        tempMoment.add(5, "minutes");
                        if (tempMoment.isSame(startOfDay, "day")) {
                            timeDropdownFromOptions.push({
                                value: tempMoment.diff(startOfDay.startOf("day"), "minutes"),
                                label: tempMoment.format("HH:mm"),
                                disabled: this.isPastTime(tempMoment)
                            });
                        }
                    }
                }
                var timeDropdownToOptions = [], startOfDay = moment();
                if (this.state.scheduledDateFrom && moment(this.state.scheduledDateFrom).diff(moment()) > 0) {
                    startOfDay = moment().startOf("day");
                    if (this.state.scheduledTimeFromValue) {
                        startOfDay = moment(moment(this.state.scheduledDateFrom).format("YYYY-MM-DD") + " " + this.state.scheduledTimeFromValue);
                    }
                }
                else if (this.state.scheduledTimeFromValue) {
                    startOfDay = moment(moment().format("YYYY-MM-DD") + " " + this.state.scheduledTimeFromValue);
                }
                var tempMoment = moment(startOfDay);
                for (var hour = startOfDay.hour(); hour <= 23; hour++) {
                    for (var timeslots = 1; timeslots <= 12; timeslots++) {
                        tempMoment.add(5, "minutes");
                        if (tempMoment.isSame(startOfDay, "day")) {
                            timeDropdownToOptions.push({
                                value: tempMoment.diff(startOfDay.startOf("day"), "minutes"),
                                label: tempMoment.format("HH:mm")
                            });
                        }
                    }
                }
                var optionRenderer = function (dropdownItem) {
                    return (
                        <div className="user-context-item hidden-xs">
                            <div className="item-text text-uppercase">{dropdownItem.label}</div>
                        </div>);
                };
                if (disableEditing) {
                    fromDropdown = (<div className={"scheduled-from"}>{this.state.scheduledTimeFromValue}</div>)
                    toDropdown = (<div className={"scheduled-from"}>{this.state.scheduledTimeToValue}</div>)
                }
                else {
                    fromDropdown = (<SelectControl onChange={this.setScheduledTimeFrom}
                                                   optionRenderer={optionRenderer}
                                                   value={this.state.scheduledTimeFrom}
                                                   options={timeDropdownFromOptions}/>);
                    toDropdown = (<SelectControl onChange={this.setScheduledTimeTo}
                                                 optionRenderer={optionRenderer}
                                                 value={this.state.scheduledTimeTo}
                                                 options={timeDropdownToOptions}/>)
                }

                var presenterInfo = "", isPresenterCanCreateMeating = this.state.isPresenterCanCreateMeating;
                if (this.props.isExternalProvider && !this.props.moduleData.providerMeetingId) {
                    presenterInfo = <span
                        className={"external-provider-valid-email-msg {0}".format(isPresenterCanCreateMeating ? "" : "invalid-presenter")}>{isPresenterCanCreateMeating ? S.getLocaleText("skillDetailedView.liveModuleItem.validEmailMsg") : S.getLocaleText("skillDetailedView.liveModuleItem.presenterValidEmailMsg")}</span>;
                }

                var recordSessionElement = "";

                if(!(this.props.moduleData.isLiveV2() && this.props.user.isGameinarAVDisabled())){
                    recordSessionElement =  (<li className={"list-item "} disabled={disableEditing || this.state.disableRecordSession}
                        data-publishtype={1}>
                                        <span onClick={this.setRecordingForSession} className={"checkbox-item"}>
                                            <SkilltronUI.util.Checkbox checked={this.state.recordSession}/>
                                            <span className="publish-option-text">
                                                {S.getLocaleText("skillDetailedView.liveModuleItem.basicView.recordSession")}
                                            </span>
                                        </span>
                    </li>)
                }

                toRender = (<div className={ctrCls}>

                    <div className={"input-item form-heading "}>
                        {S.getLocaleText("common.scheduleButtonLabel")}
                    </div>
                    <div className={"input-item session-timings "}>
                        <div
                            className={"padding"}> {S.getLocaleText("skillDetailedView.liveModuleItem.dateLabel")}</div>
                        <SkilltronUI.util.DateTimePicker disabled={disableEditing}
                                                         ctrCls="col-xs-12 date-field col-sm-3" isRequired={true}
                                                         disallowPastDateSelection={true}
                                                         placeholder={S.getLocaleText("skillDetailedView.creation.scheduleDate")}
                                                         initialValue={this.state.scheduledDateFrom}
                                                         includeTimeSelection={false}
                                                         autoClose={true}
                                                         autoOpenOnValidation={false}
                                                         timeInterval={(15 * 60)}
                                                         onDateChange={this.setScheduledDateFrom}/>
                        <div className={"padding"}> {S.getLocaleText("common.from")}</div>
                        {fromDropdown}

                        <div className={"padding"}> {S.getLocaleText("common.to")}</div>
                        {toDropdown}

                        {this.state.scheduledDateFrom != null && this.state.scheduledTimeFromValue != null && this.state.scheduledTimeToValue != null ?
                            <span
                                className={"duration"}>({moment.duration(moment(this.state.scheduledDateFrom + " " + this.state.scheduledTimeToValue).diff(moment(this.state.scheduledDateFrom + " " + this.state.scheduledTimeFromValue))).asMinutes()} minutes)</span> : ""}

                        <div className={"padding"}> {Skilltron.app.AppHelper.getTimeZoneString()}</div>

                    </div>
                    {!this.state.moduleData.isMSTeams() && <div className={"input-item  form-heading "}>
                        {S.getLocaleText("common.otherSettings")}
                    </div>}
                    <div className={"settings-wrapper"}>
                        {!this.state.moduleData.isMSTeams() && <div className={"col-xs-7"}>
                            <div className={"input-item other-settings "}>
                                <ul>
                                    {recordSessionElement}
                                    {!this.props.isExternalProvider && !this.state.moduleData.isLiveV2() &&
                                    <li className={"list-item "} disabled={disableTerminateSession}
                                        data-publishtype={1}>
                                <span onClick={this.setTerminateSession} className={"checkbox-item"}>
                                <SkilltronUI.util.Checkbox checked={this.state.terminateSessionAt != null}/>
                                <span className="publish-option-text">
                                      {S.getLocaleText("skillDetailedView.liveModuleItem.basicView.terminateSession").format(this.state.scheduledTimeToValue ? " at ( " + this.state.scheduledTimeToValue + " ) hours" : "")}
                                </span>
                            </span>
                                    </li>}
                                    {!this.props.isExternalProvider && <li className={"list-item allow-guest"}
                                                                           data-publishtype={1}>
                                <span onClick={this.setAllowGuests} className={"checkbox-item"}>
                                <SkilltronUI.util.Checkbox checked={this.state.allowGuests}/>
                                <span className="publish-option-text">
                                {S.getLocaleText("skillDetailedView.liveModuleItem.basicView.allowGuest")}
                                    {!this.state.guestUrl &&
                                    <small
                                        className={"text-small"}>({S.getLocaleText("skillDetailedView.liveModuleItem.basicView.availableUrl")})</small>}
                                    {this.state.allowGuests && this.state.guestUrl &&
                                    <div className={"url-text"}> (Guest Url : {this.state.guestUrl})
                                        <sup> <AppButton buttonCls={"copy-guest-url "}
                                                         tooltipText={S.getLocaleText("skillDetailedView.liveModuleItem.copyUrlLabel")}
                                                         buttonIconCls="icon-run-in-bg"
                                                         clickHandler={this.copyGuestUrlToClipboard}/></sup>
                                    </div>}
                                    {this.state.displayTransientCopiedMessage &&
                                    <div
                                        className="copied-transient-message">{S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.copyURLSuccess")}</div>}
                                </span>
                            </span>
                                    </li>}

                                    {this.state.moduleData.isLiveV2() && !this.props.user.isGameinarAVDisabled() && <li className={"list-item "}>
                                <span onClick={this.setAVConnection} className={"checkbox-item"}>
                                <SkilltronUI.util.Checkbox checked={this.state.avEnabled}/>
                                <span className="publish-option-text">
                                      {S.getLocaleText("skillDetailedView.liveModuleItem.basicView.connectAV")}
                                </span>
                            </span>
                                    </li>}
                                </ul>
                            </div>
                        </div>}
                        <div className={"col-xs-5 live-activity-setting"}>
                            <SkilltronUI.view.skilldetail.designer.ActivitySettings
                                moduleData={this.props.moduleData}
                                showCreateSurvey={true}
                                showCertificate={!this.props.isExternalProvider}
                                user={this.props.user}
                                canEdit={this.canEdit()}
                                onStatusUpdate={this.props.onStateUpdate}
                                userContext={this.props.userContext}
                                isSurveyAvailableWithQuestion={this.props.isSurveyAvailableWithQuestion}
                                onSurveyEdit={this.props.onSurveyEdit}
                            />
                        </div>
                    </div>
                    {this.props.moduleData.isDraft() && <div className={"input-item required-field"}>
                        <div className="session-attendees-label label-text form-heading">
                            {S.getLocaleText("skillDetailedView.liveModuleItem.sessionPresenterlabel")}
                        </div>
                        <div className="session-attendees-label label-text presented-by">
                            {this.getPresenterName()}
                        </div>
                        <AppButton buttonCls="secondary-button"
                                   buttonLabel={this.state.sessionPresenterId === null ? "skillDetailedView.liveModuleItem.addPresenter" :"common.change"}
                                   buttonIconCls="icon-skill-master"
                                   disabled={this.props.isExternalProvider && !!this.props.moduleData.providerMeetingId}
                                   clickHandler={this.showPresenterSelectionScreen}/>
                        <AppIcon ctrCls="required-field-icon" iconCls="icon-required-field"/>
                        {presenterInfo}
                    </div>}
                    {this.props.moduleData.isDraft() && !this.props.isExternalProvider && !this.props.moduleData.isLiveV2() &&
                    <div className={"input-item "}>
                        <div className="session-attendees-label label-text form-heading">
                            {S.getLocaleText("skillDetailedView.liveModuleItem.sessionModeratorLabel")}
                        </div>
                        <AppButton buttonCls="secondary-button" buttonLabel={moderatorsButtonLabel}
                                   buttonIconCls="icon-skill-master"
                                   clickHandler={this.showModeratorSelectionScreen}/>
                    </div>}
                    {this.props.isExternalProvider && this.props.user.isGameinarWidgetEnabled() && <div className={"input-item "}>
                        <SkilltronUI.util.GameinarWidget
                            isScheduled={this.props.moduleData.isScheduled()}
                            moduleType={Skilltron.model.skill.SkillModule.ModuleTypes.LIVE}
                            moduleId={this.props.moduleData.moduleId}
                            onSessionCreated={this.setGameinarDetails}
                            isPresenter={this.state.sessionPresenterId === this.props.user.userId}
                            metaInfo={JSON.parse(this.props.moduleData.metaInformation)}>
                        </SkilltronUI.util.GameinarWidget>
                    </div>}
                    <div className="button-container text-center creation-btns highlighted">
                        <SkilltronUI.util.BackNavigationControl ctrCls={"classroom-main-btn secondary-button"}
                                                                displayLabel={"common.cancelButton"}
                                                                displayType={Skilltron.model.BackNavDisplayType.BUTTON}
                                                                onBack={this.props.backToModulesListing}/>
                        <AppButton buttonLabel={saveButtonText} buttonCls="classroom-main-btn"
                                   buttonIconCls="icon-add" buttonData={this.state.moduleData}
                                   clickHandler={this.handleDraft} disabled={!this.canSaveModule()}/>
                    </div>

                </div>);
                break;
            case 2:
                if (this.state.fetchingInProgress) {
                    toRender =
                        <SkilltronUI.util.EmptyDataView ctrCls={"col-xs-12 col-lg-10 col-lg-offset-1 user-fetching"}
                                                        iconCls="icon-whiteboard"
                                                        displayMsg={S.getLocaleText("skillDetailedView.liveModuleItem.fetchingLabel")}
                                                        displayAddBtn={false}/>;
                } else {
                    var excludeUserIds = this.getModeratorAndLearnerIds();
                    var disableMessage = "";
                    if (excludeUserIds.length > 0) {
                        disableMessage = (<div
                            className={"disable-message"}>{S.getLocaleText("skillDetailedView.liveModuleItem.disabledWarningForPresenter")}</div>)
                    }
                    toRender = (<div
                        className="col-xs-12 col-lg-10 col-lg-offset-1 presenter-selection user-selection-widget-ctr">
                        <SkilltronUI.util.UserSelectionWidget key={new Date().valueOf()}
                                                              ctrCls={this.props.componentCls}
                                                              allowMultiSelect={false}
                                                              proceedButtonLabel={this.getSearchWidgetTitleProceedPresenterButtonLabel}
                                                              onProcessSelection={this.registerSessionPresenter}
                                                              selectedUsers={[{
                                                                  userId: this.state.sessionPresenterId,
                                                                  userName:this.state.sessionPresenterUserName,
                                                                  userFirstName: this.state.sessionPresenterName,
                                                                  userLastName: ""
                                                              }]}
                                                              excludeSelectedUsers={false}
                                                              userIdsToDisable={excludeUserIds}
                                                              toValidateEmailIds={this.props.isExternalProvider}
                                                              user={this.props.user}
                                                              moduleId={this.props.moduleData.moduleId}
                                                              onCancel={this.backToCreation}
                                                              extraQueryParams={{
                                                                  skillFilterInfo: {
                                                                      skillId: this.props.skillId,
                                                                      permissionIds: [Skilltron.model.CorpUser.SkillLevelPermissions.DELIVER_LIVE_MODULES]
                                                                      //Skilltron.model.CorpUser.SkillLevelPermissions.LEARNER_DELIVER_LIVE_MODULES] //commenting this permission as now we'are not supporting the learner as presenter case currently
                                                                  }
                                                              }}/>
                        {disableMessage}
                    </div>);
                }
                break;
            case 3:
                if (this.state.fetchingInProgress) {
                    toRender =
                        <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 col-lg-10 col-lg-offset-1 user-fetching"
                                                        iconCls="icon-whiteboard"
                                                        displayMsg={S.getLocaleText("skillDetailedView.liveModuleItem.fetchingLabel")}
                                                        displayAddBtn={false}/>;
                } else {
                    toRender = <SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                                              ctrCls={ctrCls}
                                                              rowsData={this.state.searchWidgetData}
                                                              identifierColumn="userId"
                                                              needHorizontalScroll={true}
                                                              isPagingNeeded={true}
                                                              defaultSelectedList={this.getModeratorIdsFromState()}
                                                              title={this.getSearchModerateWidgetTitle}
                                                              proceedButtonLabel={this.getSearchWidgetTitleProceedModeratorButtonLabel}
                                                              onProcessSelection={this.registerModeratorForModuleCreation}
                                                              onCancel={this.backToCreation}
                                                              columns={Skilltron.model.User.getUserSearchWidgetConfig()}/>;
                }
                break;
        }
        return toRender;
    },
    isPastTime: function (dateTime) {
        return (this.state.scheduledDateFrom && moment(this.state.scheduledDateFrom).isSame(moment(), "day") && (dateTime.diff(moment()) < 0))
    },
    renderPrivateSettings: function () {
        var moduleToUpdate = this.state.moduleData;
        if (moduleToUpdate.isNew() || !this.canEdit()) {
            return "";
        }
        var metaInfo = moduleToUpdate.metaInformation ? JSON.parse(moduleToUpdate.metaInformation) : null;
        moduleToUpdate.metaInformation = JSON.stringify({
            scheduledDate: moment(this.state.scheduledDateFrom + " " + this.state.scheduledTimeFromValue),
            sessionDuration: moment.duration(moment(this.state.scheduledDateFrom + " " + this.state.scheduledTimeToValue).diff(moment(this.state.scheduledDateFrom + " " + this.state.scheduledTimeFromValue))).asMinutes(),
            learnerCount: metaInfo ? metaInfo.learnerCount : 0,
            sessionPresenterId: this.state.sessionPresenterId,
            sessionPresenterUserName: this.state.sessionPresenterUserName,
            sessionPresenterName: this.state.sessionPresenterName,
            moderators: this.state.moderators,
            moderatorCount: this.state.moderatorCount,
            recordSession: this.state.recordSession,
            terminateSessionAt: this.state.terminateSessionAt,
            allowGuest: this.state.allowGuests,
            guestUrl: this.state.guestUrl,
            isReplayAccessible: this.state.isReplayAccessible,
            surveyId: metaInfo ? metaInfo.surveyId : "",
            previewUrl: metaInfo ? metaInfo.previewUrl : "",
            isPrivate: moduleToUpdate.isPrivate
        });
        var saveDownloadableOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateModuleMeta"),
            parameterString: JSON.stringify(moduleToUpdate)
        });
        return <div className="input-item col-xs-6 no-padding certificate-settings">
            <SkilltronUI.view.activity.OptionManipulator key={12} ctrCls="hidden-xs certificate-manipulator"
                                                         isOptionAllowed={this.state.moduleData.isPrivate}
                                                         optionText={S.getLocaleText("skillDetailedView.creation.privateSettingLabel")}
                                                         callBack={this.updatePrivateSettings}
                                                         saveOperation={saveDownloadableOperation}/>
        </div>;
    },

    updatePrivateSettings: function (state) {
        var module = this.state.moduleData;
        module.isPrivate = state;
        this.setState({
            moduleData: module
        });
    },
    copyGuestUrlToClipboard: function (e) {
        e.stopPropagation();
        copyToClipboard(this.state.guestUrl);
        this.setState({
            displayTransientCopiedMessage: true
        }, function () {
            var me = this;
            setTimeout(function () {
                me.setState({
                    displayTransientCopiedMessage: false
                });
            }, 4000);
        });
    },
    changeReplayAccessibilityFlag: function () {
        this.setState({
            isReplayAccessible: !this.state.isReplayAccessible
        });
    },
    backToCreation: function () {
        this.setState({
            viewMode: 1
        })
    },
    registerSessionPresenter: function (selectedPresenter) {
        var userInfo = selectedPresenter[0];
        this.setState({
            viewMode: 1,
            sessionPresenterId: parseInt(userInfo.userId),
            sessionPresenterUserName: userInfo.userName,
            sessionPresenterName: userInfo.userFullName,
            loadingState: this.props.isExternalProvider ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
        }, function () {
            if (this.props.isExternalProvider) {
                this.checkPresenterCanCreateMeeting();
            }
        });
    },
    registerModeratorForModuleCreation: function (selectedModerators) {
        var selectedModerateUsers = selectedModerators.map(function (moderator) {
            return parseInt(moderator.data.userId);
        });
        this.setState({
            viewMode: 1,
            moderators: selectedModerateUsers,
            moderatorCount: selectedModerateUsers.length
        });
    },
    getModeratorAndLearnerIds: function () {
        var userIds = [];
        this.state.moderators.forEach(function (moderatorId) {
            userIds.push(parseInt(moderatorId))
        });
        this.state.participants.forEach(function (participant) {
            userIds.push(parseInt(participant.userId));
        });
        return userIds;
    },
    getModeratorIdsFromState: function () {
        var moderatorIds = this.state.moderators.map(function (moderatorId) {
            return parseInt(moderatorId);
        });
        return moderatorIds;
    },
    getLearnerIdsFromParticipantsState: function () {
        var learnerIds = this.state.participants.map(function (participant) {
            return parseInt(participant.userId);
        });

        return learnerIds;
    },
    getSearchModerateWidgetTitle: function (totalLearnerCount) {
        return S.getLocaleText("skillDetailedView.liveModuleItem.selectFromModeratorsLabel")
            .format(totalLearnerCount);
    },
    showModeratorSelectionScreen: function () {
        this.setState({
            viewMode: 3,
            fetchingInProgress: true
        }, function () {
            this.getModeratorsUnderSkill();
        });
    },
    showPresenterSelectionScreen: function () {
        this.setState({
            viewMode: 2
        });
    },

    getModeratorsUnderSkill: function () {
        var me = this;
        var getAvailableModeratorOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getParticipantsBySkillPermissionIds"),
            parameterString: JSON.stringify({
                skillId: this.props.skillId,
                skillPermissionIds: [Skilltron.model.CorpUser.SkillLevelPermissions.MODERATE_LIVE_MODULES]
            }),
            callback: function (response) {
                response = JSON.parse(response);
                var availableModerators = [];
                var learnerIds = me.getLearnerIdsFromParticipantsState();
                response.forEach(function (presenter) {
                    if (me.state.sessionPresenterId !== parseInt(presenter.userId) && !learnerIds.contains(parseInt(presenter.userId))) {
                        availableModerators.push(presenter);
                    }
                });
                me.setState({
                    searchWidgetData: availableModerators,
                    fetchingInProgress: false
                });
            }
        });
        getAvailableModeratorOperation.submitRequest();
    },

    getPresenterName: function () {
        var sessionPresenterName = "";
        if (this.state.isPresenterCanCreateMeating && this.state.sessionPresenterId != null) {
            sessionPresenterName = "{0}{1}".format(this.state.sessionPresenterName,
                this.state.sessionPresenterId === this.props.user.userId ? S.getLocaleText("skillDetailedView.listing.currentAuthorLabel") : "");
        }
        return sessionPresenterName;
    },
    setRecordingForSession: function () {
        this.setState({
            recordSession: !this.state.recordSession
        });
    },
    setTerminateSession: function (value) {
        this.setState({
            terminateSessionAt: this.state.terminateSessionAt != null ? null : this.state.scheduledDateFrom + " " + this.state.scheduledTimeToValue
        });
    },
    getSearchWidgetTitleProceedPresenterButtonLabel: function () {
        return S.getLocaleText("common.proceed");
    },
    setAllowGuests: function () {
        this.setState({
            allowGuests: !this.state.allowGuests
        });
    },
    setAVConnection: function () {
        var avEnabled =this.state.avEnabled;
        var disableRecordSession = false;
        var recordSession = this.state.recordSession;
        if(avEnabled === true){
            disableRecordSession = true;
            recordSession= false;
        }
        this.setState({
            avEnabled: !this.state.avEnabled,
            disableRecordSession:disableRecordSession,
            recordSession:recordSession
        })
    },
    canCreateModule: function () {
        var isDefaultSelected = (this.state.scheduledDateFrom != null && this.state.scheduledTimeTo != null && this.state.scheduledTimeFrom != null && this.state.sessionPresenterId != null);
        if (isDefaultSelected && this.state.isPresenterCanCreateMeating) {
            if (moment(this.state.scheduledDateFrom + " " + this.state.scheduledTimeFromValue).isAfter(moment())) {
                return true;
            }
        }

    },
    canSaveModule: function () {
        return this.canCreateModule() && (this.state.moduleData.isScheduledDateChanged(this.state.scheduledDateFrom + " " + this.state.scheduledTimeFromValue, this.state.scheduledDateFrom + " " + this.state.scheduledTimeToValue)
            || this.state.moduleData.isSettingsChanged(this.state.recordSession, this.state.terminateSessionAt, this.state.allowGuests, this.props.moduleData.isCertificateAvailable)
            || this.state.moduleData.isModeratorChanged(this.state.moderators) || this.state.moduleData.isPresenterChanged(this.state.sessionPresenterId)
            || this.state.moduleData.isAVRequiredChanged(this.state.avEnabled));
    },
    setScheduledDateFrom: function (value) {
        this.setState({
            scheduledDateFrom: value,
            scheduledTimeTo: null,
            scheduledTimeFrom: null,
            scheduledTimeFromValue: null,
            scheduledTimeToValue: null
        });
    },
    setScheduledTimeFrom: function (data) {
        var startOfDay = moment().startOf("day");
        if (this.state.scheduledDateFrom) {
            startOfDay = moment(this.state.scheduledDateFrom).startOf("day");
        }
        var setToValue = false,
            toTime = this.state.scheduledDateFrom ? moment(this.state.scheduledDateFrom).startOf("day") : moment().startOf("day");
        if (data && toTime.add(data.value + 60, "minutes").day() == startOfDay.day()) {
            setToValue = true;
        }
        this.setState({
            scheduledTimeFrom: data ? data.value : null,
            scheduledTimeFromValue: data ? data.label : null,
            scheduledTimeTo: data && setToValue ? data.value + 60 : null,
            scheduledTimeToValue: data && setToValue ? startOfDay.add(data.value + 60, "minutes").format("HH:mm") : null
        });
    },
    setScheduledTimeTo: function (data) {
        this.setState({
            scheduledTimeTo: data ? data.value : null,
            scheduledTimeToValue: data ? data.label : null,
        });
    },
    canEdit: function () {
        return this.props.moduleData.canUserEditThisModule(this.props.user.userId);
    },
    sendUpdateRequest: function (moduleData) {
        // Ensuring additional properties are set on the object to save, for this Live module
        Skilltron.app.AppHelper.showLoadingMask({text: moduleData.isNotValidModuleProviderId() ? S.getLocaleText("skillDetailedView.creation.creationInProgress") : S.getLocaleText("skillDetailedView.creation.savingInProgress")});
        var createUrl = moduleData.isNotValidModuleProviderId() ? "api/livemodule/createLiveModule" : "api/livemodule/updateLiveModule";
        moduleData.canSendUpdateEmail = (this.state.moduleData.isScheduledDateChanged(this.state.scheduledDateFrom + " " + this.state.scheduledTimeFromValue, this.state.scheduledDateFrom + " " + this.state.scheduledTimeToValue)
            || this.state.moduleData.isPresenterChanged(this.state.sessionPresenterId));
        moduleData.learnerIds = this.getLearnerIdsFromParticipantsState();
        this.packageAddtionalDataToSave(moduleData);
        var moduleToCreate = Utils.extendIf({
            skillId: this.props.skillId,
            topicId: null, // TODO: Can be non-Null
            topicName: "Live Modules",
            isModuleVisibleToNewLearners: false
        }, moduleData);

        var me = this;
        var createModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(createUrl),
            parameterString: JSON.stringify(moduleToCreate),
            suppressEvents: this.props.isExternalProvider,
            callback: function (data) {
                me.clearCacheOnSkillAndModuleListScreen();
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data); // This will return an array with module ID and classroom session IDs. ModuleID will be in the first position.
                var createdModule = result;
                //  moduleData.consumeCreateMethodResult(createdModule);
                var meta = JSON.parse(result.metaInformation);
                moduleData.skillId = me.props.skillId;
                moduleData.lessonId = result.lessonId;
                moduleData.providerMeetingId = result.providerMeetingId;
                moduleData.metaInformation = result.metaInformation;
                if (meta !== null) {
                    moduleData.presentUrl = meta.presentUrl;
                }
                var moduleMirror = Object.assign({}, moduleData);
                moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);
                me.setState({
                    moduleData: moduleData,
                    moduleMirror: moduleMirror,
                }, function () {
                    this.props.onModuleBasicsComplete(this.state.moduleData, this.state.moduleMirror)
                });
            }
        });
        createModuleOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage = (response.error) ? response.error : S.getLocaleText("common.genericErrorMessage");
                try{
                    errorMessage = JSON.parse(response.message)
                }catch(e){}
                if(errorMessage.ErrorCode == "JS_Zoom_206"){
                    errorMessage = S.getLocaleText("skillDetailedView.creation.licensedZoomUser");
                }else if(errorMessage.ErrorCode == "JS_Zoom_210"){
                    errorMessage = S.getLocaleText("skillDetailedView.creation.enableRecordingDownload");
                }
                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
            }
        });
    },
    handleDraft: function (e, moduleData) {
        if ((!moduleData.isNotValidModuleProviderId()) &&
            this.state.moduleData.isScheduledDateChanged(this.state.scheduledDateFrom + " " + this.state.scheduledTimeFromValue, this.state.scheduledDateFrom + " " + this.state.scheduledTimeToValue)) {
            var me = this;
            var messageText = this.state.moduleData.getLearnersCount() == 0 ? S.getLocaleText("skillDetailedView.listing.liveModuleOperations.scheduleDateChangedWithoutLearners")
                : S.getLocaleText("skillDetailedView.listing.liveModuleOperations.scheduleDateChanged");
            Skilltron.app.AppHelper.showUserAlert({
                messageText: messageText,
                okButtonClickHandler: function () {
                    me.sendUpdateRequest(moduleData);
                }
            });
        }
        else {
            this.sendUpdateRequest(moduleData);
        }

    },
    setGameinarDetails:function (gameinarDetails) {
        this.setState({
            gameinarDetails:gameinarDetails
        })
    },
    packageAddtionalDataToSave: function (moduleData) {
        moduleData.logoIdentifier = LogoLoader.getLogoIdentifier();
        moduleData.isReplayAccessible = this.state.isReplayAccessible;
        //Updating only state variables and keeping other meta info as such server values, so that if new propery added it will remain untouched.
        var metaInfo = moduleData.getMetaInformationObjectBasedOnType();
        metaInfo.scheduledDate = moment(this.state.scheduledDateFrom + " " + this.state.scheduledTimeFromValue);
        metaInfo.sessionDuration = moment.duration(moment(this.state.scheduledDateFrom + " " + this.state.scheduledTimeToValue).diff(moment(this.state.scheduledDateFrom + " " + this.state.scheduledTimeFromValue))).asMinutes();
        metaInfo.sessionPresenterId = this.state.sessionPresenterId;
        metaInfo.sessionPresenterUserName = this.state.sessionPresenterUserName;
        metaInfo.sessionPresenterName = this.state.sessionPresenterName;
        metaInfo.moderators = this.state.moderators;
        metaInfo.moderatorCount = this.state.moderatorCount;
        metaInfo.recordSession = this.state.recordSession;
        metaInfo.terminateSessionAt = this.state.terminateSessionAt;
        metaInfo.allowGuest = this.state.allowGuests;
        metaInfo.guestUrl = this.state.guestUrl;
        metaInfo.isReplayAccessible = this.state.isReplayAccessible;
        metaInfo.gameinarDetails = this.state.gameinarDetails;
        metaInfo.avEnabled = this.state.avEnabled;
        metaInfo.isCertificateAvailable = this.props.moduleData.isCertificateAvailable;
        metaInfo.selectedCertificateDesign = this.props.moduleData.selectedCertificateDesign;
        metaInfo.certificateExpiry = this.state.certificateExpiry;
        moduleData.metaInformation = JSON.stringify(metaInfo);
    },

    clearCacheOnSkillAndModuleListScreen() {
        this.props.setRefreshModule({
            refreshModule: true
        })
        this.props.setRefreshSkill({
            refreshSkill: true
        })
    }
})

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshModule: (data) => dispatch(setRefreshModule(data)),
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data)),
})

SkilltronUI.view.skilldetail.ModuleBasicsView = connect(null, mapDispatchToProps)(ModuleBasicsView);

