Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.ActivityViewControlsMixin = {

    getInitialState: function () {
        return {
            currentLanguage: "en",
            isSettingPopOpened: false,
            isReviewSubmissionPopOpened: false
        };
    },

    componentDidMount: function () {
        Skilltron.app.AppHelper.bind("corporateflow:onActivitySettingClose", this.onSettingClose, this);
        Skilltron.app.AppHelper.bind("corporateflow:onActivitySave", this.checkFirstActivityAndOpenSettings, this);
        Skilltron.app.AppHelper.bind("corporateflow:updateActivityDetails", this.updateActivityDetails, this);
        Skilltron.app.AppHelper.bind("corporateflow:onActivityNameChange", this.updateActivityName, this);
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("corporateflow:onActivitySettingClose", this.onSettingClose, this);
        Skilltron.app.AppHelper.unbind("corporateflow:onActivitySave", this.checkFirstActivityAndOpenSettings, this);
        Skilltron.app.AppHelper.unbind("corporateflow:updateActivityDetails", this.updateActivityDetails, this);
        Skilltron.app.AppHelper.unbind("corporateflow:onActivityNameChange", this.updateActivityName, this);
    },

    renderLanguageSelector: function () {
        var isSkillMaster = this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER,
            canEdit = (isSkillMaster && ((this.state.moduleData.isSelfPaced() && this.state.moduleData.isDraft() && this.props.user.canAddSelfPacedModules()) || this.state.moduleData.isClassRoomModule() || this.state.moduleData.isLiveModule()) && this.canEdit());
        var languageSelector = "";
        var contentLanguages = this.props.user.getAllowedContentLanguages();
        if ((contentLanguages.length > 0 && this.state.selectedActivity.activityType !== Skilltron.model.Activity.ActivityTypes.ASSIGNMENT) && !this.state.moduleData.isLiveModule()) {
            var activities = this.state.moduleData.activities;
            var me = this;
            var contentLanguageOptions = Skilltron.app.AppHelper.getLanguageOptions();
            var options = [];
            contentLanguages.forEach(function (language) {
                var selectedLanguageActivity = activities.find(function (activity) {
                    return (activity.contentLanguage === language && activity.groupId === me.state.selectedActivity.groupId);
                });
                var languageOption = contentLanguageOptions.find(function (lang) {
                    return lang.lang === language;
                });
                if (!canEdit) {
                    if (selectedLanguageActivity && selectedLanguageActivity.isValid) {
                        if (languageOption) {
                            options.push({value: language, label: languageOption.display});
                        }
                    }
                } else {
                    if (languageOption) {
                        options.push({value: language, label: languageOption.display});
                    }
                }
            });

            var optionRenderer = function (dropdownItem) {
                var selectedLanguageActivity = activities.find(function (activity) {
                    return (activity.contentLanguage === dropdownItem.value && activity.groupId === me.state.selectedActivity.groupId);
                });
                var validIndicator = "";
                if (selectedLanguageActivity) {
                    var validCls = "in-valid-indicator";
                    if (selectedLanguageActivity.isValid) {
                        validCls = "valid-indicator";
                    }
                    validIndicator = <span className={validCls}>{"•"}</span>;
                }
                return (
                    <div className={"language-item "}>
                        {validIndicator}
                        <div className="item-text">
                            {dropdownItem.label}
                        </div>
                    </div>);
            };

            const disableLanguageSelection = this.disableLanguageSelection();
            const selectControlDisableClassName = disableLanguageSelection ? "language-selection-select-disabled": "";

            languageSelector = <SelectControl name="form-field-name"
                                              className={`profile-option-dropdown ${selectControlDisableClassName}`}
                                              value={this.state.currentLanguage}
                                              clearable={false}
                                              searchable={false}
                                              optionRenderer={optionRenderer}
                                              disabled={disableLanguageSelection}
                                              options={options}
                                              onChange={this.onLanguageSelection}/>;
        }
        return languageSelector;
    },

    setIsInFlashcardEditTheme (value) {
        this.setState({
            isInFlashCardEditTheme: value
        })
    },

    renderActivityViewControls: function () {
        var activityViewControls;

        var settingActiveCls = this.state.isSettingPopOpened ? "active" : "";
        var checkIfAnalyticsRequired = this.checkIfAnalyticsRequired();
        const editable = this.state.moduleData.isDraft() || this.state.moduleData.isInReOpenedState() || this.state.moduleData.isReopened;
        activityViewControls = <div className={"activity-view-container"}>
            {(this.props.user.isAutoTranslateForContentEnabled())
                && (this.state.moduleData.isClassRoomModule() || editable)
                && !this.state.moduleData.isLiveModule()
                && (this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ || this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.FLASHCARD)
                && (<AppButton
                        buttonLabel={S.getLocaleText("flashCardView.addTranslate")}
                        buttonCls={"auto-translate"}
                        disabled={this.state.selectedActivity.isNew() || (this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.FLASHCARD && this.state?.isInFlashCardEditTheme)}
                        clickHandler={this.showLanguageSelectionModal}/>)
            }
            {this.renderLanguageSelector()}
            <AppButton buttonIconCls="icon-settings"
                       disabled={this.state.selectedActivity.isNew()}
                       buttonCls={"activity-setting {0}".format(settingActiveCls)}
                       clickHandler={this.onSettingClick}/>
            {this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT ?
                <AppButton buttonIconCls="icon-review-submissions"
                           disabled={this.state.currentActivityData ? !this.state.currentActivityData.isAssignmentLaunched() : true}
                           buttonCls={"analytics-btn"}
                           clickHandler={this.onReviewSubmissionClick}/> : ""}
            {checkIfAnalyticsRequired ? <AppButton buttonIconCls="corp-analytics-icon-18"
                                                   isNewIcon={true}
                                                   disabled={this.checkIfAnalyticsDisabled()}
                                                   buttonCls={"analytics-btn "}
                                                   clickHandler={this.onAnalyticsClick}/> : ""}
        </div>

        return activityViewControls;
    },

    disableLanguageSelection () {
      const {isFileUploadInProgress = false} = this.state;
      return isFileUploadInProgress;
    },

    showLanguageSelectionModal () {
        Skilltron.app.AppHelper.fire("languageSelectionPopup:show", this);
    },

    checkIfAnalyticsDisabled: function () {
        if (this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT) {
            return this.state.currentActivityData ? !this.state.currentActivityData.isAssignmentLaunched() : true
        } else {
            var analyticsDisabled = true;
            if (this.state.moduleData.isSelfPaced()) {
                analyticsDisabled = this.state.moduleData.isDraft() || (this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.VIDEO && this.isActivityNotConsumed())
            }
            else if (this.state.moduleData.isLiveModule()) {
                analyticsDisabled = this.state.moduleData.isDraft() || this.state.selectedActivity.isNew();
            }
            else if (this.state.moduleData.isClassRoomModule()) {
                analyticsDisabled = this.state.selectedActivity.activityType !== Skilltron.model.Activity.ActivityTypes.INTERACTIVE && this.isActivityNotConsumed();
            }
            return analyticsDisabled;
        }
    },

    isActivityNotConsumed: function(){
        var activities = this.state.moduleData.activities;
        var sameGroupConsumedActivities = activities.filter(function (activity) {
            return ((activity.groupId === this.state.selectedActivity.groupId) && activity.isConsumed);
        }, this);

        return sameGroupConsumedActivities.length === 0;
    },

    onSettingClick: function () {
        this.setState({
            isSettingPopOpened: true
        }, () => {
            const isAssignmentActivity = this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT;
            Skilltron.app.AppHelper.fire("corporateflow:activitySettingClicked", isAssignmentActivity);
        });
    },

    onSettingClose: function () {
        this.setState({
            isSettingPopOpened: false
        }, function () {
            sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_INITIAL_CREATION_MODE);
        });
    },

    checkFirstActivityAndOpenSettings: function () {
        var activities = this.state.moduleData.activities;
        var groupActivities = activities.filter(function (activity) {
            return ((activity.groupId === this.state.selectedActivity?.groupId) && activity.isValid);
        }, this);

        if ( groupActivities.length ===1 && Skilltron.app.AppHelper.isInitialCreationMode()) {
            this.onSettingClick();
        } else {
            var sameGroupValidActivity = activities.find(function (activity) {
                return ((activity.groupId === this.state.selectedActivity?.groupId) && activity.isValid && activity.activityId !== this.state.selectedActivity.activityId);
            }, this);
            if (sameGroupValidActivity && this.state.selectedActivity?.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ) {
                this.saveQuizSettings(sameGroupValidActivity.activityId, this.state.selectedActivity?.activityId);
            } else if (sameGroupValidActivity && this.state.selectedActivity?.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT && Skilltron.app.AppHelper.isInitialCreationMode()) {
                this.saveAssignmentSettings(sameGroupValidActivity.activityId, this.state.selectedActivity?.activityId);
            }
            sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_INITIAL_CREATION_MODE);
        }
    },

    onLanguageSelection: function (selectedLanguage) {
        var activityView = this.refs.activityView;
        if (this.state.currentLanguage === selectedLanguage.value) {
            return;
        }
        if (activityView || this.state.moduleData.isClassRoomModule()) {
            this.setState({
                currentLanguage: selectedLanguage.value
            }, function () {
                var me = this;
                var activities = this.state.moduleData.activities;
                var selectedLanguageActivity = activities.find(function (activity) {
                    return (activity.contentLanguage === selectedLanguage.value && activity.groupId === this.state.selectedActivity.groupId);
                }, this);
                if (selectedLanguageActivity) {
                    me.setState({
                        viewMode: 2
                    }, function () {
                        this.setSelectedActivity(selectedLanguageActivity, false);
                    });
                } else {
                    var currentActivity = Object.assign({}, this.state.selectedActivity);
                    currentActivity = Utils.extend({
                        moduleId: this.state.moduleData.moduleId
                    }, currentActivity);
                    // To ensure its new activity
                    currentActivity.volume = 0;
                    currentActivity.mappingMetadata = JSON.stringify({
                        contentLanguage: selectedLanguage.value,
                        groupId: currentActivity.groupId,
                        activityOrder: currentActivity.activityOrder
                    });
                    if (me.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO) {
                        currentActivity.metaInformation = null;
                    }
                    currentActivity.conversionStatus = Skilltron.model.document.FileProcessResponse.ConversionStatus.NOT_STARTED;
                    if (me.state.selectedActivity.isValid && me.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.WEBLINK) {
                        var metaObject = JSON.parse(currentActivity.metaInformation);
                        metaObject.url = null;
                        currentActivity.metaInformation = JSON.stringify(metaObject);
                    }
                    Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("exploreView.moduleDetailedPopup.pleaseWait")});
                    var activitiesToCreate = [currentActivity];

                    var createActivityOperation = new Heuristix.AjaxCaller({
                        serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/createActivities"),
                        parameterString: JSON.stringify(activitiesToCreate),
                        callback: function (data) {
                            var createdActivities = JSON.parse(data);
                            createdActivities = createdActivities.map(function (activity) {
                                // To ensure its new activity
                                var activityDTO = new Skilltron.model.Activity(activity);
                                activityDTO.isValid = false;
                                return activityDTO;
                            });
                            var settingObject = {
                                activityId: createdActivities[0].activityId,
                                isDownloadable: currentActivity.isDownloadable,
                                isMandatory: currentActivity.isMandatory
                            };
                            if (me.state.selectedActivity.activityType !== Skilltron.model.Activity.ActivityTypes.VIDEO
                                && me.state.selectedActivity.activityType !== Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO
                            && me.state.selectedActivity.activityType !== Skilltron.model.Activity.ActivityTypes.INTERACTIVE) {
                                settingObject.estimatedDuration = currentActivity.estimatedDuration;
                            }
                            if (me.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ || me.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT) {
                                Skilltron.app.AppHelper.hideLoadingMask();
                                let currentSelectedActivity = createdActivities[0]
                                if (!!currentSelectedActivity){
                                    currentSelectedActivity.isMandatory = currentActivity.isMandatory;
                                    currentSelectedActivity.isRevealed= currentActivity.isRevealed;
                                    currentSelectedActivity.isPersonalized = currentActivity.isPersonalized;
                                    me.updateActivityData(currentSelectedActivity);
                                }  
                            } else {
                                Skilltron.app.AppHelper.hideLoadingMask();
                               me.updateActivityData(createdActivities[0]);
                               // me.saveActivitySettings(settingObject, createdActivities[0]);
                            }
                        }
                    });
                    createActivityOperation.submitRequest();
                }
            });
        }
    },

    updateActivityData: function (createdActivity, autoTranslate = false) {
        if (this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT) {
            createdActivity.volume = this.state.selectedActivity.volume;
        }
        var activities = this.state.moduleData.activities;
        activities = activities.concat([createdActivity]);
        activities.sort(function (activity1, activity2) {
            return activity1.activityOrder - activity2.activityOrder;
        });
        this.onActivitiesFetchCompleted(activities);
        this.setSelectedActivity(createdActivity, false, 2, autoTranslate);
    },

    saveActivitySettings: function (activitySettingObject, createdActivity) {
        var me = this;
        var activities = this.state.moduleData.activities;
        var saveActivitySettingsRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/updateActivitySettings"),
            parameterString: JSON.stringify(activitySettingObject),
            callback: function () {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.updateActivityData(createdActivity);
            }
        });
        saveActivitySettingsRequest.submitRequest();
    },

    saveQuizSettings: function (sameGroupActivityId, createdActivityId, createdActivity) {
        const newMetaInformation = this.state.moduleData.activities.find(a=> a.activityId === createdActivityId).metaInformation;
        if(newMetaInformation != ""){
            Skilltron.app.AppHelper.hideLoadingMask();
            return ;
        }
        var dataToSave = {
            quizId: createdActivityId,
            quizMetaData: this.state.selectedActivity.metaInformation,
            isMandatory: this.state.selectedActivity.isMandatory && (this.state.selectedActivity.metaInformation != "")
        };
        var me = this;
        var saveUserOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/getQuizActivitySettingsAndSave?sameGroupQuizId={0}".format(sameGroupActivityId)),
            parameterString: JSON.stringify(dataToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.QUIZ_UPDATE_IS_REVEAL, JSON.parse(data));
                Skilltron.app.AppHelper.fire("corporateflow:quizSettingUpdate", me);
                if (createdActivity) {
                    me.updateActivityData(createdActivity);
                }
            }
        });
        saveUserOperation.submitRequest();
    },

    saveAssignmentSettings: function (sameGroupActivityId, createdActivityId, createdActivity) {
        var me = this;
        var saveUserOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/getAssignmentSettingsAndSave?sameGroupAssignmentId={0}&assignmentId={1}".format(sameGroupActivityId, createdActivityId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                if (createdActivity) {
                    createdActivity.isNew = false;
                    me.updateActivityData(createdActivity);
                }
            }
        });
        saveUserOperation.submitRequest();
    },

    onAnalyticsClick: function () {
        Skilltron.app.AppHelper.fire("corporateflow:activityAnalyticsClicked", this);
    },

    onReviewSubmissionClick: function () {
        Skilltron.app.AppHelper.fire("corporateflow:assignmentReviewSubmissionsClicked", this);
    },

    updateActivityDetails: function (activityData) {
        this.setState({
            currentActivityData: activityData
        })
    },

    checkIfAnalyticsRequired: function () {
        if (this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT && this.state.currentActivityData) {
            return this.state.currentActivityData.isGradingAllowed() && this.state.moduleData.authorUserId === this.props.user.userId;
        }
        return !(this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO || this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.WEBLINK);
    },

    updateActivityName (activityData) {
        this.state?.moduleData?.activities?.map(activity => {
            // Update activity name for activities with same group id
            if (activity.groupId === activityData.groupId && activityData.activityId !== activity.activityId) {
                activity.setName(activityData.name);
            }
        });
    }
};
