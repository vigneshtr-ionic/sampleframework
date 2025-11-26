const { parseContentForQuizGeneration } = require("../../../helpers/GenAiGenerationHelper/GenAiParserForQuiz");
const { isJSON } = require("../../../helpers/JsonHelper");

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.document");

SkilltronUI.view.document.DocumentActivityView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        isNew: React.PropTypes.bool,
        activity: React.PropTypes.object,
        documentActivityId: React.PropTypes.number.isRequired,
        user: React.PropTypes.object.isRequired,
        isLearner: React.PropTypes.bool.isRequired,
        onDone: React.PropTypes.func,
        forceActivityTracking: React.PropTypes.bool,
        isPersonalized: React.PropTypes.bool,
        defaultToAnalyticsMode: React.PropTypes.bool,
        subjectId: React.PropTypes.number.isRequired,
        isEditable: React.PropTypes.bool,
        activityGroupFileType: React.PropTypes.string,
        moduleId:React.PropTypes.number,
        isHostedModule:React.PropTypes.bool,
        activities: React.PropTypes.array,
        isReopened: React.PropTypes.bool,
        moduleType: React.PropTypes.number,
        showMandatoryActivityPopup: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onDone: Utils.emptyFn,
            isHostedModule:false,
            forceActivityTracking: false,
            isPersonalized: false,
            isEditable: false,
            activityGroupFileType: "",
            activities: [],
            isReopened: false,
            moduleType: null,
            showMandatoryActivityPopup: Utils.emptyFn,
            onCancel: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            exists: true,
            viewState: this.props.isNew ? 1 : null, // 1 - File Selection view, 2 - File Processing Progress, 3 - Document Viewing, 4 - Document Analytics
            fileObject: null,
            fileProcessResponse: null,
            documentActivity: null,
            fromContentVault: false,
            isFullScreen: false,
            reUpload: false,
            isUploadCompleted: false,
        };
    },

    componentWillUnmount: function () {
        this._isMounted = false;
        Skilltron.app.AppHelper.unbind("corporateflow:activityCreationClosed", this.onDone);
        Skilltron.app.AppHelper.unbind("corporateflow:activityAnalyticsClicked", this.viewDocumentAnalytics);
        Skilltron.app.AppHelper.fire("corporateflow:onAssetDetailsUpdate", null);
    },

    componentDidMount: function () {
        // Event to handle close button in Creation
        this._isMounted = true;
        Skilltron.app.AppHelper.bind("corporateflow:activityCreationClosed", this.onDone);
        Skilltron.app.AppHelper.bind("corporateflow:activityAnalyticsClicked", this.viewDocumentAnalytics);
        if (this.props.isNew) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
            });
            return;
        }

        var me = this;
        var getDocumentActivityDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getDocumentActivityDetails/{0}/{1}/{2}?moduleId={3}&isHostedModule={4}"
                .format(this.props.documentActivityId,
                 this.props.forceActivityTracking,
                  this.props.isLearner,
                  this.props.moduleId,
                  this.props.isHostedModule)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                if (me._isMounted) {
                    Skilltron.app.AppHelper.fire("corporateflow:activityDetailFetched", true);
                    var documentDetails = JSON.parse(data), fileProcessResponse, documentActivityDetails;
                    if (Skilltron.app.NativeAppHelper.isAndroidApp() && Skilltron.app.NetworkListener.getNetworkStatus() === Skilltron.app.NetworkListener.NetworkStatus.Offline) {
                        documentDetails.analyticsId = "offline_" + parseInt(Math.random() * 100000);
                        var key = String.format('{0}_{1}_{2}', documentDetails.activityId, Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD, "analyticssyncdata");
                        var offlineAnalyticsStringData = Skilltron.app.NativeAppHelper.getOfflineSyncData(key, "syncdata");
                        if (offlineAnalyticsStringData) {
                            var offlineAnalyticsData = JSON.parse(offlineAnalyticsStringData);
                            var usageAnalytics = [];
                            for (var analyticsKey in offlineAnalyticsData) {
                                var analyticsObj = JSON.parse(offlineAnalyticsData[analyticsKey]);
                                usageAnalytics.push(analyticsObj.metaData);
                            }
                        }
                        documentDetails.usageAnalytics.push.apply(documentDetails.usageAnalytics, usageAnalytics);
                    }
                    if (documentDetails.convertedPagesInfo && documentDetails.convertedPagesInfo.length > 0) {
                        documentActivityDetails = new Skilltron.model.document.DocumentActivity(documentDetails);
                        documentActivityDetails.isEmbedded = true;
                        if (documentDetails.analyticsId) {
                            Skilltron.app.AppHelper.fire("appflow:analyticsIdReceived", documentDetails.analyticsId);
                        }
                    } else if (documentDetails.activityMetaInformation) {
                        var fileProcessInfo = JSON.parse(documentDetails.activityMetaInformation);
                        fileProcessResponse = new Skilltron.model.document.FileProcessResponse(fileProcessInfo);

                        if (fileProcessResponse.isConversionProcessCompleted()) {
                            documentActivityDetails = new Skilltron.model.document.DocumentActivity({
                                activityId: fileProcessInfo.contextId,
                                convertedPagesInfo: fileProcessInfo.convertedPagesInfo,
                                isEmbedded: false,
                                isPersonalized: me.props.isPersonalized
                            });
                            /**
                             * isPersonalized property is set here, soon after file is processed , file is set properly on DocumentActivity model class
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
                    } else if (documentActivityDetails) {
                        me.setState({
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            viewState: (me.props.defaultToAnalyticsMode) ? 4 : 3,
                            documentActivity: documentActivityDetails
                        });
                        const fileSize = Skilltron.app.AppHelper.getFileSizeFromURL(documentDetails.originalUrl);
                        const metaData = {
                            fileName: Skilltron.app.AppHelper.getFileNameFromURL(documentDetails.originalUrl),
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
        });
        getDocumentActivityDetails.submitRequest();
    },

    showFetchingMessage: function () {
        var msg = (this.state.viewState === 2) ? S.getLocaleText("documentActivityView.embeddingPagesLabel") : S.getLocaleText("documentActivityView.fetchInProgress");
        return this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar", msg, true);
    },

    showEmptyData: function () {
        var emptyContent,
            ctrCls = "col-xs-12 " + (this.props.ctrCls || "v-span-viewport-below-top-bar");
        if (!this.state.exists) {
            emptyContent = this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar",
                S.getLocaleText("documentActivityView.emptyMessage"));
        } else if (this.state.viewState === 1) {
            var vaultConfig = Skilltron.app.SimpleFileHelper.getContentVaultConfig(this.props.user, 1, this.props.subjectId);
            emptyContent =
            <SkilltronUI.view.document.DocumentSelectionSplashView ctrCls={ctrCls}
                                                                       user={this.props.user}
                                                                       onClosePanel={this.props.onCancel}
                                                                       isCloseBtnNeeded={true}
                                                                       contentVaultConfig={vaultConfig}
                                                                       onReadyForUpload={this.processSelectedFile}
                                                                       onReadyFromContentVault={this.processSelectedFileFromContentVault}
                                                                       allowContentVaultUpload={this.props.user.isK12Segment()}
                                                                       activityGroupFileType={this.props.activityGroupFileType}
                                                                       documentActivity={this.state.documentActivity}
                                                                       activity={this.props.activity}
                                                                       activities={this.props.activities}
                                                                       reUpload={this.state.reUpload}/>;
        } else if (this.state.viewState === 2) {
            var extension = Skilltron.app.SimpleFileHelper.getFileExtensionFromFileUrl(this.state.fileObject.name);
            var isImage = Skilltron.model.FileProcessing.SupportedImageExtensions.contains(extension.toLowerCase());
            emptyContent =
                <SkilltronUI.view.document.FileUploadProcessor ctrCls={ctrCls}
                                                               fileContextId={this.props.documentActivityId}
                                                               fileContextType={Skilltron.model.FileProcessing.FileContextTypes.ACTIVITY}
                                                               fileObject={this.state.fileObject}
                                                               viewState={this.state.fileProcessResponse ? 2 : 0}
                                                               fileProcessResponse={this.state.fileProcessResponse}
                                                               fromContentVault={this.state.fromContentVault}
                                                               shouldPromptPageSelection={!isImage}
                                                               autoTriggerProcessCompleteHandler={isImage || this.state.reUpload}
                                                               onProcessAborted={this.goBackToFileSelection}
                                                               onProcessComplete={this.viewDocumentPages}
                                                               activityType={Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD}
                                                               reUpload={this.state.reUpload && this.props.activity.isConsumed}
                                                               onReUploadFailed={this.proceedToReUpload}/>;
        }

        return emptyContent;
    },


    toggleFullScreen: function () {
        var isFullScreen = !this.state.isFullScreen;
        this.setState({
            isFullScreen: isFullScreen
        })
    },

    checkAndRenderAnalytics: function () {
        var documentAnalytics = "";
        if (this.state.viewState === 4) {
            documentAnalytics = <SkilltronUI.util.LocalizedOverlay
                ctrCls={"full-app-overlay analytics-overlay document-analytics {0}".format(this.state.isFullScreen ? "fullscreen-overlay" : "")}>
                <div className={"overlay-container"}>
                    <div className={"overlay-heading"}>
                        <div className={"heading-text"}>
                            {S.getLocaleText("documentActivityView.analyticsheading")}
                        </div>
                        <div className={"btn-container"}>
                            <AppButton
                                buttonCls={"toggle-fullscreen-btn"}
                                buttonIconCls={this.state.isFullScreen ? "icon-exit-fullscreen-transparent" : "icon-fullscreen-transparent"}
                                clickHandler={this.toggleFullScreen}/>
                            <AppButton
                                buttonCls={"close-btn"}
                                buttonIconCls={"corp-close-icon"}
                                isNewIcon={true}
                                clickHandler={this.goBackToDocument}/>
                        </div>
                    </div>
                    <div className={"overlay-body"}>
                        <SkilltronUI.view.document.DocumentActivityAnalyticsView ctrCls={this.props.ctrCls}
                                                                                 documentActivity={this.state.documentActivity}
                                                                                 user={this.props.user}/>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>;
        }
        return documentAnalytics;
    },

    showData: function () {
        var ctrCls = "col-xs-12 " + (this.props.ctrCls || "v-span-viewport-below-top-bar");
        var canEdit = ((!this.props.isLearner && !this.state.documentActivity.isPublished) || this.props.isEditable)
            && this.props.user.canEditActivity(this.state.documentActivity, this.props?.moduleType);
        var canEditSettings = !this.props.isLearner && this.props.user.canEditActivitySettings(this.props?.moduleType);
        var canViewAnalytics = !this.props.isLearner && this.state.documentActivity.isPublished;
        var isImage = Skilltron.model.FileProcessing.SupportedImageExtensions.contains(this.state.documentActivity.extension.toLowerCase());

        return <div className={"col-xs-12 no-padding full-height document-viewer-container"}>
            <SkilltronUI.view.document.DocumentViewer ctrCls={ctrCls}
                                                      documentActivity={this.state.documentActivity}
                                                      user={this.props.user}
                                                      canEdit={canEdit}
                                                      activity={this.props.activity}
                                                      uiStateId={"{0}-{1}-document-activity-detail".format(this.props.documentActivityId, this.props.user.userId)}
                                                      isLearner={this.props.isLearner}
                                                      canEditSettings={canEditSettings}
                                                      showUsageProgress={this.props.forceActivityTracking || this.props.isLearner}
                                                      viewState={this.props.isLearner ? 2 : isImage ? 2 : 1}
                                                      onReUpload={this.proceedToReUpload}
                                                      onDone={this.onDone}
                                                      isHostedModule= {this.props.isHostedModule}
                                                      moduleId={this.props.moduleId}
                                                      onViewAnalytics={this.viewDocumentAnalytics}
                                                      canViewAnalytics={canViewAnalytics}
                                                      onEmbedOperation={this.proceedToEmbedDocumentPages}
                                                      isReopened={this.props.isReopened}
                                                      reUpload={this.state.reUpload}
                                                      isUploadCompleted={this.state.isUploadCompleted}
                                                      showMandatoryActivityPopup={this.props.showMandatoryActivityPopup}/>
            {this.checkAndRenderAnalytics()}
        </div>;
    },

    processSelectedFile: function (fileObject) {
        this.setState({
            viewState: 2,
            fileObject: fileObject,
            fromContentVault: false
        });
    },

    processSelectedFileFromContentVault: function (fileData) {
        this.setState({
            viewState: 2,
            fileObject: fileData,
            fromContentVault: true
        });
    },

    goBackToFileSelection: function () {
        this.setState({
            viewState: 1,
            fileObject: null
        });
    },

    proceedToReUpload: function () {
        this.setState({
            viewState: 1,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
            reUpload : this.props.isReopened && this.props.activity.isConsumed,
            isUploadCompleted: false,
            ...(this.props.isReopened?{}:{
                documentActivity: null
            })
        });
    },

    viewDocumentPages: function (completionMode, processedFileConfig) {
        var selectedPagesLength = processedFileConfig.convertedPagesInfo?.length || 0;
        var documentActivityDetails = new Skilltron.model.document.DocumentActivity({
            activityId: processedFileConfig.contextId,
            convertedPagesInfo: processedFileConfig.convertedPagesInfo,
            isEmbedded: false,
            isDownloadable: this.props.user.canDownloadActivity(),
            extension: processedFileConfig.extension,
            isPersonalized: this.props.isPersonalized,
            isMandatory: this.props.activity.isMandatory,
            selectedPages: Array.from({ length: selectedPagesLength}, (_, index) => index + 1)
        });
        /**
         * isPersonalized property is set here, soon after file is processed , file is set properly on DocumentActivity model class
         */

        if (completionMode === 1) { // Show DocumentViewer (in thumbnail-mode) for page selection
            this.setState({
                viewState: 3,
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                fileObject: null,
                documentActivity: documentActivityDetails
            });
        } else if (completionMode === 2) {
            this.embedDocumentPagesIntoActivity(documentActivityDetails);
        } else if (completionMode === 0) { // Thumbnail view not needed for images.
            let extension = Skilltron.app.SimpleFileHelper.getFileExtensionFromFileUrl(this.state.fileObject.name);
            let isImage = Skilltron.model.FileProcessing.SupportedImageExtensions.contains(extension.toLowerCase());
            if(!isImage && this.state.reUpload){
                this.embedDocumentPagesIntoActivity(documentActivityDetails);
            }
            else{
                this.setState({
                    documentActivity: documentActivityDetails,
                    ...(isImage && this.props.activity.isConsumed ?{
                        isUploadCompleted: true,
                    }:{})
                }, function () {
                    this.updateActivityDetail(1);
                });
            }
        }
    },

    updateActivityDetail: function(volume, activityParsingStatus = undefined)
    {
        var me = this;
        var documentActivityDetails = this.state.documentActivity;
        documentActivityDetails.isEmbedded = true;
        documentActivityDetails.volume = volume;
        documentActivityDetails.isValid = true;
        documentActivityDetails.isMandatory = this.props.activity.isMandatory;
        documentActivityDetails.activityType = Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD;
        documentActivityDetails.estimatedDuration = volume * 2 * 60; //converting minutes to seconds
        documentActivityDetails.activityParsingStatus = activityParsingStatus;
        var updateActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/update"),
            parameterString: JSON.stringify(documentActivityDetails),
            callback: function (data) {
                me.setState({
                    viewState: 3,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    fileObject: null,
                    documentActivity: documentActivityDetails
                }, function () {
                    Skilltron.app.AppHelper.fire("corporateflow:onActivityUpdate", documentActivityDetails);
                });
            }
        });
        updateActivityOperation.submitRequest();
    },

    proceedToEmbedDocumentPages: function (selectedPages) {
        if (selectedPages && selectedPages.length === 0) {
            return;
        }

        var documentActivityToSave = new Skilltron.model.document.DocumentActivity({
            ...this.state.documentActivity,
            selectedPages: selectedPages
        });
        documentActivityToSave.convertedPagesInfo = [];

        selectedPages.forEach(function (selectedPage) {
            documentActivityToSave.convertedPagesInfo.push(this.state.documentActivity.convertedPagesInfo[selectedPage - 1]);
        }, this);
        this.embedDocumentPagesIntoActivity(documentActivityToSave);
    },

    embedDocumentPagesIntoActivity: function (documentActivityToSave) {
        var me = this;

        // Set a local loading-mask for ajax call
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            viewState: 2 // Using File Processing state to indicate ajax operation for embedding
        }, function () {
            // Make ajax call for Embedding all pages
            var embedAllPagesOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/embedPagesUnderDocumentActivity"),
                isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                userName: this.props.user.userName,
                parameterString: JSON.stringify(documentActivityToSave),
                callback: function (data) {
                    var newDocumentDetails = JSON.parse(data);
                    newDocumentDetails.isPersonalized = me.props.isPersonalized;
                    /**
                     * isPersonalized property is set here, soon after file is processed , file is set properly on DocumentActivity model class
                     */
                    var updatedDocumentActivityDetails = new Skilltron.model.document.DocumentActivity(newDocumentDetails);
                    updatedDocumentActivityDetails.isEmbedded = true;
                    updatedDocumentActivityDetails.isDownloadable = me.props.user.canDownloadActivity();
                    me.setState({
                        viewState: 3,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        fileObject: null,
                        documentActivity: updatedDocumentActivityDetails,
                        reUpload: false,
                        isUploadCompleted: me.props.activity.isConsumed,
                    }, function () {
                        if(me.props.user.isGenAiQuizAuthoringEnabled() 
                            && Skilltron.model.FileProcessing.SupportedParserFileExtension.contains(documentActivityToSave.extension.replace('.',''))
                            && me.props.activity.volume <= Skilltron.model.FileProcessing.DocumentLimitForParserInCount){
                            me.checkAndParseActivity(documentActivityToSave.convertedPagesInfo.length);
                            
                            me.updateActivityDetail(documentActivityToSave.convertedPagesInfo.length);
                        }
                        else {
                            me.updateActivityDetail(documentActivityToSave.convertedPagesInfo.length);
                        }
                        
                    });
                }
            });
            embedAllPagesOperation.submitRequest({
                errorHandler: function () {
                    Skilltron.app.AppHelper.fire("corporateflow:onActivitySave");
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("common.genericErrorMessage"),
                        okButtonClickHandler: ()=> {
                           me.props.onCancel()
                        }
                    });
                }
            });
        });
    },

    checkAndParseActivity: function (volume) {
        const payload = {
            serverAPI: Skilltron.app.AppHelper.getMonolithApiUrl("") || Skilltron.app.AppHelper.getServerUrl(""),
            modularAPI: Skilltron.app.AppHelper.getModularMonolithApiUrlFromMSVC("") || Skilltron.app.AppHelper.getModularMonolithApiUrl(""),
            dbPointer: this.props.user.dbPointer.toLowerCase(),
            moduleType: this.props.moduleType,
            moduleId: this.props.moduleId,
            activityIds: [
              this.props.activity.activityId
            ],
            raiseEvent: true
        }

        parseContentForQuizGeneration(payload)
            .then(() => {
                var metaData = isJSON(this.props.activity.metaInformation) ? JSON.parse(this.props.activity.metaInformation) : {};
                metaData.activityParsingStatus = Skilltron.model.Activity.ActivityParsingStatus.IN_PARSING_QUEUE;
                this.props.activity.setMetaInformation(JSON.stringify(metaData));
            });
    },

    viewDocumentAnalytics: function () {
        this.setState({
            viewState: 4
        });
    },

    goBackToDocument: function () {
        this.setState({
            viewState: 3
        });
    },

    updateEstimatedDuration: function (duration) {
        this.setState({
            estimatedDuration: duration
        });
    },

    onDone: function (estimatedDuration, isMandatory) {
        if (this.state.viewState !== 4) {
            this.props.onDone({
                activityVolume: (this.state.documentActivity) ? this.state.documentActivity.convertedPagesInfo.length : 0,
                estimatedDuration: estimatedDuration,
                isMandatory: isMandatory,
                isActivityValid: this.isDocumentActivityValid()
            });
        }
        else {
            this.props.onDone();
        }
    },

    isDocumentActivityValid: function () {
        return this.props.user.isK12Segment() || (this.state.documentActivity && this.state.documentActivity.convertedPagesInfo.length > 0);
    },

});
