import { exportInvalidUserAsExcel, getColumnsForExport, getExcelDataToExport, getInactiveAndEnrolledUsers, showInValidUsersAlert } from "../../../../../helpers/ExportInvalidUsersWithReasonHelper"
import { ApprovalWorkflowRequestType, ApprovalWorkflowStatus } from "../../../../../model/enum/ApprovalWorkflowEnum";
import { raiseRequestForUserBulk } from "../../../../corporate/approvalWorkflow/ApprovalWorkflowEntityMappingHelper";
import Banner from "../../../../../components/Banner";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail.designer");

SkilltronUI.view.skilldetail.designer.PublishSettings = React.createClass({
    mixins: [SkilltronUI.mixin.ProgressOperationMixin],
    propTypes: {
        moduleData: React.PropTypes.object,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onClose: React.PropTypes.func,
        areActivitiesValid: React.PropTypes.bool,
        onPublish: React.PropTypes.func,
        onPublishLater: React.PropTypes.func,
        updateModuleStateInVersionList: React.PropTypes.func,
        updateEsignature: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onPublish: Utils.emptyFn,
            onClose: Utils.emptyFn,
            onPublishLater: Utils.emptyFn,
            updateModuleStateInVersionList: Utils.emptyFn,
            updateEsignature: Utils.emptyFn
        }
    },

    getInitialState: function () {
        var moduleObject = Object.assign({}, this.props.moduleData);
        return {
            showUsersToImport: false,
            importInProgress: false,
            showUserSelection: false,
            usersForImport: [],
            selectedUsers: [],
            selectedPublishOption: 0,
            areActivitiesValid: false,
            openUserSelection: (!this.props.moduleData.autoPublish),
            publishPreference: (this.props.moduleData.isOptedPublishLater) ? 2 : 1, // 1 - Publish now 2 - Publish Later
            publishDate: this.props.moduleData.publishDate ? moment(this.props.moduleData.publishDate) : null,
            isNewSelection: true,
            initialScheduledUsers: moduleObject.scheduledPublishParticipants,
            updateKey: new Date().valueOf(),
            scheduledTimeValue: null,
            scheduledDateValue: null,
            scheduledPublishDay: null, // 1 - Today, 2 - Tomorrow. Used in the edge-case scenario of SP module with scheduled publish with Fixed Due today/tomorrow
            invalidUsersToExport: []
        }
    },

    render: function () {
        var toRender = "", clearBtn = "";
        if (!this.state.showUserSelection) {
            if (this.state.importInProgress) {
                toRender = <div className="col-xs-11 advance-setting-alert publish-alert user-selection-alert">
                    <div className="rendering-rows-ctr">
                        <div className="animated-spinner-2"/>
                        <div>{S.getLocaleText("skillDetailedView.creation.parsingExcel")}</div>
                    </div>
                </div>
            }
            else if (this.state.showUsersToImport) {
                toRender = <div className="col-xs-11 advance-setting-alert publish-alert user-selection-alert">
                    {this.renderUsersToImport()}
                </div>
            } else {
                if (this.state.publishPreference === 2) {
                    clearBtn = <AppButton buttonCls={"close-icon secondary-button"}
                                          buttonLabel={"common.clear"}
                                          clickHandler={this.clearScheduledLearners}/>
                }

                toRender = <div className="col-xs-10 advance-setting-alert publish-alert user-alert">
                    <div className={"popup-heading"}>
                        <div className={"heading-text"}>
                            {S.getLocaleText("skillDetailedView.creation.publishPopupHeading")}
                        </div>
                        <div className={"heading-close-btn"}>
                            <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"+"}
                                       clickHandler={this.props.onClose}/>
                        </div>
                    </div>
                    <div className={"setting-container"}>
                        <Scrollbars autoHide={true}>
                            {this.renderPublishingOptions()}
                        </Scrollbars>
                    </div>
                    <div className={"button-container"}>
                        {clearBtn}
                        <AppButton buttonCls={"close-icon"}
                                   disabled={!this.isValidToPublish()}
                                   buttonLabel={this.getPublishBtnText()}
                                   clickHandler={this.publishToLearners}/>
                    </div>
                </div>;
            }
        } else {
            toRender = <div className="col-xs-11 advance-setting-alert publish-alert user-selection-alert">
                {this.renderUserSelection()}
            </div>
        }
        return <div className={"setting-overlay"}>
            {toRender}
        </div>;
    },

    clearScheduledLearners: function () {
        this.props.moduleData.setScheduledParticipants([]);
        this.setState({
            publishDate: null,
            publishPreference: 1,
            selectedUsers: [],
            updateKey: new Date().valueOf()
        }, function () {
            if (this.props.moduleData.scheduleJobId !== 0) {
                var publishConfig = {
                    moduleId: this.props.moduleData.moduleId,
                    toAllLearnersUnderSkill: this.props.moduleData.autoPublish,
                    additionalLearnerIds: [],
                    selectedLearnerIds: [],
                    moduleDueDate: this.props.moduleData.moduleDueDate
                };
                publishConfig.publishDate = null;
                this.props.moduleData.setPublishDate(null);
                publishConfig.isOptedPublishLater = false;
                this.props.moduleData.setPublishLater(false);
                this.props.onPublishLater(publishConfig, false);
                this.setState({
                    isNewSelection: true
                });
            }
        });
    },

    renderPublishPreference: function () {
        return <SkilltronUI.util.RadioGroup key={this.state.publishPreference}
                                            options={this.getPublishPreferences()}
                                            onChange={this.setPublishPreference}
                                            ctrCls={"publish-preference"}
                                            value={this.state.publishPreference}/>
    },

    renderUsersToImport: function () {
        var usersForImport = this.state.usersForImport;
        var defaultUsers = this.state.selectedUsers.map(function (user) {
            return user.userId;
        }), me = this;
        var evaluatorsToExclude = this.props.moduleData.getAssignmentEvaluatorsToExclude();
        if (usersForImport.length > 0) {
            usersForImport.forEach(function (user) {
                user.isSelectable = function (data) {
                    return me.props.moduleData.authorUserId !== data.userId && !evaluatorsToExclude.contains(data.userId);
                };
                user.notSelectableReason = function (data) {
                    if (data.userStatus === 2) {
                        return S.getLocaleText("skillDetailedView.creation.selfpacedimportMessage");
                    }
                    if (data.userName.length === 0) {
                        return S.getLocaleText("admin.userAdministration.columnsEmptyAlert");
                    }
                    if (defaultUsers.contains(data.userId)) {
                        return S.getLocaleText("skillDetailedView.creation.existsWaring");
                    }
                    if (me.props.moduleData.authorUserId === data.userId) {
                        return S.getLocaleText("moduleDetailedView.modulepublish.moduleAuthor");
                    }
                    if (evaluatorsToExclude.contains(data.userId)) {
                        return S.getLocaleText("assignmentView.assignmentSettings.evaluatorwarning");
                    }
                    return "";
                };
            });
            return (<SkilltronUI.util.SearchWidget ctrCls={""}
                                                   rowsData={this.state.usersForImport}
                                                   identifierColumn="userId"
                                                   needHorizontalScroll={true}
                                                   onRecordSetRendered={this.fetchAndUpdateUDFValuesForUsers}
                                                   isPagingNeeded={true}
                                                   title={this.getSearchWidgetTitle}
                                                   proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                                                   onProcessSelection={this.setSelectedUsers}
                                                   onCancel={this.hideUserImport}
                                                   columns={Skilltron.model.User.getUserSearchWidgetConfig()}/>);
        }
    },

    renderPublishingOptions: function () {
        var publishOptionHeading = "", userSelectionCls = (this.state.openUserSelection) ? "" : " hide";
        if (this.props.moduleData.autoPublish) {
            publishOptionHeading = <SkilltronUI.util.Checkbox
                checkBoxLabel={"Add more users"}
                onCheckboxChange={this.setPublishSectionState}
                checked={this.state.openUserSelection}
                cls={"setting-row lock-settings"}/>
        } else {
            publishOptionHeading = S.getLocaleText("skillDetailedView.creation.publishOptionHeading");
        }

        return <div className={"publish-options"}>
            {this.renderPublishPreference()}
            {(this.props.moduleData.isFixedDueDate && (moment(this.props.moduleData.moduleDueDate).subtract(5, "minutes").diff(moment(), 'days', true)) <= 1) && this.renderFixedDueDateText()}
            {this.renderPublishPreferenceDetail()}
            <div className={"settings-group mandatory-settings"}>
                <div className={"settings-heading"}>
                    {publishOptionHeading}
                </div>
                <div className={"settings-rows " + userSelectionCls}>
                    <SkilltronUI.util.RadioGroup key={this.state.selectedPublishOption}
                                                 options={this.getOptionsForPublish()}
                                                 onChange={this.setPublishOption}
                                                 ctrCls={"publish-setting"}
                                                 value={this.state.selectedPublishOption}/>
                </div>
            </div>
            {this.renderEnrollmentRestrictionBanner()}
        </div>;
    },


    setPublishSectionState: function () {
        var state = !this.state.openUserSelection;
        this.setState({
            openUserSelection: state
        }, function () {
            if (!state) {
                this.setState({
                    selectedPublishOption: 0,
                    selectedUsers: []
                });
            }
        });
    },

    renderFixedDueDateText: function () {
        var fixedDate = moment(this.props.moduleData.moduleDueDate).isSame(moment(), "day") ? S.getLocaleText("dateFilterOption.today") : S.getLocaleText("dateFilterOption.tomorrow");
        var fixedTime = moment(this.props.moduleData.moduleDueDate).format("hh:mm a");
        var fixedDueText = S.getLocaleText("moduleDetailedView.modulepublish.fixedDateLabel").format(fixedDate, fixedTime);
        return(<div className="fixed-due-date">
            <div className="due-text">{fixedDueText}</div>
        </div>);
    },

    renderPublishPreferenceDetail: function () {
        var selfEnrollmentText = "", pushEnrollmentText = "";
        var isSelfEnrolableForTarget = this.isSelfEnrollmentForTarget();
        var isAutoPublishForTarget = this.isAutoPublishForTarget();
        if (this.props.moduleData.discoverabilityData.isSelfEnrollmentAllowed) {
            var selfEnrollmentLabel = S.getLocaleText("moduleDetailedView.modulepublish.discoverableLabel");
            if (isSelfEnrolableForTarget) {
                selfEnrollmentLabel += S.getLocaleText("moduleDetailedView.modulepublish.meetsTargetCriteria");
            }
            selfEnrollmentText = <div className={"selfenrollment-text"}>
                {selfEnrollmentLabel}
            </div>;
        }
        if (this.props.moduleData.autoPublish) {
            var pushEnrollmentLabel="";
            var learnerText = this.props.moduleData.skillLearnerCount === 1 ? S.getLocaleText("common.learner") :
                S.getLocaleText("common.learners");
            if (isAutoPublishForTarget) {
                pushEnrollmentLabel = S.getLocaleText("moduleDetailedView.modulepublish.targetskillpublish");
                pushEnrollmentLabel += S.getLocaleText("moduleDetailedView.modulepublish.targetCriteria");
            }
            pushEnrollmentText = pushEnrollmentLabel !== "" && <div className={"selfenrollment-text"}>
                {pushEnrollmentLabel}
            </div>;
        }
        return (selfEnrollmentText !== "" || pushEnrollmentText !== "") && <div className={"user-detail-by-publish-setting"}>
            {pushEnrollmentText}
            {selfEnrollmentText}
        </div>
    },

    isAutoPublishForTarget: function () {
        return (this.props.moduleData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.BOTH || this.props.moduleData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.PUSH_ONLY);
    },

    isSelfEnrollmentForTarget: function () {
        return (this.props.moduleData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.BOTH || this.props.moduleData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY);
    },

    getOptionsForPublish: function () {
        var publishOptions = [
            {
                value: 2,
                label: S.getLocaleText("moduleDetailedView.modulepublish.selectedacrosscompany"),
                content: (<div className={"selection-button-container"}>
                    <AppButton buttonCls={"user-selection-btn secondary-button"}
                               buttonLabel={S.getLocaleText("moduleDetailedView.modulepublish.selectLearnerBtnText")}
                               buttonData={2}
                               clickHandler={this.openUserSelection}/>
                    {(this.state.selectedPublishOption === 2) ? this.getProfileImagesOfFirstThree(this.state.selectedUsers) : ""}
                </div>)
            },
            {
                value: 3,
                label: S.getLocaleText("skillDetailedView.creation.importingUsers"),
                content: (<div className={"selection-button-container"}>
                    <SkilltronUI.util.UserImportButton
                        ctrCls={"user-selection-btn add-participant-btn secondary-button"}
                        buttonLabel={S.getLocaleText("skillDetailedView.creation.importUsersLabel")}
                        buttonData={3}
                        clickHandler={this.openFileSelector}
                        toolTipLabel={S.getLocaleText("skillDetailedView.creation.downloadUserImportTemplate")}/>
                    {(this.state.selectedPublishOption === 3) ? this.getProfileImagesOfFirstThree(this.state.selectedUsers) : ""}
                </div>)
            }
        ];

        if (!this.props.moduleData.autoPublish) {
            publishOptions.splice(0, 0, {
                value: 1,
                label: S.getLocaleText("moduleDetailedView.modulepublish.selectedUnderSkill"),
                content: (<div className={"selection-button-container"}>
                    <AppButton buttonCls={"user-selection-btn cancellation secondary-button"}
                               buttonLabel={S.getLocaleText("moduleDetailedView.modulepublish.selectLearnerBtnText")}
                               clickHandler={this.openUserSelection}
                               buttonData={1}/>
                    {(this.state.selectedPublishOption === 1) ? this.getProfileImagesOfFirstThree(this.state.selectedUsers) : ""}
                </div>)
            });
        }
        return publishOptions;
    },

    getPublishPreferences: function () {
        var datePicker = "", learnerCount = "", publishPrefAddTxt = "";
        if (this.state.publishPreference === 2) {
            if (this.props.moduleData.scheduledPublishParticipants.length > 0) {
                var isAutoPublish = this.isAutoPublishForTarget();
                if (isAutoPublish || this.props.moduleData.autoPublish) {
                    publishPrefAddTxt = S.getLocaleText("common.and");
                }
                var cnt = this.props.moduleData.scheduledPublishParticipants.length;
                var countText = "{0} {1}".format(cnt, cnt === 1 ? S.getLocaleText("common.learner") : S.getLocaleText("common.learners"));
                learnerCount = <div className={"learner-count"}>
                    {S.getLocaleText("common.to")}
                    <span className={"count-value"} onClick={this.openExistingMappings}>
                        {countText}
                    </span>
                    <span className={"publish-text-add"}>
                        {publishPrefAddTxt}
                    </span>
                </div>
            }
            var maxDate;
            if (this.props.moduleData.isFixedDueDate) {
                maxDate = this.props.moduleData.moduleDueDate;
            }
            var dateTime = "", now = moment();
            if ((this.props.moduleData.isFixedDueDate && (moment(this.props.moduleData.moduleDueDate).subtract(5,"minutes").diff(now, 'days')) >= 1)|| !this.props.moduleData.isFixedDueDate) {
                dateTime = <SkilltronUI.util.DateTimePicker ctrCls="module-due-date"
                    placeholder={S.getLocaleText("common.dateAndTime")}
                    disallowPastDateSelection={true}
                    timeInterval={(15 * 60)}
                    maxDateValue={maxDate}
                    initialValue={this.state.publishDate}
                    onDateChange={this.setPublishDate}
                    autoClose={false}
                    autoOpenOnValidation={false} />
            }
            else {
                var timeDropdownFromOptions = [], timeDropdownFromOptionsToday = [],timeDropdownFromOptionsTomorrow=[],dateDropdownFromOptions=[], min = 15, mod = moment().minutes() % min, tempMoment;
                var dur = moment.duration(moment(maxDate).diff(now));
                var totalMinutes = dur.asMinutes();
                dateDropdownFromOptions.push({
                    value: 1,
                    label: S.getLocaleText("dateFilterOption.today")
                });
                if (mod !== 0) {
                    min = min - mod;
                }
                if (totalMinutes / 15 > 1) {
                    tempMoment = (mod === 0) ? moment().add(15, "minutes") : moment().add(min, "minutes");
                    timeDropdownFromOptions.push({
                        value: tempMoment,
                        label: tempMoment.format("HH:mm")
                    });
                }
                for (var hour = 1; hour < totalMinutes / 15-1 ; hour++) {
                    tempMoment = moment(tempMoment).add(15, "minutes");
                    if (tempMoment.format("HH:mm") == "00:00") {     
                        dateDropdownFromOptions.push({
                            value: 2,
                            label: S.getLocaleText("dateFilterOption.tomorrow")
                        });
                        timeDropdownFromOptionsToday = timeDropdownFromOptions;
                        timeDropdownFromOptions = [];
                    }
                    timeDropdownFromOptions.push({
                        value: tempMoment,
                        label: tempMoment.format("HH:mm")
                    });
                }
                if(timeDropdownFromOptionsToday.length>0){
                    timeDropdownFromOptionsTomorrow=timeDropdownFromOptions;
                }
                else
                {
                    timeDropdownFromOptionsToday=timeDropdownFromOptions;
                }
                
                var optionRenderer = function (dropdownItem) {
                    return (<div className="user-context-item hidden-xs ">
                        <div className="item-text">{dropdownItem.label}</div>
                    </div>);
                };
                var optionsResult=[];
                if (this.state.scheduledPublishDay===1)
                {
                    optionsResult=timeDropdownFromOptionsToday;
                }
                else{
                    optionsResult=timeDropdownFromOptionsTomorrow;
                }
                dateTime = <div className="same-due-date">
                        <SelectControl onChange={this.setScheduledDate}
                            optionRenderer={optionRenderer}
                            value={this.state.scheduledDateValue}
                            options={dateDropdownFromOptions} />
                       {this.state.scheduledDateValue&&
                            <div className="time-picker">
                        <div className="due-date-at">{S.getLocaleText("moduleDetailedView.modulepublish.atLabel")}</div>
                                <SelectControl onChange={this.setScheduledTime}
                                optionRenderer={optionRenderer}
                                value={this.state.scheduledTimeValue}
                                options={optionsResult} />
                            </div>
                        }
                </div>
            }
            datePicker = <div className={"selection-button-container"} key={this.state.updateKey}>
                <div className={"due-date"}>
                    {dateTime}
                </div>
                {learnerCount}
            </div>;
        }
        return [
            {
                value: 1,
                label: S.getLocaleText("moduleDetailedView.modulepublish.publishnow")
            },
            {
                value: 2,
                label: S.getLocaleText("moduleDetailedView.modulepublish.publishlater"),
                content: datePicker
            }];
    },

    setScheduledTime: function (data) {
        this.setState({
            publishDate: data ? data.value : null,
            scheduledTimeValue: data ? data : null,
        });
    },
    setScheduledDate: function (data) {
        this.setState({
            scheduledDateValue: data ? data : null,
            scheduledPublishDay: data ? data.value : null
        });
        if(this.state.scheduledTimeValue){
            this.setState({
                scheduledTimeValue:null
            });
        }
    },

    openExistingMappings: function () {
        this.setState({
            showUserSelection: true,
            isNewSelection: false
        });
    },

    setPublishPreference: function (selectedOption) {
        this.setState({
            publishPreference: selectedOption.value,
            selectedUsers: [],
            isOptedPublishLater: (selectedOption.value === 2),
            scheduledTimeValue:null,
            scheduledDateValue:null
        });
    },

    setPublishDate: function (publishDate) {
        publishDate = this.roundOffPublishDate(publishDate);
        this.setState({
            publishDate: publishDate
        });
    },

    roundOffPublishDate: function (publishDate) {
        var roundedDateTime = Math.ceil(moment(publishDate).minutes() / 15) * 15; // Schedule job will expect the time should be at 15mins interval
        publishDate = moment(publishDate).set("minute", roundedDateTime);
        return publishDate;
    },

    setPublishOption: function (selectedOption) {
        this.setState({
            selectedPublishOption: selectedOption.value,
            selectedUsers: (this.state.selectedPublishOption !== selectedOption.value) ? [] : this.state.selectedUsers
        });
    },

    getProfileImagesOfFirstThree: function (userCollection) {
        var toRender = "";
        if (userCollection.length > 0) {
            var profileImages = [];
            var limit = (userCollection.length > 3) ? 3 : userCollection.length;
            for (var iterator = 0; iterator < limit; iterator++) {
                var user = userCollection[iterator];
                profileImages.push(user.profilePic ?
                    <div className="round-thumbnail"
                         style={{backgroundImage: "url({0})".format(Skilltron.app.SimpleFileHelper.getThumbnailUrl(user.profilePic))}}/> :
                    <div className="round-thumbnail user-thumbnail"
                         title={S.getLocaleText("topBar.tooltipMessagess.profile")}>
                        <div className="thumbnail-name">
                            {Skilltron.model.User.getProfileAlias(user.userFullName)}
                        </div>
                    </div>);
            }
            toRender = <div className={"selection-list skill-user-thumbnail-list"}>
                {profileImages}
                {userCollection.length > 3 ? S.getLocaleText("skillDetailedView.creation.importMorethan3Users").format(userCollection.length - 3) : ""}
            </div>;
        }
        return toRender;
    },

    openFileSelector: function () {
        if (!this.state.localFileSelector) {
            var allowedFileTypes = ["xls", "xlsx"];
            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelected,
                onFileSelectionFailed: this.props.onFileSelectionFailed
            });
            this.setState({
                selectedPublishOption: 3,
                selectedUsers: (this.state.selectedPublishOption !== 3) ? [] : this.state.selectedUsers,
                localFileSelector: localFileSelector
            }, function () {
                localFileSelector.openFileBrowser();
            });
        } else {
            this.setState({
                fileSelectionFailureMessage: null
            }, function () {
                this.state.localFileSelector.openFileBrowser();
            });
        }
    },

    onLocalFileSelected: function () {
        var me = this;
        this.setState({
            importInProgress: true
        }, function () {
            var parseUserListOperation = new Heuristix.AjaxFileUploader({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/importUserForModule/{0}/{1}?canReturnInvalidUsers={2}".format(this.props.moduleData.moduleId, this.props.moduleData.skillId, true)),
                fileObj: this.state.localFileSelector.getFile(),
                callback: function (parseResponse) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                    var parsedResult = JSON.parse(result); // parsedResult contains a stringified object
                    if (parsedResult !== "[]" && parsedResult.message !== "[]") {
                        var resultUsers = JSON.parse(parsedResult), usersForImport = [];
                        resultUsers.forEach(userData => {
                            //var userObject = new Skilltron.model.User(userData);
                            usersForImport.push(userData);
                        });
                        const { validUsers, inactiveUsers, invalidUsers } = getInactiveAndEnrolledUsers(usersForImport);

                        if (!validUsers.length || inactiveUsers.length > 0) {
                            me.setState({
                                invalidUsersToExport: invalidUsers,
                                showUsersToImport: false,
                                importInProgress: false
                            }, () => {
                                showInValidUsersAlert(invalidUsers, me.exportInvalidUsersToExcel);
                            })
                        } else {
                            me.setState({
                                usersForImport: validUsers,
                                showUsersToImport: true,
                                importInProgress: false
                            });
                        }
                        
                    } else {
                        me.setState({
                            importInProgress: false
                        }, function () {
                            if(parsedResult.message === "[]"){
                                Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.emptyExcel")}); 
                            }
                            else{
                                Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.importUserAlert")});
                            }
                        });
                    }
                }
            });
            parseUserListOperation.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    var response = JSON.parse(responseText);
                    var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                    me.setState({
                        inviteesListParsingInProgress: false
                    }, function () {
                        Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                    });
                }
            });
        });
    },
    
    exportInvalidUsersToExcel () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.exportingInProgress")
        });

        exportInvalidUserAsExcel({
            excelFields: getColumnsForExport(),
            data: getExcelDataToExport(this.state.invalidUsersToExport),
            workSheetName: "Invalid-Users"
        })
    },

    openUserSelection: function (e, selectedOption) {
        this.setState({
            showUserSelection: true,
            isNewSelection: true,
            selectedPublishOption: selectedOption,
            selectedUsers: (this.state.selectedPublishOption !== selectedOption) ? [] : this.state.selectedUsers
        });
    },

    hideUserSelection: function () {
        this.setState({
            showUserSelection: false
        });
    },

    hideUserImport: function () {
        this.setState({
            showUsersToImport: false
        });
    },

    renderUserSelection: function () {
        var toRender = "";
        if (this.state.showUserSelection) {
            var selectedUsers = this.state.selectedUsers;
            var queryParams = {
                restrictToMyUsers: this.props.user.isRestrictedAdminUser()
            };
            if (this.state.publishPreference === 2) {
                queryParams.contextType = Skilltron.model.CorpUser.LearningContextTypes.MODULE;
                if (this.state.isNewSelection) {
                    queryParams.contextId = this.props.moduleData.moduleId;
                }
                else {
                    queryParams.inclusiveContextId = this.props.moduleData.moduleId;
                    selectedUsers = this.props.moduleData.scheduledPublishParticipants.map(function (participantId) {
                        return {userId: participantId};
                    });
                }
            }
            var usersToExclude = this.props.moduleData.getAssignmentEvaluatorsToExclude(),
                moduleId = this.props.moduleData.moduleId;
            if (this.state.selectedPublishOption === 1) {
                queryParams.skillFilterInfo = {
                    skillId: this.props.moduleData.skillId,
                    permissionIds: [Skilltron.model.CorpUser.SkillLevelPermissions.LEARNING_SKILLS]
                };
            } else if (this.state.selectedPublishOption === 2) {
                queryParams.fetchAllLearners = true;
                //  Commenting this, since this should be done without hardcoding 
                /*if (this.props.moduleData.autoPublish) {
                    queryParams.skillFilterInfo = {
                        skillId: this.props.moduleData.skillId,
                        skillRoleName: "Learner" // Hardcoded as Learner since it's the default role name
                    }
                }*/
            }

            if (this.canExcludeSkillLearners()) {
                queryParams.skillFilterInfo = {
                    ...(queryParams.skillFilterInfo || {}),
                    skillId: this.props.moduleData.skillId,
                    skillRoleName: "Learner"
                };
            }

            toRender = <SkilltronUI.util.UserSelectionWidget key={this.props.moduleData.skillId}
                                                             ctrCls=""
                                                             onProcessSelection={this.setSelectedUsers}
                                                             user={this.props.user}
                                                             userIdsToExclude={usersToExclude}
                                                             moduleId={moduleId}
                                                             selectedUsers={selectedUsers}
                                                             proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                                                             onCancel={this.hideUserSelection}
                                                             extraQueryParams={queryParams}
                                                             toIncludeTeamFilter={true}
                                                             excludeLockedUsers={true}/>
        }
        return toRender;
    },

    isWorkflowMappedToModule: function() {
        let { approvalWorkflowId, approvalWorkflowRequestType, approvalWorkflowStatus } = this.props.moduleData;
        return approvalWorkflowId 
            && approvalWorkflowStatus === ApprovalWorkflowStatus.ACTIVE
            && (approvalWorkflowRequestType === ApprovalWorkflowRequestType.PUSH || approvalWorkflowRequestType === ApprovalWorkflowRequestType.BOTH)
    },

    addUsersForApproval: function () {
        if(this.state.selectedUsers.length > 0) {
        
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("moduleDetailedView.modulepublish.updatinglearners")
            });

            let { approvalWorkflowId, moduleId, name, moduleCost } = this.props.moduleData;
            var learners = this.state.selectedUsers.map(function (learner) {
                return learner.userId;
            });

            var payload = {
                workflowId: approvalWorkflowId,
                userIds: learners,
                entityId: moduleId,
                entityName: name,
                entityType: this.props.moduleData.getEntityModuleType(),
                raisedRequestType: Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.PUSH,
                cost: moduleCost,
                timezoneOffsetInMins: new Date().getTimezoneOffset()
            }

            raiseRequestForUserBulk(payload)
                .then(response => {
                    if(response) {
                        Skilltron.app.AppHelper.hideLoadingMask();
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: S.getLocaleText("approvalWorkflow.addedToPendingApproval")
                        })
                    }
                })
        }
    },

    publishToLearners: function () {
        var isNotPastDueDate = (this.props.moduleData.moduleDueDate && moment(this.props.moduleData.moduleDueDate) > moment());
        if ((this.state.publishPreference === 2 && (this.state.publishDate && moment(this.state.publishDate) > moment()) && (!this.props.moduleData.isFixedDueDate || isNotPastDueDate)) || isNotPastDueDate) {
            var me = this;

            var learners = this.state.selectedUsers.map(function (learner) {
                return learner.userId;
            });

            if (this.state.publishPreference === 2) {
                var selectedUserIds = this.state.selectedUsers.map(function (learner) {
                    return learner.userId;
                });
                if (this.state.isNewSelection) {
                    var existingLearners = this.props.moduleData.scheduledPublishParticipants;
                    // Removing the unselected users
                    existingLearners.findAndRemove(function (userId) {
                        return !me.state.initialScheduledUsers.contains(userId) && !selectedUserIds.contains(userId);
                    });
                    // Removing duplicates
                    var userSelections = selectedUserIds.filter(function (userId) {
                        return !existingLearners.contains(userId);
                    }, this);
                    learners = existingLearners.concat(userSelections);
                } else {
                    learners = selectedUserIds;
                }
            }

            var publishConfig = {
                moduleId: this.props.moduleData.moduleId,
                toAllLearnersUnderSkill: this.props.moduleData.autoPublish,
                additionalLearnerIds: [],
                selectedLearnerIds: learners,
                moduleDueDate: this.props.moduleData.moduleDueDate
            };

            if(this.isWorkflowMappedToModule()){
                publishConfig.selectedLearnerIds = []
            }

            if (this.state.publishPreference === 1) {
                var learnersToPublish = this.props.moduleData.autoPublish ? this.props.moduleData.skillLearnerCount + learners.length : learners.length;
                if (learnersToPublish > 500) {
                    me.props.onClose();
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("moduleDetailedView.modulepublish.backgroundPublishMsg")
                    });
                    this.publishModuleAsync(publishConfig);
                } else {
                    this.checkEsignatureAndPublishModule(publishConfig);
                }
            } else {
                publishConfig.publishDate = moment(this.state.publishDate);
                me.props.moduleData.setPublishDate(moment(this.state.publishDate));
                publishConfig.isOptedPublishLater = true;
                me.props.moduleData.setPublishLater(true);
                me.props.onPublishLater(publishConfig, false);
                me.setState({
                    isNewSelection:true
                });
            }
        } else {
            if (typeof this.props.moduleData.moduleDueDate === "undefined" || this.props.moduleData.moduleDueDate === null || this.props.moduleData.moduleDueDate === "") {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("moduleDetailedView.modulepublish.defineDueDateMsg")
                });
            } else {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("moduleDetailedView.modulepublish.invalidDueDate")
                });
            }
        }
    },

    checkEsignatureAndPublishModule : function (publishConfig){
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.modulepublish.publishingInProgress")
        });
        this.props.updateEsignature(() => me.publishModule(publishConfig));
    },

    publishModule: function (publishConfig) {
        var me  =  this;
        var apiUrl = "api/module/publishselfpacedmodule";
        var publishModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiUrl),
            parameterString: JSON.stringify(publishConfig),
            callback: function (data) {
                me.onPublish();
                if(me.isWorkflowMappedToModule()) {
                    me.addUsersForApproval();
                }
            }
        });
        publishModuleOperation.submitRequest();
    },

    publishModuleAsync: function (publishConfig) {
        this.props.updateEsignature();
        this.initiateGenericProcess(publishConfig, "ModulePublish-{0}".format(publishConfig.moduleId), "publishSelfPacedModule", this.onPublish)
    },

    onPublish: function () {
        const { moduleData, onClose, updateModuleStateInVersionList,user,onPublish} = this.props;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        moduleData.setState(Skilltron.model.skill.SkillModule.States.PUBLISHED);
        setTimeout(()=>{
            onClose();
            onPublish();
            Skilltron.app.AppHelper.hideLoadingMask();
        },0)
        if(moduleData?.isVersionEnabled && versionConfig?.isVersionEnabled){
            updateModuleStateInVersionList(Skilltron.model.skill.SkillModule.States.PUBLISHED)
        }
    },

    getSearchWidgetTitleProceedButtonLabel: function (selectedLearnerCount) {
        return S.getLocaleText("skillDetailedView.addLearners.searchWidgetProceedButton", null, selectedLearnerCount)
            .format(selectedLearnerCount);
    },

    setSelectedUsers: function (selectedLearners) {
        var me = this;
        if (this.state.showUsersToImport) {
            selectedLearners = selectedLearners.map(function (learner) {
                return learner.data;
            });
        }
        if (this.state.publishPreference === 2) {
            if (!this.state.isNewSelection) {
                this.props.moduleData.setScheduledParticipants(selectedLearners.map(function (learner) {
                    return learner.userId;
                }));
            }
        }
        this.setState({
            selectedUsers: selectedLearners
        }, function () {
            this.hideUserSelection();
            this.hideUserImport();
        });
    },

    getPublishBtnText: function () {
        if (this.state.publishPreference === 1) {
            var learnerCount = this.state.selectedUsers.length;
            if (this.props.moduleData.autoPublish && !this.isAutoPublishForTarget()) {
                learnerCount += this.props.moduleData.skillLearnerCount;
            }
            return (this.state.selectedPublishOption === 0 || this.state.selectedUsers.length === 0) ? S.getLocaleText("moduleDetailedView.modulepublish.publishButton") : S.getLocaleText("moduleDetailedView.modulepublish.publishToUsersButton").format(learnerCount, learnerCount === 1 ? "User" : "Users");
        } else {
            return S.getLocaleText("common.saveButton");
        }
    },

    isValidToPublish: function () {
        var isValidModuleToPublish = false;
        var isValidToPublishNow = (this.state.selectedPublishOption === 0 || this.state.selectedUsers.length > 0) && this.props.areActivitiesValid;
        if (this.state.publishPreference === 1) {
            isValidModuleToPublish = isValidToPublishNow;
        } else {
            isValidModuleToPublish = isValidToPublishNow && (this.state.publishDate && moment(this.state.publishDate) > moment());
        }
        return isValidModuleToPublish;
    },

    canExcludeSkillLearners () {
        const moduleData = this.props.moduleData;
        const { PUSH_ONLY, BOTH } = Skilltron.model.skill.SkillModule.TargetAudienceOptions;
        return moduleData?.isDraft()
                && moduleData?.autoPublish 
                && moduleData?.targetAudienceFor !== PUSH_ONLY
                && moduleData?.targetAudienceFor !== BOTH;
    },

    /**
     * Renders learner restriction message in older versions on publishing greater than 1 versions
     */
    renderEnrollmentRestrictionBanner(){
        const {moduleData = {}, user = {}} = this.props;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        const canShowBanner = versionConfig?.isVersionEnabled && moduleData.isVersionedModule() && moduleData.getVersionListCount() > 1;

        if(canShowBanner){
            const sanitizedText = S.getLocaleText("versioning.trainerView.versionPublishSettingsInfo").sanitizeForXSS();
            const bannerMsg = <div dangerouslySetInnerHTML={{ __html: sanitizedText }}></div>

            return (
                <Banner
                    bannerMsg = {bannerMsg}
                    ctrCls={"versioning-ctr version-publish-settings-banner"}
                />
            )
        }
    }

});
