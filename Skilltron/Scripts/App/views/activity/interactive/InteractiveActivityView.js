Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.interactive")

SkilltronUI.view.interactive.InteractiveActivityView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        isNew: React.PropTypes.bool,
        interactiveActivityId: React.PropTypes.number.isRequired,
        user: React.PropTypes.object.isRequired,
        isLearner: React.PropTypes.bool.isRequired,
        onDone: React.PropTypes.func,
        activity: React.PropTypes.object,
        forceActivityTracking: React.PropTypes.bool,
        isPersonalized: React.PropTypes.bool,
        defaultToAnalyticsMode: React.PropTypes.bool,
        saveAnalytics: React.PropTypes.func,
        isHostedModule: React.PropTypes.bool,
        moduleId: React.PropTypes.number,
        isGoOneModule: React.PropTypes.bool,
        isEditable: React.PropTypes.bool,
        activities: React.PropTypes.array,
        isReopened: React.PropTypes.bool,
        moduleType: React.PropTypes.number,
        batchNames: React.PropTypes.array,
        showMandatoryActivityPopup: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onDone: Utils.emptyFn,
            isHostedModule: false,
            forceActivityTracking: true,
            isPersonalized: false,
            defaultToAnalyticsMode: false,
            saveAnalytics: Utils.emptyFn,
            isGoOneModule: false,
            isEditable: false,
            activities: [],
            isReopened: false,
            moduleType: null,
            showMandatoryActivityPopup: Utils.emptyFn
        };
    },

    getInitialState: function () {
        const isConversionInProgress = this.isConversionInProgress();
        const defaultViewState = isConversionInProgress ? 2 : 1;
        return {
            exists: true,
            viewState: this.props.isNew ? defaultViewState : null,// 1 - File Selection view, 2 - File Processing Progress, 3 - Interactive Viewing
            fileObject: null,
            interactiveActivity: null,
            totalUserCount: 0,
            reUpload: false,
            isUploadCompleted: false,
            isReuploadFlow: false
        };
    },

    componentWillUnmount: function () {
        this._isMounted = false;
        Skilltron.app.AppHelper.unbind("corporateflow:activityCreationClosed", this.onDone);
        Skilltron.app.AppHelper.fire("corporateflow:onAssetDetailsUpdate", null);
    },

    componentDidMount: function () {
        this._isMounted = true;
        // Event to handle close button in Creation
        Skilltron.app.AppHelper.bind("corporateflow:activityCreationClosed", this.onDone);
        if (this.props.isNew) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
            });
            return;
        }

        this.initializeActivity();
    },

    initializeActivity: function () {
        var me = this;
        let callback = (data) => {
            if (me._isMounted) {
                var interactiveDetails = JSON.parse(data), fileProcessResponse, interactiveActivityDetails;
                if (interactiveDetails.convertedPagesInfo && interactiveDetails.convertedPagesInfo.length > 0) {
                    interactiveActivityDetails = new Skilltron.model.interactive.InteractiveActivity(interactiveDetails);
                    interactiveActivityDetails.isEmbedded = true;
                    if (interactiveDetails.analyticsId) {
                        Skilltron.app.AppHelper.fire("corporateflow:activityDetailFetched", true);
                        Skilltron.app.AppHelper.fire("appflow:analyticsIdReceived", interactiveDetails.analyticsId);
                    }
                } else if (interactiveDetails.activityMetaInformation) {
                    var fileProcessInfo = JSON.parse(interactiveDetails.activityMetaInformation);
                    fileProcessResponse = new Skilltron.model.document.FileProcessResponse(fileProcessInfo);

                    if (fileProcessResponse.isConversionProcessCompleted()) {
                        interactiveActivityDetails = new Skilltron.model.interactive.InteractiveActivity({
                            activityId: fileProcessInfo.contextId,
                            convertedPagesInfo: fileProcessInfo.convertedPagesInfo,
                            isEmbedded: false,
                            isPersonalized: me.props.isPersonalized
                        });
                        /**
                         * isPersonalized property is set here, soon after file is processed , file is set properly on InteractiveActivity model class
                         */
                        fileProcessResponse = null;
                    }
                }

                if (fileProcessResponse) { // File processing is still going on
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                        viewState: 2,
                        fileProcessResponse: fileProcessResponse
                    });
                } else if (interactiveActivityDetails) {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        viewState: 3,
                        interactiveActivity: interactiveActivityDetails
                    });
                    const fileSize = Skilltron.app.AppHelper.getFileSizeFromURL(interactiveDetails.originalUrl);
                    const metaData = {
                        fileName: Skilltron.app.AppHelper.getFileNameFromURL(interactiveDetails.originalUrl),
                        size: Skilltron.app.AppHelper.getSizeDisplayString(fileSize)
                    }
                    Skilltron.app.AppHelper.fire("corporateflow:onAssetDetailsUpdate", metaData);
                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                        viewState: 1
                    });
                }
            }
        }
        this.retriveInteractiveActivity(this.props.interactiveActivityId, callback)

        me.getActivityCompletionDetails();
    },

    isConversionInProgress: function () {
        const {conversionStatus} = this.props.activity;
        const {QUEUED, IN_PROGRESS} = Skilltron.model.document.FileProcessResponse.ConversionStatus
        return conversionStatus === QUEUED || conversionStatus === IN_PROGRESS;
    },

    retriveInteractiveActivity(interactiveActivityId, callbackFun = Utils.emptyFn) {
        var getInteractiveActivityDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getDocumentActivityDetails/{0}/{1}/{2}?moduleId={3}&isHostedModule={4}"
                .format(interactiveActivityId, this.props.forceActivityTracking, this.props.isLearner, this.props.moduleId, this.props.isHostedModule)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: callbackFun
        });
        getInteractiveActivityDetails.submitRequest();
    },

    getActivityCompletionDetails: function () {
        var me = this;
        var getActivityCompletionDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/activity/getScormDetailsForActivity?activityId=${this.props.interactiveActivityId}&moduleId=${this.props.moduleId}&isHostedModule=${this.props.isHostedModule}`),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                data = JSON.parse(data);
                me.setState({
                    totalUserCount: data.scormUserCount,
                    isOldScorm: data.isOldScorm
                });
            }
        });
        getActivityCompletionDetails.submitRequest();
    },

    showFetchingMessage: function () {
        var msg = (this.state.viewState === 2) ? S.getLocaleText("interactiveActivityView.embedInProgress") : S.getLocaleText("interactiveActivityView.fetchInProgress");
        return this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar", msg, true);
    },

    getMaxFileSizeByExtension() {
        const { SupportedInteractiveFileExtensions } = Skilltron.model.FileProcessing;
        const pptExtensions = ["ppt", "pptx"];
        const SCORM_MAX_FILE_SIZE = 500; //500 MB for SCORM
        const INTERACTIVE_PPT_MAX_FILE_SIZE = 150 ; // 150 MB for PPT
        const maxFileSizeByExtension = SupportedInteractiveFileExtensions.reduce((acc, cur) => {
            acc[cur] = pptExtensions.includes(cur) ? INTERACTIVE_PPT_MAX_FILE_SIZE : SCORM_MAX_FILE_SIZE; 
            return acc;
        }, {});

        return maxFileSizeByExtension;
    },

    showEmptyData: function () {
        var emptyContent,
            ctrCls = "col-xs-12 " + (this.props.ctrCls || "v-span-viewport-below-top-bar");
        if (!this.state.exists) {
            emptyContent = this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar",
                S.getLocaleText("interactiveActivityView.invalidInteractive"));
        } else if (this.state.viewState === 1) {
            emptyContent =
                <SkilltronUI.view.document.DocumentSelectionSplashView ctrCls={ctrCls}
                                                                       user={this.props.user}
                                                                       onClosePanel={this.props.onCancel}
                                                                       isCloseBtnNeeded={true}
                                                                       onReadyForUpload={this.processSelectedFile}
                                                                       fileCategory={3}
                                                                       activity={(this.props.isNew || this.state.interactiveActivity == null) ? this.props.activity : this.state.interactiveActivity}
                                                                       activities={this.props.activities}
                                                                       retriveActivity={this.retriveInteractiveActivity}
                                                                       reUpload={this.state.reUpload}
                                                                       maxFileSizeInMBByExtension={this.getMaxFileSizeByExtension()}/>;
        } else if (this.state.viewState === 2) {
            const isConversionInProgress = this.isConversionInProgress();
            emptyContent =
                <SkilltronUI.view.document.FileUploadProcessor ctrCls={ctrCls}
                                                               fileContextId={this.props.interactiveActivityId}
                                                               fileContextType={Skilltron.model.FileProcessing.FileContextTypes.ACTIVITY}
                                                               fileObject={this.state.fileObject}
                                                               viewState={this.state.fileProcessResponse ? 2 : 0}
                                                               fileProcessResponse={this.state.fileProcessResponse}
                                                               autoTriggerProcessCompleteHandler={true}
                                                               onProcessAborted={this.goBackToFileSelection}
                                                               onProcessComplete={this.viewInteractiveActivity}
                                                               activityType={Skilltron.model.Activity.ActivityTypes.INTERACTIVE}
                                                               interactivePPTConversionStatus={this.props.activity.conversionStatus}
                                                               onInteractivePPTConversionComplete={this.initializeActivity}
                                                               isConversionInProgress={isConversionInProgress}
                                                               isInteractiveFile={true}
                                                               reUpload={this.state.reUpload && this.props.activity.isConsumed}
                                                               onGoBack={this.onGoBack}
                                                               onReUploadFailed={this.proceedToReUpload}
                                                               user={this.props.user}
                                                               isReUploadFlow={this.state.isReuploadFlow}
                                                               onConversationComplete={this.onConversationComplete}
                                                               />;
        }

        return emptyContent;
    },

    showData: function () {
        var ctrCls = "col-xs-12 " + (this.props.ctrCls || "v-span-viewport-below-top-bar");
        var canEdit = !this.props.isLearner && (!this.state.interactiveActivity.isPublished || this.props.isEditable)
            && this.props.user.canEditActivity(this.state.interactiveActivity, this.props?.moduleType);
        var canEditSettings = !this.props.isLearner && this.props.user.canEditActivitySettings(this.props?.moduleType);
        return <SkilltronUI.view.interactive.InteractiveViewer
            ctrCls={ctrCls}
            isGoOneModule={this.props.isGoOneModule}
            batchNames={this.props.batchNames}
            interactiveActivity={this.state.interactiveActivity}
            user={this.props.user}
            isOldScorm={this.state.isOldScorm}
            moduleType={this.props.moduleType}
            totalUserCount={this.state.totalUserCount}
            activity={this.props.activity}
            canEditSettings={canEditSettings}
            onReUpload={this.proceedToReUpload}
            onStartPointSelection={this.embedPageUnderInteractiveActivity}
            defaultToAnalyticsMode={this.props.defaultToAnalyticsMode}
            onDone={this.onDone}
            isLearner={this.props.isLearner}
            saveAnalytics={this.props.saveAnalytics}
            canEdit={canEdit}
            isReopened={this.props.isReopened}
            reUpload={this.state.reUpload}
            isUploadCompleted={this.state.isUploadCompleted}
            showMandatoryActivityPopup={this.props.showMandatoryActivityPopup}
        />;
    },

    processSelectedFile: function (fileObject) {
        this.setState({
            viewState: 2,
            fileObject: fileObject
        });
    },

    goBackToFileSelection: function () {
        this.setState({
            viewState: 1,
            fileObject: null
        });
    },

    onGoBack: function () {
        Skilltron.app.AppHelper.fire("corporateflow:refreshModuleActivities");
        this.props.onCancel();
    },

    proceedToReUpload: function () {
        this.setState({
            viewState: 1,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
            reUpload: this.props.isReopened && this.props.activity.isConsumed,
            isUploadCompleted: false,
            isReuploadFlow: true,
            ...(this.props.isReopened ? {} : {
                interactiveActivity: null
            })
        });
    },

    onConversationComplete:  function (){
        if (this.state.isReUploadFlow) {
            this.setState({
                isReuploadFlow: false
            })
        }
    },

    viewInteractiveActivity: function (completionMode, processedFileConfig) {
        var interactiveActivityDetails = new Skilltron.model.interactive.InteractiveActivity({
            activityId: processedFileConfig.contextId,
            convertedPagesInfo: processedFileConfig.convertedPagesInfo,
            isEmbedded: false,
            isPersonalized: this.props.isPersonalized,
            extension: processedFileConfig.extension
        });
        /**
         * isPersonalized property is set here, soon after file is processed , file is set properly on InteractiveActivity model class
         */

        // If there is only one playable file (ie html file) in the interactiveActivity, then
        // go ahead and set that as the embedded page (as the starting point) under this interactiveActivity
        if (interactiveActivityDetails.convertedPagesInfo.length === 1) {
            var me = this;

            // Set a local loading-mask for ajax call
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
                viewState: 2 // Using File Processing state to indicate ajax operation for embedding
            }, function () {
                // Make ajax call for Embedding the single page as the starting point for this Interactive
                var embedPageForInteractive = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/embedPagesUnderDocumentActivity"),
                    parameterString: JSON.stringify(interactiveActivityDetails),
                    isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                    userName: this.props.user.userName,
                    callback: function (data) {
                        var newInteractiveDetails = JSON.parse(data);
                        newInteractiveDetails.isPersonalized = me.props.isPersonalized;
                        /**
                         * isPersonalized property is set here, soon after file is processed , file is set properly on InteractiveActivity model class
                         */
                        updatedInteractiveActivityDetails = new Skilltron.model.interactive.InteractiveActivity(newInteractiveDetails);
                        updatedInteractiveActivityDetails.isEmbedded = true;
                        me.setState({
                            viewState: 3,
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            fileObject: null,
                            interactiveActivity: updatedInteractiveActivityDetails,
                            isUploadCompleted: me.props.activity.isConsumed,
                        });
                    }
                });
                embedPageForInteractive.submitRequest();
            });
        } else { // Allow the user to set a playable file as the starting point
            this.setState({
                viewState: 3,
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                fileObject: null,
                interactiveActivity: interactiveActivityDetails
            });
        }
        me.updateEstimatedDuration();
    },

    updateEstimatedDuration: function () {
        var activityDataToSave = this.props.activity;
        // After upload volume will be 1 by default, by setting this the default estimate duration will be calculated
        activityDataToSave.setVolume(1);
        activityDataToSave.setValid(true);
        activityDataToSave.estimatedDuration = activityDataToSave.getAssessedDuration() * 60;
        activityDataToSave.isMandatory = this.props.activity.isMandatory;
        var updateActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/update"),
            parameterString: JSON.stringify(activityDataToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.fire("corporateflow:onActivityUpdate", activityDataToSave);
            }
        });
        updateActivityOperation.submitRequest();
    },

    embedPageUnderInteractiveActivity: function (pageToEmbed) {
        var interactivePages = this.state.interactiveActivity.convertedPagesInfo;
        interactivePages.splice(0, interactivePages.length, pageToEmbed);
        var interactiveActivityObject = Utils.extend({}, this.state.interactiveActivity);
        interactiveActivityObject.contextId = interactiveActivityObject.activityId; // ensuring contextid prop available since view interactiveActivity method expects it.
        this.viewInteractiveActivity(0, interactiveActivityObject);
    },

    onDone: function (estimatedDuration, isMandatory) {
        this.props.onDone({
            activityVolume: 1,
            isMandatory: isMandatory,
            estimatedDuration: estimatedDuration,// Interpreting volume as 1 for Interactive,
            isActivityValid: true
        });
    }

});
