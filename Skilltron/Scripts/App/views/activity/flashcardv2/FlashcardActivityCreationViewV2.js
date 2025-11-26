Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");
import LanguageSelectionPopup from "./LanguageSelectionPopup";
import { DEFAULT_AVAILABLE_LANGUAGES, SKILLTRON_LANGUAGE_NAMES } from "../../../data/autoTranslate/LanguageOptions";
import TranslationApiHelper from "../../../helpers/TranslationApiHelper";
import AutoTranslateModal from '../../../components/AutoTranslateModal';
import Toast from "../../../components/Toast";
import TranslateOverwrittenPopup from "../../../components/translation/TranslateOverwrittenPopup";
import FloatingMessageBox from '../../../components/FloatingMessageBox';
import DisprzBanner from "../../../components/disprz-components/Banner/DisprzBanner";
import EarlyCompletionWarningPopup from "../../../components/EarlyCompletionWarningPopup";
import { checkActivityEarlyCompletion } from "../../../helpers/CheckActivityEarlyCompletion";
import MarkAsCompletePopup from "../../../components/MarkAsCompletePopup";

SkilltronUI.view.FlashcardActivityCreationViewV2 = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.InActiveActivityTrackerMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        isLearner: React.PropTypes.bool.isRequired,
        forceActivityTracking: React.PropTypes.bool,
        activityId: React.PropTypes.number.isRequired,
        moduleId: React.PropTypes.number,
        activity: React.PropTypes.object,
        onDone: React.PropTypes.func,
        isNew: React.PropTypes.bool, // "True" when new flashcard is being created,
        defaultToAnalyticsMode: React.PropTypes.bool,
        estimatedDuration: React.PropTypes.number,
        onDoneValidator: React.PropTypes.func,
        durationManipulatorRenderer: React.PropTypes.func,
        isEditable: React.PropTypes.bool,
        isHostedModule:React.PropTypes.bool,
        activities: React.PropTypes.array,
        setIsInFlashcardEditTheme: React.PropTypes.func,
        moduleType: React.PropTypes.number,
        showMandatoryActivityPopup: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            forceActivityTracking: true,
            onDone: Utils.emptyFn,
            defaultToAnalyticsMode: false,
            estimatedDuration: 0,
            onDoneValidator: Utils.emptyFn,
            durationManipulatorRenderer: Utils.emptyFn,
            isEditable: false,
            activities: [],
            setIsInFlashcardEditTheme: Utils.emptyFn,
            moduleType: null,
            showMandatoryActivityPopup: Utils.emptyFn
        };
    },

    getInitialState: function () {
        var activity = this.props.activity;
        let contentLanguage = Skilltron.app.AppHelper.getLanguageOptions().find(language => language.lang == activity.contentLanguage)
        let selectedFromLanguage =  contentLanguage ?  {
            label: contentLanguage.display,
            value: contentLanguage.lang
        } : null;
        return {
            viewState: 0, // 0 - Selection 1 - Creation 2 - Analytics 3 - EditTheme
            flashActivity: null,
            activeItem: null,
            currentPageIndex: 0,
            usageAnalyticsModel: null,
            usageTimestamp: new Date().valueOf(),
            isMandatory: false,
            previewLayout: "floating",
            addNewPageButtonClicked: true,
            setTheme: 'colorTheme',
            showFlashcardPreview: false,
            selectedTemplateId: '',
            oldThemeBackgroundColor: '',
            oldThemeColor: '',
            isQuizTemplateHeaderClicked: false,
            isScoreCardVisible: false,
            showTextToSpeechConverter: false,
            showAudioRecorder: false,
            lastSavedTime: new Date(),
            postImageEditCb: Utils.emptyFn,
            showImageCropper: false,
            imageToEdit: null,
            isUpdatedIndex: true,
            previewKey: new Date().valueOf(),
            showSettings: false,
            estimatedDuration: activity ? activity.getAssessedDuration() * 60 : 0,
            showDeleteConfirmation: false,
            showAutoTranslationPopup: false,
            showOverwrittenPopup: false,
            showConfirmationPopup: false,
            showManualVoiceToast: false,
            isFullScreen: false,
            showLanguageSelectionPopup: false,
            selectedFromLanguage: selectedFromLanguage,
            selectedToLanguages: [],
            conflictTranslatedData: [],
            translatedContent: {},
            flashActivityMirror: null,
            editVersion: new Date().valueOf(),
            isFlashCardDeletedOrAdded: false,
            isFlashCardEdited: false,
            existingActivitiesData: [],
            selectedFromLangActivity: [],
            isFromTranslate: false,
            isInSameStructure: true,
            isTranslationCompleted: false,
            uploadedFiles: {},
            activitySettings: {},
            showEarlyCompletionWarning: false,
            showMarkAsCompletePopup: true,
            isMarkAsCompleted: false,
            isPauseFlowPlayer: false,
            isPauseAudioPlayer: false,
        };
    },

    componentDidMount: function () {
        // Event to handle close button in Creation
        this._isMounted = true;
        Skilltron.app.AppHelper.bind("corporateflow:activitySettingClicked", this.openSettings);
        Skilltron.app.AppHelper.bind("corporateflow:activityAnalyticsClicked", this.viewAnalytics);
        Skilltron.app.AppHelper.bind("languageSelectionPopup:show", this.showLanguageSelectionPopup, this);
        this.getFlashCardPages()
        Skilltron.app.AppHelper.bind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);

        if(this.props.activity?.isInProgress) {
          this.setupActivityTimeTracker();
        }
    },

    getFlashCardPages() {
        var me = this, viewState = 0;
        var getFlashcardActivity = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/getFlashCardActivity/{0}/{1}/{2}?moduleId={3}&isHostedModule={4}"
                .format(
                    this.props.activityId,
                    this.props.forceActivityTracking,
                    this.props.isLearner,
                    this.props.moduleId,
                    this.props.isHostedModule
                )),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (activityData) {
                if (me._isMounted) {
                    if (me.props.isLearner || me.props.forceActivityTracking) {
                        var analyticsId = JSON.parse(activityData).analyticsId;
                        if (analyticsId) {
                            Skilltron.app.AppHelper.fire("corporateflow:activityDetailFetched", true);
                            Skilltron.app.AppHelper.fire("appflow:analyticsIdReceived", analyticsId);
                        }
                    }
                    var flashActivity = new Skilltron.model.flashcard.FlashcardActivity(JSON.parse(activityData));
                    let flashActivityMirror = new Skilltron.model.flashcard.FlashcardActivity(JSON.parse(activityData));
                    var themeSelected = flashActivity.activityMetaData;
                    var previewLayout = me.state.previewLayout;
                    if (themeSelected !== '') {
                        themeSelected = JSON.parse(flashActivity.activityMetaData);
                        previewLayout = themeSelected.previewLayout;
                    }
                    var hasAnyPageItem = flashActivity.flashcardPages.filter(function (page) {
                        return !page.isEmpty();
                    }).length > 0;
                    if (themeSelected.theme === 'colorTheme' ||
                        themeSelected.theme === 'customTheme' ||
                        !me.getEditAccess(flashActivity) ||
                        flashActivity.flashcardPages.length > 1 ||
                        hasAnyPageItem) {
                        viewState = 1;
                    } else if (!me.props.defaultToAnalyticsMode) {
                        var startupTheme = me.getThemes()[0];
                        themeSelected = {
                            theme: 'colorTheme',
                            themeBackgroundColor: startupTheme.backgroundColor,
                            themeColor: startupTheme.color
                        };
                    }

                    var usageAnalyticsModel = new Skilltron.activity.model.ActivityItemsUsageAnalyticsModel({
                        activityItemsCount: flashActivity.flashcardPages.length,
                        previousUsageAnalytics: flashActivity.usageAnalytics
                    });

                    me.setState({
                        currentPageIndex: me.getInitialPageIndex(usageAnalyticsModel, flashActivity),
                        flashActivity: flashActivity,
                        flashActivityMirror: flashActivityMirror,
                        isMandatory: flashActivity.isMandatory,
                        previewLayout: previewLayout,
                        usageAnalyticsModel: usageAnalyticsModel,
                        viewState: (me.props.defaultToAnalyticsMode) ? 2 : viewState,
                        setTheme: themeSelected === '' ? 'colorTheme' : themeSelected.theme,
                        themeBackgroundColor: themeSelected.themeBackgroundColor,
                        themeColor: themeSelected.themeColor,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    }, function () {
                        if (this.state.viewState === 0 && document.getElementsByClassName('themes').length > 0) {
                            document.getElementsByClassName('themes')[0].lastElementChild.style.display = 'block';
                            document.getElementsByClassName('themes')[0].classList.add('selected');
                        }
                        var showUsageProgress = this.props.forceActivityTracking || this.props.isLearner;
                        // if (this.props.isLearner && !this.state.flashActivity.isComplete) {
                        //     this.moveUserToSlideFromPreviousUsage();
                        // }
                        if (showUsageProgress) {
                            if (Heuristix.support.isMobilePhone()) {
                                var progressBar = new ProgressBar.Line("#usage-progress", {
                                    color: "#33a356",
                                    trailColor: "#d8dedf",
                                    strokeWidth: 0.5,
                                    trailWidth: 0.5,
                                    duration: 2000,
                                    easing: 'easeInOut'
                                });
                            } else {
                                var progressBar = new ProgressBar.Circle("#usage-progress", {
                                    color: "#33a356",
                                    strokeWidth: 15,
                                    trailColor: "#d8dedf",
                                    trailWidth: 15,
                                    duration: 500
                                });
                            }
                            me.setState({
                                progressBar: progressBar
                            }, me.updateCurrentUsageAnalytics);
                        } else {
                            me.updateCurrentUsageAnalytics();
                        }
                        if (this.state.flashActivity.flashcardPages.length > 0 && this.state.flashActivity.flashcardPages[0].pageItems.length > 0) {
                            me.setState({
                                addNewPageButtonClicked: false
                            });
                        }
                    });
                }

            }
        });
        getFlashcardActivity.submitRequest();
    },

    getInitialPageIndex: function (usageAnalyticsModel, flashActivity) {
        var usageAnalytics = usageAnalyticsModel.getPreviousAggUsageAnalytics();
        if (!this.props.isLearner) {
            return 0;
        }
        if (usageAnalytics.length == 0) {
            return 0;
        }
        var index = usageAnalytics.findIndex(function (n) {
            return n === 0;
        });
        if (index === -1) {
            index = flashActivity.flashcardPages.findIndex(function (page) {
                return page.pageMetaData.isQuiz() &&
                    page.pageMetaData.questionConfig.getIsMandatory() &&
                    !page.pageMetaData.questionResponse.isAnswered()
            });
        }
        if (index <= 0) {
            return 0;
        }
        var prevPage = flashActivity.flashcardPages[index - 1];
        var pageMetaData = prevPage.pageMetaData;
        if (!prevPage || !pageMetaData.isQuiz()) {
            return index;
        }
        var questionResponse = pageMetaData.questionResponse;
        if (!questionResponse || !pageMetaData.questionConfig.getIsMandatory()) {
            return index;
        }

        if (pageMetaData.isQuiz() && pageMetaData.questionConfig.getIsMandatory() && !questionResponse.isAnswered()) {
            return index - 1 >= 0 ? index - 1 : 0;
        }

        return Math.min(index, flashActivity.flashcardPages.length - 1);
    },

    componentWillUnmount: function () {
        this._isMounted = false;
        Skilltron.app.AppHelper.unbind("corporateflow:activitySettingClicked", this.openSettings);
        Skilltron.app.AppHelper.unbind("corporateflow:activityAnalyticsClicked", this.viewAnalytics);
        Skilltron.app.AppHelper.unbind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
        Skilltron.app.AppHelper.unbind("languageSelectionPopup:show", this.showLanguageSelectionPopup, this);
        this.props.setIsInFlashcardEditTheme(false);
        // if (!this.props.isLearner && (new Date() - this.state.lastSavedTime) > (15 * 1000) && this.getEditAccess()) {
        //     //save only if the flashcard was not saved in last 15 seconds
        //     this.saveFlashActivity(true);
        // }
    },

    componentWillReceiveProps: function (nextProps) {
        if (nextProps.defaultToAnalyticsMode) {
            this.setState({
                viewState: 2
            });
        }
    },


    showFetchingMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls="lesson-planning light-background"
                                            iconCls="icon-flashcards"
                                            displayMsg={S.getLocaleText("flashCardView.fetchInProgress")}/>);
    },

    openSettings: function () {
        this.setState({
            showSettings: true,
            activitySettings: this.getActivitySettings()
        });
    },

    hideSettings: function () {
        this.setState({
            showSettings: false
        }, function () {
            Skilltron.app.AppHelper.fire("corporateflow:onActivitySettingClose", this);
        });
    },

    getEstimatedDurationAsMins: function () {
        var estimatedDuration = this.state.estimatedDuration > 0 ? this.state.estimatedDuration : this.props.activity.getAssessedDuration() * 60;
        return estimatedDuration / 60;
    },

    updateEstimatedDuration: function (e) {
        const activitySettings = {...this.state.activitySettings};
        if (e.target.value < 0) return;
        activitySettings.estimatedDuration = parseInt(e.target.value) * 60;
        this.setState({
            activitySettings
        });
    },

    getEstimatedDurationAsSecs: function (value) {
        return value * 60;
    },

    onDone: function (event) {
        if (!this.props.isLeaner) {
            const groupActivities = this.props.activities.filter(activity => activity.groupId === this.props.activity.groupId);
            if (this.props.isNew && groupActivities.length > 1) {
                new Promise(resolve => {
                    TranslationApiHelper.findActivityIsInSameStructure(groupActivities, this.state.flashActivity, this.getTranslatedActivityData, resolve);
                }).then(data => {
                    const [ isInSameStructure, activity ] = data;
                    this.checkAndShowPopupOnDone(event, isInSameStructure, activity)
                });
            } else {
                this.checkAndShowPopupOnDone(event, true)
            }
        } else {
            this.props.onDone();
        }
    },

    checkAndShowPopupOnDone (event, isInSameStructure, activity) {
        let showPopup = false;
        const {isFlashCardDeletedOrAdded, isFlashCardEdited, _ , isFlashCardPageMoved} = TranslationApiHelper.getIsNewPageAddedOrDeletedForFlashCard(this.state.flashActivityMirror, this.state.flashActivity);
        const groupActivities = this.props.activities.filter(activity => activity.groupId === this.props.activity.groupId);
        const isFlashCardModified = this.state.isFlashCardDeletedOrAdded;
        const isCardModified = isFlashCardDeletedOrAdded || isFlashCardModified || isFlashCardPageMoved;
        const isTranslated = groupActivities.some(activity => {
            let metaInformation = activity.metaInformation && JSON.parse(activity.metaInformation);
            return metaInformation?.isTranslated;
        });
        if (
            event && groupActivities.length > 1 && ((isTranslated && !this.props.isNew &&
            (isFlashCardEdited || isCardModified)) || (!isInSameStructure && this.props.isNew))
        ) {
            showPopup = true
        }
        this.setState({
            lastSavedTime: new Date(),
            showConfirmationPopup: showPopup,
            isFlashCardDeletedOrAdded: isCardModified,
            isFlashCardEdited,
            isInSameStructure,
            existingActivitiesData: activity ? [...this.state.existingActivitiesData, activity] : []
        }, function () {
            if (!showPopup && event) {
                TranslationApiHelper.deleteAndSaveCurrentActivity(this.state, () => this.saveAndUpdateVolume(Utils.emptyFn, [], true), this.deletePage, this.deletePageItem)
            }
        });
    },

    updateActivityVolume () {
        this.props.onDone({
            activityVolume: this.state.flashActivity.flashcardPages.length,
            estimatedDuration: this.state.estimatedDuration,
            isMandatory: this.state.isMandatory,
            isActivityValid: this.isFlashcardActivityValid()
        });
    },

    checkAndRenderDeleteConfirmation: function () {
        var deleteConfirmation = "";
        if (this.state.showDeleteConfirmation) {
            var contentLanguage = Skilltron.app.AppHelper.getLanguageOptions().find(function (language) {
                return language.lang === this.props.activity.contentLanguage;
            }, this);
            var deleteConfirmationMessage = contentLanguage && this.props.user.isMultiContentLanguageEnabled() ?
             S.getLocaleText("flashCardView.deleteActivity") :
             S.getLocaleText("documentActivityView.learnerAnalyticsView.flashcarddelete");
            deleteConfirmation = (
                <SkilltronUI.util.LocalizedOverlay
                    ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert onSubmit={this.deleteCurrentLanguageActivity}
                                                                     messageText={deleteConfirmationMessage}
                                                                     onCancel={this.cancelDelete}
                                                                     noButtonText={S.getLocaleText("common.cancelButton")}
                                                                     yesButtonText={S.getLocaleText("common.okayButton")}
                    />
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return deleteConfirmation;
    },

    showDeleteConfirmation: function () {
        this.setState({
            showDeleteConfirmation: true
        });
    },

    cancelDelete: function () {
        this.setState({
            showDeleteConfirmation: false
        });
    },

    deleteCurrentLanguageActivity: function () {
        var me = this;
        this.setState({
            showDeleteConfirmation: true
        }, function () {
            Skilltron.app.AppHelper.fire("corporateflow:onActivityDelete", me);
        });
    },

    updateMandatoryState: function (isChecked) {
        const activitySettings = {...this.state.activitySettings};
        activitySettings.isMandatory = !isChecked ;
        this.setState({
            activitySettings
        });
    },

    checkAndRenderActivitySettings: function () {
        var activitySettings = "";
        if (this.state.showSettings) {
            var canEditSettings = !this.props.isLearner && this.props.user.canEditActivitySettings(this.props?.moduleType);
            const estimatedDurationAsMins = this.state.activitySettings.estimatedDuration/60;
            activitySettings = <div className={"activity-setting-overlay document-setting setting-overlay"}>
                <div className={"col-xs-4 advance-setting-alert user-alert activity-settings-container"}>
                    <div className={"popup-heading"}>
                        <div className={"heading-text"}>
                            {S.getLocaleText("common.settings")}
                            <span className={"applicable-warning"}>
                                {S.getLocaleText("documentActivityView.learnerAnalyticsView.applicablewarning")}
                            </span>
                        </div>
                    </div>
                    <div className={"setting-container"}>
                        <div
                            className={"control-heading"}>
                            {S.getLocaleText("documentActivityView.learnerAnalyticsView.durationofactivity")}</div>
                        <div className="input-with-units">
                            <input type="number" className="estimated-duration data-input-form"
                                   value={estimatedDurationAsMins} onChange={this.updateEstimatedDuration} min={1}/>
                            <div className="units-text">{S.getLocaleText("common.minutes")}</div>
                        </div>
                        <SkilltronUI.util.Checkbox
                            checkBoxLabel={S.getLocaleText("common.mandatory")}
                            onCheckboxChange={this.updateMandatoryState}
                            disabled={!canEditSettings}
                            checked={this.state.activitySettings.isMandatory}
                            cls={"setting-row mandatory-setting"}/>
                    </div>
                    <div className={"button-container"}>
                        <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"common.cancelButton"}
                                   clickHandler={this.hideSettings} uniqueId={1756102195552}/>
                        <AppButton buttonCls={"close-icon"} buttonLabel={"common.saveButton"}
                                   disabled={!canEditSettings || !estimatedDurationAsMins}
                                   clickHandler={this.saveActivitySettings} uniqueId={1756102209970}/>
                    </div>
                </div>
            </div>;
        }
        return activitySettings;
    },

    saveActivitySettings: function () {
        var me = this;
        var activityDataToUpdate = Utils.extend({}, this.props.activity);
        activityDataToUpdate.isMandatory = this.state.isMandatory;
        const activitySettings =  this.state.activitySettings;
        var settingObject = {
            activityId: this.props.activity.activityId,
            isDownloadable: this.state.isDownloadable,
            isMandatory: activitySettings.isMandatory,
            estimatedDuration:  activitySettings.estimatedDuration
        };
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("videoActivityView.flowPlayerViewer.updateSettingsInProgress")});
        var saveActivitySettingsRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/updateActivitySettings"),
            parameterString: JSON.stringify(settingObject),
            callback: function () {
                Skilltron.app.AppHelper.fire("corporateflow:onSelectedActivityUpdate", activityDataToUpdate);
                me.setState({
                    ...activitySettings
                },()=>{
                    me.updateActivityVolume();
                    setTimeout(() => {
                        Skilltron.app.AppHelper.hideLoadingMask();
                        me.hideSettings();
                    }, 2000);
                })
            }
        });
        saveActivitySettingsRequest.submitRequest({
            errorHandler: function(errorCode,errorText,responseText){
                var response = JSON.parse(responseText);
                if(response.errorCode == "NON_MANDATORY_UPDATE_NOT_ALLOWED"){
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.hideSettings();
                    var {activity, showMandatoryActivityPopup} = me.props;
                    me.setState({
                        activitySettings: {
                            estimatedDuration: activity.estimatedDuration,
                            isMandatory: activity.isMandatory
                        }
                    })
                    showMandatoryActivityPopup();
                }
            }
        });
    },

    hideLanguageSelectionPopup() {
        this.setState({
            showLanguageSelectionPopup: false
        })
    },

    showLanguageSelectionPopup() {
        this.setState({
            showLanguageSelectionPopup: true,
            selectedToLanguages: [],
            selectedFromLangActivity: []
        })
    },

    onFromLanguageChange(languages) {
        if (languages?.value !== this.props.activity.contentLanguage) {
            const activityContent = this.props.activities.find(activity => activity.contentLanguage == languages?.value && this.props.activity.groupId == activity.groupId);
            const isThere = this.state.selectedFromLangActivity.find(activity => activity.activityId == activityContent.activityId);
            (!isThere && activityContent) && this.getTranslatedActivityData(activityContent).then(activity => {
                this.setState({
                    selectedFromLangActivity: [...this.state.selectedFromLangActivity, activity]
                })
            });
        }
        const selectedToLanguages = this.state.selectedToLanguages.filter(lang => lang.value !== languages.value)
        this.setState({
            selectedFromLanguage: languages,
            selectedToLanguages
        })
    },

    onToLanguageChange(languages) {
        this.setState({
            selectedToLanguages: languages
        })
    },

    renderAutoTranslationPopup() {
        let content;
        if (this.state.selectedFromLanguage?.value !== this.props.activity.contentLanguage) {
            const activityContent = this.props.activities.find(activity => activity.contentLanguage == this.state.selectedFromLanguage?.value && this.props.activity.groupId == activity.groupId);
            const activity = this.state.selectedFromLangActivity.find(data => data.activityId == activityContent.activityId);
            content = TranslationApiHelper.getTranslationStringsForFlashCard({...activity});
            return this.renderAutoTranslation(content);
        } else {
            content = TranslationApiHelper.getTranslationStringsForFlashCard({...this.state.flashActivity});
            return this.renderAutoTranslation(content);
        }
    },

    renderAutoTranslation (content) {
        const sourceLanguageCode = TranslationApiHelper.getTranslationLanguageCode(this.state.selectedFromLanguage?.value);
        let selectedToLanguages = [];
        let targetLanguages = this.state.selectedToLanguages?.map(lang => {
            selectedToLanguages.push(lang?.value)
            return TranslationApiHelper.getTranslationLanguageCode(lang?.value)
        });
        const {isFlashCardDeletedOrAdded, isFlashCardEdited, _ , isFlashCardPageMoved} = TranslationApiHelper.getIsNewPageAddedOrDeletedForFlashCard(this.state.flashActivityMirror, this.state.flashActivity);
        const isCardModified = isFlashCardDeletedOrAdded || isFlashCardPageMoved;
        if (isCardModified && this.state.selectedFromLanguage?.value == this.props.activity.contentLanguage) {
            const groupActivities = this.props.activities.filter(activity => activity.groupId === this.props.activity.groupId);
            const existActivityLanguages = groupActivities.map(activity => activity.contentLanguage);
            existActivityLanguages.forEach(existLang => {
                if (!selectedToLanguages.includes(existLang) && this.props.activity.contentLanguage != existLang) {
                    targetLanguages.push(TranslationApiHelper.getTranslationLanguageCode(existLang))
                }
            })
        }
        return <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
            <AutoTranslateModal
                header={() => (
                    <div className="progress-popup-header">
                        <p>{S.getLocaleText("flashCardView.addLanguage")}</p>
                    </div>
                )}
                sourceLanguage={sourceLanguageCode}
                targetLanguages={targetLanguages}
                contentForTranslate={content}
                onTranslationComplete={this.state.isFromTranslate ? this.onTranslationComplete : this.checkAndTranslate}
                onOkButtonClick={() => this.checkAndTranslate()}
                onCloseButtonClick={() => this.closeAutoTranslationModal(true)}
                hideOkButton={!this.state.isTranslationCompleted}
                hideCancelButton={this.state.isTranslationCompleted}
            />
            </SkilltronUI.util.LocalizedOverlay>
    },

    translateContent() {
        this.setState({
            showLanguageSelectionPopup: false,
            showAutoTranslationPopup: true,
            isFromTranslate: true
        })
    },

    getDefaultFromLanguage () {
        const contentLanguage = Skilltron.app.AppHelper.getLanguageOptions().find(language => language.lang == this.props.activity.contentLanguage)
        const selectedFromLanguage =  contentLanguage ?  {
            label: contentLanguage.display,
            value: contentLanguage.lang
        } : null;
        return selectedFromLanguage;
    },

    closeAutoTranslationModal(fromCancel = false) {
        const selectedFromLanguage =  this.getDefaultFromLanguage();
        this.setState({
            showLanguageSelectionPopup: false,
            showAutoTranslationPopup: false,
            selectedFromLanguage: fromCancel ? selectedFromLanguage : this.state.selectedFromLanguage
        })
    },

    saveAndDeletePageInExistingActivity (promiseList, groupedActivities, callbackFunc, createPromiseList) {
        const isFromCurrentLang = this.state.selectedFromLanguage?.value == this.props.activity.contentLanguage;
        Promise.all(promiseList).then(activityData => {
            let savePromiseList = [];
            activityData = activityData.reduce((acc, activity) => {
                !acc.some(accActivity => accActivity.activityId == activity.activityId) && acc.push(activity);
                return acc;
            }, [])
            for (let activity of activityData) {
                const activityContent = groupedActivities.find(item => item.activityId == activity.activityId);
                const langCode = activityContent?.contentLanguage;
                savePromiseList.push(this.saveFlashActivity(true, activity, langCode, false, (activityContent?.volume == 0 || (activityContent?.volume == 1 && !activityContent.isValid))));
            }
            Promise.all(savePromiseList).then(() => {
                if (isFromCurrentLang) {
                    TranslationApiHelper.deleteAndSaveCurrentActivity(this.state, () => this.saveAndUpdateVolume(callbackFunc, createPromiseList), this.deletePage, this.deletePageItem)
                } else {
                    this.saveAndUpdateVolume(callbackFunc)
                }
            })
        });
    },

    deletePageAndItemFromActivity (activity, deletePagePromise, deletedIndex, deletedItemIndexes) {
        deletePagePromise = TranslationApiHelper.getPromisesForDeletePages(deletePagePromise, this.deletePage, activity, deletedIndex);
        let deletePageItemPromise = [];
        deletePageItemPromise = TranslationApiHelper.getPromiseForDeletePageItem(deletePageItemPromise, this.deletePageItem, activity, deletedItemIndexes);
        TranslationApiHelper.deletePagesFromExistingActivity(activity, deletedIndex, deletedItemIndexes);
        return deletePagePromise.concat(deletePageItemPromise);
    },

    saveTranslatedExistingAcitvity (existingActivityData, groupedActivities) {
        let deletePagePromise = [], savePromiseList = [], createPromiseList = [];
        const { flashActivity, translatedContent, flashActivityMirror } = this.state;
        const { deletedIndex, deletedItemIndexes, isAnyItemDeleted } = TranslationApiHelper.getDeletedIndexForActivity(flashActivity, flashActivityMirror);
        const languageCodes = Object.keys(translatedContent);
        const isFromCurrentLang = this.state.selectedFromLanguage?.value == this.props.activity.contentLanguage;
        for (let languageCode of languageCodes) {
            const activityContent = groupedActivities.find(item => item.contentLanguage == languageCode);
            if (activityContent) {
                let activity = existingActivityData.find(data => activityContent.activityId == data.activityId);
                const isEmptyActivity = activityContent?.volume == 0 || (activityContent?.volume == 1 && !activityContent?.isValid);
                const deleteIndexForEmpty = isEmptyActivity && [0];
                const isEmptyOrDeleted = isAnyItemDeleted || isEmptyActivity;
                const isCurrentLangOrEmpty = isFromCurrentLang || isEmptyActivity;
                if (isEmptyOrDeleted && isCurrentLangOrEmpty) {
                    deletePagePromise = this.deletePageAndItemFromActivity(activity, deletePagePromise, deleteIndexForEmpty || deletedIndex, deletedItemIndexes);
                }
                if (!isEmptyActivity) {
                    activity = TranslationApiHelper.setConflictedDataWithNewTexts(languageCode, activity, true, this.state, this.props, this.getActivityFlashCardPages);
                }
                if (!isEmptyOrDeleted || !isCurrentLangOrEmpty) {
                    savePromiseList.push(this.saveFlashActivity(true, activity, languageCode, false, isEmptyActivity));
                };
            } else {
                createPromiseList.push(this.createActivity(languageCode));
            }
        }
        this.deleteAndSaveActivities(deletePagePromise, savePromiseList, groupedActivities, Utils.emptyFn, createPromiseList);
    },

    getExistingActivityAndSave (promiseList, groupedActivities) {
        let conflictData = [], isManuallyEdited = false;
        Promise.all(promiseList).then(activityData => {
            activityData.forEach((activity, index) => {
                let activityContent = groupedActivities.find(item => item.activityId == activity.activityId);
                if (activityContent?.volume > 0) {
                    conflictData = TranslationApiHelper.getConflictedDataForFlashcard(activityContent, activity, conflictData, this.state, this.getActivityFlashCardPages, this.props);
                }
                isManuallyEdited = isManuallyEdited || TranslationApiHelper.findIsActivityManuallyEdited(this.state.flashActivity, activity);
                if (index == (promiseList.length - 1)) {
                    this.setState({
                        conflictTranslatedData: conflictData,
                        existingActivitiesData: activityData,
                        showOverwrittenPopup: !!conflictData.length
                    }, () => {
                        if (!conflictData.length) {
                            this.saveTranslatedExistingAcitvity(activityData, groupedActivities);
                        } else {
                            Skilltron.app.AppHelper.hideLoadingMask();
                        }
                    })
                }
            })
        })
    },

    onTranslationComplete(translatedContent) {
        this.setState({
            translatedContent: translatedContent,
            isTranslationCompleted: true
        })
    },

    checkAndTranslate (translateContent) {
        this.closeAutoTranslationModal();
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("flashCardView.saveInProgress")});
        this.setState({
            isTranslationCompleted: false,
            showAutoTranslationPopup: false,
            translatedContent: translateContent || this.state.translatedContent
        }, () => {
            let getActivityPromiseList = [];
            const languageCodes = Object.keys(translateContent || this.state.translatedContent);
            const groupedActivities = this.props.activities.filter(activity => activity.groupId === this.props.activity.groupId);
            const isAnyExistActivity = groupedActivities.find(activity => languageCodes.includes(activity.contentLanguage));
            if (isAnyExistActivity) {
                languageCodes.forEach(langCode => {
                    let isActivityExist = groupedActivities.find(activity => activity.contentLanguage === langCode);
                    if (isActivityExist) {
                        getActivityPromiseList.push(this.getTranslatedActivityData(isActivityExist));
                    }
                });
                this.getExistingActivityAndSave(getActivityPromiseList, groupedActivities);
            } else {
                this.createTranslatedActivitiesForFlashcard(languageCodes);
            }
        })
    },

    createTranslatedActivitiesForFlashcard (languageCodes = []) {
        let createPromiseList = [];
        languageCodes.forEach(langCode => {
            createPromiseList.push(this.createActivity(langCode));
        })
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("flashCardView.saveInProgress")});
        this.saveAndUpdateVolume(null, createPromiseList);
    },

    showManualVoiceIfHaveAudio () {
        const haveAudio = this.state.flashActivity.flashcardPages?.some(page => page.pageItems.some(item => {
            return item?.itemContent?.filename && !item?.itemContent?.text
        }));
        if (haveAudio) {
            setTimeout(() => {
                this.setState({
                    showManualVoiceToast: true
                })
            }, 1000)
        }
    },

    getTranslatedActivityData (existActivity) {
        return new Promise((resolve, reject) => {
            let getFlashcardActivity = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/getFlashCardActivity/{0}/{1}/{2}?moduleId={3}&isHostedModule={4}"
                    .format(
                        existActivity.activityId,
                        this.props.forceActivityTracking,
                        this.props.isLearner,
                        this.props.moduleId,
                        this.props.isHostedModule
                    )),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: (activityData) => {
                    let flashActivity = new Skilltron.model.flashcard.FlashcardActivity(JSON.parse(activityData));
                    resolve(flashActivity);
                }
            });
            getFlashcardActivity.submitRequest();
        })
    },

    renderManualVoiceToast () {
        return <Toast
            toastId={new Date().valueOf()}
            title={S.getLocaleText("common.error")}
            type={Toast.Type.FAIL}
            message={S.getLocaleText("flashCardView.uploadedManually")}
            onClose={() => {
                this.setState({
                    showManualVoiceToast: false
                })
            }}/>
    },

    renderTranslateOverridePopup () {
        let isApproved = this.state.conflictTranslatedData.some(({fields}) => fields.some(({approve}) => approve));
        return <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
            <TranslateOverwrittenPopup
                modalTitle={S.getLocaleText("quizView.overwriteTitle")}
                alertMessage={null}
                fields={this.state.conflictTranslatedData}
                onHeaderToggle={this.onLanguageToggle}
                onFieldToggle={this.onFieldToggle}
                closeButtonLabel={S.getLocaleText("quizView.ignore")}
                okButtonLabel={S.getLocaleText("quizView.overwrite")}
                closeButtonCls="secondary-button"
                okButtonCls={isApproved ? "" : "btn-disabled"}
                onCloseButtonClick={() => this.onQuestionOverwritten(true)}
                onOkButtonClick={() => this.onQuestionOverwritten()}
                onModalClose={() => this.toggleOverwrittenPopup()}
            />
        </SkilltronUI.util.LocalizedOverlay>
    },

    onQuestionOverwritten (ignore = false) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("flashCardView.saveInProgress")});
        const { flashActivityMirror, flashActivity, conflictTranslatedData, existingActivitiesData } = this.state;
        const groupedActivities = this.props.activities.filter(activity => activity.groupId === this.props.activity.groupId);
        const translatedLangCodes =  Object.keys(this.state.translatedContent);
        const { deletedIndex, deletedItemIndexes, isAnyItemDeleted } = TranslationApiHelper.getDeletedIndexForActivity(flashActivity, flashActivityMirror);
        const isFromCurrentLang = this.state.selectedFromLanguage?.value == this.props.activity.contentLanguage;
        let deletePagePromise = [], savePromiseList = [], createPromiseList = [];
        for (let langCode of translatedLangCodes) {
            let existActivity = conflictTranslatedData.length > 0 && conflictTranslatedData.find(item => item.lang == langCode);
            const activity = groupedActivities.find(grpActivity => grpActivity.contentLanguage == langCode);
            const isEmptyActivity = activity?.volume == 0 || (activity?.volume == 1 && !activity?.isValid);
            const deleteIndexForEmpty = isEmptyActivity && [0];
            const isEmptyOrDeleted = isAnyItemDeleted || isEmptyActivity;
            const isCurrentLangOrEmpty = isFromCurrentLang || isEmptyActivity;
            if (!existActivity && activity) {
                existActivity = { activityData: existingActivitiesData.find(exisActivity => activity?.activityId == exisActivity.activityId) }
            }
            if (existActivity) {
                if (isEmptyOrDeleted && isCurrentLangOrEmpty) {
                    deletePagePromise = this.deletePageAndItemFromActivity(existActivity.activityData, deletePagePromise, deleteIndexForEmpty || deletedIndex, deletedItemIndexes);
                }
                if (!isEmptyActivity && !ignore) {
                    TranslationApiHelper.setConflictedDataWithNewTexts(langCode, existActivity.activityData, false, this.state, this.props, this.getActivityFlashCardPages, isFromCurrentLang);
                }
                if (!isEmptyOrDeleted || !isCurrentLangOrEmpty) {
                    savePromiseList.push(this.saveFlashActivity(true, existActivity.activityData, langCode));
                }
            } else {
                createPromiseList.push(this.createActivity(langCode));
            }
        }
        this.deleteAndSaveActivities(deletePagePromise, savePromiseList, groupedActivities, this.toggleOverwrittenPopup, createPromiseList);
    },

    deleteAndSaveActivities (deletePagePromise, savePromiseList, groupedActivities, callBackFunc = Utils.emptyFn, createPromiseList) {
        const isFromCurrentLang = this.state.selectedFromLanguage?.value == this.props.activity.contentLanguage;
        if (deletePagePromise.length > 0) {
            this.saveAndDeletePageInExistingActivity(deletePagePromise, groupedActivities, callBackFunc, createPromiseList)
        } else if (savePromiseList.length > 0) {
            Promise.all(savePromiseList).then(() => {
                if (isFromCurrentLang) {
                    TranslationApiHelper.deleteAndSaveCurrentActivity(this.state, () => this.saveAndUpdateVolume(callBackFunc, createPromiseList), this.deletePage, this.deletePageItem);
                } else {
                    this.saveAndUpdateVolume(callBackFunc, createPromiseList);
                }
            })
        } else if (!isFromCurrentLang) {
            this.saveAndUpdateVolume(callBackFunc, createPromiseList);
        }
    },

    async saveAndUpdateVolume (callBackFunc = Utils.emptyFn, createPromiseList, isPassiveSave = false) {
        const isFromCurrentLang = this.state.selectedFromLanguage?.value == this.props.activity.contentLanguage;
        new Promise(resolve => {
            TranslationApiHelper.getSavePromiseFromCreateList(createPromiseList, this.saveFlashActivity, resolve);
        }).then(savePromiseList => {
            if (isFromCurrentLang) {
                Promise.all(savePromiseList).then(() => {
                    this.saveFlashActivity().then(() => {
                        callBackFunc && callBackFunc();
                        this.setDefaultValueForEditAndDeletePage();
                        Skilltron.app.AppHelper.hideLoadingMask();
                        !isPassiveSave && this.showManualVoiceIfHaveAudio();
                    });
                })
            } else {
                Promise.all(savePromiseList).then(() => {
                    const activityContent = this.props.activities.find(activity => activity.contentLanguage == this.state.selectedFromLanguage?.value && this.props.activity.groupId == activity.groupId);
                    const activity = this.state.selectedFromLangActivity.find(data => data.activityId == activityContent.activityId);
                    TranslationApiHelper.saveFromLangFlashActivity(activity);
                    this.setDefaultValueForEditAndDeletePage();
                    Skilltron.app.AppHelper.hideLoadingMask();
                    !isPassiveSave && this.showManualVoiceIfHaveAudio();
                });
            }
        })
    },

    setDefaultValueForEditAndDeletePage () {
        const selectedFromLanguage =  this.getDefaultFromLanguage();
        this.setState({
            isFlashCardDeletedOrAdded: false,
            isFlashCardEdited: false,
            selectedFromLanguage,
            showOverwrittenPopup: false,
            existingActivitiesData: []
        });
        Skilltron.app.AppHelper.hideLoadingMask();
    },

    toggleOverwrittenPopup (value = false) {
        const selectedFromLanguage =  this.getDefaultFromLanguage();
        this.setState({
            showOverwrittenPopup: value,
            selectedFromLanguage: value ? this.state.selectedFromLanguage : selectedFromLanguage
        })
    },

    onLanguageToggle(activeIndex){
        let fields = this.state.conflictTranslatedData.map((item, index) => {
            if (activeIndex === index) {
                let status = item.fields.every(field => field.approve === true);
                let newFields = item.fields.map(field => ({...field, approve: !status}))
                return { ...item, fields: newFields };
            }
            return item;
        });
        this.setState({
            conflictTranslatedData:fields
        })
    },

    onFieldToggle(mainIndex,fieldIndex){
        let fields = this.state.conflictTranslatedData.map((item, index) => {
            if (mainIndex === index) {
                let newFields = item.fields.map((field, index) => {
                    if (fieldIndex === index)
                        return {...field,approve: !field.approve}
                    return field;
                })
                return { ...item, fields: newFields };
            }
            return item;
        });
        this.setState({
            conflictTranslatedData:fields
        })
    },

    createActivity: function (languageCode) {
        if (this.props.activity.contentLanguage === languageCode) {
            return;
        }
        var currentActivity = Object.assign({}, this.props.activity);
        currentActivity = Utils.extend({
            moduleId: this.props.moduleId
        }, currentActivity);
        // To ensure its new activity
        currentActivity.volume = 0;
        currentActivity.mappingMetadata = JSON.stringify({
            contentLanguage: languageCode,
            groupId: currentActivity.groupId,
            activityOrder: currentActivity.activityOrder
        });
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("exploreView.moduleDetailedPopup.pleaseWait")});
        var activitiesToCreate = [currentActivity];
        return new Promise(resolve => {
            var createActivityOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/createActivities"),
                parameterString: JSON.stringify(activitiesToCreate),
                callback: (data) =>  {
                    var createdActivities = JSON.parse(data);
                    createdActivities = createdActivities.map((activity) => {
                        // To ensure its new activity
                        var activityDTO = new Skilltron.model.Activity(activity);
                        activityDTO.isValid = false;
                        return activityDTO;
                    });
                    Skilltron.app.AppHelper.hideLoadingMask();
                    this.props.updateActivityData(createdActivities[0], true);
                    resolve([createdActivities[0], languageCode]);
                }
            });
            createActivityOperation.submitRequest();
        })
    },

    renderLanguageSelectionPopup() {
        let page = this.getActivePage();
        let audioItems = page.getAudioItems();
        let text = '';
        let voiceId = '';
        let languageCode;
        if (audioItems.length > 0) {
            let itemContent = audioItems[0].getItemContent() || {};
            text = itemContent['text'];
            voiceId = itemContent['voiceId'];
            languageCode = itemContent['languageCode'];
        }
        let availableLanguages = this.getAvailableLanguages();
        const isFromCurrentLang = this.state.selectedFromLanguage?.value == this.props.activity.contentLanguage;
        const activityContent = this.props.activities.find(activity => activity.contentLanguage == this.state.selectedFromLanguage?.value && activity.groupId == this.props.activity.groupId);
        const isActivityFetched = this.state.selectedFromLangActivity.some(activity => activity.activityId == activityContent.activityId);
        return <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
            <LanguageSelectionPopup
                modalTitle = {S.getLocaleText("flashCardView.translationConsoleTxt")}
                okButtonLabel = {S.getLocaleText("flashCardView.translate")}
                availableLanguages = {availableLanguages}
                onTranslateFromChange = {this.onFromLanguageChange}
                onTranslateToChange = {this.onToLanguageChange}
                selectedToLanguages = {this.state.selectedToLanguages}
                selectedFromLanguage = {this.state.selectedFromLanguage}
                onCloseButtonClick = {this.hideLanguageSelectionPopup}
                onOkButtonClick = {this.translateContent}
                hideCancelButton={true}
                disableOkButton={(!isFromCurrentLang && !isActivityFetched) || this.state.selectedToLanguages.length == 0}
                activityId={this.props.activityId}
                text={text}
                languageCode={languageCode}
                voiceId={voiceId}
                user={this.props.user}
                activities={this.props.activities}
                activity={this.props.activity}
            />
        </SkilltronUI.util.LocalizedOverlay>
    },

    getAvailableLanguages () {
        let availableLanguages = DEFAULT_AVAILABLE_LANGUAGES.map(lang => ({
            label: lang.languageName,
            value: lang.languageCode
        }))
        let contentLanguages = this.props.user.getAllowedContentLanguages();
        if (contentLanguages.length > 0) {
            var contentLanguageOptions = Skilltron.app.AppHelper.getLanguageOptions();
            var options = [];
            contentLanguages.forEach(function (language) {
                var languageOption = contentLanguageOptions.find(function (lang) {
                    return lang.lang === language;
                });
                if (languageOption) {
                    options.push({value: language, label: languageOption.display});
                }
            });
            availableLanguages = options
        }
        return availableLanguages;
    },

    renderConfirmationPopup () {
        let text = S.getLocaleText("flashCardView.editedContent");
        const { isInSameStructure, isFlashCardDeletedOrAdded } = this.state;
        if (!isInSameStructure) {
            text = S.getLocaleText("flashCardView.maintainStructure");
        } else if (isFlashCardDeletedOrAdded) {
            text = S.getLocaleText("flashCardView.addedOrDeletedCard");
        }
        return <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay flashcard-confirm-alert"}>
            <SkilltronUI.util.CorporateUserConfirmationAlert
                messageText={text}
                yesButtonText={isInSameStructure ? S.getLocaleText("common.saveButton") : S.getLocaleText("common.okayButton")}
                noButtonText={S.getLocaleText("common.cancelButton")}
                displayNoButton={isInSameStructure}
                onCancel={() => this.toggleConfirmationPopup()}
                onSubmit={() => this.toggleConfirmationPopup(isInSameStructure)}>
            </SkilltronUI.util.CorporateUserConfirmationAlert>
        </SkilltronUI.util.LocalizedOverlay>
    },

    toggleConfirmationPopup (translate = false) {
        this.setState({
            showConfirmationPopup: false,
            isFromTranslate: false
        }, () => {
            if (translate) {
                if (this.state.isFlashCardDeletedOrAdded) {
                    const groupActivities = this.props.activities.filter(activity => activity.groupId === this.props.activity.groupId);
                    let existActivityLanguages = [];
                    groupActivities.map(activity => {
                        if (activity.contentLanguage != this.props.activity.contentLanguage) {
                            existActivityLanguages.push({
                                label: SKILLTRON_LANGUAGE_NAMES[activity.contentLanguage],
                                value: activity.contentLanguage
                            })
                        }
                    });
                    this.setState({
                        selectedToLanguages: existActivityLanguages,
                        showAutoTranslationPopup: true
                    })
                } else {
                    this.saveFlashActivity(false);
                }
            }
        })
    },

    showData: function () {
        var me = this;
        var themeBackgroundColor = '#ffffff', themeColor = '#4a4a4a', themeBackgroundColorForCard = '';
        const isPrivacyControlEnabled = this.props.user.isPrivacyControlEnabled();
        const piiMessageDetails = Skilltron.app.AppHelper.getPIIFloatingMessageDetails();
        const piiAlert = isPrivacyControlEnabled
                                ? (<div className="pii-alert-container">
                                    <FloatingMessageBox
                                        ctrCls="pii-message-udf"
                                        type = "info"
                                        messageTitle={piiMessageDetails.messageTitle}
                                        message={piiMessageDetails.messageForAsset}
                                    />
                                </div>)
                                : null;
        if (this.state.viewState === 0) {
            //theme selection section
            if (this.state.themeBackgroundColor && this.state.themeColor) {
                themeBackgroundColor = this.state.themeBackgroundColor || themeBackgroundColor;
                themeBackgroundColorForCard = themeBackgroundColor;
                themeColor = this.state.themeColor || themeColor;
                if (this.state.previewLayout === "fixed") {
                    themeBackgroundColorForCard = "#ffffff";
                    themeColor = Skilltron.model.flashcard.FlashcardPage.getFontColor(this.state.themeBackgroundColor, this.state.themeColor);
                }
            }
            return <div
                className={"activity-container flashcard-activity-v2 {0}".format(this.props.isLearner ? "learner" : "")}>
                <div className="theme-selection-outer">
                    <div className={"theme-selection-container"+(piiAlert != null ? " with-pii-alert":"")}>
                        <div className="selection-pane">
                            <SkilltronUI.util.RadioGroup className="theme-radio-group" onChange={this.handleThemeChange}
                                                         value={this.state.setTheme}
                                                         options={this.getOptionsForThemes()}/>
                            {this.getLayoutManipulator()}
                        </div>
                        <div className="preview-pane">
                            <div className="preview-pane-text">Preview only</div>
                            <div className={"preview-pane-content-container"+(piiAlert != null ? " with-pii-alert":"")}>
                                <div className="mobile-device-image"/>
                                {this.state.previewLayout === "fixed" ? <div className={"fixed-background"}
                                                                             style={{backgroundColor: themeBackgroundColor}}/> : ""}
                                <div className={"preview-pane-content {0}".format(this.state.previewLayout)}
                                     style={{backgroundColor: themeBackgroundColorForCard, color: themeColor}}>
                                    {
                                        (this.state.setTheme === 'colorTheme') ?
                                            (
                                                <div className={"card-layout-ctr"}>
                                                    <SkilltronUI.util.SlickImage ctrCls="preview-image"
                                                                                 imageUrl={'Images/flashcard/image-item-placeholder.png'}/>
                                                    <div className={"content"}>
                                                        <h2>{S.getLocaleText("flashCardView.themeTitle")}</h2>
                                                        <br/>
                                                        <p>{S.getLocaleText("flashCardView.themeDesc")}</p>
                                                    </div>
                                                </div>
                                            )
                                            :
                                            (
                                                [
                                                    <AppIcon iconCls="icon-image-item"/>,
                                                    <p className="custom-template-create-msg">{S.getLocaleText("flashCardView.owncardDesc")}</p>
                                                ]
                                            )
                                    }
                                </div>
                            </div>
                        </div>
                    </div>
                    {piiAlert}
                    <div className="bottom-button-container">
                        <AppButton buttonLabel={S.getLocaleText("common.cancelButton")}
                                   buttonCls="cancel-theme-button secondary-button"
                                   clickHandler={this.cancelEditing} uniqueId={1756102231856}/>
                        <AppButton buttonLabel={S.getLocaleText("common.apply")}
                                   buttonCls="apply-theme-button action"
                                   clickHandler={this.applyTheme} uniqueId={1756102247047}/>
                    </div>
                </div>
            </div>;
        }

        if (this.state.viewState === 3) {
            if (this.state.themeBackgroundColor && this.state.themeColor) {
                themeBackgroundColor = this.state.themeBackgroundColor || themeBackgroundColor;
                themeBackgroundColorForCard = themeBackgroundColor;
                themeColor = this.state.themeColor || themeColor;
                if (this.state.previewLayout === "fixed") {
                    themeBackgroundColorForCard = "#ffffff";
                    themeColor = Skilltron.model.flashcard.FlashcardPage.getFontColor(this.state.themeBackgroundColor, this.state.themeColor);
                }
            }
            //Edit theme selection section
            return <div
                className={"activity-container flashcard-activity-v2 {0}".format(this.props.isLearner ? "learner" : "")}>
                <div className="theme-selection-outer">
                    <div className={"theme-selection-container"+(piiAlert != null ? " with-pii-alert":"")}>
                        <div className="selection-pane">
                            <SkilltronUI.util.RadioGroup className="theme-radio-group" onChange={this.handleThemeChange}
                                                         value={this.state.setTheme}
                                                         options={this.getOptionsForThemes()}/>
                            {this.getLayoutManipulator()}
                        </div>
                        <div className="preview-pane">
                            <div className="preview-pane-text">Preview only</div>
                            <div className={"preview-pane-content-container"+(piiAlert != null ? " with-pii-alert":"")}>
                                <div className="mobile-device-image"></div>
                                {this.state.previewLayout === "fixed" ? <div className={"fixed-background"}
                                                                             style={{backgroundColor: themeBackgroundColor}}></div> : ""}
                                <div className={"preview-pane-content {0}".format(this.state.previewLayout)}
                                     style={{backgroundColor: themeBackgroundColorForCard, color: themeColor}}>
                                    {
                                        (this.state.setTheme === 'colorTheme') ?
                                            (
                                                <div className={"card-layout-ctr"}>
                                                    <SkilltronUI.util.SlickImage ctrCls="preview-image"
                                                                                 imageUrl={'Images/flashcard/image-item-placeholder.png'}/>
                                                    <div className={"content"}>
                                                        <h2>{S.getLocaleText("flashCardView.themeTitle")}</h2>
                                                        <br/>
                                                        <p>{S.getLocaleText("flashCardView.themeDesc")}</p>
                                                    </div>
                                                </div>
                                            )
                                            :
                                            (
                                                [
                                                    <AppIcon iconCls="icon-image-item"/>,
                                                    <p className="custom-template-create-msg">{S.getLocaleText("flashCardView.owncardDesc")}</p>
                                                ]
                                            )
                                    }
                                </div>
                            </div>
                        </div>
                    </div>
                    {piiAlert}
                    <div className="bottom-button-container">
                        <AppButton buttonLabel={S.getLocaleText("common.cancelButton")}
                                   buttonCls="cancel-theme-button secondary-button"
                                   clickHandler={this.cancelEditTheme} uniqueId={1756102263585}/>
                        <AppButton buttonLabel={S.getLocaleText("common.apply")}
                                   buttonCls="apply-theme-button action"
                                   clickHandler={this.applyTheme} uniqueId={1756102277972}/>
                    </div>
                </div>
            </div>;
        }

        var showUsageProgress = this.props.forceActivityTracking || this.props.isLearner;
        var canEditSettings = this.props.user.canEditActivitySettings(this.props?.moduleType) && !this.props.isLearner;
        var canEdit = this.getEditAccess();
        var progressIndicator = "";
        if (showUsageProgress) {
            if (Heuristix.support.isMobilePhone()) {
                progressIndicator = (
                    <span id="usage-progress"/>
                );
            } else {
                var completionIndicator = "";
                if (this.state.flashActivity.isComplete ||
                    (this.state.usageAnalyticsModel.isUsageComplete() &&
                        this.state.flashActivity.isAllQuestionsAnswered(true))
                ) {
                    completionIndicator = <AppIcon ctrCls="completed" iconCls="icon-correct"/>;
                }
                progressIndicator = (
                    <div className="progress-box">
                        {completionIndicator}
                        <div id="usage-progress"/>
                    </div>
                );
            }
        }

        var leftPane = '';
        if (this.getEditAccess()) {
            var flashcardConfig = this.props.user.getFlashcardConfiguration();
            var templateList = [], quizTemplateList = [];
            var imageItemPlaceholderUrl = 'Images/flashcard/image-item-placeholder.png';
            var videoItemPlaceholderUrl = 'Images/flashcard/video-item-placeholder.png';
            (flashcardConfig.templates.concat(flashcardConfig.quizTemplates || [])).forEach(function (template) {
                var templatePage = new Skilltron.model.flashcard.FlashcardPage(JSON.parse(JSON.stringify(template)));
                templatePage.pageItems.forEach(function (pageItem) {
                    //change the imageurl to placeholder image
                    if (pageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.IMAGE) {
                        pageItem.setImageUrl({
                            url: imageItemPlaceholderUrl,
                            consumableUrl: imageItemPlaceholderUrl
                        });
                    } else if (pageItem.itemType === Skilltron.model.flashcard.FlashcardPageItem.TYPE.VIDEO) {
                        pageItem.itemType = Skilltron.model.flashcard.FlashcardPageItem.TYPE.IMAGE;
                        pageItem.setImageUrl({
                            url: videoItemPlaceholderUrl,
                            consumableUrl: videoItemPlaceholderUrl
                        });
                    }
                });
                if (template.templateType === 'quiz') {
                    templatePage.pageMetaData.markAsQuizTemplate();
                    templatePage.pageMetaData.questionConfig.setIsMandatory(false);
                    templatePage.pageMetaData.questionConfig.setQuestionType(template.quizType);
                    quizTemplateList.push(
                        <Draggable key={"draggable_{0}_{1}".format(
                                       template.templateId,
                                       me.state.selectedTemplateId == template.templateId ? 'curr' : ''
                                   )}
                                   onDrag={(function (e, ui) {
                                       return me.handleDrag(e, ui, template.templateId);
                                   })}
                                   onStop={(function (e, ui) {
                                       return me.handleDragStop(e, ui, template.templateId, 'quiz');
                                   })}>
                            <div className="templates">
                                <SkilltronUI.view.FlashcardActivityPageViewV2
                                    key={template.templateId}
                                    canEdit={false}
                                    user={this.props.user}
                                    theme={this.state.setTheme}
                                    themeBackgroundColor={this.state.themeBackgroundColor}
                                    themeColor={this.state.themeColor}
                                    previewLayout={this.state.previewLayout}
                                    flashActivity={this.state.flashActivity}
                                    flashCardPage={templatePage}
                                    isQuizTemplate={true}
                                    activity={this.props.activity}
                                    isPageActive={true}
                                    isPauseFlowPlayer={this.state.isPauseFlowPlayer}
                                    isPauseAudioPlayer={this.state.isPauseAudioPlayer}
                                    updateUploadedFiles={this.updateUploadedFiles}/>
                            </div>
                        </Draggable>
                    );
                } else {
                    templateList.push(
                        <Draggable key={"draggable_{0}_{1}".format(
                                       template.templateId,
                                       me.state.selectedTemplateId == template.templateId ? 'curr' : ''
                                   )}
                                   onDrag={(function (e, ui) {
                                       return me.handleDrag(e, ui, template.templateId);
                                   })}
                                   onStop={(function (e, ui) {
                                       return me.handleDragStop(e, ui, template.templateId, false);
                                   })}>
                            <div className="templates">
                                <SkilltronUI.view.FlashcardActivityPageViewV2
                                    key={template.templateId}
                                    canEdit={false}
                                    user={this.props.user}
                                    theme={this.state.setTheme}
                                    themeBackgroundColor={this.state.themeBackgroundColor}
                                    themeColor={this.state.themeColor}
                                    previewLayout={this.state.previewLayout}
                                    flashActivity={this.state.flashActivity}
                                    flashCardPage={templatePage}
                                    isQuizTemplate={false}
                                    activity={this.props.activity}
                                    isPageActive={true}
                                    isPauseFlowPlayer={this.state.isPauseFlowPlayer}
                                    isPauseAudioPlayer={this.state.isPauseAudioPlayer}
                                    updateUploadedFiles={this.updateUploadedFiles}/>
                            </div>
                        </Draggable>
                    );
                }
            }, this);

            leftPane = (
                <div key="flashcard_template_selector" className={"left-pane-container "}>
                    <div className="templates-header">
                        <div className="templates-header-tab"><span
                            className={"{0}".format(this.state.isQuizTemplateHeaderClicked ? '' : 'active')}
                            onClick={this.toggleLeftPaneHeader}>{S.getLocaleText("flashCardView.templateHeading")}</span>
                        </div>
                        {flashcardConfig.quizTemplates.length > 0 ? <div className="templates-header-tab"><span
                            className={"ht-quiz {0}".format(this.state.isQuizTemplateHeaderClicked ? 'active' : '')}
                            onClick={this.toggleLeftPaneHeader}>{S.getLocaleText("flashCardView.quizTemplateHeading")}</span>
                        </div> : ''}
                    </div>
                    <div className="templates-container">
                        <Scrollbars className="template-scroll-container">
                            <div className="templates-tab">
                                <div className="templates-list"
                                     style={{display: this.state.isQuizTemplateHeaderClicked ? 'none' : 'inline-block'}}>{templateList}</div>
                                <div className="quiz-templates-list"
                                     style={{display: this.state.isQuizTemplateHeaderClicked ? 'inline-block' : 'none'}}>{quizTemplateList}</div>
                            </div>
                        </Scrollbars>
                    </div>
                </div>
            );
        }

        var swipeableviews = (
            <SwipeableViews enableMouseEvents={false} onChangeIndex={this.onPageSlide}
                            index={this.state.currentPageIndex} style={{height: "100%"}} slideStyle={{height: "100%"}}
                            disabled={!this.canSwipePages()}>
                {
                    this.state.flashActivity.flashcardPages.map(function (page, index) {
                        var isDeletionOverlayVisible = false, templateType = '';
                        let isActivityCompleted = this.state.flashActivity.isComplete || completionPercentage === 100;
                        if (this.state.currentPageIndex === index) {
                            isDeletionOverlayVisible = this.state.displayDeleteConfirmation;
                        }
                        if (page.pageMetaData.isQuizTemplate) {
                            templateType = 'quiz';
                        }
                        return (
                            <SkilltronUI.view.FlashcardActivityPageViewV2
                                key={page.pageId}
                                ref={"flashcard_page_{0}".format(page.pageId)}
                                activityId={this.props.activityId}
                                onSelectCurrentItem={this.updateActiveItem}
                                isDeletionOverlayVisible={isDeletionOverlayVisible}
                                onItemDeletion={this.removePageItem}
                                activeItem={this.state.activeItem}
                                canEdit={canEdit}
                                user={this.props.user}
                                deleteCurrentPage={this.deleteCurrentPage}
                                isLearner={this.props.isLearner}
                                cancelDeletion={this.removeDeletionOverlay}
                                flashActivity={this.state.flashActivity}
                                flashCardPage={page}
                                activePageIndex={index}
                                isPageActive={this.state.currentPageIndex === index && !this.state.showFlashcardPreview}
                                isItemsToBeLoaded={this.checkIfItemToBeLoaded(index)}
                                theme={this.state.setTheme}
                                themeBackgroundColor={this.state.themeBackgroundColor}
                                themeColor={this.state.themeColor}
                                previewLayout={this.state.previewLayout}
                                displayDeletionOverlayForPage={this.displayDeletionOverlayForPage}
                                emptyMessage={S.getLocaleText("flashCardView.drogDropTemplateMsg")}
                                isPageOverrideVisible={
                                    canEdit &&
                                    this.state.showOverrideAlert &&
                                    this.state.currentPageIndex === index
                                }
                                canAnimate={true}
                                cancelPageOverride={this.cancelPageOverride}
                                overridePage={this.setTemplateForCreatedPage.bind(null, this.state.selectedTemplateId, page.pageId)}
                                clearTemplateFromPage={this.clearTemplateFromPage}
                                addNewAnswer={this.addNewAnswer}
                                isQuizTemplate={page.pageMetaData.isQuizTemplate ? true : false}
                                onQuestionSubmit={this.onQuestionSubmit.bind(null, false)}
                                onConvertTextToSpeechClick={this.openTextToSpeechConverter}
                                onRecordAudioClick={this.openAudioRecorder}
                                onItemUpdate={this.updateQuickPreview}
                                editImage={this.openImageCropper}
                                activity={this.props.activity}
                                isCompleted={this.state.flashActivity.hasQuiz()
                                    && this.state.flashActivity.isAllQuestionsAnswered(true)
                                    && isActivityCompleted}
                                isPauseFlowPlayer={this.state.isPauseFlowPlayer}
                                isPauseAudioPlayer={this.state.isPauseAudioPlayer}
                                updateUploadedFiles={this.updateUploadedFiles}/>
                        )
                    }, this)
                }
            </SwipeableViews>
        );

        var buttonContainer = "";
        if (this.state.viewState !== 0) {
            if (!this.props.isLearner) {
                var saveButton = "", analyticsBtn = "",
                    previewButton = "", editThemeButton = "", deleteBtn = "";
                if (this.state.flashActivity.flashcardPages.length > 0) {
                    previewButton = (
                        <AppButton buttonIconCls="icon-buzz-views"
                                   buttonLabel={S.getLocaleText("flashCardView.fullPreviewLabel")}
                                   buttonCls="icon-preview cta-button" clickHandler={this.previewFlashcard} uniqueId={1756102297953}/>
                    );
                }
                if (canEdit) {
                    editThemeButton = (
                        <AppButton
                            buttonLabel={(this.state.setTheme === "colorTheme") ? S.getLocaleText("flashCardView.editThemeLabel") : S.getLocaleText("flashCardView.selectThemeLabel")}
                            buttonCls="secondary-button"
                            clickHandler={this.editTheme} uniqueId={1756102318285}/>
                    );
                    saveButton = (
                        <AppButton buttonLabel="common.saveButton" buttonCls="save-done"
                                   clickHandler={this.onDone} uniqueId={1756102336464}/>
                    );
                    if(this.props.user.isMultiContentLanguageEnabled()) {
                        deleteBtn = <AppButton buttonLabel="common.delete"
                                               buttonIconCls="icon-reupload"
                                               buttonCls="secondary-button reupload-activity-button hidden-xs hidden-sm shidden-md secondary-button"
                                               clickHandler={this.showDeleteConfirmation} uniqueId={1756102354718}/>;
                    }
                }

                buttonContainer = (
                    <div className="bottom-button-container bottom-buttons">
                        {editThemeButton}
                        {previewButton}
                        {saveButton}
                        {deleteBtn}
                    </div>
                );

            } else {
                var completionPercentage = this.state.usageAnalyticsModel.getUsageCompletionPercentage(true);
                var isActivityCompleted = this.state.flashActivity.isComplete || completionPercentage === 100;
                var isLastPageIndex = this.state.currentPageIndex === (this.state.flashActivity.flashcardPages.length - 1)
               var isDisabled = false
                if(this.props.activity.isCompleted || !isLastPageIndex) isDisabled = true;                    
                buttonContainer = (
                    <div className={`bottom-button-container ${this.props.isLearner ? 'ctr-left': ''}`}>
                      {this.props.isLearner && 
                        <div className='mandatory-msg'data-dz-unique-id={`flash-activity-mandatory-msg-1755844097823`}>
                            {this.renderBanner()}
                        </div>
                       }
                        {
                            (this.state.flashActivity.hasQuiz()
                                && this.state.flashActivity.isAllQuestionsAnswered(true)
                                && isActivityCompleted)
                                ? <AppButton buttonLabel={S.getLocaleText("flashCardView.viewScoreCardLabel")}
                                             clickHandler={this.showScoreCard} uniqueId={1756102380258}/>
                                : ""
                        }
                        <AppButton buttonLabel={S.getLocaleText("skillDetailedView.creation.markAsCompleteLabel")} buttonCls="save-done action"
                         disabled={this.props.isLearner ? this.props.activity.isCompleted || !(this.state.usageAnalyticsModel.isUsageAlreadyComplete() || this.state.usageAnalyticsModel.isUsageComplete()) : false}
                         clickHandler={this.props.isLearner ? this.handleMarkAsComplete : this.onDone} uniqueId={1756102149185}/>
                    </div>
                )

            }
        }
        var singlePageCls = "";
        if (this.state.flashActivity.flashcardPages.length === 1) {
            singlePageCls = "hide-delete-button";
        }

        var toRender = "";
        if (this.state.viewState === 1) {
            var scoreCard = this.getScoreCard();
            toRender = [
                scoreCard,
                leftPane,
                <div className={"flashcard-activity empty-data "}>
                    {!this.props.isLearner ? <SkilltronUI.view.FlashcardPageOverviewV2
                        onClickAddPage={this.addNewPageToActivity}
                        flashcardPages={this.state.flashActivity.flashcardPages}
                        onSelectPage={this.changePageIndex}
                        canEdit={canEdit}
                        onReorder={this.handlePageReorder}
                        disabled={!this.canSwipePages()}
                        activePageIndex={this.state.currentPageIndex}
                        isLearner={this.props.isLearner}/> : ""}
                    {this.props.isLearner ?
                        <div className="previous-button"> {this.state.currentPageIndex > 0 ?
                            <AppButton buttonCls="show-prev-flashcard" buttonLabel=""
                                       buttonIconCls="icon-right-arrow"
                                       disabled={!this.canSwipePages()}
                                       clickHandler={this.changePageIndex.bind(null, this.state.currentPageIndex)} uniqueId={1756102773992}/> : ""}</div>
                        : (null)
                    }
                    <div id="flashcard-right-pane-container" className={"wrapper " + singlePageCls}>
                        {swipeableviews}
                    </div>
                    {this.props.isLearner ?
                        <div
                            className="next-button"> {this.state.currentPageIndex < this.state.flashActivity.flashcardPages.length - 1 ?
                            <AppButton buttonCls="show-next-flashcard" buttonLabel=""
                                       buttonIconCls="icon-right-arrow"
                                       disabled={!this.canSwipePages()}
                                       clickHandler={this.changePageIndex.bind(null, this.state.currentPageIndex + 2)} uniqueId={1756102790241}/> : ""} </div>
                        : (null)
                    }
                </div>,
                this.state.showLanguageSelectionPopup && this.renderLanguageSelectionPopup(),
                this.state.showAutoTranslationPopup && this.renderAutoTranslationPopup(),
                this.state.showOverwrittenPopup && this.renderTranslateOverridePopup(),
                this.state.showManualVoiceToast && this.renderManualVoiceToast(),
                this.state.showConfirmationPopup && this.renderConfirmationPopup(),
                this.getFlashcardPreview(),
                buttonContainer
            ];
        }

        return (
            <div
                className={"activity-container flashcard-activity-v2 {0}".format(this.props.isLearner ? "learner" : "trainer")}>
                {this.props.isLearner ? <div className={"activity-header"}>
                    <div className={"activity-title"}>
                        {"{0}({1} of {2})".format(this.props.activity.name, this.state.currentPageIndex + 1, this.state.flashActivity.flashcardPages.length)}
                    </div>
                    {progressIndicator}
                </div> : ""}
                {this.getTextToSpeechPopup()}
                {this.getAudioRecorderPopup()}
                {this.getImageCropperPopup()}
                {this.state.showMarkAsCompletePopup 
                  && this.props.isLearner 
                  && !this.props.activity.isCompleted && !this.props.activity?.isInProgress ? null : toRender}
                {this.checkAndRenderActivitySettings()}
                {this.checkAndRenderDeleteConfirmation()}
                {this.checkAndRenderActivityAnalytics()}
                {this.state.showEarlyCompletionWarning && this.checkAndRenderEarlyCompletionWarning()}
                {this.state.showMarkAsCompletePopup 
                  && this.props.isLearner 
                  && !this.props.activity.isCompleted && !this.props.activity?.isInProgress && 
                   <MarkAsCompletePopup onAcknowledge={this.acknowledgeMarkAsCompletePopup}
              />}
            </div>
        );
    },

    renderBanner: function () {
        return (
            <DisprzBanner
                uniqueId={1755844081330}
                content={S.getLocaleText("DocumentViewer.mandatoryCompletionMessage")}
                ctrCls={"mandatoryDefaultBanner"}
            />
        );
    },

    acknowledgeMarkAsCompletePopup: function() {
        this.setState({
            showMarkAsCompletePopup: false
        });
        this.setupActivityTimeTracker();
    },

  handleMarkAsComplete: function () {
     let now = new Date().valueOf();
     let totalTimeSpent = this.handleTimeTrackingOnSubmit();
     const shouldShowEarlyCompletionWarning = checkActivityEarlyCompletion(this.state.estimatedDuration, this.state.flashActivity?.cumulativeTimeSpent ,totalTimeSpent);   
    if (this.props.isLearner && shouldShowEarlyCompletionWarning) {
            this.setState({showEarlyCompletionWarning: true});
        } 
    else {
            this.setState({isMarkAsCompleted: true}, () => this.props.onDone());
        }
  },
 
  cancelEarlyCompletion: function() {
        this.setState({
        showEarlyCompletionWarning: false
        });
  },

  confirmEarlyCompletion: function() {
      this.setState({
        showEarlyCompletionWarning: false, 
        isMarkAsCompleted: true
      }, () => this.props.onDone());
  },
 
  checkAndRenderEarlyCompletionWarning: function() {
        return (
             <EarlyCompletionWarningPopup
                onConfirm={this.confirmEarlyCompletion}
                onCancel={this.cancelEarlyCompletion}
            />
            );
  },

  onPauseTracking: function(pauseTime) {
    this.setState({ isPauseFlowPlayer: true, isPauseAudioPlayer: true }) // pause video and audio
     if(this.state.isTracking){
        var usageTimeSpent = Math.max(pauseTime - this.state.usageTimestamp,0); 
        this.state.usageAnalyticsModel.updateCurrentUsageAnalytics(this.state.currentPageIndex + 1, usageTimeSpent);
     }
    this.setState({usageTimestamp: null})
  },

  onResumeTracking: function(resumeTime){
     if(!this.state.isTracking){
        this.setState({usageTimestamp: resumeTime})
    }
    this.setState({ isPauseFlowPlayer: false, isPauseAudioPlayer: false })
  },
 
    toggleFullScreen: function () {
        var isFullScreen = !this.state.isFullScreen;
        this.setState({
            isFullScreen: isFullScreen
        })
    },

    checkAndRenderActivityAnalytics: function () {
        var analyticsPopUp = "";
        if (this.state.viewState === 2) {
            analyticsPopUp = <SkilltronUI.util.LocalizedOverlay
                ctrCls={"full-app-overlay analytics-overlay flashcard-overlay {0}".format(this.state.isFullScreen ? "fullscreen-overlay" : "")}>
                <div className={"overlay-container"}>
                    <div className={"overlay-heading"}>
                        <div className={"heading-text"}>
                            {S.getLocaleText("flashCardView.flashcardanalyticsheading")}
                        </div>
                        <div className={"btn-container"}>
                            <AppButton
                                buttonCls={"toggle-fullscreen-btn"}
                                buttonIconCls={this.state.isFullScreen ? "icon-exit-fullscreen-transparent" : "icon-fullscreen-transparent"}
                                clickHandler={this.toggleFullScreen} uniqueId={1756102818433}/>
                            <AppButton
                                buttonCls={"close-btn"}
                                buttonIconCls={"corp-close-icon"}
                                isNewIcon={true}
                                clickHandler={this.backToCreation} uniqueId={1756102833072}/>
                        </div>
                    </div>
                    <div className={"overlay-body"}>
                        <SkilltronUI.view.FlashcardAnalyticsView onBack={this.backToCreation}
                                                                 activity={this.state.flashActivity}
                                                                 user={this.props.user}
                                                                 activityName={this.props.activity.name}
                                                                 activityId={this.props.activityId}/>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>;
        }
        return analyticsPopUp;
    },

    onDoneWithValidator: function (e) {
        if (this.props.onDoneValidator()) {
            this.onDone(e);
        }
    },

    handlePageReorder: function (oldIndex, newIndex) {
        var flashActivity = this.state.flashActivity;
        var selectedPage = flashActivity.flashcardPages[oldIndex];
        flashActivity.flashcardPages.splice(oldIndex, 1);
        flashActivity.flashcardPages.splice(newIndex, 0, selectedPage);
        flashActivity.flashcardPages.forEach(function (page, i) {
            page.pageSequence = i + 1;
        });
        this.setState({
            flashActivity: flashActivity
        })
    },

    openTextToSpeechConverter: function () {
        this.setState({
            showTextToSpeechConverter: true
        });
    },

    openAudioRecorder: function () {
        this.setState({
            showAudioRecorder: true
        });
    },

    getTextToSpeechPopup: function () {
        if (this.state.showTextToSpeechConverter) {
            var page = this.getActivePage();
            var audioItems = page.getAudioItems();
            var text = '';
            var voiceId = '';
            var languageCode;
            if (audioItems.length > 0) {
                var itemContent = audioItems[0].getItemContent() || {};
                text = itemContent['text'];
                voiceId = itemContent['voiceId'];
                languageCode = itemContent['languageCode'];
            }
            return <SkilltronUI.view.TextToSpeechCreationView
                activityId={this.props.activityId}
                onSave={this.onSpeechSave}
                onCancel={this.hideTextToSpeechConverter}
                text={text}
                languageCode={languageCode}
                voiceId={voiceId}
                user={this.props.user}
                config={this.props.user.getTextToSpeechConfig()}/>
        }
        return (null);
    },

    getAudioRecorderPopup: function () {
        if (this.state.showAudioRecorder) {
            return <SkilltronUI.view.AudioRecorderView
                onSave={this.addAudioRecordingToPage}
                onCancel={this.hideAudioRecorder}
                activityId={this.props.activityId}
                maxRecordingDurationInSecs={3 * 60} // 3 minutes
            />
        }
        return (null);
    },

    addAudioRecordingToPage: function (response) {
        var page = this.getActivePage();
        var me = this;
        var addAudioFn = function () {
            var audioItem = page.insertPageItem(Skilltron.model.flashcard.FlashcardPageItem.TYPE.AUDIO);
            var recordedAudioInfo = {"url": response.url, "consumableUrl": response.consumableUrl};
            audioItem.setAudioUrl(recordedAudioInfo);
            audioItem.setItemContent({
                filename: response.filename,
                isRecorded: true,
                duration: response.duration
            });
            me.setState({
                showAudioRecorder: false
            });
        };
        if (page.hasAudioItem()) {
            this.removePageItem(page.pageId, page.getAudioItems(), addAudioFn, true);
        } else {
            addAudioFn();
        }
    },

    hideAudioRecorder: function () {
        this.setState({
            showAudioRecorder: false
        })
    },

    getImageCropperPopup: function () {
        if (this.state.showImageCropper) {
            var imageToEdit = this.state.imageToEdit;
            return <SkilltronUI.view.FlashcardImageCropperView
                onIgnoreCrop={this.saveImageWithoutEdit}
                onSave={this.saveImageEdit}
                onCancel={this.hideImageCropper}
                imageUrl={imageToEdit}
            />
        }
        return (null);
    },

    openImageCropper: function (pageItem, file, postEditCb) {
        this.setState({
            imgflashcardPageItem: pageItem,
            showImageCropper: true,
            postImageEditCb: postEditCb,
            imageToEdit: file
        })
    },

    saveImageWithoutEdit: function () {
        this.state.postImageEditCb({
            croppedImage: null,
            primaryImage: this.state.imageToEdit
        });
        this.setState({
            showImageCropper: false,
            imageToEdit: null,
            postImageEditCb: Utils.emptyFn
        });
    },

    hideImageCropper: function () {
        this.setState({
            showImageCropper: false,
            imageToEdit: null,
            postImageEditCb: Utils.emptyFn
        });
    },

    saveImageEdit: function (croppedImage) {
        this.state.postImageEditCb({
            croppedImage: croppedImage,
            primaryImage: this.state.imageToEdit
        });
        this.setState({
            showImageCropper: false,
            imageToEdit: null,
            postImageEditCb: Utils.emptyFn
        })
    },

    cancelEditing: function () {
        if(this.state.viewState===0)
        {
           this.props.onCancel()
        }
        //setting last saved time to now to prevent autosave on exit
        this.setState({
            lastSavedTime: new Date()
        }, this.props.onDone);
    },

    onSpeechSave: function (response) {
        var page = this.getActivePage();
        var me = this;
        var addAudioFn = function () {
            var audioItem = page.insertPageItem(Skilltron.model.flashcard.FlashcardPageItem.TYPE.AUDIO);
            var publicProfile = {"url": response.url, "consumableUrl": response.consumableUrl};
            audioItem.setAudioUrl(publicProfile);
            audioItem.setItemContent({
                filename: response.filename,
                duration: response.duration,
                text: response.text,
                voiceId: response.voiceId,
                languageCode: response.languageCode
            });
            me.setState({
                showTextToSpeechConverter: false
            });
        };
        if (page.hasAudioItem()) {
            this.removePageItem(page.pageId, page.getAudioItems(), addAudioFn, true);
        } else {
            addAudioFn();
        }
    },

    hideTextToSpeechConverter: function () {
        this.setState({
            showTextToSpeechConverter: false
        });
    },

    canSwipePages: function () {
        if (!this.props.isLearner) {
            return true;
        }
        var page = this.getActivePage();
        if (page.pageMetaData && !page.pageMetaData.isQuiz()) {
            return true;
        }
        var questionResponse = page.pageMetaData.questionResponse;
        var questionConfig = page.pageMetaData.questionConfig;
        if (questionConfig.getIsMatchOptions()) {
            return questionResponse.isAnswered();
        }
        if (!questionResponse || !questionConfig.getIsMandatory()) {
            return true;
        }
        return questionResponse.isAnswered();
    },

    getScoreCard: function () {
        var flashActivity = this.state.flashActivity;
        if (flashActivity.hasQuiz()
            && flashActivity.isAllQuestionsAnswered(true)
            && this.state.isScoreCardVisible) {
            var responses = flashActivity.getAllQuestionResponses();
            var total = responses.length;
            var correctResponses = responses.filter(function (r) {
                return r.isAnswered() && r.isCorrect;
            });
            var incorrectResponses = responses.filter(function (r) {
                return r.isAnswered() && !r.isCorrect;
            });
            var sumFn = function (prev, curr) {
                return prev + curr.getScore();
            };
            var correctScore = correctResponses.reduce(sumFn, 0);
            var incorrectScore = incorrectResponses.reduce(sumFn, 0);
            var totalScore = correctScore + incorrectScore;
            var bgColor = this.state.themeBackgroundColor;
            var color = this.state.themeColor;
            var hasScore = flashActivity.hasScore();

            return (
                <div className={"flashactivity-quiz-scorecard-ctr {0}".format(hasScore ? "" : "no-score")}>
                    <div className="activity-header">
                        <div className="activity-title">{this.props.activity.name}</div>
                    </div>
                    <div className="scorecard-content" style={{backgroundColor: bgColor}}>
                        <label
                            style={{color: color}}>{hasScore ? S.getLocaleText("flashCardView.youScoredLabel") : S.getLocaleText("flashCardView.yourAnswerLabel")}</label>
                        <span className="final-score"
                              style={{backgroundColor: color, color: bgColor}}>{totalScore}</span>
                        <div className="score-breakup-ctr"
                             style={{backgroundColor: color, color: bgColor, borderColor: color}}>
                            <span>Correct <br/> Answers</span>
                            <span>{correctResponses.length}/{total}</span>
                            <span className="breakup-score"
                                  style={{backgroundColor: bgColor, color: color}}>{correctScore}</span>
                            <span>points</span>
                        </div>
                        <div className="score-breakup-ctr"
                             style={{backgroundColor: bgColor, color: color, borderColor: color}}>
                            <span>Wrong <br/> Answers</span>
                            <span>{incorrectResponses.length}/{total}</span>
                            <span className="breakup-score"
                                  style={{backgroundColor: color, color: bgColor}}>{incorrectScore}</span>
                            <span>points</span>
                        </div>
                        <AppButton buttonCls="flashcard_themed_button"
                                   buttonLabel='common.closeButton'
                                   clickHandler={this.hideScoreCard} uniqueId={1756102850431}/>
                    </div>
                </div>
            );
        }

        return "";
    },

    hideScoreCard: function () {
        this.setState({
            isScoreCardVisible: false
        });
    },

    showScoreCard: function () {
        this.setState({
            isScoreCardVisible: true
        });
    },

    onQuestionSubmit: function (isPreview, page, userSelectedOption) {
        var isCorrect = page.pageMetaData.isCorrect(userSelectedOption);
        var score = page.pageMetaData.questionConfig.computeScore(userSelectedOption);
        //in case of timed out quiz the question resp will be marked as timed out
        if (!page.pageMetaData.questionResponse.isAnswered()) {
            page.pageMetaData.questionResponse.markAsAnswered(userSelectedOption, isCorrect);
        }
        page.pageMetaData.questionResponse.setScore(score);
        //set time spent based on the usage analytics of current page
        var now = new Date().valueOf();
        page.pageMetaData.questionResponse.setTimeSpent(
            this.state.usageAnalyticsModel.getCurrentUsageAnalytics()[this.state.currentPageIndex]
            + (now - this.state.usageTimestamp)
        );

        if (!isPreview) {
            //post to backend
            var me = this;
            var saveOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/saveQuestionResponse/{0}?moduleId={1}&isHostedModule={2}".format(page.pageMetaData.getQuestionId(), this.props.moduleId, this.props.isHostedModule)),
                parameterString: JSON.stringify(page.pageMetaData.questionResponse),
                callback: function (data) {
                    me.setState({});
                }
            });
            saveOperation.submitRequest();
        }
    },

    handleDrag: function (e, ui, templateId) {
        document.querySelector('.template-scroll-container').classList.add('dragging');
        var templateEl = ui.node;
        var pageEl = document.querySelectorAll('.wrapper .flashcard-page-container .flashcard-page')[this.state.currentPageIndex];
        var pageBbox = pageEl.getBoundingClientRect();
        var templateBbox = templateEl.getBoundingClientRect();
        if (Heuristix.MathTransforms.doRectanglesOverlap(pageBbox, pageBbox, templateBbox, templateBbox)) {
            pageEl.querySelector('.template-drop-indicator').style.display = 'block';
        } else {
            pageEl.querySelector('.template-drop-indicator').style.display = 'none';
        }
    },

    handleDragStop: function (e, ui, templateId) {
        var templateEl = ui.node;
        var pageEl = document.querySelectorAll('.wrapper .flashcard-page-container .flashcard-page')[this.state.currentPageIndex];
        var pageBbox = pageEl.getBoundingClientRect();
        var templateBbox = templateEl.getBoundingClientRect();

        var isTemplateDropInPage = Heuristix.MathTransforms.doRectanglesOverlap(pageBbox, pageBbox, templateBbox, templateBbox);
        var showOverrideAlert = isTemplateDropInPage && this.getActivePage().pageItems.filter(function (item) {
            return !item.isAudio();
        }).length > 0;
        if (isTemplateDropInPage && !showOverrideAlert) {
            this.setTemplateForCreatedPage(templateId, this.getActivePage().pageId);
        }

        document.querySelector('.template-scroll-container').classList.remove('dragging');
        pageEl.querySelector('.template-drop-indicator').style.display = 'none';
        this.setState({
            selectedTemplateId: templateId,
            showOverrideAlert: showOverrideAlert
        }, function () {
            if (!showOverrideAlert) {
                this.setState({
                    selectedTemplateId: ''
                });
            }
        });
    },

    getActivePage: function () {
        return this.state.flashActivity.flashcardPages[this.state.currentPageIndex];
    },

    getEditAccess: function (flashActivity) {
        flashActivity = flashActivity || this.state.flashActivity;
        return !this.props.isLearner && this.props.user.canEditActivity(flashActivity, this.props?.moduleType) && (!flashActivity.isPublished || this.props.isNew || this.props.isEditable)
    },

    toggleLeftPaneHeader: function (e) {
        var isQuizTabClicked = (e.target.className.trim() === 'ht-quiz' ? true : false);
        if (!e.target.className.includes('active')) {
            this.setState({
                isQuizTemplateHeaderClicked: !this.state.isQuizTemplateHeaderClicked
            }, function () {
                if (isQuizTabClicked) {
                    document.getElementsByClassName('quiz-templates-list')[0].style.display = 'inline-block';
                    document.getElementsByClassName('templates-list')[0].style.display = 'none';
                } else {
                    document.getElementsByClassName('templates-list')[0].style.display = 'inline-block';
                    document.getElementsByClassName('quiz-templates-list')[0].style.display = 'none';
                }
            });
        }
    },

    previewFlashcard: function () {
        var previewFlashActivity = JSON.parse(JSON.stringify(this.state.flashActivity));
        previewFlashActivity.flashcardPages.forEach(function (page) {
            page.pageItems.forEach(function (pageItem) {
                pageItem.pageItemId += '_preview';
                pageItem.itemContent = JSON.stringify(pageItem.itemContent || {});
                pageItem.itemMetaData = JSON.stringify(pageItem.itemMetaData || {})
            })
            page.pageId += '_preview';
        });

        this.setState({
            showFlashcardPreview: true,
            previewFlashActivity: new Skilltron.model.flashcard.FlashcardActivity(previewFlashActivity)
        });

    },

    getFlashcardPreview: function () {
        if (!this.state.showFlashcardPreview) {
            return (null);
        }
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                <SkilltronUI.view.FlashcardActivityPreview
                    ctrCls={this.state.previewLayout}
                    flashActivity={this.state.previewFlashActivity}
                    activityId={this.props.activityId}
                    user={this.props.user}
                    theme={this.state.setTheme}
                    themeColor={this.state.themeColor}
                    themeBackgroundColor={this.state.themeBackgroundColor}
                    previewLayout={this.state.previewLayout}
                    isItemsToBeLoaded={this.checkIfItemToBeLoaded(this.state.currentPageIndex)}
                    onQuestionSubmit={this.onQuestionSubmit.bind(null, true)}
                    onClose={this.backToFlashcardView}
                    startPageIndex={this.state.currentPageIndex}
                />
            </SkilltronUI.util.LocalizedOverlay>
        )
    },

    getFlashCardQuickPreview: function () {
        var flashCardACtivity = JSON.parse(JSON.stringify(this.state.flashActivity));
        var currentFlashCardPage = flashCardACtivity.flashcardPages[this.state.currentPageIndex];
        var nonAudioPageItems = [];
        currentFlashCardPage.pageItems.forEach(function (pageItem) {
            if (pageItem.itemType !== Skilltron.model.flashcard.FlashcardPageItem.TYPE.AUDIO) {
                pageItem.pageItemId += '_quickpreview';
                pageItem.itemContent = JSON.stringify(pageItem.itemContent || {});
                pageItem.itemMetaData = JSON.stringify(pageItem.itemMetaData || {});
                nonAudioPageItems.push(pageItem);
            }
        });
        currentFlashCardPage.pageItems = nonAudioPageItems;
        currentFlashCardPage.pageId += '_quickpreview';
        flashCardACtivity.flashcardPages = [currentFlashCardPage];
        var selectedDevice = {
            name: "Medium",
            size: {
                width: 418,
                height: 780
            },
            bezelSize: {
                top: 57,
                right: 21,
                bottom: 57,
                left: 22
            },
            imageUrl: "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/FlashcardAssets/Medium_Bezels_375x667.png"
        }
        return (<div className={"flashcard-preview-container quick-preview {0}".format(this.state.previewLayout)}>
                <div className={"preview-Header"}> {S.getLocaleText("flashCardView.quickPreviewText")} </div>
                <SkilltronUI.view.FlashcardActivityPreviewDevice
                    key={"quickPreview-{0}".format(this.state.previewKey)}
                    ctrCls={this.state.previewLayout}
                    flashActivity={new Skilltron.model.flashcard.FlashcardActivity(flashCardACtivity)}
                    activityId={this.props.activityId}
                    user={this.props.user}
                    theme={this.state.setTheme}
                    themeColor={this.state.themeColor}
                    themeBackgroundColor={this.state.themeBackgroundColor}
                    previewLayout={this.state.previewLayout}
                    onQuestionSubmit={Utils.emptyFn}
                    selectedDevice={selectedDevice}
                    selectedScale={0.35}
                    currentPageIndex={0}
                    onPageNavigate={Utils.emptyFn}
                />
                <AppButton buttonLabel={S.getLocaleText("common.preview")}
                           buttonCls="preview-theme-button  action-button"
                           clickHandler={this.previewFlashcard} uniqueId={1756102867490}/>
            </div>
        )
    },

    backToFlashcardView: function () {
        this.setState({
            showFlashcardPreview: false
        })
    },

    handleThemeChange: function (option) {
        var objChildren = document.getElementsByClassName('themes');
        var backgroundColor = '';
        var color = '';
        for (var i = 0; i < objChildren.length; i++) {
            document.getElementsByClassName('themes')[i].lastElementChild.style.display = 'none';
            document.getElementsByClassName('themes')[i].classList.remove('selected');
        }
        if (option.value === "colorTheme") {
            //get first theme values
            var theme = this.getThemes()[0] || {};
            backgroundColor = theme.backgroundColor || '';
            color = theme.color || '';
            if (document.getElementsByClassName('themes').length > 0) {
                document.getElementsByClassName('themes')[0].lastElementChild.style.display = 'block';
                document.getElementsByClassName('themes')[0].classList.add('selected');
            }
        }
        this.setState({
            setTheme: option.value,
            themeBackgroundColor: backgroundColor,
            themeColor: color,

        });
    },

    getThemes: function () {
        return (this.props.user.getFlashcardConfiguration() || {}).themes || [];
    },

    getOptionsForThemes: function () {
        var flashcardConfig = this.props.user.getFlashcardConfiguration();
        var themeColors = flashcardConfig.themes;
        var themeList = [];
        for (var i = 0; i < themeColors.length; i++) {
            var backgroundColor = themeColors[i].backgroundColor;
            var color = themeColors[i].color;
            themeList.push(
                <div key={i} className="themes" style={{backgroundColor: backgroundColor, color: color}}
                     onClick={this.setThemeForTemplate}>
                    <div className="theme-text-color">{S.getLocaleText("flashCardView.themeSampleText")}</div>
                    <AppButton buttonCls="done-button-icon" buttonIconCls="icon-correct" uniqueId={1756102883431}/>
                </div>
            );
        }
        return [
            {
                value: 'colorTheme',
                label: S.getLocaleText("flashCardView.colorThemeLabel"),
                content: (
                    <div className="color-theme-picker">
                        {themeList}
                    </div>
                )
            },
            {
                value: 'customTheme',
                label: S.getLocaleText("flashCardView.customThemeLabel"),
                content: (
                    <div className="custom-theme-picker">
                        <div className="custom-themes" onClick={this.setCustomThemeForTemplate}>
                            <div className="theme-text">{S.getLocaleText("flashCardView.emptyCardMsg")}</div>
                        </div>
                    </div>
                )
            }
        ];
    },

    getOptionsForEditTheme: function () {
        var flashcardConfig = this.props.user.getFlashcardConfiguration();
        var themeColors = flashcardConfig.themes;
        var themeList = [];
        for (var i = 0; i < themeColors.length; i++) {
            var backgroundColor = themeColors[i].backgroundColor;
            var color = themeColors[i].color;
            themeList.push(
                <div key={i} className="themes" style={{backgroundColor: backgroundColor, color: color}}
                     onClick={this.setThemeForTemplate}>
                    <div className="theme-text-color">{S.getLocaleText("flashCardView.themeSampleText")}</div>
                    <AppButton buttonCls="done-button-icon" buttonIconCls="icon-correct" uniqueId={1756102899211}/>
                </div>
            );
        }
        return [
            {
                value: 'colorTheme',
                label: S.getLocaleText("flashCardView.colorThemeLabel"),
                content: (
                    <div className="color-theme-picker">
                        {themeList}
                    </div>
                )
            }
        ];
    },

    applyTheme: function () {
        if (this.state.viewState === 3) {
            this.setState({
                viewState: 1
            });
        } else {
            this.setState({
                viewState: 1
            });
        }
        this.props.setIsInFlashcardEditTheme(false)
    },

    editTheme: function () {
        this.setState({
            oldThemeBackgroundColor: this.state.themeBackgroundColor,
            oldThemeColor: this.state.themeColor,
            viewState: 3
        }, () => {
            this.props.setIsInFlashcardEditTheme(true)
            var themeBackgroundColor = '', themeColor = '', themeSelected = null;
            if (this.state.themeBackgroundColor && this.state.themeColor) {
                themeBackgroundColor = this.state.themeBackgroundColor;
                themeColor = this.state.themeColor;
                if (themeBackgroundColor.startsWith('#')) {
                    themeSelected = this.getObjects(this.props.user.getFlashcardConfiguration().themes, 'backgroundColor', themeBackgroundColor)[0].themeId - 1;
                } else {
                    var regex = /\((.*)\)/;
                    var rgbValue = themeBackgroundColor.match(regex)[1];
                    rgbValue = rgbValue.split(",");
                    var hexValue = "#" + ((1 << 24) + ((+parseInt(rgbValue[0].trim())) << 16) + ((+parseInt(rgbValue[1].trim())) << 8) + (+parseInt(rgbValue[2].trim()))).toString(16).slice(1);
                    themeSelected = this.getObjects(this.props.user.getFlashcardConfiguration().themes, 'backgroundColor', hexValue)[0].themeId - 1;
                }
                document.getElementsByClassName('themes')[themeSelected].lastElementChild.style.display = 'block';
                document.getElementsByClassName('themes')[themeSelected].classList.add('selected');
            }
        });
    },

    cancelEditTheme: function () {
        this.setState({
            viewState: 1,
            themeBackgroundColor: this.state.oldThemeBackgroundColor,
            themeColor: this.state.oldThemeColor
        }, () => this.props.setIsInFlashcardEditTheme(false));
    },

    viewAnalytics: function () {
        this.setState({
            viewState: 2
        });
    },

    backToCreation: function () {
        this.setState({
            viewState: 1
        });
    },

    showEmptyData: function () {
        return (
            <div/>
        );
    },

    updateActiveItem: function (activeItem, callback) {
        this.setState({activeItem: activeItem}, function () {
            if (callback) {
                callback();
            }
        });
    },

    displayDeletionOverlayForPage: function () {
        this.setState({displayDeleteConfirmation: true});
    },
    removeDeletionOverlay: function () {
        this.setState({displayDeleteConfirmation: false})
    },

    addNewPageToActivity: function () {
        this.state.flashActivity.addNewPage();
        this.setState({
            currentPageIndex: this.state.flashActivity.flashcardPages.length - 1,
            addNewPageButtonClicked: true
        }, function () {
            document.getElementById('flashcard-page-overview').scrollTop = document.getElementById('flashcard-page-overview').scrollHeight;
        });
    },

    getObjects: function (obj, key, val) {
        var objects = [];
        for (var i in obj) {
            if (!obj.hasOwnProperty(i)) continue;
            if (typeof obj[i] === 'object') {
                objects = objects.concat(this.getObjects(obj[i], key, val));
            } else if (i === key && obj[i] === val || i === key && val === '') {
                objects.push(obj);
            } else if (obj[i] === val && key === '') {
                if (objects.lastIndexOf(obj) === -1) {
                    objects.push(obj);
                }
            }
        }
        return objects;
    },

    setTemplateForCreatedPage: function (templateId, pageId) {
        var flashcardConfig = this.props.user.getFlashcardConfiguration();
        var templatePageItems = [];
        var templates = flashcardConfig.quizTemplates.concat(flashcardConfig.templates);
        var templateDetails = this.getObjects(templates, 'templateId', templateId)[0];
        var pageItemsToAdd = templateDetails.pageItems;
        var pageMetaData = templateDetails.pageMetaData;
        var flashActivity = this.state.flashActivity;
        var flashcardPage = flashActivity.flashcardPages.filter(function (page) {
            return page.pageId === pageId;
        }).pop();

        const activePage = this.state.flashActivity.flashcardPages[this.state.currentPageIndex];

        var isQuiz = templateDetails.templateType === 'quiz';

        for (var i = 0; i < pageItemsToAdd.length; i++) {
            pageItemsToAdd[i].pageItemId = new Date().valueOf() + i;
            var pageItem = new Skilltron.model.flashcard.FlashcardPageItem(pageItemsToAdd[i]);
            templatePageItems.push(pageItem);
        }

        //check if the current template is quiz template
        //if yes then remove audio file and background image
        //from the page

        if (flashcardPage) {
            flashcardPage.setPageMetaData(pageMetaData);
            var pageItems = flashcardPage.pageItems.filter(function (pageItem) {
                //retain audio only if it is not a quiz template
                return pageItem.itemType === 4 && !isQuiz;
            }, this);
            flashcardPage.pageItems = pageItems;
            for (var j = 0; j < templatePageItems.length; j++) {
                flashcardPage.pageItems.push(templatePageItems[j]);
            }
            flashcardPage.pageMetaData.setTemplateId(templateId);
            if (isQuiz) {
                flashcardPage.pageMetaData.markAsQuizTemplate();
                //clear background url for quiz template
                flashcardPage.pageMetaData.clearBackgroundUrl();
                flashcardPage.pageMetaData.setQuestionType(templateDetails.quizType);
            } else {
                flashcardPage.pageMetaData.unmarkQuizTemplate();
            }
        }

        this.setState({
            flashActivity: flashActivity,
            addNewPageButtonClicked: false,
            selectedTemplateId: '',
            showOverrideAlert: false,
            isFlashCardDeletedOrAdded: !activePage.isNew
        });
    },

    cancelPageOverride: function () {
        this.setState({
            selectedTemplateId: '',
            showOverrideAlert: false
        });
    },

    setThemeForTemplate: function (e) {
        var backgroundColor = '', color = '';
        var objChildren = document.getElementsByClassName('themes');
        for (var i = 0; i < objChildren.length; i++) {
            document.getElementsByClassName('themes')[i].lastElementChild.style.display = 'none';
            document.getElementsByClassName('themes')[i].classList.remove('selected');
        }

        if (e.target.parentElement.style.backgroundColor) {
            e.target.parentElement.lastElementChild.style.display = 'block';
            backgroundColor = e.target.parentElement.style.backgroundColor;
            color = e.target.parentElement.style.color;
            e.target.parentElement.classList.add('selected');
        } else {
            e.target.lastElementChild.style.display = 'block';
            backgroundColor = e.target.style.backgroundColor;
            color = e.target.style.color
            e.target.classList.add('selected');
        }

        this.state.flashActivity.themeBackgroundColor = backgroundColor;
        this.state.flashActivity.themeColor = color;
        this.setState({
            setTheme: 'colorTheme',
            themeBackgroundColor: backgroundColor,
            themeColor: color,
        });
    },

    setCustomThemeForTemplate: function (e) {
        var backgroundColor = '', color = '';
        var objChildren = document.getElementsByClassName('themes');
        for (var i = 0; i < objChildren.length; i++) {
            document.getElementsByClassName('themes')[i].lastElementChild.style.display = 'none';
            document.getElementsByClassName('themes')[i].classList.remove('selected');
        }
        this.setState({
            setTheme: 'customTheme',
            themeBackgroundColor: backgroundColor,
            themeColor: color,
        });
    },

    addNewPageInExistingCard (flashCardPages, activity) {
        const flashActivityMirror = [...this.state.flashActivityMirror.flashcardPages];
        // Add new pages
        flashCardPages.forEach(pages => {
            let pagesMirror = {...pages};
            let pageItemMirror = [...pagesMirror.pageItems];
            if (pages.isNew) {
                pagesMirror.pageItems = pageItemMirror.map(page => ({
                        ...page,
                        isNew: true,
                        itemContent: JSON.stringify(page.itemContent),
                        itemMetaData: page?.itemMetaData && JSON.stringify(page.itemMetaData)
                }))
                pagesMirror.isNew = true;
                let toSavePage = new Skilltron.model.flashcard.FlashcardPage(pagesMirror);
                activity.flashcardPages.push(toSavePage);
            }
        });

        TranslationApiHelper.moveExistingPagesForFlashcard(flashCardPages, flashActivityMirror, activity);
        activity.flashcardPages.sort((page1, page2) => page1.pageSequence - page2.pageSequence);
        return this.addNewPageItemInExistingCard(activity);
    },

    addNewPageItemInExistingCard (activity) {
        this.state.flashActivity.flashcardPages.forEach((page, index) => {
            !page.isNew && page.pageItems.forEach(pageItem => {
                let pageItemMirror = {...pageItem};
                if (pageItem.isNew) {
                    let toSavePageItem = new Skilltron.model.flashcard.FlashcardPageItem({
                        ...pageItemMirror,
                        itemContent: JSON.stringify(pageItemMirror.itemContent),
                        itemMetaData: pageItemMirror?.itemMetaData && JSON.stringify(pageItemMirror.itemMetaData),
                        isNew: true
                    })
                    activity.flashcardPages[index].pageItems.push(toSavePageItem);
                }
            })
        });
        TranslationApiHelper.changeTemplateInExistingActivity(this.state.flashActivity, this.state.flashActivityMirror, activity);
        return activity.flashcardPages;
    },

    getActivityFlashCardPages(activity, isActivityCreate, isNewItemAdded = false, isEmptyActivity) {
        let flashCardPages = [...this.state.flashActivity.flashcardPages];
        const isFromCurrentLang = this.state.selectedFromLanguage?.value == this.props.activity.contentLanguage;
        if (!isActivityCreate && activity && !isEmptyActivity) {
            if ((flashCardPages.length == activity?.flashcardPages?.length && !isNewItemAdded) || !isFromCurrentLang) {
                if (!isFromCurrentLang) {
                    const activityContent = this.props.activities.find(activity => this.state.selectedFromLanguage?.value == activity.contentLanguage && activity.groupId == this.props.activity.groupId);
                    const existActivity = this.state.selectedFromLangActivity.find(activity => activity.activityId == activityContent?.activityId);
                    TranslationApiHelper.changeTemplateInExistingActivity(existActivity, existActivity, activity);
                }
                flashCardPages = activity.flashcardPages;
            } else if ((this.state.conflictTranslatedData.length > 0 || isNewItemAdded) && isFromCurrentLang) {
                // Add page
                flashCardPages = this.addNewPageInExistingCard(flashCardPages, activity);
            }
        }
        return flashCardPages;
    },

    async saveFlashActivity (isPassiveSave, activityToCreate, languageCode, isActivityCreate = false, isEmptyActivity = false) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("flashCardView.saveInProgress")});
        isPassiveSave = isPassiveSave || false;
        var me = this;
        const isCreationOrEmpty = isActivityCreate || isEmptyActivity;
        const isFromCurrentLang = this.state.selectedFromLanguage?.value == this.props.activity.contentLanguage;
        var flashActivityObjectToSave = TranslationApiHelper.constructSaveObjectForFlashActivity(activityToCreate, this.state, this.props);
        let flashCardPages = !isFromCurrentLang && (isActivityCreate || isEmptyActivity) ?
                                TranslationApiHelper.getCurrentActivityForConflict(this.state, this.props, isFromCurrentLang, true) :
                                this.getActivityFlashCardPages(activityToCreate, isActivityCreate, false, isEmptyActivity);
        flashActivityObjectToSave = await this.constructPagesForSave(flashActivityObjectToSave, flashCardPages, languageCode, isCreationOrEmpty, activityToCreate);
        flashActivityObjectToSave.estimatedDuration = flashActivityObjectToSave?.flashcardPages 
                                                        ? flashActivityObjectToSave.flashcardPages.length * 2 * 60 //converting minutes to seconds
                                                        : 0;
        return new Promise (resolve => {
            var saveOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/saveFlashCardActivity"),
                parameterString: JSON.stringify(flashActivityObjectToSave),
                callback: function (data) {
                    const isCurrentLang = languageCode == me.props.activity.contentLanguage;
                    !activityToCreate && Skilltron.app.AppHelper.hideLoadingMask();
                    if (!isPassiveSave || isCurrentLang) {
                        var newFlashcardActivity = new Skilltron.model.flashcard.FlashcardActivity(JSON.parse(data));
                        me.setState({
                            flashActivity: newFlashcardActivity,
                            flashActivityMirror: new Skilltron.model.flashcard.FlashcardActivity(JSON.parse(data)),
                            lastSavedTime: new Date(),
                            currentPageIndex: !isCurrentLang ? me.state.currentPageIndex : 0,
                        }, () => isCurrentLang && me.saveFlashActivity());
                    }
                    me.updateActivityVolume();
                    resolve(data);
                }
            });
            saveOperation.submitRequest();
        })
    },

    updateUploadedFiles (id, files) {
        this.setState({
            uploadedFiles: {...this.state.uploadedFiles, [id]: files}
        })
    },

    async constructPagesForSave (flashActivityObjectToSave, flashCardPages, languageCode, isCreationOrEmpty, activityToCreate) {
        const translatedTexts = this.state.translatedContent && this.state.translatedContent[languageCode],
            activityMeta = this.state.flashActivity?.activityMetaData && JSON.parse(this.state.flashActivity?.activityMetaData),
            editVersion = activityMeta?.editVersion || this.state.editVersion;
        var me = this;
        for await (let [index, page] of flashCardPages?.entries()) {
            let pageMirror = {...page};
            var pageObjectToSave = {...pageMirror};
            if (pageMirror.isNew || isCreationOrEmpty) {
                pageObjectToSave.pageId = 0;
            }
            let mirrorPageItems = [...pageMirror.pageItems]
            pageObjectToSave.pageItems = mirrorPageItems.map(function (item) {
                var itemToSave = { ...item };
                const itemEditVersion = itemToSave?.itemMetaData?.editVersion;
                const explanationVersion = itemToSave?.itemMetaData?.explanationEditVersion;
                itemToSave.itemMetaData = typeof itemToSave.itemMetaData == "string" ? JSON.parse(itemToSave.itemMetaData) : itemToSave.itemMetaData;
                itemToSave.itemMetaData = {
                    editVersion: itemEditVersion || editVersion,
                    explanationEditVersion: explanationVersion || editVersion
                }
                if (item.isNew || isCreationOrEmpty) {
                    itemToSave.pageItemId = 0;
                }
                var serializedContent = typeof item.itemContent != "string" ? item.getSerializedContent() : itemToSave.itemContent;
                itemToSave.itemContent = serializedContent;
                itemToSave.itemMetaData = JSON.stringify(itemToSave.itemMetaData);
                return itemToSave;
            });
            let isNewPageItemAdded = TranslationApiHelper.isNewPageItemAdded(me.state.flashActivity);
            if (activityToCreate && (page.isNew || isCreationOrEmpty || isNewPageItemAdded || this.state.isFromTranslate)) {
                pageObjectToSave = await TranslationApiHelper.translatePagesForFlashCard(
                    pageObjectToSave, me.state, isCreationOrEmpty, translatedTexts, activityToCreate, languageCode, index, this.props.user
                );
            }
            flashActivityObjectToSave.flashcardPages.push(pageObjectToSave);
        }
        return flashActivityObjectToSave;
    },

    onPageSlide: function (index, indexLatest) {
        this.updateCurrentUsageAnalytics();
        this.setState({
            currentPageIndex: index,
            activeItem: null,
            displayDeleteConfirmation: false
        }, this.updateCurrentUsageAnalytics);
    },

    changePageIndex: function (pageIndex) {
        this.updateCurrentUsageAnalytics();
        this.setState({
            currentPageIndex: pageIndex - 1,
            isUpdatedIndex: true,
            displayDeleteConfirmation: false
        }, this.updateCurrentUsageAnalytics);
    },

    deleteCurrentPage: function () {
        var flashActivity = this.state.flashActivity,
            pageToDelete = flashActivity.flashcardPages[this.state.currentPageIndex];
        this.state.flashActivity.removePageFromActivity(pageToDelete);
        var postDeleteAction = () => {
            if (this.state.flashActivity.flashcardPages.length === 0) {
                //to-do now activity contains zero pages
                this.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    flashActivity: flashActivity,
                    displayDeleteConfirmation: false
                });
            } else {
                this.setState({
                    flashActivity: flashActivity,
                    isUpdatedIndex: false,
                    displayDeleteConfirmation: false
                }, function () {
                    this.changePageIndex(this.state.flashActivity.flashcardPages.length);
                });
            }
        };

        postDeleteAction.call(this);
    },

    deletePage (activity, pageId, isValidActivity, callBackFunc = Utils.emptyFn) {
        return new Promise((resolve, reject) => {
            var pageDeleteOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/deletePage/{0}/{1}?isValid={3}"
                    .format(activity.activityId, pageId, isValidActivity)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: (data) => {
                    callBackFunc.call(this);
                    resolve(activity);
                }
            });
            pageDeleteOperation.submitRequest();
        })
    },

    deletePageItem (activity, pageId, pageItemIdList, isValid) {
        return new Promise(resolve => {
            var pageDeleteOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/bulkDeletePageItem/{0}/{1}?isValid={2}"
                    .format(activity.activityId, pageId, isValid)),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify(pageItemIdList),
                callback: function (data) {
                    resolve(activity)
                }
            });
            pageDeleteOperation.submitRequest();
        })
    },

    removePageItem: function (pageId, pageItemsToRemove, cb, silentDelete) {
        silentDelete = silentDelete || false;
        cb = cb || Utils.emptyFn;
        var flashActivity = this.state.flashActivity;
        var page = flashActivity.flashcardPages.find(function (page) {
            return page.pageId === pageId;
        });
        page.pageItems = page?.pageItems?.filter(item => item.pageItemId != pageItemsToRemove.pageItemId)
        var pageItemsToRemove = [].concat(pageItemsToRemove);
        pageItemsToRemove.forEach(page.deletePageItem, page);
        this.setState({
            flashActivity: flashActivity
        }, cb);
    },

    updateCurrentUsageAnalytics: function (onUpdate) {
        onUpdate = onUpdate || Utils.emptyFn;
        var usageAnalyticsModel = this.state.usageAnalyticsModel;
        var now = new Date().valueOf();
        const timeSpent = Math.max(now - this.state.usageTimestamp, 0);
         if(this.state.usageTimestamp !== null){
                usageAnalyticsModel.updateCurrentUsageAnalytics(this.state.currentPageIndex + 1, timeSpent);
            }
            
        this.setState({
            usageAnalyticsModel: usageAnalyticsModel,
            usageTimestamp: this.state.isTracking ? now : null
        });
        
        var showUsageProgress = this.props.forceActivityTracking || this.props.isLearner;
        if (showUsageProgress) {
            //get visited and unanswered count
            var unansweredCount = 0;
            var aggregatedPreviousUsageAnalytics = usageAnalyticsModel.getPreviousAggUsageAnalytics();
            var currentUsageAnalytics = usageAnalyticsModel.getCurrentUsageAnalytics();
            currentUsageAnalytics.forEach(function (val, i) {
                var timeSpent = val + (aggregatedPreviousUsageAnalytics[i] || 0);
                var page = this.state.flashActivity.flashcardPages[i];
                if (timeSpent > 0 && page && page.isUnanswered(true)) {
                    unansweredCount++;
                }
            }, this);

            var completionPercentage = usageAnalyticsModel.getUsageCompletionPercentage(true);
            var totalPages = this.state.flashActivity.flashcardPages.length;
            if (this.state.flashActivity.isComplete || (unansweredCount === 0 && completionPercentage === 100)) {
                this.state.progressBar.animate(1, {
                    duration: 250,
                    step: function (state, circle) {
                        circle.setText("");
                    }
                });
            } else if (completionPercentage < 100 || unansweredCount > 0) {
                var unansweredPercentage = (100 * unansweredCount / totalPages);
                var fraction = (completionPercentage - Math.min(completionPercentage, unansweredPercentage)) / 100;
                this.state.progressBar.animate(fraction, {
                    duration: 500,
                    step: function (state, circle) {
                        // circle.setText("{0}%".format((circle.value() * 100).toFixed(0)));
                    }
                });
            }
        }
        var isComplete = this.state.flashActivity.isComplete ||
            (usageAnalyticsModel.isUsageComplete() && this.state.flashActivity.isAllQuestionsAnswered(true));
        
        var totalTimeSpent = this.handleTimeTrackingOnSubmit();
        onUpdate({
            metaData: JSON.stringify(usageAnalyticsModel.getCurrentUsageAnalytics()),
            markComplete: this.state.flashActivity.isComplete || this.state.isMarkAsCompleted,
            actualTimeSpent: totalTimeSpent
        });
    },

    isFlashcardActivityValid: function () {
        return this.props.user.isK12Segment() || this.state.flashActivity.isFlashcardActivityValid();
    },


    moveUserToSlideFromPreviousUsage: function () {
        // in case activity has 5 slides and user consumed slide 1,2 and 5. in that case, below logic will move user to slide no 3
        var pageIndex = this.state.usageAnalyticsModel.aggregatedPreviousUsageAnalytics.findIndex(function (usage) {
            return (usage === 0);
        });
        //if there is a quiz card which is mandatory and unanswered
        //then take the user back to that page if the pageIndex of
        //quiz page is less than pageIndex value found by the above logic
        var quizPageIndex = this.state.flashActivity.flashcardPages.findIndex(function (page) {
            return page.isQuiz() && page.isMandatory();
        });
        if (quizPageIndex !== -1 && quizPageIndex < pageIndex) {
            pageIndex = quizPageIndex;
        }
        this.setState({
            currentPageIndex: Math.max(pageIndex, 0)
        });
    },

    clearTemplateFromPage: function (pageId) {
        var flashActivity = this.state.flashActivity;
        flashActivity.flashcardPages.forEach(function (page) {
            if (page.pageId === pageId) {
                var pageItems = page.pageItems.filter(function (pageItem) {
                    return pageItem.itemType === 4;
                }, this);
                page.pageItems = pageItems;
                page.pageMetaData.templateId = '';
                page.pageMetaData.unmarkQuizTemplate();
            }
        })
        this.setState({
            flashActivity: flashActivity
        });
    },

    addNewAnswer: function (pageId, pageItem, cb) {
        cb = cb || Utils.emptyFn;
        var flashActivity = this.state.flashActivity;
        for (var i = 0; i < flashActivity.flashcardPages.length; i++) {
            if (flashActivity.flashcardPages[i].pageId === pageId) {
                flashActivity.flashcardPages[i].pageItems.push(pageItem);
            }
        }
        this.setState({
            flashActivity: flashActivity
        }, cb);
    },

    getLayoutManipulator: function () {
        var options = [
            {
                value: "floating",
                label: S.getLocaleText("flashCardView.floatingLabel")
            }, {
                value: "fixed",
                label: S.getLocaleText("flashCardView.fixedLabel")
            }]
        return <div className={"card-layout-container"}>
            <SkilltronUI.util.Checkbox cls="visibility-checkbox" key={"layout-selector"}
                                       checkBoxLabel={S.getLocaleText("flashCardView.fitContentLabel")}
                                       checked={this.state.previewLayout === "fixed"}
                                       onCheckboxChange={this.setPreviewLayout}/>
        </div>;
    },

    setPreviewLayout: function () {
        var previewLayout = this.state.previewLayout === "floating" ? "fixed" : "floating";
        this.setState({
            previewLayout: previewLayout
        });
    },

    checkIfItemToBeLoaded: function (index) {
        return (((index === this.state.currentPageIndex + 1) || (index === this.state.currentPageIndex - 1)) && !this.state.showFlashcardPreview)
    },

    updateQuickPreview: function () {
        this.setState({
            previewKey: new Date().valueOf()
        })
    },

    getActivitySettings(){
        return {
            estimatedDuration: (this.state.estimatedDuration || this.props.activity.getAssessedDuration() * 60),
            isMandatory: this.state.isMandatory
        }
    }

});
