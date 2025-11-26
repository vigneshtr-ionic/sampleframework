Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");
import { downloadCertificate } from "../../../../helpers/CertificateHelper";
import ModuleVersionDropdown from "../../../versioning/components/ModuleVersionDropdown";
import ViewAttachmentModal from "../../designer/classroommodule/ViewAttachmentModal";
import { isLearnerWaitlisted, isUnenrollRestrictedFromBatch } from "../../../../helpers/ClassroomHelper";
import Banner from "../../../../components/Banner";
import CorporateUserConfirmationAlertV2 from "../../../../components/CorporateUserConfirmationAlertV2";
import { navigateToVersionModule } from "../../../versioning/helper/VersioningHelper";
import CollapsibleText from "../../../../components/CollapsibleText";
import { GetLearnerEsignatureConsentForLearner } from "../../../../helpers/ApiHelper/SelfpacedServiceHelper";
import EsignatureType from "../../../eSign/Enums/EsignatureType";
import ESignConsentForm from "../../../admin/eSign/ESignConsentForm";
import CustomConsentForm from "../../../../components/CustomConsentForm";
SkilltronUI.view.skilldetail.ModuleActivitiesListingView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ActivityAnalyticsCaptureMixin],

    propTypes: {
        moduleId: React.PropTypes.number.isRequired,
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        isHostedModule:React.PropTypes.bool,
        activityIdToTrigger: React.PropTypes.number
    },

    activityOpenTimer: null,
    getDefaultProps: function () {
        return {
            activityIdToTrigger: 0,
            isHostedModule:false
        }
    },

    getInitialState: function () {
        var isBuzzViewMode = JSON.parse(Skilltron.app.AppHelper.getModuleTabView());
        return {
            viewState: this.viewState.ACTIVITY_LISTING_VIEW, // 1- Activity Listing 2 - Activity detail 3 - ILT Participants
            moduleData: this.getLoadingStateModule(),
            moduleRatingCount: 0,
            activities: this.getMockActivites(),
            selectedActivity: null,
            canUnEnroll: false,
            canChangeBatch: false,
            batchParticipants: [],
            isLoading: false,
            batchInstructors: [],
            showUnEnrollConfirmation: false,
            showVersionUnEnrollConfirmation: false,
            showPopup: false,
            updateKey: new Date().valueOf(),
            batchUpdateKey: new Date().valueOf(),
            participantsUpdateKey: new Date().valueOf(),
            isDownloading: false,
            showAttachmentsList: false,
            selectedBatchId: 0,
            surveyUrl: "",
            currentLanguage: "en",
            canChangeLanguage: true,
            showLanguageSelector: false,
            isReplace: false,
            selectedActivityToOpen: null,
            showModuleCompletionPopup: false,
            fetchCount: 50,
            offset: 1,
            totalParticipantsCount: 0,
            totalInstructorsCount: 0,
            isIntialParticipantsFetched: false,
            isInstructorsFetched: false,
            fetchingParticipants: false,
            toEnforceNavigate: false,
            tabViewState: isBuzzViewMode || this.tabViewState.INFOVIEW,
            canShowCreateBuzzButton: false,
            currentBatchSessionJoinLinks: [],
            canShowShareToOthers: false,
            showVideoDragAlertIcon: false,
            showAvailableBatchPopup: false,
            showVersionInfo: true,
            item: null,
            esignatureInfo: null,
            showEsignatureConsentForm: false,
            esignatureNotenabled: false,
            customConsentFormDetails:null,
        }
    },

    componentDidMount: function () {
        this.getModuleDetailWithActivities(this.props.moduleId, this.getEsignatureInfo);
        Skilltron.app.AppHelper.bind("corporateflow:surveySubmitted", this.surveySubmitted);
        Skilltron.app.AppHelper.bind("corporateflow:activityDetailFetched", this.onActivityDetailFetched);
    },


    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("corporateflow:surveySubmitted", this.surveySubmitted);
        Skilltron.app.AppHelper.unbind("corporateflow:activityDetailFetched", this.onActivityDetailFetched);
    },

    componentWillReceiveProps: function (nextProps) {
        var needForceRender = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.FORCE_RENDER);
        if (nextProps.moduleId && (needForceRender || nextProps.moduleId !== this.props.moduleId)) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
                showVersionInfo: true,
                esignatureInfo: null
            });
            this.getModuleDetailWithActivities(nextProps.moduleId,this.getEsignatureInfo);
        }
        if (nextProps.activityIdToTrigger) {
            if (this.state.selectedActivity !== null) {
                if (nextProps.activityIdToTrigger !== this.state.selectedActivity.activityId) {
                    this.proceedToCloseActivity(this.state.selectedActivity, function () {
                        this.openActivityFromUrl(nextProps.activityIdToTrigger);
                    }, true, false);
                }
            } else if (this.props.activityIdToTrigger) {
                if (this.props.activityIdToTrigger !== nextProps.activityIdToTrigger) {
                    this.openActivityFromUrl(nextProps.activityIdToTrigger);
                }
            } else {
                this.openActivityFromUrl(nextProps.activityIdToTrigger);
            }
        } else {
            if (this.state.selectedActivity !== null) { // if user opened activity and updated props do not contain activity id then take user back to activity listing
                this.backToListing();
            }
        }
    },

    showEmptyData: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 col-md-4 skill-detail-container"
                                               iconCls="icon-modules"
                                               displayMsg={S.getLocaleText("moduleDetailedView.listing.emptyMessage")}
                                               displayAddBtn={false}/>
    },

    showFetchingMessage: function () {
        return <div
            className={"row v-span-viewport-below-top-bar new-module-creation-view skill-details class-room-view" +
                " selfpaced-module-view module-activity-list-view"} key={"view" + this.state.updateKey}>
            <div className={"col-xs-12 module-detail-LR-panes-ctr selfpaced-engage-container "}>
                {this.renderLeftPane()}
                {this.renderRightPane()}
            </div>
        </div>
    },

    isModuleIsGoOne: function () {
        return (this.state.moduleData.isGoOneModule() &&
            this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.INTERACTIVE);
    },

    async getEsignatureInfo() {
        const { user, moduleId } = this.props;
        const {esignatureInfo, esignatureNotenabled, moduleData} =  this.state;
        const isSelfPaced =  moduleData.isSelfPaced()

        if ((esignatureInfo && !!esignatureInfo.signedOn) || esignatureNotenabled || !isSelfPaced){
            return false;
        }

        try {
            const response = await GetLearnerEsignatureConsentForLearner(user.userId, moduleId, EsignatureType.SELFPACED);
            if (response) {
                const isConsentSigned = !!response.signedOn;
                this.setState({
                    esignatureInfo: response,
                    showEsignatureConsentForm: !isConsentSigned,
                });
                return !isConsentSigned; 
            }
            return false; 
        } catch (error) {
            if (error.status === 404){
                this.setState({
                    esignatureNotenabled: true
                })
            }
            return false; 
        }
    },

    renderHeader: function () {
        var moduleImageAndName = null;
        var batchDetail = "", titleCls = "", borderCls = "";
        if (this.state.moduleData.isSelfPaced()) {
            moduleImageAndName = Skilltron.model.skill.SkillModule.getModuleTypesAndNames().find(function (module) {
                return module.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED;
            });
        } if (this.state.moduleData.isMOOCMOdule()) {// This will be the case or Hosted Self-paced Modules (Eg. Disprz Originals)
          moduleImageAndName = Skilltron.model.skill.SkillModule.getModuleTypesAndNames().find(function (module) {
              return module.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.MOOC;
          });
         }
        else if (this.state.moduleData.isClassRoomModule()) {
            moduleImageAndName = Skilltron.model.skill.SkillModule.getModuleTypesAndNames().find(function (module) {
                return module.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
            });
            var moduleData = this.state.moduleData;
            var audienceMeta = JSON.parse(moduleData.audienceMeta);
            if (audienceMeta.additionalBatches && audienceMeta.additionalBatches.length > 0) {
                titleCls = "module-detail";
                borderCls = "no-border";
            }
            batchDetail = this.renderBatchesDropDown();
        }
        var activityDetail = "", activityOpenBtn = "", goOneCls = "", languageDropdown = "";
        if (this.state.viewState === this.viewState.ACTIVITY_DETAIL_VIEW) {
            titleCls = "module-detail";
            borderCls = "no-border";
            goOneCls = this.isModuleIsGoOne() ? " go-one" : "";
            var openActivityBtnCls = (this.state.showPopup) ? " open-state" : "";
            var activityDisplayMeta = this.state.selectedActivity.getActivityTypeDisplayMeta();
            var isUntimed = !activityDisplayMeta.estimatedTime || activityDisplayMeta.estimatedTime < 0;
            var durationText = (activityDisplayMeta.estimatedTime === 1) ? S.getLocaleText("common.minute") : S.getLocaleText("common.minutes");
            activityDetail = <div className={"activity-detail title-container"}>
                <div className={" title"}>
                    <span
                        className={"module-name {0}".format(this.state.selectedActivity.isQuiz() ? "quiz-header" : "")}>{this.state.selectedActivity.name}</span>
                    <div className={"activity-information volume-duration-information"}>
                        <div className={"info-text volume-display {0}".format(isUntimed ? "unbordered" : "")}>
                            <span className={"volume-text"}>{activityDisplayMeta.volumeDisplay}</span>
                            {activityDisplayMeta.unit}
                        </div>
                        {" | "}
                        {!isUntimed ? <div className={"info-text duration-display"}>
                            <span className={"duration-text"}>{activityDisplayMeta.estimatedTime}</span>
                            {durationText}
                        </div> : ""}
                    </div>
                </div>
            </div>;
            activityOpenBtn = (!this.state.moduleData.isClassRoomModule()) ?
                <AppButton buttonCls={"open-activity-icon cta-button " + openActivityBtnCls}
                           isNewIcon={true}
                           buttonLabel={S.getLocaleText("moduleDetailedView.listing.allActivitiesButton")}
                           buttonIconCls={"icon-next-resp"}
                           clickHandler={this.showHideActivityPopDown} uniqueId={1756103734789}/> : "";
            languageDropdown = this.renderLanguageSelector();
        }
        var backToListing = this.goUpToSkillDetailedView;
        if (this.state.viewState === this.viewState.ACTIVITY_DETAIL_VIEW) {
            backToListing = () => {
                this.state.selectedActivity.isQuiz() ? this.onDoneActivity(null, null, true) : this.onDoneActivity();
            };
        }
        var backBtn = <SkilltronUI.util.BackNavigationControl ref={"navBackButton"} ctrCls={"init-poisitioned-backbtn"}
                                                              onBack={backToListing}/>;
        var imageUrl = (this.state.moduleData.moduleImageUrl) ? this.state.moduleData.moduleImageUrl : moduleImageAndName.defaultImagePlaceHolder;
        var moduleNameCls = (this.state.viewState === this.viewState.ACTIVITY_DETAIL_VIEW) ? "activity-open" : "";
        return (<div className={"module-header col-xs-12 " + goOneCls } key={"container" + this.state.updateKey}>
            <div className={"back-button-container " + borderCls}>
                {backBtn}
            </div>
            <div className={" title-container " + titleCls}>
                <div className={"image"}>
                    <SkilltronUI.util.SlickImage ctrCls={"new-module-image corp-image-holder "}
                                                 imageUrl={imageUrl}/>
                </div>
                <div className={"title " + moduleNameCls}>
                    <span className={"module-name "} title={this.state.moduleData.name} >{this.state.moduleData.name}</span>
                </div>
                {activityOpenBtn}
            </div>
            {activityDetail}
            {languageDropdown}
            {batchDetail}
            {this.renderVersionDropDown()}
            <div className={"action-buttons"} key={"topbtn" + this.state.updateKey}>
                {this.getButtonsForCurrentTab()}
            </div>
            {this.getVideoActivityInfoButton()}
        </div>);
    },

    setShowVideoDragAlertIcon (value) {
        this.setState({
            showVideoDragAlertIcon: value
        })
    },
    
    renderVersionDropDown () {
        const { moduleData, viewState } = this.state;
        const { user } = this.props;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        const canRenderVersionDropDown = moduleData?.isVersionedModule() && versionConfig?.isVersionEnabled && viewState === this.viewState.ACTIVITY_LISTING_VIEW;

        return canRenderVersionDropDown && (
            <ModuleVersionDropdown
                moduleData={moduleData}
                isTrainerMenu={false}
                ctrCls={"learner-version-dropdown"}
            />
        ) ;
    },

    getVideoActivityInfoButton () {
        const selectedActivity = this.state.selectedActivity;
        if (this.state.viewState == this.viewState.ACTIVITY_DETAIL_VIEW && selectedActivity.activityType == Skilltron.model.Activity.ActivityTypes.VIDEO && !selectedActivity.isCompleted && (selectedActivity.isMandatory || this.state.showVideoDragAlertIcon)) {
            return <div className="action-info-button">
                        <AppButton key={5} buttonCls="video-info-popup-btn"
                                isNewIcon={true} buttonIconCls="corp-info-icon"
                                clickHandler={() => Skilltron.app.AppHelper.fire("corporateflow:onVideoBeforeDrag", false)}/>
                       </div>;
        }
        return "";
    },

    checkAndRenderLanguageOptions: function () {
        var languageSelector = "";
        if (this.state.showLanguageSelector && this.state.selectedActivityToOpen) {
            var me = this;
            var contentLanguageOptions = Skilltron.app.AppHelper.getLanguageOptions();
            var options = [];
            var contentLanguages = this.props.user.getAllowedContentLanguages();
            contentLanguages.forEach(function (language) {
                var selectedLanguageActivity = me.state.activities.find(function (activity) {
                    return (activity.contentLanguage === language && activity.groupId === me.state.selectedActivityToOpen.groupId);
                });
                var languageOption = contentLanguageOptions.find(function (lang) {
                    return lang.lang === language;
                });
                if (selectedLanguageActivity && selectedLanguageActivity.isValid) {
                    if (languageOption) {
                        options.push({value: language, label: languageOption.display});
                    }
                }
            });
            if (options.length > 1) {
                var languageOptions = options.map(function (option) {
                    return <li className={"language-option"} key={option.value}>
                        <SkilltronUI.util.Checkbox
                            checkBoxLabel={option.label}
                            onCheckboxChange={this.setSelectedLanguage}
                            data={option}
                            checked={this.state.selectedActivityToOpen.contentLanguage === option.value}
                            ctrCls={"setting-row certificate"}/>
                    </li>;
                }, this);
                var activityDisplayMeta = this.state.selectedActivityToOpen.getActivityTypeDisplayMeta();
                var languageSelectorHeading = "";
                if (this.state.selectedActivityToOpen.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT
                    || this.state.selectedActivityToOpen.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ) {
                    languageSelectorHeading = S.getLocaleText("moduleDetailedView.listing.activitytakeheading").format(activityDisplayMeta.typeName);
                } else {
                    languageSelectorHeading = S.getLocaleText("moduleDetailedView.listing.activityconsumeheading").format(activityDisplayMeta.typeName);
                }
                languageSelector =
                    <SkilltronUI.util.LocalizedOverlay
                        ctrCls={"module-detail-overlay full-app-overlay analytics-overlay language-overlay"}>
                        <div className={"language-container overlay-container"}>
                            <div className={"overlay-heading"}>
                                <div className={"heading-text"}>
                                    {languageSelectorHeading}
                                </div>
                                <div className={"btn-container"}>
                                    <AppButton
                                        buttonCls={"close-btn"}
                                        buttonIconCls={"corp-close-icon"}
                                        isNewIcon={true}
                                        clickHandler={this.hideLanguageOptions}/>
                                </div>
                            </div>
                            <div className={"overlay-body"}>
                                <Scrollbars className={"module-activities-language-scroll-bar "}>
                                    <ul className={"language-list"}>
                                        {languageOptions}
                                    </ul>
                                </Scrollbars>
                            </div>
                            <div className={"button-container"}>
                                <AppButton buttonLabel={"common.apply"}
                                           buttonCls="action text-uppercase"
                                           clickHandler={() => this.openSelectedActivity(true)}/>
                            </div>
                        </div>
                    </SkilltronUI.util.LocalizedOverlay>;
            }
        }
        return languageSelector;
    },

    openSelectedActivity (setSelectedActivity = false) {
        var selectedActivityToOpen = this.state.selectedActivityToOpen;
        selectedActivityToOpen.isConsumed = true;

        // Update the selected quiz activity as language selector value if setSelectedActivity is true 
        // otherwise it will hit analytics API with different quiz ID's
        let selectedActivity = this.state.selectedActivity;
        const { activityType, contentLanguage, groupId } = selectedActivityToOpen || {};
        if (
            setSelectedActivity 
            && activityType === Skilltron.model.Activity.ActivityTypes.QUIZ
            && contentLanguage !== selectedActivity?.contentLanguage
            && groupId === selectedActivity?.groupId
        ) {
            selectedActivity = this.state.activities.find(activity => activity.contentLanguage === contentLanguage && activity.groupId === groupId);
        }
        
        this.setState({
            showLanguageSelector: false,
            viewState: this.viewState.ACTIVITY_DETAIL_VIEW,
            currentLanguage: selectedActivityToOpen?.contentLanguage,
            ...(setSelectedActivity && { 
                selectedActivity:  selectedActivity || this.state.selectedActivity
            })
        }, function () {
            this.openActivityDetail(selectedActivityToOpen, false, this.state.isReplace);
        });

    },

    hideLanguageOptions: function () {
        this.setState({
            showLanguageSelector: false,
            selectedActivityToOpen: null,
            isReplace: false
        });
    },

    setSelectedLanguage: function (isChecked, e, data) {
        var selectedActivity = this.state.selectedActivityToOpen;
        if (this.state.selectedActivityToOpen.contentLanguage !== data.value) {
            selectedActivity = this.state.activities.find(function (activity) {
                return activity.contentLanguage === data.value && activity.groupId === selectedActivity.groupId;
            });
            this.setState({
                selectedActivityToOpen: selectedActivity
            });
        }
    },

    renderLanguageSelector: function () {
        var languageSelector = "";
        var contentLanguages = this.props.user.getAllowedContentLanguages();
        var isAssessmentActivity = (this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ
            || this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT);
        if (contentLanguages.length > 0 && (!isAssessmentActivity || (isAssessmentActivity && (!this.state.selectedActivity.isConsumed && !this.state.selectedActivity.isCompleted))) && this.state.canChangeLanguage) {
            var activities = this.state.activities;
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
                if (selectedLanguageActivity && selectedLanguageActivity.isValid) {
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
                    if (selectedLanguageActivity.isCompleted) {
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
            if (options.length > 1) {
                languageSelector = <div className={"action-buttons activity-view-container"}>
                    <SelectControl name="form-field-name" className={"profile-option-dropdown"}
                                   value={this.state.currentLanguage}
                                   clearable={false}
                                   searchable={false}
                                   optionRenderer={optionRenderer}
                                   options={options} onChange={this.onLanguageSelection}/>
                </div>;
            }
        }
        return languageSelector;
    },

    onLanguageSelection: function (selectedLanguage) {
        if (this.state.currentLanguage === selectedLanguage.value) {
            return;
        }
        var activities = this.state.activities;
        var selectedLanguageActivity = activities.find(function (activity) {
            return (activity.contentLanguage === selectedLanguage.value && activity.groupId === this.state.selectedActivity.groupId);
        }, this);
        if (selectedLanguageActivity) {
            this.openActivityForLearner(selectedLanguageActivity, true);
        }
    },

    renderBatchesDropDown: function () {
        var toRender = "";
        if (this.state.moduleData.isClassRoomModule()) {
            var moduleData = this.state.moduleData;
            var audienceMeta = JSON.parse(moduleData.audienceMeta);
            if (audienceMeta.additionalBatches && audienceMeta.additionalBatches.length > 0) {
                var batchIds = this.getEnrolledBatchIds();
                var learnerBatches = moduleData.moduleBatches.filter(function (batch) {
                    return batchIds.contains(batch.batchId);
                });
                var batchesOption = learnerBatches.map(function (batch) {
                    return {value: batch.batchId, label: batch.batchName};
                });

                toRender = <div className={"activity-detail title-container batches-detail"}>
                    <div className={" title"}>
                        <SelectControl key={new Date().valueOf()}
                                       value={this.state.selectedBatchId}
                                       ctrCls="col-xs-12 type-selector"
                                       clearable={false}
                                       searchable={false}
                                       onChange={this.onBatchSelection}
                                       options={batchesOption}/>
                    </div>
                </div>;
            }
        }
        return toRender;
    },

    getEnrolledBatchIds: function () {
        var moduleData = this.state.moduleData;
        var audienceMeta = JSON.parse(moduleData.audienceMeta);
        var batchIds = [];
        if (audienceMeta.additionalBatches && audienceMeta.additionalBatches.length > 0) {
            batchIds = audienceMeta.additionalBatches.map(function (batch) {
                return batch.batchId;
            });
            batchIds = batchIds.concat([audienceMeta.batchId]);
        }
        return batchIds;
    },

    onBatchSelection: function (selectedOption) {
        this.setState({
            selectedBatchId: selectedOption.value,
            batchParticipants: [],
            totalUserCount: 0,
            offset: 1,
            participantsUpdateKey: new Date().valueOf()
        }, function () {
            this.getAvailableEvaluationDetail();
            this.getClassRoomParticipants();
            this.getClassRoomInstructors();
        });
    },

    showHideActivityPopDown: function () {
        this.setState({
            showPopup: !this.state.showPopup
        });
    },

    getButtonsForCurrentTab: function () {
        var canUnEnroll = false, canChangeBatch = false;
        var changeBatchBtn = "", unEnrollBtn = "", surveyBtn = "", downloadCertificateBtn = "";
        var isUserSelfEnrolled = this.state.moduleData.isUserSelfEnrolledToModule();
        if (this.state.moduleData.isClassRoomModule()) {
            isUserSelfEnrolled = this.state.moduleData.isUserSelfEnrolledToBatch(this.state.selectedBatchId);
            var moduleBatches = this.state.moduleData.moduleBatches || [];
            var batchInfo = moduleBatches.find(function (batch) {
                return batch.batchId === this.state.selectedBatchId;
            }, this);
            if (batchInfo) {
                var batchMeta = JSON.parse(batchInfo.batchMetaData);
                if (batchMeta !== null) {
                    var registrationClosingDate = moment(batchMeta.registrationClosingDate).subtract(1, "days");
                    var isBatchCompleted = batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED;
                    var isFutureDatedBatch = registrationClosingDate.isAfter(moment());
                    var isModuleSelfEnrollable = this.state.moduleData.discoverabilityData.isSelfEnrollmentAllowed;                                                
                    var enrolledBatchIds = this.getEnrolledBatchIds();
                    const isInWaitlist = isLearnerWaitlisted(this.state.selectedBatchId, this.state.moduleData.audienceMeta)

                    //All batches under module is enrollable only if module is self-enrolled and "Allow-self-enroll" setting is enabled
                    //Journey check allows to enable "Enroll btn" for all batches in jounrneyMode only if learner and module is mapped to journey
                    if(this.state.moduleData.isMappedUnderJourney && this.state.moduleData.isUserSelfEnrolledToModule()){
                        isModuleSelfEnrollable = true;
                    }

                    //For waitlisted learner alone unenroll is enabled irrespective of batch registration + unenroll restriction setting
                    const isUnenrollEnabled = isInWaitlist || !isUnenrollRestrictedFromBatch(batchMeta);
                    canUnEnroll = (!this.state.moduleData.isUserPresentInModule(this.state.selectedBatchId)) && isUserSelfEnrolled && isUnenrollEnabled;
                    
                    //Restricting learner from moving currentBatchEnrollment to other batch if restriction of unenroll is enabled
                    canChangeBatch = isUnenrollEnabled && isModuleSelfEnrollable && ((isUserSelfEnrolled && !this.state.moduleData.isUserPresentInModule(this.state.selectedBatchId)) || (isBatchCompleted && !this.state.moduleData.isUserPresentInModule(this.state.selectedBatchId)));
                    if (canChangeBatch) {
                        changeBatchBtn =
                            <AppButton buttonLabel={S.getLocaleText("moduleDetailedView.listing.changeBatchButton")}
                                       buttonCls="action text-uppercase"
                                       clickHandler={() => this.toggleShowAvailableBatchPopup()}/>;
                    }
                }
            }
        } else {
            canUnEnroll = isUserSelfEnrolled && !this.state.moduleData.isComplete;
        }

        if (canUnEnroll && this.state.viewState !== this.viewState.ACTIVITY_DETAIL_VIEW) {
            unEnrollBtn = <AppButton buttonLabel={S.getLocaleText("moduleDetailedView.listing.unEnrollButton")}
                                     buttonCls="action text-uppercase"
                                     clickHandler={this.unEnrollFromBatch}/>;
        }
        if (this.state.viewState !== this.viewState.ACTIVITY_DETAIL_VIEW) {
            if (this.canRenderSurvey()) {
                surveyBtn = <AppButton key={4} buttonCls="close-alert-button"
                                       buttonIconCls=""
                                       disabled={this.state.moduleData.isClassRoomModule() && !(this.state.isInstructorsFetched && this.state.isIntialParticipantsFetched)}
                                       buttonLabel={S.getLocaleText("moduleDetailedView.listing.takeSurveyLabel")}
                                       clickHandler={this.showSurveyForm}/>;
            }
            var isTemplatesConfigured = false;
            var certificatePreference = this.props.user.getModuleCertificateConfiguration();
            var canShowCerficateButton = false;

            var isSurveyTaken = (!this.state.moduleData.isSurveyAvailable() || (this.state.moduleData.isSurveyTaken(this.state.selectedBatchId)));
            if (this.state.moduleData.isClassRoomModule()) {
                var classRoomCertificate = certificatePreference.find(function (certificate) {
                    return certificate.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
                });
                isTemplatesConfigured = classRoomCertificate && classRoomCertificate.preferredCertificateDesignIds.length > 0;
                canShowCerficateButton = (this.isUserPresentInModule() && isSurveyTaken);
            } else if (this.state.moduleData.isSelfPaced()) {
                var selfPacedCertificate = certificatePreference.find(function (certificate) {
                    return certificate.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED;
                });
                isTemplatesConfigured = selfPacedCertificate && selfPacedCertificate.preferredCertificateDesignIds.length > 0;
                canShowCerficateButton = this.checkAllAssessmentsGraded();
            }


            if ((this.state.moduleData.isComplete && (this.state.moduleData.isCertificateAvailable && isTemplatesConfigured)) && canShowCerficateButton && isSurveyTaken) {
                downloadCertificateBtn = <AppButton key={5} buttonCls="close-alert-button"
                                            buttonIconCls="" buttonLabel={"common.downloadCertificate"}
                                            clickHandler={downloadCertificate.bind(this, Skilltron.model.UserCertificate.CertificateTypes.INTERNAL, this.state.moduleData.moduleId)}/>;
            }
        }

        return <div className={"action-buttons"}>
            {this.renderBatchAttachments()}
            {surveyBtn}
            {downloadCertificateBtn}
            {unEnrollBtn}
            {changeBatchBtn}
        </div>;
    },

    toggleShowAvailableBatchPopup (isFromModuleOpen = false) {
        this.setState({ 
            showAvailableBatchPopup: !this.state.showAvailableBatchPopup 
        }, () => {
            if (isFromModuleOpen) {
                this.onBatchSelection({
                    value: parseInt(localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.SELECTED_BATCH_ID))
                });
            }
        })
    },

    showAvailableBatches: function () {
        let toRender = "";
        const {isMappedUnderJourney, enrollmentType} = this.state.moduleData;
        if (this.state.showAvailableBatchPopup) {
            toRender = <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay skill-explore-module-detail full-app-overlay"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={this.state.moduleData}
                                                                                isExploreView={false}
                                                                                isHostedModule={this.props.isHostedModule}
                                                                                currentBatchId={this.state.selectedBatchId}
                                                                                onEnrolled={this.updateModuleState}
                                                                                onPopupclose={this.toggleShowAvailableBatchPopup}
                                                                                onModuleOpen={() => this.toggleShowAvailableBatchPopup(true)}
                                                                                user={this.props.user}
                                                                                isJourneyMode={isMappedUnderJourney}
                                                                                journeyEnrollmentType={enrollmentType}//in journeyMode, moduleEnrollmentType === journeyEnrollmentType
                                                                                />
            </SkilltronUI.util.LocalizedOverlay>
        }
        return toRender;
    },

    updateModuleState: function (moduleData) {
        this.setState({
            selectedBatchId: moduleData.batchInfo.batchId,
            moduleData: moduleData
        });
    },

    unEnrollFromBatch: function () {
        const { moduleData } = this.state;
        const { user } = this.props;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        
        if(moduleData?.isVersionedModule() && versionConfig?.isVersionEnabled){
            this.setState({
                showVersionUnEnrollConfirmation: true
            })
        }
        else{
            this.setState({
                showUnEnrollConfirmation: true
            });
        }
    },

    handleCloseEsignConsent: function (){
        this.setState({
            showEsignatureConsentForm: false
        })
    },

    handleEsignSubmission: function(){
        const {moduleData} =  this.state;
        moduleData.isComplete = true;
        moduleData.completedOn = moment();
        Skilltron.app.AppHelper.fire("corporateflow:refreshNotificationCount");
        this.checkModuleCompletionPointsAndShow(true, true);
    },

    renderEsignatureConsentForm: function(){
        const {user,moduleId} =  this.props;
        if (!this.state.showEsignatureConsentForm) return;
        return <ESignConsentForm 
                user= {user}
                userContext={this.props.userContext}
                onClose={this.handleCloseEsignConsent}
                learnerId={user.userId}
                entityId={moduleId}
                entityType={EsignatureType.SELFPACED}
                onCancel={this.handleCloseEsignConsent}
                onSubmit={this.handleEsignSubmission}
        />
    },

    hideVersionUnEnrollConfirmation () {
        this.setState({
            showVersionUnEnrollConfirmation: false
        })
    },

    hideUnEnrollConfirmation: function () {
        const { moduleData } = this.state;
        const { user } = this.props;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        if(moduleData?.isVersionedModule() && versionConfig?.isVersionEnabled){
            this.setState({
                showVersionUnEnrollConfirmation: false
            })
        }
        else{
            this.setState({
                showUnEnrollConfirmation: false
            });
        }
    },
    renderActivityConsentForm: function() {
        return <CustomConsentForm 
                onAgree={this.handleConsentAgree}
                isVisible={!!this.state.customConsentFormDetails}
                handleClose={function () {
                            this.setState({ 
                                customConsentFormDetails:null,
                            });
                            }.bind(this)}
                moduleId={this.props.moduleId}
                />
    },
    showData: function () {
        var pageContent = "", goOneCls;
        if (this.state.viewState === this.viewState.ACTIVITY_LISTING_VIEW || this.state.viewState === this.viewState.ILT_PARTICIPANTS_VIEW || this.state.viewState === this.viewState.ILT_INSTRUCTOR_VIEW) {
            pageContent = <div className={"col-xs-12 module-detail-LR-panes-ctr selfpaced-engage-container "}
                               key={"content" + this.state.updateKey}>
                {this.renderLeftPane()}
                {this.renderRightPane()}
            </div>;
        } else if (this.state.viewState === this.viewState.ACTIVITY_DETAIL_VIEW) {
            var activitiesList = "";
            goOneCls = this.isModuleIsGoOne() ? " go-one" : "";
            if (this.state.activities.length > 0 && !this.state.moduleData.isClassRoomModule()) {
                var showPopupCls = this.state.showPopup ? "showpopup" : "hidepopup";
                activitiesList = <div className={"activities-container dropdowndisplay popup-display  " + showPopupCls}>
                    <SkilltronUI.util.HorizontalScroller autoHide={true}
                                                         className={"module-activities-popup-scroll-bar"}>
                        <div className={"other-activities"} key={"key" + this.state.updateKey}>
                            {this.renderActivitiesForPopUp()}
                        </div>
                    </SkilltronUI.util.HorizontalScroller>
                </div>;
            }
            pageContent = <div
                className={"module-detail-LR-panes-ctr module-activities-view selfpaced-engage-container full-width no-padding" + goOneCls }>
                {activitiesList}
                {this.renderActivityDetail()}
            </div>
        }
        return (<div>
            <div className={"row v-span-viewport-below-top-bar new-module-creation-view skill-details class-room-view" +
                    " selfpaced-module-view module-activity-list-view"} key={"view" + this.state.updateKey}>
                {this.renderHeader()}
                {pageContent}
                {this.renderSessionsPopup()}
                {this.renderTypeFormEmbedWidget()}
                {this.showUnEnrollConfirmation()}
                {this.showVersionUnEnrollConfirmation()}
                {this.renderModuleCompletionPopup()}
                {this.renderAttachmentsList()}
                {this.checkAndRenderLanguageOptions()}
            </div>
            {this.showAvailableBatches()}
            {this.renderEsignatureConsentForm()}
            {!!this.state.customConsentFormDetails && this.renderActivityConsentForm()}
        </div>);
    },

    renderModuleCompletionPopup: function () {
        var toRender = "";
        if (this.state.showModuleCompletionPopup) {
            toRender = <SkilltronUI.view.skilldetail.ModuleCompletionPoints
                onSurveyBtnClick={this.showSurveyForm}
                onPopupClose={this.hideModuleCompletionPopup}
                moduleData={this.state.moduleData}
                moduleRatingCount={this.state.moduleRatingCount}
                onRatingChange={this.onRatingChange}
                user={this.props.user}
                displayShareModuleView={this.displayShareModuleView}
                allAssessmentsAreGraded={this.checkAllAssessmentsGraded()}
                canShowShareToOthers={this.state.canShowShareToOthers}/>
        }
        return toRender;
    },

    onRatingChange: function (rate) {        
        this.setState({
            moduleRatingCount: rate
        }, () => {
            var moduleId = this.state.moduleData.moduleId
            var updateModuleRating = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getModularMonolithApiUrl(`v1/api/modules/${moduleId}/rating`),
            callType: Heuristix.AjaxCaller.MethodTypes.PUT,
            headers: [
                {
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache(
                        "accessToken"
                    ),
                },
            ],
            parameterString: rate,
            callback: function () {
                console.log(`Rating updated for module: ${moduleId}`, rate);
            },
        });
        updateModuleRating.submitRequest();
        })        
    },

    displayShareModuleView: function () {
        this.setState({
            showModuleCompletionPopup: false
        })
        var moduleData = this.state.moduleData;
        moduleData.getShareUrl = this.getShareUrlForModule;
        moduleData.shareLink = this.getShareUrlForModule();
        return (
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"learner-completion-list-overlay buzz-share-overlay"}>
                        <SkilltronUI.view.buzz.BuzzArtifactShareDisplay
                            ctrCls={"v-span-viewport-below-top-bar gr-full-width "}
                            artifact={this.state.moduleData}
                            key={0}
                            onCancel={this.hideBuzzShareModuleView}
                            user={this.props.user}
                            isForShareModule={true}/>
                    </SkilltronUI.util.LocalizedOverlay>
                )
            })
        );
    },

    hideBuzzShareModuleView: function (isPosted) {
        if (!(isPosted && isPosted.buzzPostMetaData)) {
            this.setState({
                showModuleCompletionPopup: true
            })
        }
        Skilltron.app.AppHelper.hideUserAlert();
    },

    getShareUrlForModule: function () {
        return "{0}#!/module/{1}".format(window.location.href.replace(window.location.hash, ''), this.state.moduleData.moduleId);
    },
    openActivity : function(){
        this.openActivityForLearner(this.state.item);
    },

    renderActivitiesForPopUp: function () {
        var activitiesDisplay = [];
        var activitiesToRender = [];
        this.state.activities.forEach(function (activity) {
            var groupIndex = activitiesToRender.findIndex(function (activityToRender) {
                return activityToRender.groupId === activity.groupId;
            });
            if (groupIndex === -1 || activity.groupId === 0) {
                activitiesToRender.push(activity);
            }
            // If the current activity group has incomplete activity in the render list replace with completed Activity
            if (activity.isCompleted) {
                var sameGroupInCompleteActivityIndexInRenderList = activitiesToRender.findIndex(function (activityToRender) {
                    return activityToRender.groupId === activity.groupId && !activityToRender.isCompleted;
                });
                if (sameGroupInCompleteActivityIndexInRenderList !== -1) {
                    activitiesToRender[sameGroupInCompleteActivityIndexInRenderList] = activity;
                }
            }
        });

        
        activitiesToRender.forEach(function (item, index) {
            var activityDisplayMeta = item.getActivityTypeDisplayMeta();
            var selectedClass = (this.state.selectedActivity && item.activityId === this.state.selectedActivity.activityId) ? "selected " : "";
            var reOrderClass = this.state.activities.length > 1 ? " move-button " : "";
            var duration = activityDisplayMeta.estimatedTime > 0 ? activityDisplayMeta.estimatedTime : 0;
            var isUntimed = !activityDisplayMeta.estimatedTime || activityDisplayMeta.estimatedTime < 0;
            var canAccess = this.state.moduleData.canLearnerAccessActivity(index + 1, item, this.state.activities);
            var accessCls = canAccess ? "" : " disable-access";
            var activityIndex = <div className={"activity-index"}>{index + 1}</div>;
            var mandatoryIcon = (item.isMandatory) ?
                <AppIcon ctrCls="required-field-icon" iconCls="icon-required-field"/> : "";

            if (item.isCompleted) {
                activityIndex =
                    <AppIcon ctrCls="activity-index activity-complete-icon" iconCls={"icon-correct-filled"}/>
            }
            activitiesDisplay.push(
                <li className={"activities-display " + selectedClass + reOrderClass + accessCls}
                    onClick={()=>{
                        this.setState({
                            item:item
                        },() => {Skilltron.app.AppHelper.fire("corporateflow:onQuizParticipantUnMount")});
                    }}>
                    {activityIndex}
                    <div className={"circle-view"}>
                        <AppIcon ctrCls="activity-type-icon" iconCls={activityDisplayMeta.iconCls}/>
                    </div>
                    <div className={"activity-display-view"}>
                        <div className={"activity-type"}>{item.name}</div>
                        <div className={"timing-wrapper"}>
                            <span
                                className={""}>{activityDisplayMeta.volumeDisplay} {activityDisplayMeta.unit}</span> | {!isUntimed ?
                            <span> {duration} {duration === 1 ? S.getLocaleText("common.minute") : S.getLocaleText("common.minutes")}</span> : ""}
                        </div>
                    </div>
                    {mandatoryIcon}
                </li>
            )
        }, this);
        return activitiesDisplay;
    },

    showUnEnrollConfirmation: function () {
        var toRender = "";
        if (this.state.showUnEnrollConfirmation) {
            toRender = (<SkilltronUI.util.LocalizedOverlay key={new Date().valueOf()}
                                                           ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"assignment-confirmation"}
                                                                 messageText={S.getLocaleText("moduleDetailedView.listing.unenrollBatchAlert")}
                                                                 noButtonText={S.getLocaleText("common.noButton")}
                                                                 yesButtonText={S.getLocaleText("common.yesButton")}
                                                                 onCancel={this.hideUnEnrollConfirmation}
                                                                 onSubmit={this.proceedUnEnroll}/>
            </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    showVersionUnEnrollConfirmation () {
        var toRender = "";
        const {showVersionUnEnrollConfirmation, moduleData} = this.state;
        if (showVersionUnEnrollConfirmation) {
            const messageText = S.getLocaleText("moduleDetailedView.listing.unenrollVersionAlert").format(moduleData.name, moduleData.getCurrentVersionNumber());
            toRender = (<SkilltronUI.util.LocalizedOverlay key={new Date().valueOf()}
                                                           ctrCls={"full-app-overlay version-selection-overlay"}>
                <CorporateUserConfirmationAlertV2   ctrCls={"version-selection-ctr"}
                                                    messageText={messageText}
                                                    noButtonText={S.getLocaleText("common.cancelButton")}
                                                    yesButtonText={S.getLocaleText("moduleDetailedView.listing.unEnrollButton")}
                                                    onCancel={this.hideVersionUnEnrollConfirmation}
                                                    onSubmit={this.proceedUnEnroll}/>                                      
            </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    proceedUnEnroll: function () {
        this.hideUnEnrollConfirmation();
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillsView.listing.unEnrollingLoadingMask")});
        var moduleData = this.state.moduleData;
        if (moduleData.isClassRoomModule()) {
            var audienceMeta = JSON.parse(moduleData.audienceMeta);
            if (audienceMeta.additionalBatches && audienceMeta.additionalBatches.length > 0) {
                var removeParticipantsOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/removeClassroomModuleAudiences"),
                    parameterString: JSON.stringify({
                        moduleId: this.props.moduleId,
                        batchId: this.state.selectedBatchId,
                        classRoomAudiences: [{UserId: this.props.user.userId}]
                    }),
                    callback: function (response) {
                        Skilltron.app.AppHelper.hideLoadingMask();
                        me.getModuleDetailWithActivities(me.props.moduleId);
                    }
                });
                removeParticipantsOperation.submitRequest();
            } else {
                this.unEnrollFromModule();
            }
        } else {
            this.unEnrollFromModule();
        }
    },

    unEnrollFromModule: function () {
        var me = this;
        const { moduleData, viewState } = this.state;
        const { user } = this.props;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        const canNavigateToVersion = moduleData?.isVersionedModule() 
                                        && versionConfig?.isVersionEnabled
                                        && moduleData?.getVersionListCount() > 1
                                        && viewState === this.viewState.ACTIVITY_LISTING_VIEW;
        var audienceDetail = {moduleId: this.props.moduleId, participantId: this.props.user.userId};
        var unEnrollFromBatch = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/module/unEnrollLearner?isHostedModule=${this.props.isHostedModule}`),
            parameterString: JSON.stringify(audienceDetail),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                if(canNavigateToVersion){
                    navigateToVersionModule(moduleData, me.props.moduleId);
                }else{
                    me.goUpToSkillDetailedView();
                }                
            }
        });
        unEnrollFromBatch.submitRequest();
    },


    renderActivityDetail: function () {
        return <SkilltronUI.view.ActivityViewHelper ctrCls="full-height" onDone={this.onDoneActivity}
                                                    saveAnalytics={this.saveAnalytics}
                                                    isGoOneModule={this.state.moduleData.isGoOneModule()}
                                                    user={this.props.user}
                                                    defaultToAnalyticsMode={this.state.defaultToAnalyticsMode}
                                                    onCancel={this.backToListing}
                                                    moduleId={this.props.moduleId}
                                                    moduleType={this.state.moduleData.moduleType}
                                                    isHostedModule={this.state.moduleData.isHostedModule}
                                                    subjectId={this.state.moduleData.skillId}
                                                    activityData={this.state.selectedActivity}
                                                    userContext={this.props.userContext}
                                                    setShowVideoDragAlertIcon={this.setShowVideoDragAlertIcon}
                                                    completionDueDate={this.state.moduleData.completionDueDate}
                                                    isDueLockNeeded= {this.state.moduleData.isDueLockNeeded}
                                                    moduleData = {this.state.moduleData}
                                                    openSelectedActivity = {this.openActivity}
                                                    showPopup = {this.state.showPopup}
                                                    selectedActivityToOpen = {this.state.item}
                                                />;
    },

    saveAnalytics: function () {
        this.retrieveAndPersistAnalytics();
    },

    onActivityDetailFetched: function (canChangeLanguage) {
        this.setState({
            canChangeLanguage: canChangeLanguage
        });
    },

    isSurveyAvailable: function () {
        var metaInformation = this.state.moduleData.metaInformation;
        var isSurveyAvailable = false;
        if (metaInformation && (metaInformation !== null && metaInformation !== "")) {
            var metaInfo = JSON.parse(metaInformation);
            isSurveyAvailable = (typeof metaInfo.surveyId !== "undefined" && metaInfo.surveyId !== "" && metaInfo.surveyId !== null);
            if (isSurveyAvailable && this.state.moduleData.isSelfPaced()) {
                isSurveyAvailable = !metaInfo.syncedToEvaluations;
            }
        }
        return isSurveyAvailable;
    },

    canRenderSurvey: function () {
        var canRenderSurvey = false;
        var isPresent = this.isUserPresentInModule();
        var moduleData = this.state.moduleData;
        var isSurveyAvailable = this.isSurveyAvailable() || ((this.state.moduleData.evaluationId !== 0
            && this.state.moduleData.isSurveyEnabled));
        var batchInfo = this.state.moduleData.moduleBatches.find(function (batch) {
            return batch.batchId === this.state.selectedBatchId;
        }, this);
        var isBatchCompleted = batchInfo && batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED;
        var isILTandUserPresentInILT = (this.state.moduleData.isClassRoomModule() && isBatchCompleted && isPresent);

        var canShowSPCompleted = (this.state.moduleData.isSelfPaced() && (this.state.moduleData.isModuleCompleted()));

        if ((this.state.viewState === this.viewState.ACTIVITY_LISTING_VIEW && isSurveyAvailable && (isILTandUserPresentInILT || canShowSPCompleted)) && !this.state.moduleData.isSurveyTaken(this.state.selectedBatchId)) {
            canRenderSurvey = true;
        }
        return canRenderSurvey;
    },


    isUserPresentInModule: function () {
        var isPresent = false;
        var isSessionAttendanceImportant = this.props.user.isAllSessionsAttendanceImportant();
        if (this.state.selectedBatchId !== 0 && this.state.moduleData.participationLog) {
            var participationLog = JSON.parse(this.state.moduleData.participationLog);
            if (participationLog.batchId !== this.state.selectedBatchId) {
                participationLog = participationLog.additionalParticipationLogs.find(function (log) {
                    return log.batchId === this.state.selectedBatchId;
                }, this);
            }
            if (participationLog && participationLog.sessionParticipationLog && participationLog.sessionParticipationLog.length > 0) {
                var presentSessions = participationLog.sessionParticipationLog.filter(function (log) {
                    return log.attendance === Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.PRESENT;
                });
                if (isSessionAttendanceImportant) {
                    isPresent = presentSessions.length === participationLog.sessionParticipationLog.length;
                } else {
                    isPresent = (presentSessions.length > 0);
                }
            } else {
                isPresent = (participationLog && participationLog.attendance === Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.PRESENT);
            }
        }
        return isPresent;
    },
    
    previousHistoryCheck: function(activityData){
        var url = "/module/{0}".format(this.props.moduleId);
        var previousHistoryUrl = Skilltron.app.AppHelper.getLastPrevHistoryURL();
        var currentUrl = Skilltron.app.AppHelper.getCurrentHashPath();
        var isFromActivity = previousHistoryUrl?.includes(url) && previousHistoryUrl?.length > url.length && previousHistoryUrl!== currentUrl ;
        if(activityData?.activityType == Skilltron.model.Activity.ActivityTypes.QUIZ &&  isFromActivity ){
            window.history.go(-2);
        }
    },

    

    onDoneActivity: function (activityInfo, canClose, canFireQuizEvent, markYTCompletion = false ) {
        if(canFireQuizEvent && this.props.userContext === 2 && this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ){
            Skilltron.app.AppHelper.fire("corporateflow:onQuizParticipantUnMount");
            return;
        }
        if(this.props.userContext === 2 && this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.INTERACTIVE){
                document.getElementById("scromFrame").contentWindow.postMessage(JSON.stringify({type: "disprz_commit"}), '*');
        }
        var activityData = activityInfo?.activityData;
        this.previousHistoryCheck(activityData)
        this.proceedToCloseActivity(activityInfo, this.learnerCallBackOnActivityClose, canClose, true, markYTCompletion);
    },

    proceedToCloseActivity: function (activityInfo, callBack, canClose, canCloseActivityTab,markYTCompletion=false) {
        const isYoutube = this.state.selectedActivity?.activityType === Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO;
        markYTCompletion = isYoutube && markYTCompletion;
        this.stopTracking(S.getLocaleText("moduleDetailedView.listing.closingThisActivity"),
            function (savedActivityAnalyticsData) {
                if (activityInfo) {
                    if (typeof activityInfo.isPassed !== "undefined") {
                        savedActivityAnalyticsData["isPassed"] = activityInfo.isPassed;
                    }
                }
                this.checkAndSetActivityProgressForLearner(savedActivityAnalyticsData, function () {
                    callBack.call(this);
                }, canClose, canCloseActivityTab);
            },null,isYoutube,markYTCompletion
        );
    },

    checkAndSetActivityProgressForLearner: function (activityProgress, onReady, canClose, canCloseActivityTab = false) {
        const { selectedActivity, moduleData, activities } = this.state;
        let fetchCompletionPoints = false;

        // Handle activity completion or in-progress status
        if (selectedActivity && !selectedActivity.isCompleted) {
            if (activityProgress?.analyticsId && !!activityProgress.markComplete) {
                if (selectedActivity.isQuiz()) {
                    selectedActivity[activityProgress.isPassed ? 'setCompleted' : 'setInProgress']();
                    fetchCompletionPoints = activityProgress.isPassed && canClose !== false;
                } else {
                    selectedActivity.setCompleted();
                    fetchCompletionPoints = true;
                }
            } else {                
                selectedActivity.setInProgress();             
            }
        } else if (selectedActivity?.isQuiz() && !!activityProgress.markComplete && !activityProgress.isXAPI) {
            selectedActivity.setCompleted();
            fetchCompletionPoints = true;
        }

        const groupedByMandatory = activities.filter(a => a.isMandatory).groupBy(a => a.groupId);
        const completedActivities = activities.filter(a => a.isCompleted).groupBy(a => a.groupId);
        const inProgressActivities = activities.filter(a => a.isInProgress);
        const mandatoryCompleted = activities.filter(a => a.isMandatory && a.isCompleted).groupBy(a => a.groupId);

        let checkforEsignFlag =  false;

        // Check if the module is complete
        if (canCloseActivityTab && !moduleData.isComplete && canClose !== false) {
            const allMandatoryCompleted = Object.keys(groupedByMandatory).length === Object.keys(mandatoryCompleted).length;
            const allActivitiesCompleted = Object.keys(activities.groupBy(a => a.groupId)).length === Object.keys(completedActivities).length;

            if (allMandatoryCompleted || allActivitiesCompleted) {
                if (moduleData.isSelfPaced()){
                    checkforEsignFlag = true;
                }
                else{
                    moduleData.isComplete = true;
                    moduleData.completedOn = moment();
                    Skilltron.app.AppHelper.fire("corporateflow:refreshNotificationCount");
                }
            }
        } else if ((completedActivities.length > 0 || inProgressActivities.length > 0) && moduleData.completionPercentage === 0) {
            moduleData.completionPercentage = 0.5; // Mark module as started
        }
        this.setState({
            activities,
            updateKey: canClose === false ? this.state.updateKey : Date.now(),
            moduleData,
        }, () => {
            if (canClose !== false) onReady.call(this);
            if (checkforEsignFlag) {
                this.getEsignatureInfo().then(isEsignAvalibale => {
                    if (!isEsignAvalibale){
                        moduleData.isComplete = true;
                        moduleData.completedOn = moment();
                        Skilltron.app.AppHelper.fire("corporateflow:refreshNotificationCount");
                        this.checkModuleCompletionPointsAndShow(canClose !== false, fetchCompletionPoints);
                    }
                    else{
                        moduleData.isComplete = false;
                        moduleData.completedOn = null;
                    }
                    this.setState({
                        moduleData
                    })
                })
            }
        });
    },

    checkModuleCompletionPointsAndShow: function (showPopup, fetchCompletionPoints) {
        var me = this;
        if (this.state.moduleData.moduleCompletionPoints === null || (!showPopup && fetchCompletionPoints)) {
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("moduleDetailedView.listing.modulecompletionretrievallabel")
            });
            var getModulePointsOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getPointsEarnedForModule?moduleId={0}".format(this.state.moduleData.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var response = JSON.parse(data);
                    var moduleData = me.state.moduleData;
                    moduleData.moduleCompletionPoints = response;
                    me.setState({
                        moduleData: moduleData
                    }, () => {
                        showPopup && me.getSkillPermissionsForUser(showPopup)
                    });
                }
            });
            getModulePointsOperation.submitRequest();
        } else {
            this.setState({
                showModuleCompletionPopup: showPopup,
                showEsignatureConsentForm: false
            });
        }
    },

    getSkillPermissionsForUser: function (showPopup) {
        const me = this;
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/getUserSkillInfo?programId=0&userContext={0}&contextId=0".format(this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                const response = JSON.parse(data);
                const skillPermissionIds = response.userSkillRoleInfo.permissions.map(permission => permission.permissionId);
                const canShowShareToOthers = skillPermissionIds.contains(Skilltron.model.CorpUser.SkillLevelPermissions.LEARNER_ADDING_BUZZ)
                me.setState({
                    showModuleCompletionPopup: showPopup,
                    showEsignatureConsentForm: false,
                    canShowShareToOthers
                });
            }
        }).submitRequest();
    },

    hideModuleCompletionPopup: function () {
        this.setState({
            showModuleCompletionPopup: false
        });
    },

    learnerCallBackOnActivityClose: function () {
        if (this.state.moduleData.isClassRoomModule()) {
            this.backToListing();
            return;
        }
        var unfinishedNextActivity = this.getNextUnfinishedActivity();
        if (unfinishedNextActivity) {
            this.openActivityDetail(unfinishedNextActivity, false, true);
        } else {
            this.backToListing();
        }
    },

    renderTypeFormEmbedWidget: function () {
        var toRender = "";
        if (this.canRenderSurvey()) {
            toRender = <TypeformEmbed
                popup
                autoOpen={false}
                autoClose={1}
                url={this.state.surveyUrl}
                hideHeaders
                hideFooter
                ref={"typeformEmbed"}
                style={{top: 100}}
                onSubmit={this.onTypeFormSubmit}
            />
        }
        return toRender;
    },

    onTypeFormSubmit: function () {
        var moduleData = this.state.moduleData;
        var audienceMeta = {};
        if (moduleData.audienceMeta) {
            audienceMeta = JSON.parse(moduleData.audienceMeta);
            if (moduleData.isSelfPaced()) {
                audienceMeta.webhookResponse = "submitted";
            } else {
                if (audienceMeta.batchId === this.state.selectedBatchId) {
                    audienceMeta.webhookResponse = "submitted";
                } else if (audienceMeta.additionalBatches) {
                    var additionalBatchMeta = audienceMeta.additionalBatches.find(function (batch) {
                        return batch.batchId === this.state.selectedBatchId;
                    }, this);
                    if (additionalBatchMeta) {
                        additionalBatchMeta.webhookResponse = "submitted";
                    }
                }
            }

        } else {
            audienceMeta.webhookResponse = "submitted";
        }
        moduleData.audienceMeta = JSON.stringify(audienceMeta);
        moduleData.isComplete = true;
        this.setState({
            updateKey: new Date().valueOf(),
            moduleData: moduleData
        }, this.closeSurveyForm);
    },

    showSurveyForm: function () {
        this.setState({
            toEnforceNavigate: true
        }, function () {
            if (this.state.moduleData.evaluationId !== 0) {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: (
                        <SkilltronUI.util.LocalizedOverlay
                            ctrCls={"module-detail-overlay module-survey-answer-overlay evaluations-survey-overlay"}>
                            <SkilltronUI.view.survey.SurveyAnsweringWidget
                                evaluationId={this.state.moduleData.evaluationId}
                                evaluationRunId={this.state.moduleData.evaluationRunId}
                                canEdit={this.props.canEdit}
                                onSubmit={this.onEvaluationsSubmission}
                                user={this.props.user}
                                onClose={function () {
                                    Skilltron.app.AppHelper.hideUserAlert();
                                }}/>
                        </SkilltronUI.util.LocalizedOverlay>)
                });
            }
        });
    },

    onEvaluationsSubmission: function () {
        var moduleData = this.state.moduleData;
        moduleData.evaluationId = 0;
        moduleData.evaluationRunId = 0;
        this.setState({
            moduleData: moduleData
        }, function () {
            Skilltron.app.AppHelper.hideUserAlert();
        });
    },

    closeSurveyForm: function () {
        var typeFormRef = this.refs.typeformEmbed;
        if (typeFormRef) {
            typeFormRef.typeform.close();
        }
    },

    getNextUnfinishedActivity: function () {
        var activities = this.state.activities;
        var activitiesToLearn = [];
        activities.forEach(function (activity) {
            var groupIndex = activitiesToLearn.findIndex(function (activityToRender) {
                return activityToRender.groupId === activity.groupId;
            });
            if (groupIndex === -1 || activity.groupId === 0) {
                activitiesToLearn.push(activity);
            }
        });
        var currentActivityIndex = activitiesToLearn.findIndex(function (a) {
            return a.activityId === this.state.selectedActivity?.activityId;
        }, this);

        var unfinishedNextActivity = activitiesToLearn.find(function (activity, activityIndex) {
            var sameGroupCompletedActivity = activities.find(function (samegroupActivity) {
                return samegroupActivity.groupId === this.state.selectedActivity.groupId && samegroupActivity.isCompleted;
            }, this);
            return ((this.state.selectedActivity.isCompleted) && (!activity.isCompleted) && this.state.selectedActivity.groupId !== activity.groupId && (typeof sameGroupCompletedActivity === "undefined" || sameGroupCompletedActivity === null));
        }, this);
        if (unfinishedNextActivity) {
            var nextActivityIndex = activitiesToLearn.findIndex(function (a) {
                return a.activityId === unfinishedNextActivity.activityId;
            }, this);
            if (nextActivityIndex < currentActivityIndex) {
                return null;
            } else {
                return unfinishedNextActivity.isMandatory ? unfinishedNextActivity : null;
            }
        } else {
            return null;
        }
    },

    backToListing: function () {
        Skilltron.app.AppHelper.removeModuleTabView();
        var moduleData = this.state.moduleData;
        var activities = this.state.activities;
        var activitiesToLearn = [];
        activities.forEach(function (activity) {
            var groupIndex = activitiesToLearn.findIndex(function (activityToRender) {
                return activityToRender.groupId === activity.groupId;
            });
            if (groupIndex === -1 || activity.groupId === 0) {
                activitiesToLearn.push(activity);
            }
        });
        var completedActivities = activitiesToLearn.filter(function (activity) {
            return activity.isCompleted;
        });
        completedActivities = completedActivities.groupBy(function (activity) {
            return activity.groupId;        
        });
        activitiesToLearn = activitiesToLearn.groupBy(function (activity) {
            return activity.groupId;        
        });
        if (this.state.moduleData.isSelfPaced() && activitiesToLearn.length === completedActivities.length) {
            moduleData.isComplete = true;
            moduleData.completedOn = moment();
        }
        this.setState({
            selectedActivity: null,
            viewState: this.viewState.ACTIVITY_LISTING_VIEW,
            moduleData: moduleData
        }, function () {
            this.goBack(false, "");
        });
    },

    toEnforceNavigate: function () {
        var activitiesHavingScrom = this.state.activities.find(function (activity) {
            return activity.activityType === Skilltron.model.Activity.ActivityTypes.INTERACTIVE
        });
        return !!activitiesHavingScrom || this.state.toEnforceNavigate;
    },

    goBack: function (isLearnerCourseDisplay, moduleCategoryState) {
        if (this.refs.navBackButton) {
            this.refs.navBackButton.goBack(null, this.onAfterBackNav.bind(this, isLearnerCourseDisplay, moduleCategoryState), this.toEnforceNavigate());
        } else {
            window.history.back();
        }
    },

    onAfterBackNav: function (isLearnerCourseDisplay, moduleCategoryState) {
        Skilltron.app.AppHelper.hideLoadingMask();
        if (isLearnerCourseDisplay) {
            Skilltron.app.AppHelper.fire("corporateflow:displayLearnerCoursesList", moduleCategoryState);
        }
    },

    goUpToSkillDetailedView: function () {
        var isCompletedCourseDisplay = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_COMPLETED_COURSES_LIST_DISPLAY) === "true";
        var isEnrolledCourseDisplay = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_ENROLLED_COURSES_LIST_DISPLAY) === "true";
        var isLearnerCourseDisplay, moduleCategoryState;
        Skilltron.app.AppHelper.removeModuleTabView();
        if (isCompletedCourseDisplay) {
            isLearnerCourseDisplay = true;
            moduleCategoryState = Skilltron.model.ModuleCategoryStates.COMPLETED_MODULES;
        } else if (isEnrolledCourseDisplay) {
            isLearnerCourseDisplay = true;
            moduleCategoryState = Skilltron.model.ModuleCategoryStates.ENROLLED_MODULES;
        } else {
            isLearnerCourseDisplay = false;
            moduleCategoryState = "";
        }
        if (this.state.selectedActivity != null) { // if activity is opened then take back to activity listing
            const isYoutube = this.state.selectedActivity?.activityType === Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO;
            this.stopTracking(S.getLocaleText("common.takingYouBack"), function () {
                // activity listing screen
                this.goBack(isLearnerCourseDisplay, moduleCategoryState);
            }, null, isYoutube, false);
        } else {
            this.goBack(isLearnerCourseDisplay, moduleCategoryState);
        }
    },

    renderLeftPane: function () {
        return <div className={"module-detail-left-pane"} key={"leftpane-" + this.state.updateKey}>
            {this.renderModuleCard()}
            {this.renderClassroomModuleButtons()}
        </div>
    },

    renderClassroomModuleButtons: function () {
        if (!this.state.moduleData.isClassRoomModule()
            || this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return "";
        }

        var iltButtons = [];
        var userBatch = this.state.moduleData.moduleBatches.find(function (batch) {
            return batch.batchId === this.state.selectedBatchId;
        }, this);

        iltButtons.push(<AppButton key={3}
                                   buttonCls={"close-icon " + (this.state.viewState === this.viewState.ACTIVITY_LISTING_VIEW ? "" : "secondary-button")}
                                   buttonLabel={S.getLocaleText("moduleDetailedView.listing.activitiesButton")}
                                   clickHandler={this.showActivities}/>);

        iltButtons.push(<AppButton key={4}
                                   buttonCls={"close-icon " + (this.state.viewState === this.viewState.ILT_INSTRUCTOR_VIEW ? "" : "secondary-button")}
                                   buttonLabel={"{0} ({1})".format(S.getLocaleText("moduleDetailedView.listing.instructorsButton"), this.state.isInstructorsFetched ? this.state.totalInstructorsCount : '...')}
                                   clickHandler={this.showInstructors}
                                   disabled={this.state.isInstructorsFetched === false || this.state.totalInstructorsCount === 0}/>);

        iltButtons.push(<AppButton key={2}
                                   buttonCls={"close-icon " + (this.state.viewState === this.viewState.ILT_PARTICIPANTS_VIEW ? "" : "secondary-button")}
                                   buttonLabel={"{0} ({1})".format(S.getLocaleText("moduleDetailedView.listing.participantsButton"), this.state.isIntialParticipantsFetched ? this.state.totalParticipantsCount : '...')}
                                   clickHandler={this.showParticipants}
                                   disabled={this.state.isIntialParticipantsFetched === false || this.state.totalParticipantsCount === 0}/>);


        if (userBatch && userBatch.iltBatchSessions.length > 0) {

            iltButtons.push(<AppButton key={1}
                                       buttonCls={"close-icon " + (this.state.showSessionPopup ? "" : "secondary-button")}
                                       buttonLabel={S.getLocaleText("moduleDetailedView.listing.batchSessionsButton")}
                                       clickHandler={this.showSessionsPopup}/>);
        }


        return <div className={"module-buttons"}>
            {iltButtons}
        </div>;
    },

    renderBatchAttachments: function () {
        var toRender = "";
        var selectedBatch = this.state.moduleData.moduleBatches.find(function (batch) {
            return batch.batchId === this.state.selectedBatchId
        }, this);
        if ((selectedBatch && selectedBatch.attachments.length > 0) || (this.state.moduleData.batchInfo && this.state.moduleData.batchInfo.attachments.length > 0)) {
            toRender = <AppButton key={6} buttonCls="close-alert-button"
                                  buttonIconCls=""
                                  buttonLabel={S.getLocaleText("moduleDetailedView.listing.viewAttachmentsButton")}
                                  clickHandler={this.openAttachmentsList}/>
        }
        return toRender;
    },

    openAttachmentsList: function () {
        this.setState({
            showAttachmentsList: true
        });
    },

    hideAttachmentsList: function () {
        this.setState({
            showAttachmentsList: false
        });
    },

    renderAttachmentsList: function () {
        var toRender = "";
        if (this.state.showAttachmentsList) {
            toRender = <div className={"setting-overlay attachment-overlay"}>
                <ViewAttachmentModal localAttachments={[]}
                                     fetchAttachments={true}
                                     user={this.props.user}
                                     learnerModuleId={this.state.moduleData.moduleId}
                                     attachmentContextId={this.state.selectedBatchId}
                                     onClose={this.hideAttachmentsList}/>
            </div>
        }
        return toRender;
    },


    downloadAttachment: function (e, attachmentId) {
        var documentFileUrl = Skilltron.app.AppHelper.getServerUrl("api/fileattachment/downloadAttachment/{0}"
            .format(attachmentId));
        var me = this;
        this.setState({
            isDownloading: true
        }, function () {
            var downloadActivity = new Heuristix.AjaxCaller({
                serviceUrl: documentFileUrl,
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var fileData = [data];
                    var mimeType = downloadActivity.getResponseHeader("content-type");
                    var contentDepo = downloadActivity.getResponseHeader("Content-Disposition");
                    var fileName = me.getFileName(contentDepo);
                    Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, mimeType);
                    me.setState({isDownloading: false});
                }
            });

            downloadActivity.submitRequest({responseType: "arraybuffer"});
        });
    },

    getFileName: function (data) {
        var name = "";
        if (data && data.indexOf('attachment') !== -1) {
            var filenameRegex = /filename[^;=\n]*=((['"]).*?\2|[^;\n]*)/;
            var matches = filenameRegex.exec(data);
            if (matches != null && matches[1]) {
                name = matches[1].replace(/['"]/g, '');
            }
        }
        return name;
    },
    checkAllAssessmentsGraded: function () {
        var isGraded = true, activities = this.state.activities;
        var assessmentRecords = activities.filter(function (activity) {
            return activity.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT;
        });
        if (assessmentRecords.length > 0) {
            var gradedAssessments = assessmentRecords.filter(function (assessment) {
                return assessment.isGraded === true;
            });
            var incompleteGradedAssessments = gradedAssessments.filter(function (assessment) {
                return !(assessment.isCompleted && assessment.isGraded);
            });
            var nonGradedAssessments = assessmentRecords.filter(function (assessment) {
                return assessment.isGraded === false;
            });
            var incompleteNonGradedAssessments = nonGradedAssessments.filter(function (assessment) {
                return !assessment.isCompleted;
            });
            isGraded = (incompleteGradedAssessments.length === 0) && (incompleteNonGradedAssessments.length === 0);
        }
        return isGraded;
    },
    renderParticipantsList: function () {
        var participantName = S.getLocaleText("moduleDetailedView.listing.iltUserCategories.participants");
        var skillRoleNames = [participantName]
        this.state.batchParticipants.forEach(function (participant) {
            participant.roleName = participantName;
        });
        var users = this.state.batchParticipants;
        return <SkilltronUI.util.CategorizedUserListingWidget userList={users}
                                                              key={this.state.participantsUpdateKey}
                                                              ctrlCls={"classroom-users"}
                                                              categories={skillRoleNames}
                                                              categoryName="roleName"
                                                              isTabsExpanded={true}
                                                              canSelectUser={true}
                                                              userSelectHandler={this.showUserProfile}
                                                              user={this.props.user}
                                                              userContext={this.props.userContext}
                                                              totalUserCount={this.state.totalParticipantsCount}/>;
    },

    getMandatoryTag: function(){
        return <SkilltronUI.util.AppTag ctrCls={"mandatory-tag"} title={S.getLocaleText("common.required")} iconCls={"icon-mandatory-star"} isNewIcon={true}/>
    },

    renderInstructorsList: function () {
        var instructorName = S.getLocaleText("moduleDetailedView.listing.iltUserCategories.instructors");
        var skillRoleNames = [instructorName];
        this.state.batchInstructors.forEach(function (instructor) {
            instructor.roleName = instructorName;
        });
        var users = this.state.batchInstructors;
        return <SkilltronUI.util.CategorizedUserListingWidget userList={users}
                                                              key={this.state.batchUpdateKey}
                                                              ctrlCls={"classroom-users"}
                                                              categories={skillRoleNames}
                                                              categoryName="roleName"
                                                              isTabsExpanded={true}
                                                              canSelectUser={true}
                                                              userSelectHandler={this.showUserProfile}
                                                              user={this.props.user}
                                                              userContext={this.props.userContext}/>;
    },
    renderRightPane: function () {
        var activities = "", activitiesHeading = "", pageContent = "", batchInformation = "", preReadModules = "",
            toRender = "",toRenderInfo="";
        var tabs = [{
            name: S.getLocaleText("ListingViewSkillDetails.tabs.infoTabText"),
            data: this.tabViewState.INFOVIEW,
            ctrCls: "team-info-tab",
            active: this.state.tabViewState === this.tabViewState.INFOVIEW
        }];
        if (this.props.user.isBuzzEnabled()) {
            tabs.push({
                name: S.getLocaleText("common.buzz"),
                data: this.tabViewState.BUZZVIEW,
                ctrCls: "team-buzz-tab",
                active: this.state.tabViewState === this.tabViewState.BUZZVIEW,
                disabled: !this.state.moduleData.isBuzzEnabled
            });
        }
        if (this.state.viewState === this.viewState.ACTIVITY_LISTING_VIEW) {
            preReadModules = this.renderPreReadModules();
            if (this.state.activities.length > 0) {
                if (this.state.moduleData.isSelfPaced()) {
                    activities = this.renderSPActivities();
                } else {
                    activities = this.renderClassRoomActivities();
                }
                activitiesHeading = <div className="about-module">
                    <div className="skill-info-tile-title">
                        <div className="show-loading-placeholder">{S.getLocaleText("common.activities")}</div>
                    </div>
                </div>;
            }
            if (activities !== "" || activitiesHeading !== "" || preReadModules !== "") {
                pageContent = <div className={"activity-listing-container"}>
                    {preReadModules}
                    {activitiesHeading}
                    {activities}
                </div>;
            }
        } else if (this.state.viewState === this.viewState.ILT_INSTRUCTOR_VIEW) {
            pageContent = <div className={"activity-listing-container"}>
                {this.renderInstructorsList()}
            </div>
        } else {
            pageContent = <div className={"activity-listing-container"}>
                {this.renderParticipantsList()}
                {this.renderScrollLoadingSpinner()}
            </div>
        }

        if (this.state.moduleData.isClassRoomModule()) {
            var moduleBatches = this.state.moduleData.moduleBatches;
            var batchInfo = moduleBatches.find(function (batch) {
                return batch.batchId === this.state.selectedBatchId;
            }, this);
            var participantLog = JSON.parse(this.state.moduleData.participationLog);
            var attendance = this.getAttendanceStatusForBatch(participantLog, this.state.selectedBatchId);
            var attendanceStatus = attendance === 0 ? S.getLocaleText("common.presentLabel") : attendance === 1 ? S.getLocaleText("common.absentLabel") : S.getLocaleText("common.unmarkedLabel");
            var attendanceCtrCls = attendance === 0 ? "present" : attendance === 1 ? "absent" : "unmarked";
            if (this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
                && batchInfo && batchInfo.batchMetaData !== "") {
                var meta = JSON.parse(batchInfo.batchMetaData);
                var venue = meta.venue !== "" ? meta.venue : "";
                var location = (meta.location && Object.keys(meta.location).length > 0
                && (meta.location.locationName !== "" && meta.location.locationName !== null)) ? meta.location.locationName : S.getLocaleText("moduleDetailedView.listing.geolocationNotProvided");
                var dateDetail = (batchInfo.batchStartDate && batchInfo.batchEndDate) ? moment(batchInfo.batchStartDate).format("DD MMM, Y hh:mm a") + S.getLocaleText("skillDetailedView.listing.toInDateLabel") + moment(batchInfo.batchEndDate).format("DD MMM, Y hh:mm a") : S.getLocaleText("skillDetailedView.listing.datestobeAnnounces");
                batchInformation = (<div className={"batch-information"} key={this.state.batchUpdateKey}>
                    <div className="about-module">
                        <div className="skill-info-tile-title">
                            <div
                                className="show-loading-placeholder">{S.getLocaleText("moduleDetailedView.listing.aboutBatch")}</div>
                        </div>
                    </div>
                    <div className="skill-description-text">
                        <div className={"batch-name"}><b>{S.getLocaleText("skillDetailedView.listing.batchNameLabel")}</b>{batchInfo.batchName}
                            {(batchInfo.iltBatchSessions.length === 0 && moment(batchInfo.batchStartDate).isBefore(moment())) &&
                                <span
                                    className={"batch-attendance {0}".format(attendanceCtrCls)}>{attendanceStatus}</span>}
                        </div>
                        <div className={"batch-date"}><b>{S.getLocaleText("skillDetailedView.listing.batchDateLabel")}</b>{dateDetail}</div>
                        {(meta.location && meta.location.lat && meta.location.lng && this.props.user.isGoogleApiEnabled()) &&
                            <SkilltronUI.view.skilldetail.ClassroomBatchLocation location={meta.location}/>}
                        <div className={"venue-detail"}>
                            <div className="venue-icon">
                                <AppIcon iconCls="icon-venue" ctrCls="location-icon" isNewIcon={true}/>
                            </div>
                            <div className={"venue-name"}>{this.getVenue(venue)}</div>
                        </div>
                        <div className="geo-location">
                            <div className="location-icon">
                                <AppIcon iconCls="icon-geolocation" ctrCls="location-icon" isNewIcon={true}/>
                            </div>
                            <div className={"location-name"}>{location}</div>
                        </div>
                    </div>
                </div>);
            }
        }

        var loadingCls = (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) ? "loading-view" : "";
        var scrollCls = "";
        var moduleBuzzCls = this.state.canShowCreateBuzzButton ? "module-buzz-detail" : "";
        toRender = (<div
            className={"module-detail-right-pane activities-left-pane col-xs-12 no-padding full-height {0} {1}".format(loadingCls, moduleBuzzCls)}
            onScroll={this.loadLearners}>
            <Scrollbars className={"module-activities-view-scroll-bar "}>
                <div className="skill-info-tile section-1 module-info-section">
                    <div className="about-module">
                        <div className="skill-info-tile-title">
                            <div
                                className="show-loading-placeholder">{S.getLocaleText("moduleDetailedView.listing.aboutModule")}</div>
                        </div>
                    </div>
                    <div className="skill-description-text module-description">
                        {this.renderModuleDescription()}
                        {this.renderRequiredTag()}
                    </div>
                    {batchInformation}
                </div>
                {pageContent}
            </Scrollbars>
        </div>);

        switch (this.state.tabViewState) {
            case this.tabViewState.INFOVIEW:
                toRenderInfo = toRender;
                break;
            case this.tabViewState.BUZZVIEW:
                toRenderInfo = <div className="module-listing-wrapper">
                    <Scrollbars className="module-buzz-list">
                        <SkilltronUI.view.corporate.buzz.MyBuzzPostsListingView user={this.props.user}
                                                                                isFullScreen={true}
                                                                                shareType={Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE}
                                                                                contextId={this.props.moduleId}
                                                                                isCommonEntityFilterRequired={false}
                                                                                isModuleLevelBuzz={true}
                                                                                onFetchingBuzzPost={this.renderBuzzPostButton}
                                                                                createBuzzToTeam={this.createBuzzToTeam}
                                                                                userContext={this.props.userContext}/>
                    </Scrollbars>
                    {
                        this.state.canShowCreateBuzzButton &&
                        <div className="create-buzz">
                            <AppButton buttonLabel={S.getLocaleText("buzzView.listing.createBuzzButton")}
                                       buttonCls="positive-button" clickHandler={this.createModuleLevelBuzz}/>
                        </div>
                    }
                </div>;
                break;
        }
        var tabView =
            (<TabbedComponent tabs={tabs} ctrCls={"new-tabs-container hidden-xs"} iconCls={"icon-mmodule-count"}
                              onTabSelection={this.changeViewState}/>);
        return (
            <div className="col-md-12 module-listing-ctr">
                {this.renderVersionInfo()}
                {tabView}
                {toRenderInfo}
            </div>
        );
    },

    canRenderVersionBanner() {  
        const { moduleData, showVersionInfo, loadingState } = this.state;
        const versionConfig = this.props.user.getPlatformModuleConfiguration().getVersionConfig();
        
        return  versionConfig?.isVersionEnabled &&
                moduleData.isVersionEnabled &&
                !moduleData.isLatestVersionModule() && 
                showVersionInfo && 
                (loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE) ;
    },

    renderVersionInfo() {
        const bannerMsg = S.getLocaleText("versioning.learnerView.selectVersionInfoMessage");
        return this.canRenderVersionBanner() && (
            <Banner
                bannerMsg={bannerMsg}
                ctrCls={"versioning-ctr version-setting-info"}
                onClose={this.closeVersionBannerInfo}
                toShowCloseIcon={true}
            />
        )
    },

    closeVersionBannerInfo(){
        this.setState({
            showVersionInfo: false
        })
    },

    renderBuzzPostButton: function () {
        this.setState({
            canShowCreateBuzzButton: true
        })
    },

    changeViewState: function (tabIndex, viewState) {
        this.setState({
            tabViewState: viewState
        }, function () {
            if (this.state.tabViewState === this.tabViewState.BUZZVIEW) {
                Skilltron.app.AppHelper.storeModuleTabView(this.state.tabViewState);
            }
        });
    },

    createModuleLevelBuzz: function () {
        Skilltron.app.AppHelper.fire("corporateflow:onBuzzCreate", null);
    },

    isUrl: function (url) {
        var regexp = /(ftp|http|https):\/\/(\w+:{0,1}\w*@)?(\S+)(:[0-9]+)?(\/|\/([\w#!:.?+=&%@!\-\/]))?/;
        return regexp.test(url);
    },

    getVenue: function (venue) {
        if (venue) {
            if (this.isUrl(venue)) {
                return <a target={'_blank'} href={venue} className="">{venue}</a>
            }
            return venue;
        }
        return '-';
    },

    surveySubmitted: function (data) {
        var moduleInfo = this.state.moduleData;
        var metaInfo = JSON.parse(moduleInfo.metaInformation);
        if (data.surveyId === metaInfo.surveyId) {
            this.onTypeFormSubmit();
        }
    },

    getAttendanceStatusForBatch: function (participantLog, batchId) {
        var attendanceDetails = participantLog.attendance;
        var batches = [];
        if (participantLog.additionalParticipationLogs.length > 0) {
            var participant = participantLog.additionalParticipationLogs.map(function (participant) {
                batches.push(participant.batchId);
                if (participant.batchId === batchId) {
                    return participant.attendance;
                }
            }, this).filter(function (attendance) {
                return attendance || attendance === 0;
            })
            if (batches.includes(batchId)) {
                attendanceDetails = participant[0];
            }
        }
        return attendanceDetails;
    },

    renderSPActivities: function () {
        var isActivityShown = this.state.viewState !== this.viewState.ACTIVITY_LISTING_VIEW;
        if (this.state.activities.length === 0) {
            return "";
        }
        var activityListing = [], count = this.state.activities.length, totalDuration = 0;
        var activitiesToRender = [];
        this.state.activities.forEach((activity) => {
            var groupIndex = activitiesToRender.findIndex(function (activityToRender) {
                return activityToRender.groupId === activity.groupId;
            });
            if (groupIndex === -1 || activity.groupId === 0) {
                const preferredLanguageActivity = this.getUserPreferredLanguageActivity(activity);
                activitiesToRender.push(preferredLanguageActivity || activity);
            }
            // If the current activity group has incomplete activity in the render list replace with completed Activity
            if (activity.isCompleted || activity.isInProgress) {
                var sameGroupInCompleteActivityIndexInRenderList = activitiesToRender.findIndex(function (activityToRender) {
                    return activityToRender.groupId === activity.groupId && !activityToRender.isCompleted;
                });
                if (sameGroupInCompleteActivityIndexInRenderList !== -1) {
                    activitiesToRender[sameGroupInCompleteActivityIndexInRenderList] = activity;
                }
            }
        });
        activitiesToRender.forEach(function (activityData, i) {
            var key = "activity-{0}".format(activityData.activityId);
            var selected = (this.state.selectedActivity !== null && (this.state.selectedActivity.activityId === activityData.activityId));
            var canAccess = this.state.moduleData.canLearnerAccessActivity(i + 1, activityData, activitiesToRender);
            var showProgressLine = (this.state.launchingActivityId === activityData.activityId && this.state.showStartingProgress);

            var availableLanguages = [];
            if(activityData.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ_V2) {
                availableLanguages = activityData.getActivityTypeDisplayMeta().contentLanguages;
            }
            else if (activityData.groupId !== 0) {
                availableLanguages = this.state.activities.filter(function (activityRecord) {
                    return activityData.groupId === activityRecord.groupId && activityRecord.isValid;
                });
            }

            activityListing.push(
                <SkilltronUI.view.module.LearnerActivityItemDisplay canAccess={canAccess} key={key}
                                                                    showStartingProgress={showProgressLine}
                                                                    availableLangCount={availableLanguages.length}
                                                                    isSelected={selected}
                                                                    isConciseView={false}
                                                                    onActivitySelection={this.checkAndRenderConsentForm}
                                                                    canShowMandatoryTag={this.state.moduleData.isSelfPaced()}
                                                                    activityData={activityData}/>
            );
            totalDuration += activityData.getAssessedDuration(this.props.userContext);
        }, this);

        var conciseCls = isActivityShown ? "concise-view-container" : "";
        var headingText = "";
        if (isActivityShown) {
            headingText = S.getLocaleText("common.activities");
        } else if (this.state.isLeftPaneCollapsed) {
            headingText = S.getLocaleText("moduleDetailedView.listing.headingWithModuleName").format(this.state.moduleData.name);
        } else {
            headingText = S.getLocaleText("moduleDetailedView.listing.heading");
        }

        return (
            <div key="item-3" className={"col-xs-12 activities-list-container " + conciseCls}>
                <SkilltronUI.view.module.ActivityListing
                    uiStateId={this.state.programId + "-" + this.state.skillId + "-" + this.props.moduleId + "-" + conciseCls + "-" + "activities-list"}
                    ctrCls="activities-list" ref="listing"
                    activities={this.state.activities}
                    allowReordering={false}>
                    {activityListing}
                </SkilltronUI.view.module.ActivityListing>
            </div>);
    },

    openActivityDetail: function (activityToOpen, defaultToAnalyticsMode, isReplace) {
        this.setState({
            showPopup: false,
            defaultToAnalyticsMode: defaultToAnalyticsMode
        }, function () {
            // navigating to activity url
            this.checkAndOpenActivityDetail(isReplace, activityToOpen.activityId)
        })
    },

    checkAndOpenActivityDetail: function (isReplace, activityId) {
         var activityUrl = `/module/${this.props.moduleId}/${activityId}`;
         if(this.props.isHostedModule){
             activityUrl =  `/module/mooc/${this.props.moduleId}/${activityId}`;
         }
        if (isReplace) {
            Skilltron.app.AppHelper.replaceUrl(activityUrl);
        } else {
            Skilltron.app.AppHelper.navigateToUrl(activityUrl, true);
        }
    },

    openModule: function () {
        var module = this.state.moduleData;
        switch (module.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
                if (!module.isNotAllowedToOpenModule()) {
                    this.renderModuleDetails(module);
                }
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
                Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(module.moduleId));
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                if (module.partnerRedirectUrl) {
                    Skilltron.app.AppHelper.openClassUrl(module.partnerRedirectUrl);
                }
                break;
        }
    },

    renderPreReadModules: function () {
        var modulesToRender = "";

        if (this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
            && this.state.moduleData.preReadModules.length > 0) {
            var moduleItems = this.state.moduleData.preReadModules.map(function (preReadModule) {
                var isExternalProvider = preReadModule.isExternalProvider();
                return <SkilltronUI.view.corporate.ModuleListItem user={this.props.user}
                                                                  showModuleImage={true}
                                                                  userContext={this.props.userContext}
                                                                  moduleData={preReadModule}
                                                                  onModuleItemClick={this.openModule}
                                                                  renderLoadingItem={false}
                                                                  isHostedModule={this.props.isHostedModule}
                                                                  isDueDateNeeded={true}
                                                                  isStatusInfoNeeded={true}
                                                                  canAccessModule={true}
                                                                  isProgressBarNeeded={true}
                                                                  isTypeDurationNeeded={true}
                                                                  isExternalProvider={isExternalProvider}
                                                                  key={preReadModule.moduleId}/>
            }, this);
            modulesToRender = <div className="pre-module-container classroom-section">
                <div className="about-module">
                    <div className="skill-info-tile-title">
                        <div
                            className="show-loading-placeholder">{S.getLocaleText("moduleDetailedView.listing.prereadmodulesheading")}</div>
                    </div>
                </div>
                <div className={"pre-read-modules-content"}>
                    {moduleItems}
                </div>
            </div>
        }
        return modulesToRender;
    },

    renderModuleDetails: function (module) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay skill-explore-module-detail"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={module}
                                                                                isExploreView={this.props.isExploreView}
                                                                                onEnrolled={this.updateModuleState}
                                                                                user={this.props.user}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    renderClassRoomActivities: function () {
        if (this.state.activities.length > 0) {
            var isActivityShown = this.state.viewState !== this.viewState.ACTIVITY_LISTING_VIEW;
            var conciseCls = isActivityShown ? "concise-view-container" : "";

            var preModuleActivities = this.renderILTSections(Skilltron.model.Activity.ActivityMappingTypes.PRE_MODULE),
                trainingMaterials = "", postModuleActivities = "";
            var selectedBatch = this.state.moduleData.moduleBatches.find(function (batch) {
                return batch.batchId === this.state.selectedBatchId
            }, this);
            if (this.isUserPresentInModule()) {
                trainingMaterials = this.renderILTSections(Skilltron.model.Activity.ActivityMappingTypes.TRAINING_MATERIAL);
            }
            if (selectedBatch && selectedBatch.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED && this.state.moduleData.isComplete) {
                postModuleActivities = this.renderILTSections(Skilltron.model.Activity.ActivityMappingTypes.POST_MODULE);
            }
            return (
                <div key={"Ilt" + this.state.updateKey}
                     className={"col-xs-12 activities-list-container classroom-activity-list " + conciseCls}>
                    {preModuleActivities}
                    {trainingMaterials}
                    {postModuleActivities}
                </div>);
        } else {
            return "";
        }
    },

    renderILTSections: function (mappingType) {
        var isActivityShown = this.state.viewState !== this.viewState.ACTIVITY_LISTING_VIEW;
        var isConciseView = Heuristix.support.isMobilePhone() || isActivityShown;
        var conciseCls = isActivityShown ? "concise-view-container" : "";
        var activitiesList = this.getActivitiesUnderSection(mappingType);
        var sectionHeading = "";
        if (activitiesList.length > 0) {
            if (mappingType === Skilltron.model.Activity.ActivityMappingTypes.PRE_MODULE) {
                sectionHeading = S.getLocaleText("exploreView.moduleDetailedPopup.preRead.plural");
            } else if (mappingType === Skilltron.model.Activity.ActivityMappingTypes.POST_MODULE) {
                sectionHeading = S.getLocaleText("exploreView.moduleDetailedPopup.postRead.plural");
            } else if (mappingType === Skilltron.model.Activity.ActivityMappingTypes.TRAINING_MATERIAL) {
                sectionHeading = S.getLocaleText("exploreView.moduleDetailedPopup.trainingMaterials");
            }
            return (<div className="pre-module-container classroom-section">
                <div className="about-module">
                    <div className="skill-info-tile-title">
                        <div className="show-loading-placeholder">{sectionHeading}</div>
                    </div>
                </div>
                <SkilltronUI.view.module.ActivityListing
                    uiStateId={this.state.programId + "-" + this.state.skillId + "-" + this.props.moduleId + "-" + conciseCls + "-" + "activities-list"}
                    ctrCls="activities-list" ref="listing"
                    activities={this.state.activities}
                    onQuestionMoveDown={this.moveActivityDown}
                    onQuestionMoveUp={this.moveActivityUp}>
                    {activitiesList}
                </SkilltronUI.view.module.ActivityListing>
            </div>);
        } else {
            return "";
        }
    },

    getActivitiesUnderSection: function (mappingType) {
        var activitiesList = [], activities = [];
        var isActivityShown = this.state.viewState !== this.viewState.ACTIVITY_LISTING_VIEW;
        var isConciseView = Heuristix.support.isMobilePhone() || isActivityShown;
        var conciseCls = isActivityShown ? "concise-view-container" : "";
        if (this.state.activities.length > 0) {
            activities = this.state.activities.filter(function (activity) {
                return (activity.mappingType === mappingType)
            });
            if (activities.length > 0) {
                var activitiesToRender = [];
                activities.forEach((activity) => {
                    var groupIndex = activitiesToRender.findIndex(function (activityToRender) {
                        return activityToRender.groupId === activity.groupId;
                    });
                    if (groupIndex === -1 || activity.groupId === 0) {
                        const preferredLanguageActivity = this.getUserPreferredLanguageActivity(activity);
                        activitiesToRender.push(preferredLanguageActivity || activity);
                    }

                    // If the current activity group has incomplete activity in the render list replace with completed Activity
                    if (activity.isCompleted) {
                        var sameGroupInCompleteActivityIndexInRenderList = activitiesToRender.findIndex(function (activityToRender) {
                            return activityToRender.groupId === activity.groupId && !activityToRender.isCompleted;
                        });
                        if (sameGroupInCompleteActivityIndexInRenderList !== -1) {
                            activitiesToRender[sameGroupInCompleteActivityIndexInRenderList] = activity;
                        }
                    }
                });
                activitiesToRender.forEach(function (activityData, i) {
                    var key = "activity-{0}".format(activityData.activityId);
                    var selected = (this.state.selectedActivity !== null && (this.state.selectedActivity.activityId === activityData.activityId));
                    if (activityData.isActivityValid()) {
                        var availableLanguages = [];
                        if(activityData.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ_V2) {
                            availableLanguages = activityData.getActivityTypeDisplayMeta().contentLanguages;
                        }
                        else if (activityData.groupId !== 0) {
                            availableLanguages = this.state.activities.filter(function (activityRecord) {
                                return activityData.groupId === activityRecord.groupId && activityRecord.isValid;
                            });
                        }
                        activitiesList.push(
                            <SkilltronUI.view.module.LearnerActivityItemDisplay key={key}
                                                                                isSelected={selected}
                                                                                isConciseView={isConciseView}
                                                                                availableLangCount={availableLanguages.length}
                                                                                onActivitySelection={this.openActivityForLearner}
                                                                                canShowMandatoryTag={this.state.moduleData.isSelfPaced()}
                                                                                activityData={activityData}/>
                        );
                    }
                }, this);
            } else {
                var infoEmptyMessage = S.getLocaleText("skillDetailedView.creation.noActivities");
                activitiesList = <div className={"text-center empty-message"}>
                    {infoEmptyMessage}
                </div>;
            }
        }
        return activitiesList;
    },
    checkAndRenderConsentForm: function (activityToOpen, isReplace) {
        var consentFormEnabled = this.props.user.getPlatformModuleConfiguration().isSelfPacedModuleConsentFormEnabled();
            if (this.state.moduleData.moduleType===Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED && consentFormEnabled  && !this.state.moduleData.isComplete && !this.state.activities.some(x => x.isInProgress || x.isCompleted)) 
            {
                this.setState({ 
                    customConsentFormDetails:{
                        activityToOpen,
                        isReplace
                    }
                });
            } else {
                this.openActivityForLearner(activityToOpen, isReplace);
            }
   },
  handleConsentAgree: function () {
        if (this.state.customConsentFormDetails) {
            this.openActivityForLearner(this.state.customConsentFormDetails.activityToOpen, this.state.customConsentFormDetails.isReplace);
            this.setState({ customConsentFormDetails: null });
        }
    },
    openActivityForLearner: function (activityToOpen, isReplace) {
        let moduleData = this.state.moduleData;
        let due = moment(moduleData?.completionDueDate),todayMoment = moment();
        let isLockNeeded = moduleData.isDueLockNeeded && (moduleData.completionDueDate != null && moment(due).isBefore(todayMoment));
        let isActivityCompleted = (activityToOpen?.isComplete);
        let isActivityInprogess = activityToOpen?.isInProgress;
        if( (!isActivityCompleted && !isActivityInprogess) &&  isLockNeeded)
        {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("skillDetailedView.activitiesView.dueLockMessage").format(due.format("MMM Do, YYYY [at] hh:mm A"))
            });
            return;
        }
        var sameGroupActivities = this.state.activities.filter(function (activity) {
            return activity.groupId === activityToOpen.groupId;
        });
        var consumedSameGroupActivities = sameGroupActivities.filter(function (activity) {
            return activity.isConsumed || activity.isCompleted;
        });
        if (this.props.user.isMultiContentLanguageEnabled() && ((!activityToOpen.isConsumed && sameGroupActivities.length > 1) && consumedSameGroupActivities.length === 0)) {

            if (activityToOpen.activityType !== Skilltron.model.Activity.ActivityTypes.QUIZ) {
                var preferredLanguageActivity = this.getUserPreferredLanguageActivity(activityToOpen);
                if (preferredLanguageActivity) {
                    this.setState({
                        selectedActivityToOpen: preferredLanguageActivity,
                        selectedActivity: preferredLanguageActivity
                    }, function () {
                        this.openSelectedActivity();
                    });
                    return;
                }
            }
            this.setState({
                showPopup: false,
                showLanguageSelector: true,
                selectedActivityToOpen: activityToOpen,
                selectedActivity: activityToOpen,
                isReplace: isReplace
            });
            return;
        }
        isReplace = isReplace === true;
        if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return;
        }
        var toReplaceNavigation = (isReplace);
        // Reset opening activity and clearing timeout
        this.setState({
            showStartingProgress: false,
            launchingActivityId: 0
        }, function () {
            window.clearTimeout(this.activityOpenTimer);
        });
        // If learner is currently looking at an activity, record learner progress and then open the one selected
        if (this.state.selectedActivity != null && this.state.selectedActivity.activityId !== activityToOpen.activityId) {
            const isYoutube = this.state.selectedActivity?.activityType === Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO;
            this.stopTracking(S.getLocaleText("moduleDetailedView.listing.openingThisActivity"),
                function (savedActivityAnalyticsData) {
                    this.checkAndSetActivityProgressForLearner(savedActivityAnalyticsData, function () {
                        this.openActivityDetail(activityToOpen, false, toReplaceNavigation);
                    });
                }, null, isYoutube, false
            );
        } else {
            this.openActivityDetail(activityToOpen, false, toReplaceNavigation);
        }
    },

    renderModuleCard: function () {
        var moduleData = this.state.moduleData;
        let moduleRatingCount = this.state.moduleRatingCount;
        moduleData.isAccessible = true;
        moduleData.moduleDueDate = moduleData.completionDueDate;
        return (
            <SkilltronUI.view.corporate.ModuleListItem user={this.props.user}
                                                       userContext={this.props.userContext}
                                                       onleaderboardPointClick={this.checkModuleCompletionPointsAndShow}
                                                       showUnEnrolledButton={false}
                                                       isDueDateNeeded={true}
                                                       onModuleItemClick={Utils.emptyFn}
                                                       moduleData={moduleData}
                                                       moduleRatingCount={moduleRatingCount}
                                                       onRatingChange={this.onRatingChange}
                                                       canAccessModule={false}
                                                       isProgressBarNeeded={false}
                                                       isStatusInfoNeeded={false}
                                                       isTypeDurationNeeded={false}
                                                       key={this.state.updateKey + "astocomplete"}
                                                       isFullScreen={true}
                                                       renderLoadingItem={this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING}
                                                       showAsToCompleteItem={false}
            />);
    },

    getModuleDetailWithActivities: function (moduleId, callBack) {
        var me = this;
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.FORCE_RENDER);
        var getModulesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getModuleWithActivitiesForLearner/{0}/{1}?isHostedModule={2}"
                .format(moduleId, this.props.userContext, this.props.isHostedModule)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var skillModuleData = JSON.parse(data), activities = [];
                if (typeof skillModuleData.errorCode !== "undefined") {
                    me.handleErrors(skillModuleData);
                } else {
                    var moduleData = new Skilltron.model.skill.LearnerSkillModule(skillModuleData);
                    if (moduleData.preReadModules.length > 0) {
                        moduleData.preReadModules.forEach(function (preRead) {
                            preRead.setAllLearnerModules(moduleData.preReadModules);
                        });
                    }
                    skillModuleData.activities.forEach(function (activityData) {
                        var learnerData = new Skilltron.model.LearnerActivity(activityData);
                        var isLearnerQuizNotStarted = (!learnerData.isCompleted && !learnerData.isInProgress) && learnerData.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ
                        if (isLearnerQuizNotStarted) {
                            var quizMeta = JSON.parse(learnerData.metaInformation);
                            learnerData.reattemptsPending = quizMeta?.reattemptsAllowed;
                        }
                        activities.push(learnerData);
                    });
                    if (skillModuleData.userSkillRoleInfo) {
                        var skillPermissionIds = skillModuleData.userSkillRoleInfo.permissions.map(function (p) {
                            return p.permissionId;
                        });
                        me.props.user.setSubjectLevelPermissions(skillPermissionIds);
                    }
                    var surveyModel = new Skilltron.model.skill.ClassRoomModule(skillModuleData);
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        activities: activities,
                        isLoading: false,
                        updateKey: new Date().valueOf(),
                        moduleData: moduleData,
                        moduleRatingCount: moduleData.moduleRating,
                        surveyUrl: surveyModel.previewUrl
                    }, function () {  
                        callBack =  callBack || Utils.emptyFn;  
                        callBack();                    
                        if (me.props.activityIdToTrigger) {
                            me.openActivityFromUrl(me.props.activityIdToTrigger);
                        }
                        if (this.state.moduleData.isClassRoomModule()) {
                            var selectedBatch = localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.SELECTED_BATCH_ID);
                            if (selectedBatch) {
                                this.setState({
                                    selectedBatchId: parseInt(selectedBatch)
                                }, function () {
                                    localStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.SELECTED_BATCH_ID);
                                    me.getAvailableEvaluationDetail();
                                    me.getClassRoomBatches();
                                    me.getClassRoomInstructors();
                                    me.getClassRoomParticipants();
                                });
                            } else {
                                me.setState({
                                    selectedBatchId: moduleData.batchInfo.batchId
                                }, function () {
                                    me.getClassRoomBatches();
                                    me.getAvailableEvaluationDetail();
                                    me.getClassRoomInstructors();
                                    me.getClassRoomParticipants();
                                });
                            }
                        }else
                        {
                            me.getAvailableEvaluationDetail();
                        }
                    });
                }
            }
        });
        getModulesOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: response.message, okButtonClickHandler: function () {
                        me.goUpToSkillDetailedView();
                    }
                });
            }
        });
    },

    getAvailableEvaluationDetail: function () {
        var me = this;
        var getEvaluationIdOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/getEvaluationDetailOfEntityForEvaluatee?evaluationEntityId={0}&evaluatorUserId={1}&evaluationRunEntityId={2}").format(this.state.moduleData.moduleId, this.props.user.userId, this.state.selectedBatchId),
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var evaluationData = JSON.parse(data);
                var moduleData = me.state.moduleData;
                if (evaluationData) {
                    moduleData.evaluationId = evaluationData.evaluationId;
                    moduleData.evaluationRunId = evaluationData.evaluationRunId;
                }else{
                    moduleData.evaluationId = 0;
                    moduleData.evaluationRunId = 0;
                }
                me.setState({
                    moduleData: moduleData
                });
            }
        });
        getEvaluationIdOperation.submitRequest();
    },

    openActivityFromUrl: function (toLaunchActivityId) {
        if (this.state.moduleData) {
            //activityData is not Present incase of activity launch from url

            var activityToOpen = this.state.activities.find(function (activityData) {
                return activityData.activityId === toLaunchActivityId;
            });

            var sameGroupActivities = this.state.activities.filter(function (activity) {
                return activity.groupId === activityToOpen.groupId;
            });
            var consumedSameGroupActivities = sameGroupActivities.filter(function (activity) {
                return activity.isConsumed || activity.isCompleted;
            });
            if (this.props.user.isMultiContentLanguageEnabled() && (!activityToOpen.isConsumed && sameGroupActivities.length > 1 && consumedSameGroupActivities.length === 0)) {
                if (activityToOpen.activityType !== Skilltron.model.Activity.ActivityTypes.QUIZ) {
                    var preferredLanguageActivity = this.getUserPreferredLanguageActivity(activityToOpen);
                    if (preferredLanguageActivity) {
                        this.setState({
                            selectedActivityToOpen: preferredLanguageActivity,
                            selectedActivity: preferredLanguageActivity
                        }, function () {
                            this.openSelectedActivity();
                        });
                        return;
                    }
                }

                this.setState({
                    showPopup: false,
                    showLanguageSelector: true,
                    selectedActivityToOpen: activityToOpen,
                    selectedActivity: activityToOpen,
                    isReplace: false
                }, function () {
                    if(this.props.isHostedModule){
                         Skilltron.app.AppHelper.navigateToUrl("/module/mooc/{0}/{1}".format(this.props.moduleId, activityToOpen.activityId), true);
                    }
                    else{
                         Skilltron.app.AppHelper.navigateToUrl("/module/{0}/{1}".format(this.props.moduleId, activityToOpen.activityId), true);
                    }
                });
                return;
            }
            var me = this;
            this.setState({
                viewState: me.viewState.ACTIVITY_DETAIL_VIEW,
                selectedActivity: activityToOpen,
                currentLanguage: activityToOpen.contentLanguage,
                isNeedFullScreen: (activityToOpen.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ
                        || activityToOpen.activityType === Skilltron.model.Activity.ActivityTypes.INTERACTIVE
                        || activityToOpen.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT)
                    || (Heuristix.support.isMobilePhone() || Heuristix.support.isTablet())
            });
        }
    },

    getUserPreferredLanguageActivity: function (activityToOpen) {
        var preferredLanguageActivity = null;
        var currentLanguage = Skilltron.app.AppHelper.retrieveUserLanguage();
        if (currentLanguage) {
            var userLanguageActivity = this.state.activities.find(function (activityRecord) {
                return activityRecord.contentLanguage === currentLanguage && activityRecord.groupId === activityToOpen.groupId;
            });
            if (userLanguageActivity) {
                preferredLanguageActivity = userLanguageActivity;
            }
        }
        return preferredLanguageActivity;
    },

    handleErrors: function (errorData) {
        var me = this;
        switch (errorData.errorCode) {
            case Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.NOT_ACCESSIBLE:
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("skillDetailedView.activitiesView.accessabilityNoPermission"),
                    okButtonClickHandler: function () {
                        var homeUrl = me.props.user.getStartPageForUser(me.props.userContext, false);
                        Skilltron.app.AppHelper.navigateToUrl(homeUrl);
                    }
                });
                break;
            case Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.NOT_ENROLLED:
                var moduleData = new Skilltron.model.skill.LearnerSkillModule(errorData.moduleData);
                if(this.props.isHostedModule){
                  moduleData.moduleType = Skilltron.model.skill.SkillModule.ModuleTypes.MOOC;
                  moduleData.moduleId = this.props.moduleId;
                }
                me.setState({
                    skillId: moduleData.skillId
                }, function () {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: (
                            <SkilltronUI.util.LocalizedOverlay
                                ctrCls={"module-detail-overlay skill-explore-module-detail"}>
                                <SkilltronUI.view.exploration.ModuleExplorationDetailedView
                                    moduleData={moduleData}
                                    isHostedModule={this.props.isHostedModule}
                                    onEnrolled={this.onModuleEnroll}
                                    isExploreView={false}
                                    onPopupclose={me.goUpToSkillDetailedView}
                                    user={me.props.user}
                                    isJourneyMode={moduleData.isMappedUnderJourney}
                                    journeyEnrollmentType={moduleData.enrollmentType}//in journeyMode, moduleEnrollmentType === journeyEnrollmentType
                                    />
                            </SkilltronUI.util.LocalizedOverlay>
                        )
                    });
                });

                break;
            case Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.WAIT_LISTED_ENROLLMENT:
                var moduleData = new Skilltron.model.skill.LearnerSkillModule(errorData.moduleData);
                me.setState({
                    skillId: moduleData.skillId
                }, function () {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: (
                            <SkilltronUI.util.LocalizedOverlay
                                ctrCls={"module-detail-overlay skill-explore-module-detail"}>
                                <SkilltronUI.view.exploration.ModuleExplorationDetailedView
                                    moduleData={moduleData}
                                    onEnrolled={this.onModuleEnroll}
                                    isExploreView={false}
                                    onPopupclose={me.goUpToSkillDetailedView}
                                    user={me.props.user}
                                    isJourneyMode={moduleData.isMappedUnderJourney}
                                    journeyEnrollmentType={moduleData.enrollmentType}//in journeyMode, moduleEnrollmentType === journeyEnrollmentType
                                    />
                            </SkilltronUI.util.LocalizedOverlay>
                        )
                    });
                });
                break;
            case Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.PRE_REQUISITES_PENDING:
                var moduleNames = errorData.prerequisiteModules.map(function (module) {
                    return module.name;
                });
                var me = this;
                me.setState({
                    skillId: errorData.skillId
                }, Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("skillDetailedView.activitiesView.prerequisiteInformation").format(moduleNames.join(", "), moduleNames[0]),
                    okButtonClickHandler: function () {
                        var module = errorData.prerequisiteModules[0];
                        var moduleToLoad = module.moduleId;
                        Skilltron.app.AppHelper.navigateToUrl("/landingpage/{0}".format(moduleToLoad));
                    }
                }));
                break;
            case Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.OVER_DUE_ERROR:
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("skillDetailedView.activitiesView.dueLockMessage").format(moment(errorData.dueDate).format("MMM Do, YYYY [at] hh:mm A")),
                    okButtonClickHandler: function () {
                        me.goBack();
                    }
                });

                break;
        }
    },

    onModuleEnroll: function (module) {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.FORCE_RENDER, true);
        if(this.props.isHostedModule){
            Skilltron.app.AppHelper.navigateToUrl("/module/mooc/{0}".format(module.moduleId));
        }
        else{
          Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(module.moduleId));
        }
    },

    getClassRoomParticipants: function(offset) {
        let me= this;
        me.setState({
            fetchingParticipants:true
        },()=>{
            let apiParams = {
                moduleId: me.props.moduleId,
                batchId: me.state.selectedBatchId,
                participantMode: 1,
                isInviteSection: false,
                timezoneOffsetInMins: new Date().getTimezoneOffset(),
                isInstructorList: false,
                pagingInfo:{
                    pageSize: me.state.fetchCount,
                    pageNumber: offset || me.state.offset
                }
            };
            let getClassRoomParticipantsOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getBatchParticipants"),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify(apiParams),
                callback: function (data) {
                    let batchParticipants = me.state.batchParticipants;
                    let response = JSON.parse(data);
                    const {userDetails,totalUserCount} = response;

                    userDetails.forEach(function (user) {
                        user["userFullName"] = user.participantName;
                        user["profileDocumentLink"] = "";
                    });
                    batchParticipants =batchParticipants.concat(userDetails || []);
                    me.setState({
                        fetchingParticipants: false,
                        batchParticipants : batchParticipants,
                        totalParticipantsCount : totalUserCount || 0 ,
                        participantsUpdateKey: new Date().valueOf() ,
                        isIntialParticipantsFetched: true
                    })
                }
            });
            getClassRoomParticipantsOperation.submitRequest();
        })
    },

    getClassRoomInstructors: function () {
        var me = this;

        this.setState({
            isInstructorsFetched: false
        }, function () {
            var getClassRoomInstructorsOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getClassRoomParticipantsList/{0}?batchId={1}&includeParticipants={2}".format(this.state.moduleData.moduleId, this.state.selectedBatchId, false)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var result = JSON.parse(data);
                    me.setState({
                        batchUpdateKey: new Date().valueOf(),
                        updateKey: new Date().valueOf(),
                        batchInstructors: result.instructors,
                        totalInstructorsCount: result.instructors.length,
                        surveyUrl: result.surveyUrl,
                        isInstructorsFetched: true
                    })
                }
            });
            getClassRoomInstructorsOperation.submitRequest();
        })

    },

    renderScrollLoadingSpinner: function () {
        var toRender = "";
        if (this.state.fetchingParticipants && (this.state.batchParticipants.length < this.state.totalParticipantsCount)) {
            toRender = <SkilltronUI.util.LoadingMore/>;
        }
        return toRender;
    },


    loadLearners: function () {
        if (!this.state.fetchingParticipants && (this.state.batchParticipants.length < this.state.totalParticipantsCount)) {
            let newOffset = this.state.offset + 1;
            this.getClassRoomParticipants(newOffset);
        }
    },

    getClassRoomBatches: function () {
        var me = this;
        var getModuleBatchesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleBatches/{0}?currentUserContext={1}".format(this.props.moduleId,this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var batches = JSON.parse(data);
                var moduleData = me.state.moduleData;
                moduleData.moduleBatches = batches.map(function (batch) {
                    return new Skilltron.model.skill.ModuleBatch(batch);
                });
                me.setState({
                    moduleData: moduleData
                });
            }
        });
        getModuleBatchesOperation.submitRequest();
    },

    showSessionsPopup: function () {
        if (this.props.user.isHybridClassroomEnabled()) {
            this.getSessionJoiningLinksAndOpenPopup();
        } else {
            this.setState({
                showSessionPopup: true
            });
        }
    },

    getSessionJoiningLinksAndOpenPopup: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.creation.fetchingSessionDetail")
        });
        var getModuleBatchesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/classroom/getBatchSessionsJoinLink?batchId={0}&moduleId={1}".format(this.state.selectedBatchId, this.props.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    currentBatchSessionJoinLinks: JSON.parse(data)
                }, function () {
                    me.setState({
                        showSessionPopup: true
                    });
                });
            }
        });
        getModuleBatchesOperation.submitRequest();
    },

    hideSessionsPopup: function () {
        this.setState({
            showSessionPopup: false
        });
    },

    showParticipants: function () {
        this.setState({
            viewState: this.viewState.ILT_PARTICIPANTS_VIEW
        });
    },
    showInstructors: function () {
        this.setState({
            viewState: this.viewState.ILT_INSTRUCTOR_VIEW
        })
    },
    showActivities: function () {
        this.setState({
            viewState: this.viewState.ACTIVITY_LISTING_VIEW
        });
    },

    renderSessionsPopup: function () {
        var toRender = "";
        if (this.state.showSessionPopup) {
            var selectedBatch = this.state.moduleData.moduleBatches.find(function (batch) {
                return batch.batchId === this.state.selectedBatchId;
            }, this);
            toRender = <div className={"setting-overlay session-overlay"}>
                <div className="col-xs-10 advance-setting-alert sessions-alert">
                    <div className={"popup-heading"}>
                        <div className={"heading-text"}>
                            {S.getLocaleText("moduleDetailedView.listing.sessionsUnderBatch").format(selectedBatch.batchName)}
                        </div>
                        <AppButton buttonCls={"close-icon "} buttonLabel={"+"}
                                   clickHandler={this.hideSessionsPopup}/>
                    </div>
                    {this.renderSessionRecords(selectedBatch)}
                </div>
            </div>;
        }
        return toRender;
    },

    renderSessionRecords: function (selectedBatch) {
        var sessions = selectedBatch.iltBatchSessions;
        var isHybridClassroomEnabled = this.props.user.isHybridClassroomEnabled();

        var sessionsRecords = sessions.map(function (session) {
            var joinNowLink = "";
            var attendanceDetails = this.getAttendanceStatus(session.moduleSessionRecordId, selectedBatch.batchId);
            var attendanceCtrCls = "unmarked", attendanceStatus = S.getLocaleText("common.unmarkedLabel");
            if (attendanceDetails === 0) {
                attendanceCtrCls = "present";
                attendanceStatus = S.getLocaleText("common.presentLabel");
            } else if (attendanceDetails === 1) {
                attendanceCtrCls = "absent";
                attendanceStatus = S.getLocaleText("common.absentLabel");
            }
            if (isHybridClassroomEnabled) {
                joinNowLink = this.getJoinNowLinkForSession(session, selectedBatch);
            }
            return <div className={"session-row"}>
                <div className={"col-xs-3 session-name"}>
                    <div className={"session-input"}>
                        {session.sessionName}
                    </div>
                </div>
                <div className={"col-xs-3 session-name"}>
                    <div className={"session-input"}>
                        {moment(session.sessionStartDate).format("Do MMM,YYYY hh:mm a")}
                    </div>
                </div>
                <div className={"col-xs-3 session-name"}>
                    <div className={"session-input"}>
                        {moment(session.sessionEndDate).format("Do MMM,YYYY hh:mm a")}
                    </div>
                </div>
                {joinNowLink}
                <div className={"col-xs-3 session-name additional-note"}>
                    <div className={"session-input"}>
                        {session.additionalNote}
                    </div>
                </div>
                <div className={"col-xs-4 session-name"}>
                    {moment(selectedBatch.batchStartDate).isBefore(moment()) &&
                        <div className={"session-input attendance-status"}>
                            <div className={"marker {0}".format(attendanceCtrCls)}></div>
                            {attendanceStatus}
                        </div>
                    }
                </div>
            </div>
        }, this);

        return <div className={"setting-container"}>
            <div className={"grid-heading session-row"}>
                <div className={"col-xs-3 session-name"}>
                    <div className={"input-label-item "}>
                        {S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionNamePlaceHolder")}
                    </div>
                </div>
                <div className={"col-xs-3 session-name"}>
                    <div className={"input-label-item "}>
                        {S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionStartPlaceHolder")}
                    </div>
                </div>
                <div className={"col-xs-3 session-name"}>
                    <div className={"input-label-item "}>
                        {S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionEndPlaceHolder")}
                    </div>
                </div>
                {this.props.user.isHybridClassroomEnabled() && <div className={"col-xs-3 session-name gameinarlink"}>
                    <div className={"input-label-item "}>
                        {S.getLocaleText("skillDetailedView.creation.joinLink")}
                    </div>
                </div>}
                <div className={"col-xs-3 session-name additional-note"}>
                    <div className={"input-label-item "}>
                        {S.getLocaleText("moduleDetailedView.listing.additionalNotes")}
                    </div>
                </div>
                <div className={"col-xs-4 attendance"}>
                    <div className={"input-label-item "}>
                        {S.getLocaleText("moduleDetailedView.listing.attendanceStatusLabel")}
                    </div>
                </div>
            </div>
            <Scrollbars className={"session-scrollbar"} autoHide={true}>
                {sessionsRecords}
            </Scrollbars>
        </div>
    },

    joinGameinarSession: function (session) {
        if (session.isGameinarSession()) {
            Skilltron.app.AppHelper.navigateToUrl("/l/classroom/gameinar/join/{0}".format(session.liveProviderDetail.providerMeetingId));
        } else if(session.isDelegatedMsSession() || session.isGMeetSession()){
            var sessionJoinLink = this.state.currentBatchSessionJoinLinks.find(function (joinLink) {
                return joinLink.sessionId === session.moduleSessionRecordId;
            });
            if (sessionJoinLink) {
                window.open(sessionJoinLink.joinUrl);
            } else {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("skillDetailedView.creation.participantJoinLinkAlert")
                });
            }
        }else
        {
            if (this.props.user.email) {
                var sessionJoinLink = this.state.currentBatchSessionJoinLinks.find(function (joinLink) {
                    return joinLink.sessionId === session.moduleSessionRecordId;
                });
                if (sessionJoinLink) {
                    window.open(sessionJoinLink.joinUrl);
                }
            } else {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("skillDetailedView.creation.participantEmailAlert")
                });
            }
        }
    },

    getAttendanceStatus: function (sessionId, batchId) {
        var attendanceDetails = null;
        var participantLog = JSON.parse(this.state.moduleData.participationLog);
        if (participantLog.sessionParticipationLog) {
            attendanceDetails = participantLog.sessionParticipationLog;
        }
        if (participantLog.additionalParticipationLogs.length > 0) {
            var participant = participantLog.additionalParticipationLogs.find(function (participant) {
                return participant.batchId === batchId;
            }, this);
            if (participant && participantLog.sessionParticipationLog) {
                attendanceDetails = participant.sessionParticipationLog;
            }
        }
        if (attendanceDetails) {
            attendanceDetails = attendanceDetails.find(function (participant) {
                return participant.sessionId === sessionId;
            });
            if (attendanceDetails) {
                return attendanceDetails.attendance;
            }
        }
    },

    getMockActivites: function () {
        return [
            new Skilltron.model.LearnerActivity({
                activityId: 1,
                name: "Activity 1",
                isCompleted: true,
                completionDate: moment()
            }),
            new Skilltron.model.LearnerActivity({
                activityId: 2,
                name: "Activity 1",
                isCompleted: true,
                completionDate: moment()
            }),
            new Skilltron.model.LearnerActivity({
                activityId: 3,
                name: "Activity 1",
                isCompleted: true,
                completionDate: moment()
            }),
            new Skilltron.model.LearnerActivity({
                activityId: 4,
                name: "Activity 1",
                isCompleted: true,
                completionDate: moment()
            }),
            new Skilltron.model.LearnerActivity({
                activityId: 5,
                name: "Activity 1",
                isCompleted: true,
                completionDate: moment()
            })
        ];
    },

    getLoadingStateModule: function () {
        return new Skilltron.model.skill.LearnerSkillModule({
            "moduleId": S.generateRandomNumber(5, true),
            "lessonId": S.generateRandomNumber(3, true),
            "estimatedTime": S.generateRandomNumber(3),
            "authorUserId": S.generateRandomNumber(3, true),
            "authorName": S.generateRandomNumber(10),
            "name": S.generateRandomNumber(9),
            "description": S.generateRandomNumber(6),
            "activityCount": 0,
            "skillId": S.generateRandomNumber(3, true),
            "skillName": S.generateRandomNumber(10),
            "completedLearnersCount": 0,
            "allLearnersCount": 0,
            "attendeesCount": 0,
            "moocPartnerId": S.generateRandomNumber(2, true),
            "moduleRating": 0,
        });
    },

    getJoinNowLinkForSession (session, selectedBatch) {
        const { sessionStartDate, sessionEndDate, liveProviderDetail = {} } = session;
        const endDateNotPassed = moment().isSameOrBefore(moment(sessionEndDate), "day");
        let textToDisplay = " - ";
        
        // If end date is passed - "Session Ended"
        if (!endDateNotPassed) {
            textToDisplay = S.getLocaleText("learningTeams.listing.sessionEnded")
        } else if (
            Object.keys(liveProviderDetail).length !== 0  
            && (session.isGameinarSession() || moment(sessionStartDate) <= moment())
            && selectedBatch.batchStatus !== Skilltron.model.skill.SkillModule.States.COMPLETED
        ) {
        // Not completed batch and start date passed - "Join Now"
            textToDisplay = (
                <div onClick={this.joinGameinarSession.bind(this, session)} className={"session-input"}>
                    {S.getLocaleText("learningTeams.listing.joinNowButton")}
                </div>
            )
        }

        return <div className="col-xs-3 session-name gameinarlink">{textToDisplay}</div>
    },

    renderRequiredTag () {
        let toRender = "";
        if (this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING && this.state.moduleData.isSelfPaced()) {
            toRender = (
                <div className="required-tag">
                    <div className={"activity-information volume-duration-information"}>{this.getMandatoryTag()}</div>
                    <div> {S.getLocaleText("moduleDetailedView.listing.requiredTag")} </div>
                </div>
            ); 
        }
        return toRender;
    },

    renderModuleDescription () {
        return <div>
            <CollapsibleText
                maxLinesToShow={3}
                sanitizeText={true}
                textCtrCls="show-loading-placeholder"
                showLessText={S.getLocaleText("moduleDetailedView.listing.seeLessText")}
                showMoreText={S.getLocaleText("moduleDetailedView.listing.seeMoreText")}
                text={this.state.moduleData.description}
            />
        </div>
    },

    tabViewState: {
        INFOVIEW: 1,
        BUZZVIEW: 2
    },

    viewState: {
        ACTIVITY_LISTING_VIEW: 1,
        ACTIVITY_DETAIL_VIEW: 2,
        ILT_PARTICIPANTS_VIEW:3,
        ILT_INSTRUCTOR_VIEW: 4
    }
})
;
