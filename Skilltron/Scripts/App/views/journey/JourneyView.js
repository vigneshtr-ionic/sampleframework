Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");
import AlertDialog from "../../components/disprz-components/AlertDialog";
import DisprzTextField from "../../components/disprz-components/TextField/DisprzTextField";
import InfoIconTooltip from "../../components/InfoIconTooltip";
import { getCertificateError } from "../../helpers/CertificateHelper";
import { checkCSPForSandbox, openPdfInNewTab } from "../../helpers/CheckCSPForSandboxHelper";
const CertificateExpiryTextFieldType = 'text';

const JOURNEY_TITLE_MAX_LENGTH = 200;
const JOURNEY_DESCRIPTION_MAX_LENGTH = 5000;

SkilltronUI.view.JourneyView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SortableMixin, SkilltronUI.mixin.ProgressOperationMixin],

    sortableOptions: {
        handle: ".element-thumbnail",
        disabled: false,
        model: "elementCollection",
        ghostClass: 'reorder-ghost',
        ref: "thumbnail-collection",
        forceFallback: Heuristix.BrowserDetect.isFirefox()
    },

    propTypes: {
        userContext: React.PropTypes.number,
        journeyId: React.PropTypes.number,
        user: React.PropTypes.object,
        ctrCls: React.PropTypes.string,
        learnerUserId: React.PropTypes.number,
        journeyView: React.PropTypes.string,
        isMasterView: React.PropTypes.bool,
        onCancel: React.PropTypes.func,
        onJourneyCreation: React.PropTypes.func,
        onSequenceUpdate: React.PropTypes.func,
        isReadOnly: React.PropTypes.bool,
        showCreateSurvey: React.PropTypes.bool,
        checkForViewState: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            journeyId: 0,
            learnerUserId: 0,
            journeyView: Skilltron.model.Journey.Tabs.STANDARD_CONFIG,
            isMasterView: false,
            onCancel: Utils.emptyFn,
            onJourneyCreation: Utils.emptyFn,
            onSequenceUpdate: Utils.emptyFn,
            isReadOnly: false,
            showCreateSurvey: true,
            checkForViewState: false
        };
    },

    getInitialState: function () {
        var toViewState = this.props.journeyView;
        let leaderboardPointsSettingValue = this.props.user.getLeaderboardConfiguration();
        this.journeyCompletionPoints = leaderboardPointsSettingValue.pointsTable?.journeyCompletion || 0;
        return {
            viewState: toViewState,
            journeyName: "",
            costConfirmed: false,
            displayAddProgramScreen: false,
            modulePopupVisible: false,
            durationErrorMessage: "",
            showSubmissionConfirmation: false,
            isAssignInProgess: false,
            isCreationSplashView: this.checkIfCreationSplashView(),
            journeyData: new Skilltron.model.Journey(),
            surveyPreviewUrl: "",
            isUpdatingCertificate: false,
            showCertificatePreview: false,
            fetchingCertificate: false,
            primaryTagIds: [],
            secondaryTagIds: [], // can revisit when secondary tags is needed in journey
            isTagsIntiallyAvailable: false,
            selectedDiscoverabilityData: [],
            userDefinedFields: [],
            existingTargetedUdf: [],
            updatedTargetedUdf: [],
            renderPublishedTag: false,
            importProgressedData: {
                totalProcessCount: 0,
                processCompleted: 0
            },
            isJourneyHasRetiredModule: false,
            isSandboxEnabled: false,
            certificateExpiry: 0,
            typingTimeout : null
        };
    },

    componentDidMount: function () {
        this.getJourneyDetails();
        Skilltron.app.AppHelper.bind("corporateflow:progressOperationStart", this.updateProcessStatusToStart, this);
        Skilltron.app.AppHelper.bind("corporateflow:progressOperationEnd", this.updateProcessStatusToEnd, this);
        Skilltron.app.AppHelper.bind("corporateflow:progressOperationData", this.updateProcessCount, this);
         checkCSPForSandbox().then(sandboxEnabled => {
                    this.setState({
                        isSandboxEnabled: sandboxEnabled
                    });
                  });
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("corporateflow:progressOperationStart", this.updateProcessStatusToStart, this);
        Skilltron.app.AppHelper.unbind("corporateflow:progressOperationEnd", this.updateProcessStatusToEnd, this);
        Skilltron.app.AppHelper.unbind("corporateflow:progressOperationData", this.updateProcessCount, this);
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("skillDetailedView.journey.retrievingYourJourneyMsg");
        return this.getCenteredMessageDisplay("fetching-message " + this.props.ctrCls, message, true);
    },

    getOrganizationMetaFields: function () {
        var me = this;

        var getUserDefinedFieldsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getOrganizationMetaFields"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var udfFieldData = JSON.parse(data);
                var listUdfs = [];
                udfFieldData.forEach(function (field) {
                    var udf = new Skilltron.model.UserDefinedField(field);
                    if (udf.isListType()) {
                        listUdfs.push(udf);
                    }
                });

                me.setState({
                    userDefinedFields: listUdfs
                }, function () {
                    if (me.props.journeyId != 0) {
                        me.getUserCohortEntityMapping();
                    } else {
                        me.getDefautselectedUDF();
                    }
                })
            }
        })
        getUserDefinedFieldsOperation.submitRequest();
    },

    getJourneyDetails: function (isRefreshJourneyDetails = false) {
        var me = this;
        if (this.props.journeyId !== 0) {
            var apiMethod = Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/{0}/getJourney".format(this.props.journeyId));
            var getJourneyDetailsOperation = new Heuristix.AjaxCaller({
                serviceUrl: apiMethod,
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    var journeyData = JSON.parse(responseText);
                    journeyData.moduleCount = journeyData.elementsCount;
                    var journeyObject = new Skilltron.model.Journey(journeyData);
                    if (isRefreshJourneyDetails) {
                        me.setState({
                            journeyData: journeyObject,
                            certificateExpiry: JSON.parse(journeyObject?.journeyMetaData || "{}")?.certificateExpiry ?? 0
                        })
                    } else {
                        var viewState = me.state.viewState;
                        if (journeyObject.isAdaptiveJourney()) {
                            viewState = !journeyObject.defaultSkillMappingId
                                ? Skilltron.model.Journey.Tabs.ADAPTIVE_CONFIG
                                : journeyObject.isPublished
                                    ? Skilltron.model.Journey.Tabs.ADAPTIVE_ANALYTICS
                                    : Skilltron.model.Journey.Tabs.ADAPTIVE_PLAN;
                        }
                        if (!journeyObject.isAdaptiveJourney() && me.props.checkForViewState) {
                            viewState = me.checkForViewState(journeyObject);
                        }
                        me.setState({
                            loadingState: journeyObject.isAdaptiveJourney() ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
                            journeyData: journeyObject,
                            journeyName: journeyObject.name,
                            certificateExpiry: JSON.parse(journeyObject?.journeyMetaData || "{}")?.certificateExpiry ?? 0,
                            viewState: viewState
                        }, function () {
                             me.getEvauationId();
                            if (me.state.journeyData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY && me.state.userDefinedFields.length === 0) {
                                me.getOrganizationMetaFields();
                            }
                            if (!journeyObject.isAdaptiveJourney()) {
                                me.getTagsForJourney()
                            }
                            me.getAvailableCertificates();
                        });
                    }
                }
            });
            getJourneyDetailsOperation.submitRequest();
            this.getIsAssignInProgess();
        } else {
            this.setState({
                journeyData: new Skilltron.model.Journey({journeyType: this.props.user.canCreateStandardJourneys() ? Skilltron.model.Journey.JourneyType.NORMAL : Skilltron.model.Journey.JourneyType.PERSONALIZED})
            }, function () {
                me.getAvailableCertificates();
            });
        }
    },

    checkForViewState: function (journeyObject) {
        var openViewState = Skilltron.model.Journey.Tabs.STANDARD_SEQUENCE;

        if (journeyObject.createdBy === this.props.user.userId) {
            if (journeyObject.isReadOnly || (!journeyObject.isDraft() && journeyObject.moduleCount > 0)) {
                openViewState = Skilltron.model.Journey.Tabs.STANDARD_AUDIENCE;
            } else if (journeyObject.moduleCount === 0) {
                openViewState = Skilltron.model.Journey.Tabs.STANDARD_SEQUENCE;
            }
        } else {
            if (this.props.user.canViewAnalyticsOfOtherStandardJourneys() && (!this.props.user.canManageLearnersInOtherStandardJourneys() && !this.props.user.canEditOtherStandardJourneys())) {
                openViewState = Skilltron.model.Journey.Tabs.STANDARD_ANALYTICS;
            } else if (this.props.user.canManageLearnersInOtherStandardJourneys() && (journeyObject.moduleCount > 0 || !this.props.user.canEditOtherStandardJourneys())) {
                openViewState = Skilltron.model.Journey.Tabs.STANDARD_AUDIENCE;
            } else if (this.props.user.canEditOtherStandardJourneys()) {
                openViewState = Skilltron.model.Journey.Tabs.STANDARD_SEQUENCE
            }
        }
        return openViewState;
    },

    getTagsForJourney: function () {
        var me = this;
        var getAllTagsForContextId = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/tags-mapping/{0}?contextId={1}".format(Skilltron.model.EntityContextTypes.JOURNEY, this.props.journeyId)),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var allTags = JSON.parse(data);

                var primaryTagIds = allTags.filter(function (tag) {
                    return tag.isPrimary
                })
                    .map(function (tag) {
                        return tag.tagId
                    });
                var secondaryTagIds = allTags.filter(function (tag) {
                    return !tag.isPrimary
                })
                    .map(function (tag) {
                        return tag.tagId
                    });

                me.setState({
                    primaryTagIds: primaryTagIds,
                    secondaryTagIds: secondaryTagIds,
                    isTagsIntiallyAvailable: primaryTagIds.length > 0 || secondaryTagIds.length > 0,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                })

            }
        });
        getAllTagsForContextId.submitRequest();
    },

    getDefautselectedUDF: function () {
        var selectedUdfData = [], updatedTargetedUdf = [];
        var me = this;
        if (me.props.user.isRestrictedAdminUser() && this.state.journeyData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY) {
            var adminRestrictionDataCollection = me.props.user.restrictedAdminConfiguration,
                userDefinedFields = me.state.userDefinedFields;
            adminRestrictionDataCollection.forEach(function (adminRestrictionData) {
                var currentUDF = userDefinedFields.find(function (udf) {
                    return udf.fieldId === adminRestrictionData.fieldId
                })
                currentUDF.listItemIds = [];
                currentUDF.fieldValues = [];
                selectedUdfData.push(currentUDF);

                adminRestrictionData.listItemIds.forEach(function (listItemId) {
                    var isExistInDiscoverabilitySettings = currentUDF.allowedValues.find(function (settingData) {
                        return settingData.listItemId === listItemId
                    })
                    if (isExistInDiscoverabilitySettings) {
                        var udfValue = {fieldId: adminRestrictionData.fieldId};
                        udfValue.listItemId = listItemId;
                        updatedTargetedUdf.push(udfValue);
                    }
                });
            });
        }

        if (selectedUdfData.length === 0) {
            var discoverabilityObject = this.state.userDefinedFields[0];
            discoverabilityObject.listItemIds = [];
            discoverabilityObject.fieldValues = [];
            selectedUdfData = [discoverabilityObject];
        }
        this.setState({
            selectedDiscoverabilityData: selectedUdfData,
            updatedTargetedUdf: updatedTargetedUdf
        })
    },

    showEmptyData: function () {
        return (
            <div className={this.props.ctrCls}>
                <div className="user-group-listing">
                    <AppButton clickHandler={this.props.closeHandler} buttonIconCls="icon-close-delete"
                               buttonCls="overlay-close"/>
                    <div className="center-message text-center">
                        {S.getLocaleText("skillDetailedView.journey.noJourneyMsg")}
                    </div>
                </div>
            </div>);
    },

    handleJourneyForRetiredModules: function(isJourneyHasRetiredModule) {
        this.setState({
            isJourneyHasRetiredModule: isJourneyHasRetiredModule
        })
    },

    handleJourneyPublish: function() {
        this.state.isJourneyHasRetiredModule
            ? this.showRetiredModuleAlert() 
            : this.showPublishConfirmation()
    },

    showData: function () {
        if (this.state.isCreationSplashView) {
            return <SkilltronUI.view.corporate.developmentjourney.CorpDevelopmentJourneyCreationSplashView
                user={this.props.user}
                journeyData={this.state.journeyData}
                onCancel={this.props.onCancel}
                onJourneyTypeSelection={this.setJourneyType}/>
        } else {
            var toRender;
            var extraUICls = "", rightPaneCls = "";
            switch (this.state.viewState) {
                case Skilltron.model.Journey.Tabs.STANDARD_CONFIG:
                    toRender = this.renderCreationForm();
                    break;
                case Skilltron.model.Journey.Tabs.STANDARD_SEQUENCE:
                    toRender = (
                        <SkilltronUI.view.CorpJourneySequencer 
                            journeyData={this.state.journeyData}
                            isJourneyPublished={this.state.journeyData.isPublished}
                            user={this.props.user}
                            userContext={this.props.userContext}
                            onElementCountUpdate={this.onElementCountUpdate}
                            onTabSelection={this.onTabSelection}
                            handleJourneyForRetiredModules={this.handleJourneyForRetiredModules}
                        />
                    );
                    break;

                case Skilltron.model.Journey.Tabs.STANDARD_AUDIENCE:
                    if (this.state.journeyData.isPublished) {
                        toRender = <SkilltronUI.view.JourneyAudiences ref="journeyAudiences"
                                                                      journeyData={this.state.journeyData}
                                                                      user={this.props.user}
                                                                      isReadOnly={this.state.journeyData.isReadOnly}
                                                                      onUserCountUpdate={this.onUserCountUpdate}
                                                                      initiateGenericProcess={this.initiateGenericProcess}
                                                                      checkProcessProgress={this.checkProcessProgress}
                                                                      isAssignInProgess={this.state.isAssignInProgess}
                                                                      refreshJourneyDetails={this.getJourneyDetails}/>;
                    } else {
                        toRender = <div className="journey-audience-draft">
                            <div
                                className="draft-msg">{S.getLocaleText("skillDetailedView.journey.publishJourneyToAddLearnersMsg")}</div>
                        </div>
                    }
                    break;
                case Skilltron.model.Journey.Tabs.STANDARD_ANALYTICS:
                    toRender =
                        <SkilltronUI.view.JourneyAnalyticsView user={this.props.user}
                                                               journeyData={this.state.journeyData}/>;
                    break;
                case Skilltron.model.Journey.Tabs.STANDARD_SCORECARD:
                    toRender = (
                        <SkilltronUI.view.CorpJourneyScoreCard journeyData={this.state.journeyData}
                                                               user={this.props.user}
                                                               ref={"journeyScoreCard"}
                        />)
                    break;
                case Skilltron.model.Journey.Tabs.ADAPTIVE_CREATE:
                    toRender = this.renderAdaptiveJourneyCreationView()
                    break;
                case Skilltron.model.Journey.Tabs.ADAPTIVE_CONFIG:
                    toRender =
                        <SkilltronUI.view.corporate.developmentjourney.AdaptiveJourneyConfigureView
                            user={this.props.user}
                            userContext={this.props.userContext}
                            onJourneySave={this.updateJourney}
                            journeyData={this.state.journeyData}/>
                    break;
                case Skilltron.model.Journey.Tabs.ADAPTIVE_PLAN:
                    toRender =
                        <SkilltronUI.view.corporate.developmentjourney.AdaptiveJourneyPlanView user={this.props.user}
                                                                                               onJourneySave={this.updateJourney}
                                                                                               userContext={this.props.userContext}
                                                                                               journeyData={this.state.journeyData}/>
                    break;
                case Skilltron.model.Journey.Tabs.STANDARD_SURVEY_ANALYTICS:
                    const {journeyData} =  this.state;
                    toRender =
                        <div className={"survey-analytics-container journey-survey-analytics"}>
                            <SkilltronUI.view.survey.SurveyQuestionsAnalytics 
                                key={this.state.selectedBatchId}
                                contextType={Skilltron.model.Survey.EvaluationContextTypes.JOURNEY}
                                moduleId={journeyData.journeyId}
                                canEdit={this.canEditJourney()}
                                isUnSyncedSurvey={journeyData.isUnSyncedTypeFormSurvey()}
                                user={this.props.user}
                                surveyId={journeyData.surveyId}
                                evaluationId ={journeyData.evaluationId}/>
                        </div>
                    break;
                case Skilltron.model.Journey.Tabs.ADAPTIVE_ANALYTICS:
                    var reportConfig = {
                        journeyId: this.state.journeyData.journeyId,
                        reportId: "journey-analytics",
                        journeyName: this.state.journeyData.name
                    }
                    toRender =
                        <SkilltronUI.view.admin.ReportView user={this.props.user}
                                                           reportConfiguration={reportConfig}
                                                           pageUrl={Skilltron.app.AppHelper.getAnalyticsWebUrl("#/journeyAnalytics")}/>
                    break;
            }

            var journeyName = S.getLocaleText("common.journey");
            if (!this.state.journeyData.isNew()) {
                journeyName = this.state.journeyName;
            }
            var masterJourneyCls = (this.props.isMasterView) ? "trainer-journey" : "";
            var journeyCls = this.state.journeyData.isAdaptiveJourney() ? "journey-view-v2" : "";
            var renderPublishButton = "";
            if (this.state.journeyData.journeyType === Skilltron.model.Journey.JourneyType.NORMAL && this.state.journeyData.journeyId != 0) {
                if (!this.state.journeyData.isPublished) {
                    renderPublishButton = (<div className="publish-btn-container">
                        <AppButton buttonCls="journey-publish-btn"
                                   buttonLabel={S.getLocaleText("skillDetailedView.journey.plan.publish")}
                                   clickHandler={this.handleJourneyPublish}
                                   disabled={this.state.journeyData.elementsCount === 0}/>
                    </div>)
                } else if (this.state.renderPublishedTag) {
                    renderPublishButton = (<div className="publish-btn-container">
                        <AppIcon ctrCls="success-tick-icon-cls" iconCls="icon-correct"/>
                        <span
                            className="publish-sucess">{S.getLocaleText("courseManagementView.batchDetails.publishedLabel")}</span>
                    </div>)
                }
            }
            return (
                <div
                    className={"row v-span-viewport-below-top-bar journey-view {0} {1} {2} {3}".format(this.props.ctrCls, masterJourneyCls, journeyCls, extraUICls)}>
                    <div className={"full-screen-header"}>
                        <SkilltronUI.util.BackNavigationControl ctrCls={"close-icon init-poisitioned-backbtn"}
                                                                onBack={this.onBack}/>
                        <div
                            className={"header-title"}>
                            <div className="journey-name" title={journeyName}>
                                {journeyName}
                            </div>
                            <div className="journey-type">
                                {this.state.journeyData.isAdaptiveJourney() ? S.getLocaleText("skillDetailedView.journey.creationSplash.personalisedJourney") : S.getLocaleText("skillDetailedView.journey.creationSplash.standardJourney")}
                            </div>
                        </div>
                        {!this.state.journeyData.isPublished || this.state.journeyData.isAdaptiveJourney() ? ""
                            : <SkilltronUI.util.CopyToClipBoard ctrCls={"journey-header-shareable-link"}
                                                                sharableLinkUrl={Skilltron.app.AppHelper.getServerUrl("api/myJourney/getSharableLinkForJourney/{0}".format(this.state.journeyData.journeyId))}/>}
                        {renderPublishButton}
                    </div>
                    <div className={"body-below-full-screen-header {0}".format(rightPaneCls)}>
                        {this.renderTopNavigator()}
                        {toRender}
                    </div>
                    {this.getProgressIndicator()}
                </div>
            );
        }
    },

    checkIsSubAdminWithOtherJourneysEmpty: function () {
        return this.props.user.allowedContexts.includes(Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR)
            && this.props.user.isRestrictedAdminUser()
            && !this.state.journeyData.isAdaptiveJourney()
            && this.state.journeyData.createdBy !== this.props.user.userId
            && this.state.journeyData.usersCount === 0
    },

    showScoreCardChangesConfirmation: function (callback) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: <SkilltronUI.util.LocalizedOverlay ctrCls={"module-journey-map-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"module-journey-map-popup"}
                                                                 yesButtonText={"common.proceed"}
                                                                 noButtonText={"common.cancelButton"}
                                                                 onSubmit={function () {
                                                                     Skilltron.app.AppHelper.hideUserAlert();
                                                                     callback();
                                                                 }}
                                                                 onCancel={
                                                                     function () {
                                                                         Skilltron.app.AppHelper.hideUserAlert();
                                                                     }
                                                                 }
                                                                 messageText={
                                                                     <div className="journey-list-msg">
                                                                         <div className="popup-header">
                                                                             {S.getLocaleText("common.confirmButton")}
                                                                         </div>
                                                                         <div className="popup-content">
                                                                             {S.getLocaleText("skillDetailedView.journey.changesWillLostConfirmation")}
                                                                         </div>
                                                                     </div>
                                                                 }
                />
            </SkilltronUI.util.LocalizedOverlay>
        })
    },

    onBack: function (isUserConfirmedToProceed = false) {
        if (this.refs.journeyScoreCard && this.state.viewState === Skilltron.model.Journey.Tabs.STANDARD_SCORECARD && !isUserConfirmedToProceed && this.refs.journeyScoreCard?.isJourneyScoreCardNotSaved()) {
            this.showScoreCardChangesConfirmation(this.onBack.bind(null, true))
        } else {
            if (this.state.isAssignInProgess) {
                this.clearProgressStatus();
            }
            this.props.onCancel();
        }
    },

    publishJourney: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.plan.publishJourney")});
        var me = this;
        var publishJourney = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journey/publish?journeyId={0}".format(this.state.journeyData.journeyId)),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var journeyMetaData = JSON.parse(JSON.parse(response));
                var journeyData = me.state.journeyData;
                journeyData.isPublished = journeyMetaData.isPublished;
                journeyData.publishedOn = journeyMetaData.publishedOn;
                me.setState({
                    journeyData: journeyData,
                    renderPublishedTag: true
                }, function () {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    setTimeout(function () {
                        me.setState({
                            renderPublishedTag: false
                        })
                    }, 3000);
                })
            }
        });
        publishJourney.submitRequest();
    },

    showRetiredModuleAlert: function () {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <AlertDialog
                        isVisible={true}
                        content={
                            <div>
                                <p>{S.getLocaleText('skillDetailedView.journey.removeRetiredModules')}</p>
                            </div>
                        }
                        isDismissible
                        onPositive={() => {
                            Skilltron.app.AppHelper.hideUserAlert();
                        }}
                        positiveText={S.getLocaleText('common.okay!')}
                        title={S.getLocaleText('common.publishJourney')}
                        type="warning"
                        uniqueId={1720165853865}
                        bodyCtrCls={"retired-modules-info"}
                    />
                </SkilltronUI.util.LocalizedOverlay>)
        });
    },

    showPublishConfirmation: function () {
        var me = this;
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={S.getLocaleText("skillDetailedView.journey.publishConformationMsg")}
                        yesButtonText={"common.proceed"}
                        noButtonText={"common.cancelButton"}
                        onSubmit={function () {
                            Skilltron.app.AppHelper.hideUserAlert();
                            me.publishJourney();
                        }} onCancel={function () {
                        Skilltron.app.AppHelper.hideUserAlert();
                    }} ctrCls={"enrollment-popup-alert"}/>
                </SkilltronUI.util.LocalizedOverlay>)
        });
    },

    updateJourney: function (journeyData) {
        this.setState({
            journeyData: journeyData
        }, function () {
            this.onTabSelection(null, Skilltron.model.Journey.Tabs.ADAPTIVE_PLAN)
        });
    },

    updateProcessCount: function (progressedData) {
        if (progressedData && progressedData != "") {
            var progressedData = JSON.parse(progressedData);
            this.setState({
                importProgressedData: progressedData
            })
        }
    },

    getProgressIndicator: function () {
        if (this.state.isAssignInProgess) {
            var totalProgressCount = this.state.importProgressedData.totalProcessCount
            return <div
                className={"assign-msg {0}".format(this.state.viewState === Skilltron.model.Journey.Tabs.STANDARD_ANALYTICS ? "analytics-margin" : "")}>
                <div className="loading-spinner"/>
                {totalProgressCount && totalProgressCount > 0 ?
                    S.getLocaleText("skillDetailedView.journey.assigningInProgressWithCount").format(this.state.importProgressedData.processCompleted, totalProgressCount)
                    : S.getLocaleText("skillDetailedView.journey.assigningInProgress")}
            </div>
        }
        return "";
    },

    onUserCountUpdate: function (usersCount) {
        var journeyData = this.state.journeyData;
        journeyData.usersCount = usersCount;
        this.setState({
            journeyData: journeyData
        })
    },

    onElementCountUpdate: function (elementsCount) {
        var journeyData = this.state.journeyData;
        journeyData.elementsCount = elementsCount;
        this.setState({
            journeyData: journeyData
        })
    },

    getIsAssignInProgess: function () {
        var me = this;
        var getIsProcessInProgress = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/isProcessInProgress?processKey={0}".format("JourneyAssign-{0}".format(this.props.journeyId))),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                if (JSON.parse(data)) {
                    me.setState({
                        isAssignInProgess: true
                    }, function () {
                        var processResponse = {
                            errorMessage: "",
                            processStatus: Skilltron.model.ProgressProcessResponse.processStatus.INPROGRESS,
                            processToken: "JourneyAssign-{0}-{1}".format(this.props.journeyId, this.props.user.dbPointer)
                        }
                        var progressProcessResponse = new Skilltron.model.ProgressProcessResponse(processResponse);
                        me.checkProcessProgress(progressProcessResponse);
                    })
                } else {
                    me.setState({
                        isAssignInProgess: false
                    })
                }
            }
        });
        getIsProcessInProgress.submitRequest();
    },

    isjourneyFormEmpty: function () {
        if (this.state.journeyData.getName()?.length > JOURNEY_TITLE_MAX_LENGTH ||  this.state.journeyData.getDescription()?.length > JOURNEY_DESCRIPTION_MAX_LENGTH ){
           return true;
        }
        var isDurationInValid = this.state.journeyData.getDurationDays() < 1;
        return (this.state.journeyData.getName() === "" || isDurationInValid);
    },

    getRemainingText: function (textlength,maxlength,journeyCtrCls) {
            let limitReachedCtrCls = textlength >= maxlength ? "max-limit-reached" :""
             return (
             <div className={`${journeyCtrCls} remaining-text-footer ${limitReachedCtrCls}`}>
                <span className="remaining-character">{textlength}/{maxlength}</span>
             </div> 
            );
    },

    renderCreationForm: function () {
        // <div className="title">
        // Step 1 - Define your journey goals
        // </div>
        var me = this;
        var saveDeleteButtons = "";
        if (this.state.journeyData.canEditJourney() || this.props.isMasterView) {
            saveDeleteButtons = (
                <div className="button-container">
                    <AppButton
                        buttonLabel="common.cancelButton"
                        buttonIconCls="icon-wrong"
                        buttonCls="secondary-button  "
                        clickHandler={this.goBackToLandingScreen}/>
                    <AppButton
                        buttonLabel="common.saveButton"
                        buttonIconCls="icon-save"
                        disabled={this.isjourneyFormEmpty()}
                        buttonCls="action "
                        clickHandler={this.createNewJourney}/>
                </div>
            );
        }
        return (
            <div className="config-setting journey-step">
                <Scrollbars>
                    <div className="data-input-form journey-form">
                        <div
                            className={"input-item side-by-side {0}".format((this.state.journeyData.canEditJourney() || this.props.isMasterView) ? "" : "readonly")}>
                            <div className="col-xs-12">
                                <SkilltronUI.util.RequiredField
                                    labelItem={S.getLocaleText("skillDetailedView.journey.journeyName")}/>
                                <div className="tooltip-ctr"><AppIcon iconCls="icon-info"/>
                                    <div className="tooltip-text">
                                        {S.getLocaleText("skillDetailedView.journey.journeyNameInfo")}
                                        <br/>
                                        {S.getLocaleText("common.exampleTag")}<br/>
                                        '{S.getLocaleText("skillDetailedView.journey.journeyNameExample")}'
                                    </div>
                                </div>
                                <SkilltronUI.util.ExpandingTextArea
                                    onChange={this.setJourneyName}
                                    readonly={!this.state.journeyData.canEditJourney() && !this.props.isMasterView}
                                    value={this.state.journeyData.getName()}
                                    maxCharacter={JOURNEY_TITLE_MAX_LENGTH}
                                    placeholder={S.getLocaleText("skillDetailedView.journey.yourJourneyName")}
                                    ctrCls={"col-xs-12 {0}".format((this.state.journeyData.canEditJourney() || this.props.isMasterView) ? "" : "readonly")}
                                />
                                {this.getRemainingText(this.state.journeyData.getName()?.length,JOURNEY_TITLE_MAX_LENGTH,"journey-text")}
                            </div>
                        </div>
                        <div
                            className={"input-item journey-goal col-xs-12 {0}".format((this.state.journeyData.canEditJourney() || this.props.isMasterView) ? "" : "readonly")}>
                            <div
                                className=" input-label-item">{S.getLocaleText("skillDetailedView.journey.journeyGoal")}</div>
                            <div className="tooltip-ctr"><AppIcon iconCls="icon-info"/>
                                <div className="tooltip-text">
                                    {S.getLocaleText("skillDetailedView.journey.journeyGoalInfo")}
                                    <br/> {S.getLocaleText("common.exampleTag")} <br/>
                                    {S.getLocaleText("skillDetailedView.journey.journeyGoalExample1")}
                                    <br/>
                                    {S.getLocaleText("skillDetailedView.journey.journeyGoalExample2")}
                                </div>
                            </div>
                            <SkilltronUI.util.ExpandingTextArea
                                onChange={this.setJourneyDescription}
                                ctrCls="journey-description col-xs-12"
                                readonly={!this.state.journeyData.canEditJourney() && !this.props.isMasterView}
                                value={this.state.journeyData.getDescription()}
                                maxCharacter={JOURNEY_DESCRIPTION_MAX_LENGTH}
                                placeholder={S.getLocaleText("skillDetailedView.journey.journeyGoalPlaceholder")}
                            />
                            {this.getRemainingText(this.state.journeyData.getDescription()?.length,JOURNEY_DESCRIPTION_MAX_LENGTH,"journey-text")}
                        </div>
                        <div
                            className={"input-item journey-goal duration-container col-xs-12 "}>
                            <div className="col-xs-5 journey-duration">
                                <SkilltronUI.util.RequiredField invalidMessage={this.state.durationErrorMessage}
                                                                labelItem={S.getLocaleText("skillDetailedView.journey.suggestedDurationLabel")}/>
                                <SkilltronUI.util.ActionInput
                                    allowOnlyNumbers={true}
                                    onChange={function (value) {
                                        me.setJourneyDurationDays(value)
                                    }}
                                    onBlur={function (value) {
                                        if (value < 1) {
                                            me.setState({
                                                durationErrorMessage: S.getLocaleText("skillDetailedView.journey.minDirationLabel")
                                            });
                                        } else {
                                            me.setState({
                                                durationErrorMessage: ""
                                            });
                                        }
                                    }}
                                    readonly={!this.state.journeyData.canEditJourney() && !this.props.isMasterView}
                                    value={this.state.journeyData.getDurationDays()}
                                    placeholder={S.getLocaleText("skillDetailedView.journey.journeyDurationMsg")}
                                    ctrCls="col-xs-12"
                                />
                            </div>
                        </div>
                        {this.renderAssignmentSettings()}
                        <div className={"setting-row journey-column"}>
                            {this.renderTags()}
                            {this.renderPointsCard()}
                        </div>
                        {this.renderSelfEnrollmentSettingOptions()}
                        {this.renderUserDefinedFieldTargets()}
                        <div
                            className={"input-item journey-goal duration-container survey-certificate-container col-xs-12 "}>
                            {/* Survey Button */}
                            <div className={"col-xs-5 no-padding"}>
                                {this.renderSurveyButton()}
                            </div>
                            {/* Certificate Option */}
                            <div className={"journey-certificates duration-container col-xs-5"}>
                                {this.renderCertificateOptions()}
                            </div>
                        </div>
                    </div>
                </Scrollbars>
                {this.renderCertificatePreview()}
                {saveDeleteButtons}
                {this.renderSurveyDetail()}
            </div>
        );
    },

    renderSelfEnrollmentSettingOptions: function () {
        var journeyData = this.state.journeyData;
        var value = 0;
        if (journeyData.isSelfEnrollmentAllowed) {
            value = 1;
        }
        if (journeyData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY) {
            value = 2;
        }
        return <div className={"selfenrollment-settings"}>
            <div className={"selfenrollment-heading"}>
                {S.getLocaleText("skillDetailedView.creation.moduleSettings.selfEnrollmentHeading")}
            </div>
            <div className={"settings-rows"}>
                <SkilltronUI.util.RadioGroup options={this.getSelfEnrollmentSettingOptions()}
                                             onChange={this.setModuleEnrollmentSetting} ctrCls={"enrolment-setting"}
                                             value={value}/>
            </div>
        </div>;
    },

    getSelfEnrollmentSettingOptions: function () {
        var options = [
            {
                value: 0,
                label: S.getLocaleText("skillDetailedView.creation.moduleSettings.donotAllowAllSelfEnroll")
            },
            {
                value: 1,
                label: S.getLocaleText("skillDetailedView.creation.moduleSettings.allowAllSelfEnroll")
            }
        ];
        var isListTypeUDFPresent = this.checkIfListTypeUDFPresent();
        if (isListTypeUDFPresent) {
            options.push({
                value: 2,
                label: S.getLocaleText("skillDetailedView.creation.moduleSettings.targettedSelfEnrollment")
            });
        }
        return options;
    },

    setModuleEnrollmentSetting: function (selectedOption) {
        var updatedSettingValue = selectedOption.value;
        var journey = this.state.journeyData;
        switch (updatedSettingValue) {
            case 0:
                journey.isSelfEnrollmentAllowed = false;
                journey.targetAudienceFor = 0;
                break;
            case 1:
            case 2:
                if (journey.assignmentFlow !== Skilltron.model.Journey.AssignmentFlows.DRIP) { // self enrollment is disabled for DRIP
                    journey.isSelfEnrollmentAllowed = true;
                    journey.targetAudienceFor = updatedSettingValue === 2 ? Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY : 0;
                }
                break;
        }
        this.setState({
            journeyData: journey
        }, function () {
            if (this.state.journeyData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY && this.state.userDefinedFields.length === 0) {
                this.getOrganizationMetaFields();
            }
        })
    },

    checkIfListTypeUDFPresent: function () {
        var isListTypeUDFPresent = this.props.user.organizationalMetaDataFields.find(function (item) {
            return item.fieldType === "List"
        });

        return isListTypeUDFPresent;
    },

    renderUserDefinedFieldTargets: function () {
        if (this.state.journeyData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY) {
            if (this.state.userDefinedFields.length === 0) {
                return <div className="selfenrollment-settings loading-view">
                    <div className="show-loading-placeholder"></div>
                </div>
            } else {
                var udfOptions = <SkilltronUI.util.CascadingUserDefinedFieldsSelector allFieldsVisible={false}
                                                                                      userDefinedFields={this.state.userDefinedFields}
                                                                                      allowValuesMultiSelect={true}
                                                                                      showAddBtn={true}
                                                                                      updateOnRender={false}
                                                                                      selectedFieldsAndValues={this.state.selectedDiscoverabilityData}
                                                                                      user={this.props.user}
                                                                                      ctrCls={"col-xs-12 no-padding"}
                                                                                      fieldCls={"col-xs-12 no-padding"}
                                                                                      udfFieldCls={"col-xs-4 no-padding"}
                                                                                      onAddBtnClick={this.addNextUdf}
                                                                                      containerCls={"user-search-udf-filter"}
                                                                                      onChange={this.updateSelectedUdfValues}/>;

                return (<div className={"settings-group selfenrollment-settings udf-fields"}>
                    <div className={"journey-target-heading"}>
                        {S.getLocaleText("skillDetailedView.journey.journeyTargetAt")}
                    </div>
                    <div className={"settings-rows"}>
                        {udfOptions}
                    </div>
                </div>);
            }
        }
        return ""
    },

    addNextUdf: function () {
        var discoverabilityData = this.state.selectedDiscoverabilityData,
            discoverabilityFieldIds = discoverabilityData.map(function (data) {
                return data.fieldId;
            }),
            udfValues = this.state.userDefinedFields;
        var nextUnselectedUdf = udfValues.find(function (udfValue) {
            return !discoverabilityFieldIds.contains(udfValue.fieldId);
        });
        var udfValues = this.state.updatedTargetedUdf;
        if (nextUnselectedUdf) {
            nextUnselectedUdf.fieldValues = [];
            nextUnselectedUdf.listItemIds = [];
            var adminRestrictedFieldData = this.props.user.restrictedAdminConfiguration.find(function (data) {
                return data.fieldId === nextUnselectedUdf.fieldId
            });
            if (this.props.user.isRestrictedAdminUser()) {
                if (adminRestrictedFieldData && nextUnselectedUdf.fieldValues.length === 0) {
                    nextUnselectedUdf.fieldValues = adminRestrictedFieldData.listItemIds;
                    nextUnselectedUdf.listItemIds = adminRestrictedFieldData.listItemIds;
                    if (adminRestrictedFieldData.listItemIds.length > 0) {
                        adminRestrictedFieldData.listItemIds.forEach(function (listItemId) {
                            udfValues.push({
                                fieldId: nextUnselectedUdf.fieldId,
                                listItemId: listItemId
                            });
                        });
                    }
                }
            }
            discoverabilityData.push(nextUnselectedUdf);
            this.setState({
                selectedDiscoverabilityData: discoverabilityData,
                updatedTargetedUdf: udfValues
            })
        }
    },
    updateSelectedUdfValues: function (updatedSelections) {
        updatedSelections = updatedSelections.map(function (selection) {
            selection.listItemIds = selection.fieldValues;
            return selection;
        });

        var udfValues = [];
        updatedSelections.forEach(function (selection) {
            selection.listItemIds.forEach(function (listItemId) {
                udfValues.push({
                    fieldId: selection.fieldId,
                    listItemId: listItemId
                });
            });
        });

        this.setState({
            selectedDiscoverabilityData: updatedSelections,
            updatedTargetedUdf: udfValues
        })
    },

    renderAdaptiveJourneyCreationView: function () {

        var saveDeleteButtons = "";
        if (this.state.journeyData.canEditJourney() || this.props.isMasterView) {
            saveDeleteButtons = (
                <div className="button-container">
                    <AppButton
                        buttonLabel="common.cancelButton"
                        buttonIconCls="icon-wrong"
                        buttonCls="secondary-button  "
                        clickHandler={this.goBackToLandingScreen}/>
                    <AppButton
                        buttonLabel="common.saveButton"
                        buttonIconCls="icon-save"
                        disabled={this.isjourneyFormEmpty()}
                        buttonCls="action "
                        clickHandler={this.createNewJourney}/>
                </div>
            );
        }

        return (
            <div className="journey-step ">
                <div className="data-input-form journey-form col-md-6">
                    <div
                        className={"input-item side-by-side {0}".format((this.state.journeyData.canEditJourney() || this.props.isMasterView) ? "" : "readonly")}>
                        <div className="col-xs-12">
                            <SkilltronUI.util.RequiredField
                                labelItem={S.getLocaleText("skillDetailedView.journey.journeyName")}/>
                            <SkilltronUI.util.ExpandingTextArea
                                onChange={this.setJourneyName}
                                readonly={!this.state.journeyData.canEditJourney() && !this.props.isMasterView}
                                value={this.state.journeyData.getName()}
                                maxCharacter= {JOURNEY_TITLE_MAX_LENGTH}
                                placeholder={S.getLocaleText("skillDetailedView.journey.journeyNamePlaceHolder")}
                                ctrCls={"col-xs-12 journey-name {0}".format((this.state.journeyData.canEditJourney() || this.props.isMasterView) ? "" : "readonly")}
                            />
                        </div>
                        {this.getRemainingText(this.state.journeyData.getName()?.length,JOURNEY_TITLE_MAX_LENGTH)}
                    </div>
                    <div
                        className={"input-item journey-goal col-xs-12 {0}".format((this.state.journeyData.canEditJourney() || this.props.isMasterView) ? "" : "readonly")}>
                        <div
                            className=" input-label-item">{S.getLocaleText("skillDetailedView.journey.journeyGoal")}</div>
                        <SkilltronUI.util.ExpandingTextArea
                            onChange={this.setJourneyDescription}
                            ctrCls="journey-description col-xs-12"
                            readonly={!this.state.journeyData.canEditJourney() && !this.props.isMasterView}
                            value={this.state.journeyData.getDescription()}
                            maxCharacter={JOURNEY_DESCRIPTION_MAX_LENGTH}
                            placeholder={S.getLocaleText("skillDetailedView.journey.goalPlaceHolder")}
                        />
                    </div>
                    {this.getRemainingText(this.state.journeyData.getDescription()?.length,JOURNEY_DESCRIPTION_MAX_LENGTH)}
                </div>
                {saveDeleteButtons}
            </div>
        );
    },

    showCertificatePreview: function () {
        this.setState({
            showCertificatePreview: true,
            fetchingCertificate: true
        }, function () {
            this.getCertificatePreview();
        });
    },

    hideCertificatePreview: function () {
        this.setState({
            showCertificatePreview: false
        });
    },

    getCertificatePreview: function () {
        var me = this;
        var gradeObject = {
            courseId: this.state.journeyData.journeyId,
        };
        var selectedDesign = this.state.journeyData.selectedCertificateDesign;
        var getMyCertificateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/generateCertificateForPreview?certificateType={0}&selectedCertificateDesign={1}".format(Skilltron.model.UserCertificate.CertificateTypes.JOURNEY,selectedDesign)),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(gradeObject),
            suppressEvents: true,
            callback: function (data) {
                if (JSON.parse(data) !== null) {
                    var filePaths = JSON.parse(data);
                    me.setState({
                        certificateUrl: filePaths.pdfPath,
                        imagePath: filePaths.imagePath,
                        fetchingCertificate: false
                    });
                } else {
                    me.setState({
                        certificateUrl: null,
                        fetchingCertificate: false
                    });
                }
            }
        });
        getMyCertificateOperation.submitRequest({
            errorHandler: function (errorCode,errorText,errorMessage) {
                getCertificateError(errorMessage);
                me.hideCertificatePreview();
                }
        });
    },
    
    renderCertificateOptions: function () {
        if (this.state.journeyData.isNew()) {
            return "";
        }
        var certificateOptions = "", certificateSelector = "";
        let toRenderCertificateExpiry = (this.state.availableCertificates|| [])?.find((certificate) => {
            return certificate.templateId === this.state.journeyData?.selectedCertificateDesign && certificate.designConfiguration?.isCertificateExpiryEnabled && this.state.journeyData.isCertificateAvailable
        });
        if (this.state.journeyData.toRenderCertificateOption(this.props.user.getModuleCertificateConfiguration())) {
            if (this.state.journeyData.isCertificateAvailable) {
                certificateSelector = this.renderCertificateThumbnails();
            }
            certificateOptions = <div className={"completion-setting-row certificate-settings-container"}>
                <div className={"checkbox-row"}>
                    <SkilltronUI.util.Checkbox
                        checkBoxLabel={S.getLocaleText("skillDetailedView.creation.certificateLabel")}
                        onCheckboxChange={this.setCertificatePreference}
                        checked={this.state.journeyData.isCertificateAvailable}
                        ctrCls={"setting-row certificate"}/>
                    <AppButton buttonLabel={S.getLocaleText("skillDetailedView.creation.quickPreviewLabel")}
                               buttonCls="preview-btn secondary-button"
                               disabled={!this.state.journeyData.isCertificateAvailable || this.state.journeyData.selectedCertificateDesign === 0
                                   || this.state.isUpdatingCertificate}
                               clickHandler={this.showCertificatePreview}/>
                </div>
                {certificateSelector}
                {toRenderCertificateExpiry && this.renderCertificateExpiryOption()}
            </div>
        }
        return certificateOptions;
    },

    renderCertificateExpiryOption :function (){
        var me = this;
        return (
            <div className="certificate-expiry-container">
                <div className="certificate-expiry-label-container">
                    <div className="certificate-expiry-label">{S.getLocaleText("skillDetailedView.creation.setCertificateExpiryLabel")}</div>
                    <InfoIconTooltip
                        tooltipCls={"certificate-expiry-tooltip"}
                        position={Skilltron.model.PositionTypes.TOP}
                        tooltipMessage={S.getLocaleText("skillDetailedView.creation.certificateExpiryInfo")}
                    />
                </div>    
                <div className="certificate-expiry-description">{S.getLocaleText("skillDetailedView.creation.certificateExpiryDescription")}</div>
                <div className="certificate-expiry-textbox-container">
                    <DisprzTextField
                    ctrCls="input-field certificate-expiry-text-field"
                    type={CertificateExpiryTextFieldType}
                    value={this.state.certificateExpiry ?? ''}
                    maxLength={4}
                    onChange={this.handleCertificateExpiryInputChange}
                    uniqueId={1749557298660}
                    label={""}
                    placeholder={S.getLocaleText("skillDetailedView.creation.certificateExpiryPlaceholder")}/>
                    <div className="certificate-expiry-label">{S.getLocaleText("skillDetailedView.creation.days")}</div>
                </div>
            </div>
        );
    },

    handleCertificateExpiryInputChange : function (e, value) {
        if(/^\d*$/.test(value)) // Regex validation for int value only
        {
            value = value === '' ? '0' : String(Number(value));
            let expiryDay = parseInt(value);
            if(expiryDay > -1 && expiryDay <= 9999) // Value range validation
            {
                this.setCertificateExpiry(expiryDay);
            }
        }        
    },

    setCertificatePreference: function (isChecked) {
        this.state.journeyData.setIsCertificateAvailable(!isChecked);
        if (isChecked) {
            this.state.journeyData.setSelectedCertificate(0);
        }
        this.setState({});
    },

    setSelectedCertificate: function (selectedCertificate) {
        var journeyData = this.state.journeyData;
        journeyData.setSelectedCertificate(selectedCertificate.templateId);
        journeyData.setCertificateExpiry(0);
        this.setState({
            isUpdatingCertificate: false,
            certificateExpiry: 0
        })
    },

    setCertificateExpiry: function (certificateExpiryValue) {
        let journeyData = this.state.journeyData;
        journeyData.setCertificateExpiry(certificateExpiryValue);
        this.setState({
            isUpdatingCertificate: false,
            certificateExpiry: certificateExpiryValue
        })
    },

    renderCertificateThumbnails: function () {
        var availableCertificates = "";
        if (this.state.availableCertificates?.length > 0 && this.state.journeyData.isCertificateAvailable) {
            var availableTemplates = this.state.availableCertificates.map(function (designData) {
                var loadingMask = (this.state.isUpdatingCertificate && (this.state.journeyData.selectedCertificateDesign === designData.templateId)) ?
                    <div className={"loading-mask"}>
                        <div className={"loading-text"}>
                            {S.getLocaleText("skillDetailedView.creation.updatingCertificatesLabel")}
                        </div>
                    </div> : "";
                return (
                    <div key={designData.templateId}
                         className={"template-element-ctr {0}".format(this.state.journeyData.selectedCertificateDesign === designData.templateId ? "configured" : "")}
                         onClick={this.setSelectedCertificate.bind(null, designData)}>
                        <div title="configured"
                             className={"configured-icon-ctr {0}".format(this.state.journeyData.selectedCertificateDesign === designData.templateId ? "configured" : "")}>
                            <AppIcon iconCls={"icon-correct"}/>
                        </div>
                        <img src={designData.thumbnailImageUrl}/>
                        <div>{designData?.name || ""}</div>
                        {designData?.designConfiguration?.isCertificateExpiryEnabled && <div className="certificate-expiry-available-text">{S.getLocaleText("skillDetailedView.creation.certificateExpiryAvailableText")}</div>}
                        {loadingMask}
                    </div>
                )
            }, this);
            availableCertificates = <div className={"certificate-thumbnail-options"}>
                <Scrollbars className={"template-listing-ctr card"}>
                    {availableTemplates}
                </Scrollbars>
            </div>
        }
        return availableCertificates;
    },

    renderCertificatePreview: function () {
        var toReturn = "";
        if (this.state.showCertificatePreview) {
            if (this.state.fetchingCertificate) {
                toReturn = <div className={"setting-overlay"}>
                    <div
                        className="col-xs-11 advance-setting-alert user-selection-alert publish-alert">
                        <div className="rendering-rows-ctr">
                            <div className="animated-spinner-2"/>
                            <div>{S.getLocaleText("skillDetailedView.creation.preparingCertificateLabel")}</div>
                        </div>
                    </div>
                </div>
            } else if(this.state.isSandboxEnabled){
                            toReturn = <div className={"setting-overlay"}>
                                 <div
                                    className="col-xs-11 advance-setting-alert survey-preview-alert publish-alert certificate-alert user-selection-alert">
                                    <div className={"popup-heading"}>
                                        <div className={"heading-close-btn"}>
                                            <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"+"}
                                                       clickHandler={this.hideCertificatePreview}/>
                                        </div>
                                    </div>
                                    <div className="rendering-rows-ctr">
                                        <div>{S.getLocaleText("common.certificatePreviewUnavailableMessage")}</div>
                                        <AppButton buttonCls={"secondary-button open-pdf-btn"} buttonLabel={S.getLocaleText("common.openPdf")}
                                                       clickHandler={() => openPdfInNewTab(this.state.certificateUrl)}/>
                                    </div>
                                </div>
                        </div>
            }
            else if (this.state.certificateUrl) {
                var iframeAttributes = {};
                iframeAttributes.src = this.state.certificateUrl;
                toReturn = <div className={"setting-overlay"}>
                    <div
                        className="col-xs-11 advance-setting-alert survey-preview-alert publish-alert certificate-alert user-selection-alert">
                        <div className={"popup-heading"}>
                            <div className={"heading-close-btn"}>
                                <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"+"}
                                           clickHandler={this.hideCertificatePreview}/>
                            </div>
                        </div>
                        <iframe {...iframeAttributes} id="surveypreview" className="survey-prview-iframe"/>
                    </div>
                </div>
            } else {
                toReturn = <div className={"setting-overlay"}>
                    <div
                        className="col-xs-11 advance-setting-alert survey-preview-alert publish-alert certificate-alert user-selection-alert">
                        <div className={"popup-heading"}>
                            <div className={"heading-close-btn"}>
                                <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"+"}
                                           clickHandler={this.hideCertificatePreview}/>
                            </div>
                        </div>
                        <div className="rendering-rows-ctr">
                            <div>{S.getLocaleText("skillDetailedView.creation.certificatePreviewNotAvailable")}</div>
                        </div>
                    </div>
                </div>
            }
        }
        return toReturn;
    },

    renderSurveyButton: function () {
        var journeyData = this.state.journeyData;
        var surveyBtn = "", surveyEle = "";
        var isSurveyAvailable =  journeyData.evaluationId != 0;
        if (this.props.showCreateSurvey && !journeyData.isNew()) {
            if (isSurveyAvailable) {
                if (journeyData.isDraft()) {
                    surveyBtn = <AppButton buttonCls={"close-icon cta-button"}
                                           buttonIconCls={"icon-edit"}
                                           buttonLabel={S.getLocaleText("skillDetailedView.creation.editSurvey")}
                                           buttonData={1}
                                           clickHandler={this.openSurveyEditor}/>
                } else {
                    surveyBtn = <AppButton buttonCls={"close-icon cta-button"}
                                           buttonIconCls={"icon-preview"}
                                           buttonLabel={S.getLocaleText("common.preview")}
                                           buttonData={2}
                                           clickHandler={this.openSurveyEditor}/>
                }
            } else {
                surveyBtn = <AppButton buttonCls={"close-icon cta-button"}
                                       buttonIconCls={"icon-add"}
                                       buttonLabel={S.getLocaleText("skillDetailedView.creation.addSurvey")}
                                       buttonData={1}
                                       clickHandler={this.openSurveyEditor}/>
            }
            surveyEle = (<div className={"completion-setting-row survey-settings-container"}>
                <SkilltronUI.util.Checkbox checkBoxLabel={S.getLocaleText("skillDetailedView.creation.feedbacksurvey")}
                                           onCheckboxChange={this.setFeedbackPreference}
                                           disabled={!isSurveyAvailable}
                                           checked={isSurveyAvailable && !journeyData.isSurveyDisabled}
                                           ctrCls={"setting-row certificate"}/>
                {surveyBtn}
            </div>);
        }
        return surveyEle;
    },

    setFeedbackPreference: function () {
        var journeyData = this.state.journeyData;
        journeyData.isSurveyDisabled = !this.state.journeyData.isSurveyDisabled;
        this.setState({
            journeyData: journeyData
        })
    },

    openSurveyEditor: function (e, mode) {
        if (mode === 2 &&  this.state.journeyData.isUnSyncedTypeFormSurvey()) {
            this.getSurveyPreviewUrl();
        } else {
            this.setState({
                showSurveyDetail: true
            });
        }
    },

    getSurveyPreviewUrl: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.creation.fetchingFeedbackPreview")
        });
        var me = this;
        var getSurveyUrlOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getTypeformPreviewUrl/{0}".format(this.state.journeyData.surveyId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    surveyPreviewUrl: JSON.parse(data),
                    showSurveyDetail: true
                });
            }
        });
        getSurveyUrlOperation.submitRequest();
    },

    hideSurveyDetail: function () {
        this.setState({
            showSurveyDetail: false
        });
    },

    renderSurveyDetail: function () {
        var toRender = "";
        if (this.state.showSurveyDetail) {
            var isUnSyncedTypeFormSurvey = this.state.journeyData.isUnSyncedTypeFormSurvey();
            if (!isUnSyncedTypeFormSurvey) {
                return <div className={"setting-overlay"}>
                            <div className="col-xs-12 advance-setting-alert survey-preview-alert journey-survey-alert">
                                <div className={"popup-heading"}>
                                    <div className={"heading-close-btn"}>
                                        <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"+"}
                                                clickHandler={this.hideSurveyDetail}/>
                                    </div>
                                </div>
                                <SkilltronUI.view.survey.SurveyAuthoringManager
                                            contextData={this.state.journeyData}
                                            evaluationId={this.state.journeyData.evaluationId}
                                            canEdit={this.state.journeyData.canEditJourney()}
                                            onSave={this.updateEvaluationToJourney}
                                            onSurveyUpdate={this.updateEvaluationToJourney}
                                            user={this.props.user}
                                            onClose={function () {
                                                Skilltron.app.AppHelper.hideUserAlert();
                                            }}
                                            surveyType={Skilltron.model.Survey.EvaluationContextTypes.JOURNEY}
                                            isSurveyAvailableWithQuestion={this.state.isSurveyAvailableWithQuestion}/>
                            </div>
                        </div>;
            } else {
                var iframeAttributes = {};
                iframeAttributes.src = this.state.surveyPreviewUrl;
                toRender = <div className={"setting-overlay"}>
                    <div className="col-xs-11 advance-setting-alert survey-preview-alert journey-survey-alert">
                        <div className={"popup-heading"}>
                            <div className={"heading-close-btn"}>
                                <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"+"}
                                           clickHandler={this.hideSurveyDetail}/>
                            </div>
                        </div>
                        <iframe {...iframeAttributes} id="surveypreview" className="survey-prview-iframe"/>
                    </div>
                </div>;
            }
            return toRender;
        }
    },


    saveSurveyId: function (surveyId) {
        this.state.journeyData.setSurveyId(surveyId);
    },

    getJourneyOptions: function () {
        return [{
            value: Skilltron.model.Journey.JourneyType.PERSONALIZED,
            label: S.getLocaleText("skillDetailedView.journey.personalisedJourney")
        }, {
            value: Skilltron.model.Journey.JourneyType.NORMAL,
            label: S.getLocaleText("skillDetailedView.journey.standardJourney")
        }]
    },

    renderTags: function () {
        return <SkilltronUI.view.EntityContextTagView selectedPrimaryTags={this.state.primaryTagIds}
                                                      selectedSecondaryTags={this.state.secondaryTagIds}
                                                      showSecondary={false}
                                                      entityContextType={Skilltron.model.EntityContextTypes.JOURNEY}
                                                      tagHeading={S.getLocaleText("skillDetailedView.journey.tags.journeyTags")}
                                                      onTagUpdate={this.updateTags}/>
    },

    onChangePoints: function (points) {
        let {journeyData} = this.state;
        journeyData.points = points;
        journeyData.canUpdatePoints = true;
        this.setState({
            journeyData
        })
    },

    renderPointsCard: function () {
        let {journeyData} = this.state;
        let leaderBoardPoint = this.journeyCompletionPoints
        if (journeyData?.points !== null) {
            leaderBoardPoint = journeyData.points
        }
        return <div className={"journey-points-card col-xs-6"}>
            <div className={"journey-points-label option-heading"}>
                {S.getLocaleText("skillDetailedView.creation.leaderboardPoints.title")}
                <SkilltronUI.util.Tooltip
                    message={S.getLocaleText("skillDetailedView.creation.leaderboardPoints.defaultInformation").format(this.journeyCompletionPoints)}
                    position={Skilltron.model.PositionTypes.BOTTOM}>
                    <AppIcon iconCls={"icon-info"} ctrCls={"info-icon"}/>
                </SkilltronUI.util.Tooltip>
            </div>
            <div className={"journey-points-row"}>
                <div className={"journey-points-label"}>
                    {S.getLocaleText("skillDetailedView.journey.completingJourney")}
                </div>
                <SkilltronUI.util.ActionInput
                    ctrCls={"journey-points-input"}
                    allowDecimal={true}
                    value={leaderBoardPoint}
                    onChange={this.onChangePoints}
                    max={100000}
                    allowOnlyNumbers={true}/>
            </div>
        </div>
    },

    updateTags: function (tagIds, isPrimary) {
        if (isPrimary) {
            this.setState({
                primaryTagIds: tagIds
            })
        } else {
            this.setState({
                secondaryTagIds: tagIds
            })
        }
    },

    renderAssignmentSettings: function () {
        var toReturn = "";
        var displayCls = " hide", readOnlyCls = "";
        if (this.state.journeyData.toAssignModulesAsNeeded()) {
            displayCls = "";
        }

        if (!this.state.journeyData.canEditJourney()) {
            readOnlyCls = "readonly";
        }

        if (this.props.isMasterView) {
            toReturn = <div className={"assignment-settings " + readOnlyCls}>
                <div className={"assignment-heading"}>
                    {S.getLocaleText("skillDetailedView.journey.assignmentSettings")}
                </div>
                <div className={"setting-container"}>
                    <div className={"setting-row"}>
                        <div className={"batch-option col-xs-6"} onClick={Utils.emptyFn}
                             data-model={Skilltron.model.Journey.AssignmentTypes.ALL_AT_ONCE}>
                            <div
                                className={"batch-selection-radio {0}".format(this.state.journeyData.toAssignModulesAtOnce() ? "" : "disabled")}>
                            <span
                                className={"batch-selection-inner {0}".format(this.state.journeyData.toAssignModulesAtOnce() ? "checked-state" : "")}/>
                            </div>
                            <div className="invite-preference-description">
                                <div className="heading-with-tooltip">
                                    <div className={"option-heading"}>
                                        {S.getLocaleText("skillDetailedView.journey.settings.assignallheading")}
                                    </div>
                                    <SkilltronUI.util.Tooltip
                                        message={S.getLocaleText("skillDetailedView.journey.settings.assignAllDisableInfo")}
                                        position={"right"}
                                        ctrCls={"default-cursor"}>
                                        <AppIcon iconCls={"icon-info"} ctrCls={"info-icon"}/>
                                    </SkilltronUI.util.Tooltip>
                                </div>
                                <div className={"option-desc"}>
                                    {S.getLocaleText("skillDetailedView.journey.settings.assignall")}
                                </div>
                            </div>
                        </div>
                        <div className={"batch-option col-xs-6"} onClick={this.setAssignmentType}
                             data-model={Skilltron.model.Journey.AssignmentTypes.AS_I_LEARN}>
                            <div className={"batch-selection-radio"}>
                            <span
                                className={"batch-selection-inner {0}".format(this.state.journeyData.toAssignModulesAsNeeded() ? "checked-state" : "")}/>
                            </div>
                            <div className="invite-preference-description">
                                <div className={"option-heading"}>
                                    {S.getLocaleText("skillDetailedView.journey.settings.astheylearnheading")}
                                </div>
                                <div className={"option-desc"}>
                                    {S.getLocaleText("skillDetailedView.journey.settings.astheylearn")}
                                </div>
                            </div>
                        </div>
                    </div>
                    <div className={"setting-row rigid-setting-row " + displayCls}>
                        <div className={"batch-option col-xs-6"} onClick={this.setAssignmentFlow}
                             data-model={Skilltron.model.Journey.AssignmentFlows.FLEXIBLE}>
                            <div className={"batch-selection-radio"}>
                            <span
                                className={"batch-selection-inner {0}".format(this.state.journeyData.isFlexibleJourney() ? "checked-state" : "")}/>
                            </div>
                            <div className="invite-preference-description">
                                <div className={"option-heading"}>
                                    {S.getLocaleText("skillDetailedView.journey.settings.flexiheading")}
                                </div>
                                <div className={"option-desc"}>
                                    {S.getLocaleText("skillDetailedView.journey.settings.flexibile")}
                                </div>
                            </div>
                        </div>
                        <div className={"batch-option col-xs-6"} onClick={this.setAssignmentFlow}
                             data-model={Skilltron.model.Journey.AssignmentFlows.RIGID}>
                            <div className={"batch-selection-radio"}>
                            <span
                                className={"batch-selection-inner {0}".format(this.state.journeyData.isRigidJourney() ? "checked-state" : "")}/>
                            </div>
                            <div className="invite-preference-description">
                                <div className={"option-heading"}>
                                    {S.getLocaleText("skillDetailedView.journey.settings.rigidheading")}
                                </div>
                                <div className={"option-desc"}>
                                    {S.getLocaleText("skillDetailedView.journey.settings.rigid")}
                                </div>
                            </div>
                        </div>
                        {this.props.user.isDripJourneyEnabled() ?
                            <div className={"batch-option drip-option col-xs-6"} onClick={this.setAssignmentFlow}
                                 data-model={Skilltron.model.Journey.AssignmentFlows.DRIP}>
                                <div className={"batch-selection-radio"}>
                            <span
                                className={"batch-selection-inner {0}".format(this.state.journeyData.isDripJourney() ? "checked-state" : "")}/>
                                </div>
                                <div className="invite-preference-description">
                                    <div className={"option-heading"}>
                                        {S.getLocaleText("skillDetailedView.journey.settings.dripHeading")}
                                    </div>
                                    <div className={"option-desc"}>
                                        {S.getLocaleText("skillDetailedView.journey.settings.drip")}
                                    </div>
                                </div>
                            </div> : ""}
                    </div>
                </div>
            </div>
        }
        return toReturn;
    },

    setAssignmentType: function (e) {
        // Disable the selection if audience is added
        if (!this.state.journeyData.canEditJourney() || this.state.journeyData.usersCount > 0 || this.state.journeyData.isPublished) {
            return;
        }
        var selectedType = parseInt(e.currentTarget.getAttribute("data-model"));
        var journey = this.state.journeyData;
        var assignmentFlow = journey.assignmentFlow;
        if (selectedType === Skilltron.model.Journey.AssignmentTypes.ALL_AT_ONCE && (assignmentFlow === Skilltron.model.Journey.AssignmentFlows.RIGID || assignmentFlow === Skilltron.model.Journey.AssignmentFlows.DRIP)) {
            assignmentFlow = Skilltron.model.Journey.AssignmentFlows.FLEXIBLE;
        }
        journey.assignmentType = selectedType;
        journey.assignmentFlow = assignmentFlow;
        this.setState({
            journeyData: journey
        });
    },

    setJourneyType: function (journeyType) {
        var journey = this.state.journeyData
        journey.journeyType = journeyType;
        journey.durationDays = 1;
        this.setState({
            journeyData: journey,
            viewState: journey.journeyType !== Skilltron.model.Journey.JourneyType.PERSONALIZED
                ? Skilltron.model.Journey.Tabs.STANDARD_CONFIG
                : Skilltron.model.Journey.Tabs.ADAPTIVE_CREATE,
            isCreationSplashView: false
        })
    },

    setAssignmentFlow: function (e) {
        // Disable the selection if audience is added
        if (this.state.journeyData.usersCount > 0 || this.state.journeyData.isPublished) {
            return;
        }
        var selectedType = parseInt(e.currentTarget.getAttribute("data-model"));
        var journey = this.state.journeyData;
        journey.assignmentFlow = selectedType;
        if (selectedType === Skilltron.model.Journey.AssignmentFlows.DRIP) {
            journey.isSelfEnrollmentAllowed = false;
            journey.targetAudienceFor = 0;
        }
        this.setState({
            journeyData: journey
        });
    },

    setJourneyName: function (value) {
        this.state.journeyData.setName(value);
        this.setState({journeyData: this.state.journeyData});
    },

    setJourneyDurationDays: function (value) {
        this.state.journeyData.setDurationDays(value);
        this.setState({journeyData: this.state.journeyData});
    },

    setJourneyDescription: function (value) {
        this.state.journeyData.setDescription(value);
        this.setState({journeyData: this.state.journeyData});
    },

    goBackToLandingScreen: function () {
        if (this.state.journeyData.journeyId === 0 && this.state.journeyData.isAdaptiveJourney()) {
            this.setState({
                isCreationSplashView: true
            })
        } else {
            if (this.props.isMasterView) {
                this.props.onCancel();
            } else {
                Skilltron.app.AppHelper.navigateToUrl("/l/landingpage");
            }
        }
    },

    createNewJourney: function () {
        var me = this;
        var journeyMeta = "";
        if (this.props.isMasterView) {
            journeyMeta = JSON.stringify(this.state.journeyData.getJourneyMetaData());
        }
        console.log(this.state.journeyData)
        var toSave = {
            journeyId: this.state.journeyData.journeyId,
            journeyName: this.state.journeyData.name.trim(),
            journeyDescription: this.state.journeyData.description,
            journeyDays: this.state.journeyData.durationDays,
            journeyType: this.state.journeyData.journeyType,
            isSelfEnrollmentAllowed: this.state.journeyData.isSelfEnrollmentAllowed,
            journeyMetaData: journeyMeta,
            createJourney: false,
            points: this.state.journeyData?.points || this.journeyCompletionPoints,
            canUpdatePoints: this.state.journeyData.canUpdatePoints
        };

        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.journey.savingJourneyLabel").format(toSave.journeyName)
        });

        var saveJourneyDefinitionOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/createJourney"),
            parameterString: JSON.stringify(toSave),
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                if (me.state.journeyData.journeyId === 0) {
                    Skilltron.app.AppHelper.replaceUrl(`/t/trainerprogramsview/journeys/${responseText}`, true);
                }
                me.state.journeyData.setJourneyId(parseInt(responseText));
                if (!me.state.journeyData.createdBy) {
                    me.state.journeyData.setCreatedBy(me.props.user.userId);
                }
                me.props.onJourneyCreation(me.state.journeyData);
                if (me.state.journeyData.isAdaptiveJourney()) {
                    me.onTabSelection(null, Skilltron.model.Journey.Tabs.ADAPTIVE_CONFIG);
                }
                if (me.state.journeyName != me.state.journeyData.name) {
                    me.setState({
                        journeyName: me.state.journeyData.name
                    })
                }
                me.saveJourneyTags();
                if (me.state.journeyData.targetAudienceFor !== Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY) {

                    var discoverabilityObject = me.state.userDefinedFields[0];
                    discoverabilityObject.listItemIds = [];
                    discoverabilityObject.fieldValues = [];
                    var selectedUdfData = [discoverabilityObject];
                    me.setState({
                        selectedDiscoverabilityData: selectedUdfData,
                        updatedTargetedUdf: []
                    }, function () {
                        me.updatedTargetedUdf();
                    })
                } else {
                    me.updatedTargetedUdf();
                }
                //me.onTabSelection(null, 2);
            }
        });
        saveJourneyDefinitionOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                if (response.errorCode === "TYPE_CHANGE_NOT_ALLOWED") {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: me.props.user.getOjtConfig()?.isEnabled
                                        ? S.getLocaleText("skillDetailedView.journey.typeNotAllowedOJT")
                                        : S.getLocaleText("skillDetailedView.journey.evaluationInJourneyNotAllowed")
                    });
                    me.getJourneyDetails();
                }
            }
        });
    },

    saveJourneyTags: function () {
        var me = this;
        if (this.state.isTagsIntiallyAvailable && this.state.secondaryTagIds.length === 0 && this.state.primaryTagIds.length === 0) {
            var removeExistingTags = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("/api/tags-mapping/{0}/{1}".format(Skilltron.model.EntityContextTypes.JOURNEY, me.state.journeyData.journeyId)),
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callType: Heuristix.AjaxCaller.MethodTypes.DELETE,
                callback: function (response) {
                    me.setState({
                        isTagsIntiallyAvailable: false
                    })
                }
            });
            removeExistingTags.submitRequest();

        } else if (this.state.secondaryTagIds.length !== 0 || this.state.primaryTagIds.length !== 0) {
            var primaryTags = this.state.primaryTagIds.map(function (tag) {
                return {
                    tagId: tag,
                    contextId: this.state.journeyData.journeyId,
                    contextType: 2,
                    isPrimary: true
                }
            }, this);
            var secondaryTags = this.state.secondaryTagIds.map(function (tag) {
                return {
                    tagId: tag,
                    contextId: this.state.journeyData.journeyId,
                    contextType: Skilltron.model.EntityContextTypes.JOURNEY,
                    isPrimary: false
                }
            }, this);
            var tags = primaryTags.concat(secondaryTags);
            var saveNewTagOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/tags-mapping"),
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify(tags),
                callback: function (response) {
                    me.setState({
                        isTagsIntiallyAvailable: true
                    })
                }
            });
            saveNewTagOperation.submitRequest();
        }
    },


    getAvailableCertificates: function () {
        var me = this,
            getSavedDesigns = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/getCertificationDesigns"),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                suppressEvents: true,
                callback: function (data) {
                    var response = JSON.parse(data);
                    response.forEach(function (data) {
                        data.designConfiguration = JSON.parse(data.designConfiguration);
                    });
                    var certificatePreference = me.props.user.getModuleCertificateConfiguration();
                    var defaultCertificatePreference = certificatePreference.find(function (certificate) {
                        return certificate.moduleType === Skilltron.model.skill.SkillModule.CertificateContextTypes.JOURNEY;
                    });
                    if (defaultCertificatePreference && defaultCertificatePreference.preferredCertificateDesignIds.length > 0) {
                        if (me.state.journeyData.selectedCertificateDesign === 0) {
                            me.state.journeyData.setSelectedCertificate(defaultCertificatePreference.preferredCertificateDesignIds[0]);
                        }
                    }
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        availableCertificates: response
                    });
                }
            });
        getSavedDesigns.submitRequest();
    },

    getUserCohortEntityMapping: function () {
        var me = this, listUdfs = this.state.userDefinedFields;
        var getUserCohortEntityMapping = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getLearningArchitectureMicroServiceAPIUrl("v1/usercohort-entity-mappings?entityType=2&entityId={0}".format(this.state.journeyData.journeyId)),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var response = JSON.parse(data);
                var selectedUdfData = [];
                var userCohort = [];
                if (response.length != 0) {
                    userCohort = response[0].userCohort.map(function (udf) {
                        return {
                            fieldId: udf.fieldId,
                            listItemId: udf.listItemId
                        };

                    });
                }
                var groupedUdfValues = userCohort.groupBy(function (udfValue) {
                    return udfValue.fieldId;
                });
                groupedUdfValues.forEach(function (group) {
                    var udfValue = listUdfs.find(function (udf) {
                        return parseInt(group.key) === udf.fieldId;
                    });

                    if (typeof udfValue.listItemIds === "undefined") {
                        udfValue.listItemIds = [];
                    }
                    if (typeof udfValue.fieldValues === "undefined") {
                        udfValue.fieldValues = [];
                    }

                    group.values.forEach(function (value) {
                        if (!udfValue.listItemIds.contains(value.listItemId)) {
                            udfValue.listItemIds.push(value.listItemId);
                        }
                        if (!udfValue.fieldValues.contains(value.listItemId)) {
                            udfValue.fieldValues.push(value.listItemId);
                        }
                    });
                    selectedUdfData.push(udfValue);
                })
                if (selectedUdfData.length === 0) {
                    var discoverabilityObject = listUdfs[0];
                    discoverabilityObject.listItemIds = [];
                    discoverabilityObject.fieldValues = [];
                    selectedUdfData = [discoverabilityObject];
                }
                me.setState({
                    existingTargetedUdf: userCohort,
                    updatedTargetedUdf: userCohort,
                    selectedDiscoverabilityData: selectedUdfData
                })
            }
        })
        getUserCohortEntityMapping.submitRequest();

    },

    updatedTargetedUdf: function () {
        var existingTargetedUdf = this.state.existingTargetedUdf;
        var updatedTargetedUdf = this.state.updatedTargetedUdf;
        var me = this;
        if (existingTargetedUdf.length === 0 && updatedTargetedUdf.length > 0) { // create new record
            var userCohorObject = {
                entityId: this.state.journeyData.journeyId,
                entityType: 2,
                userCohort: this.state.updatedTargetedUdf
            }
            var createUserCohortEntityMapping = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getLearningArchitectureMicroServiceAPIUrl("v1/usercohort-entity-mappings"),
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify(userCohorObject),
                callback: function (data) {
                    me.setState({
                        existingTargetedUdf: updatedTargetedUdf
                    })
                }
            })

            createUserCohortEntityMapping.submitRequest();
        } else if (existingTargetedUdf.length > 0 && updatedTargetedUdf.length === 0) { // delete all records
            var deleteUserCohortEntityMapping = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getLearningArchitectureMicroServiceAPIUrl("v1/usercohort-entity-mappings?entityType=2&entityId={0}".format(this.state.journeyData.journeyId)),
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callType: Heuristix.AjaxCaller.MethodTypes.DELETE,
                callback: function (data) {
                    me.setState({
                        existingTargetedUdf: []
                    })
                }
            })

            deleteUserCohortEntityMapping.submitRequest();
        } else if (existingTargetedUdf.length > 0 && updatedTargetedUdf.length > 0) { // update existing records
            var userCohorObject = {
                userCohort: this.state.updatedTargetedUdf
            }
            var updateUserCohortEntityMapping = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getLearningArchitectureMicroServiceAPIUrl("v1/usercohort-entity-mappings?entityType=2&entityId={0}".format(this.state.journeyData.journeyId)),
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callType: Heuristix.AjaxCaller.MethodTypes.PUT,
                parameterString: JSON.stringify(userCohorObject),
                callback: function (data) {
                    me.setState({
                        existingTargetedUdf: updatedTargetedUdf
                    })
                }
            })

            updateUserCohortEntityMapping.submitRequest();
        }
    },


    renderTopNavigator: function () {
        var tabs = [];
        if (this.state.journeyData.isAdaptiveJourney()) {
            tabs = this.getTabsForAdaptiveJourney();
        } else {
            tabs = this.getTabsForNormalJourney();
        }

        return (
            <TabbedComponent tabs={tabs} onTabSelection={this.onTabSelection} ctrCls="top-tabbar new-tabs-container"/>
        );
    },

    canEditJourney: function () {
        return this.state.journeyData.createdBy === this.props.user.userId || this.props.user.canEditOtherStandardJourneys()
    },

    canManageLearners: function () {
        return this.state.journeyData.createdBy === this.props.user.userId || this.props.user.canManageLearnersInOtherStandardJourneys()
    },

    canViewAnalytics: function () {
        return this.state.journeyData.createdBy === this.props.user.userId || this.props.user.canViewAnalyticsOfOtherStandardJourneys()
    },

    getTabsForNormalJourney: function () {
        var tabs = [
            {
                ctrCls: "step-text",
                iconCls: "",
                name: S.getLocaleText("skillDetailedView.journey.configureLabel"),
                active: (this.state.viewState === Skilltron.model.Journey.Tabs.STANDARD_CONFIG),
                disabled: (this.state.journeyData.journeyId !== 0 && (this.state.isAssignInProgess || !this.canEditJourney())),
                data: Skilltron.model.Journey.Tabs.STANDARD_CONFIG
            },
            {
                ctrCls: "step-text",
                iconCls: "",
                name: S.getLocaleText("skillDetailedView.journey.sequenceLabel"),
                disabled: (this.state.journeyData.isNew() || this.state.isAssignInProgess || !this.canEditJourney()),
                active: (this.state.viewState === Skilltron.model.Journey.Tabs.STANDARD_SEQUENCE),
                data: Skilltron.model.Journey.Tabs.STANDARD_SEQUENCE
            },
            {
                ctrCls: "step-text",
                iconCls: "",
                name: S.getLocaleText("skillDetailedView.journey.audienceLabel"),
                disabled: (this.state.journeyData.isNew() || this.state.journeyData.isDraft() || !this.canManageLearners()),
                active: (this.state.viewState === Skilltron.model.Journey.Tabs.STANDARD_AUDIENCE),
                data: Skilltron.model.Journey.Tabs.STANDARD_AUDIENCE
            },
            {
                ctrCls: "step-text",
                iconCls: "",
                name: S.getLocaleText("common.analytics"),
                disabled: (this.state.journeyData.isNew() || this.state.journeyData.isDraft() || !this.canViewAnalytics()),
                active: (this.state.viewState === Skilltron.model.Journey.Tabs.STANDARD_ANALYTICS),
                data: Skilltron.model.Journey.Tabs.STANDARD_ANALYTICS
            }
        ];

        var journeyData = this.state.journeyData;
        var isSurveyAvailable = (journeyData.evaluationId != 0 &&  !journeyData.isSurveyDisabled);

        if (isSurveyAvailable && !this.state.journeyData.isDraft()) {
            tabs.push({
                ctrCls: "step-text",
                iconCls: "",
                name: S.getLocaleText("skillDetailedView.creation.surveyAnalytics"),
                active: (this.state.viewState === Skilltron.model.Journey.Tabs.STANDARD_SURVEY_ANALYTICS),
                disabled: !this.canViewAnalytics(),
                data: Skilltron.model.Journey.Tabs.STANDARD_SURVEY_ANALYTICS
            });
        }

        if (this.props.user.isJourneyScoreCardEnabled()) {
            tabs.push({
                ctrCls: "step-text",
                iconCls: "",
                name: S.getLocaleText("skillDetailedView.creation.scoreCard"),
                disabled: (this.state.journeyData.isNew() || this.state.isAssignInProgess || !this.canEditJourney() || this.state.journeyData.elementsCount === 0),
                active: (this.state.viewState === Skilltron.model.Journey.Tabs.STANDARD_SCORECARD),
                data: Skilltron.model.Journey.Tabs.STANDARD_SCORECARD
            })
        }

        return tabs;
    },

    getTabsForAdaptiveJourney: function () {
        return [
            {
                ctrCls: "",
                iconCls: "",
                name: S.getLocaleText("skillDetailedView.journey.create"),
                active: (this.state.viewState === Skilltron.model.Journey.Tabs.ADAPTIVE_CREATE),
                disabled: this.state.isAssignInProgess || this.state.journeyData.isReadOnly,
                data: Skilltron.model.Journey.Tabs.ADAPTIVE_CREATE
            },
            {
                ctrCls: "",
                iconCls: "",
                name: S.getLocaleText("skillDetailedView.journey.configureLabel"),
                active: (this.state.viewState === Skilltron.model.Journey.Tabs.ADAPTIVE_CONFIG),
                disabled: (this.state.journeyData.isNew() || this.state.isAssignInProgess || this.state.journeyData.isReadOnly),
                data: Skilltron.model.Journey.Tabs.ADAPTIVE_CONFIG
            },
            {
                ctrCls: "",
                iconCls: "",
                name: S.getLocaleText("skillDetailedView.journey.planText"),
                disabled: (this.state.journeyData.isNew() || this.state.isAssignInProgess || this.state.journeyData.isReadOnly || !this.state.journeyData.defaultSkillMappingId),
                active: (this.state.viewState === Skilltron.model.Journey.Tabs.ADAPTIVE_PLAN),
                data: Skilltron.model.Journey.Tabs.ADAPTIVE_PLAN
            },
            {
                ctrCls: "step-text",
                iconCls: "",
                name: S.getLocaleText("skillDetailedView.journey.personalizedJourneyAnalytics"),
                disabled: (this.state.journeyData.isNew() || this.state.isAssignInProgess || this.state.journeyData.isReadOnly || !this.state.journeyData.defaultSkillMappingId || !this.state.journeyData.isPublished),
                active: (this.state.viewState === Skilltron.model.Journey.Tabs.ADAPTIVE_ANALYTICS),
                data: Skilltron.model.Journey.Tabs.ADAPTIVE_ANALYTICS
            }
        ];
    },


    onTabSelection: function (tabIndex, viewState, isUserConfirmedToProceed = false) {
        if (this.refs.journeyScoreCard && this.state.viewState === Skilltron.model.Journey.Tabs.STANDARD_SCORECARD && !isUserConfirmedToProceed && this.refs.journeyScoreCard?.isJourneyScoreCardNotSaved()) {
            this.showScoreCardChangesConfirmation(this.onTabSelection.bind(null, tabIndex, viewState, true))
        } else {
            this.setState({viewState: viewState});
        }
    },

    updateProcessStatusToStart: function () {
        var progressedData = {
            totalProcessCount: this.refs.journeyAudiences.getusersForImportCount(),
            processCompleted: 0
        }
        this.setState({
            isAssignInProgess: true,
            importProgressedData: progressedData
        })
    },

    updateProcessStatusToEnd: function () {
        this.setState({
            isAssignInProgess: false,
            importProgressedData: {
                totalProcessCount: 0,
                processCompleted: 0
            }
        })
    },

    checkIfCreationSplashView: function () {
        if (this.props.user.isAdaptiveJourneyEnabled()) {
            return this.props.journeyId === 0
        } else {
            return false;
        }
    },

    updateEvaluationToJourney(evaluationData){
        const {journeyData} =  this.state;
        journeyData.setEvaluationId(evaluationData?.data?.moduleSurveyData?.evaluationId);
        journeyData.setEvaluationRunId(evaluationData?.data?.moduleSurveyData?.evaluationRunId);
        this.updateJourneyDataState(journeyData);
    },

    updateJourneyDataState: function(newJourneyData,callBack =  Utils.emptyFn){
         this.setState({
            journeyData: newJourneyData
         }, function () {
            callBack();
        })
    },

    getEvaluationQuestion: function(evaluationId){
        let me = this;
        let getEvaluationQuestion = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/getEvaluationQuestionsForEvaluationId?evaluationId={0}".format(evaluationId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{name: "Access-Token",value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callback: function (responseData) {
                var evaluationQuestion = JSON.parse(responseData);
                me.setState({
                    isSurveyAvailableWithQuestion: evaluationQuestion.length > 0
                })
            }
        });
        getEvaluationQuestion.submitRequest();
    },

    getEvauationId: function () {
        var me=this;
        const { journeyData }= this.state 
        var entityId = journeyData.journeyId
        var entityType = Skilltron.model.Survey.EvaluationContextTypes.JOURNEY;
        var evalutation =  new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/getEvaluationIdOfEntity?entityId={0}&evaluationType={1}").format( entityId,entityType ),
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var evaluationDetail = JSON.parse(data);
                    if (evaluationDetail){
                        journeyData.setEvaluationId(evaluationDetail?.evaluationId);
                        journeyData.setEvaluationRunId(evaluationDetail?.evaluationRunId);
                        me.updateJourneyDataState(journeyData);
                    }
                    if(evaluationDetail?.evaluationId){
                        me.getEvaluationQuestion(evaluationDetail.evaluationId);
                    }
                    
                }
            })
            evalutation.submitRequest();
    },
});
