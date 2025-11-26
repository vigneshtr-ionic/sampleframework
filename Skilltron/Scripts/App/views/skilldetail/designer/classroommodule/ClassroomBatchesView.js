import CorporateUserConfirmationAlertV2 from "../../../../components/CorporateUserConfirmationAlertV2";
import Banner from "../../../../components/Banner";
import {setRefreshModule} from "../../../../redux/actions/module/ModuleActions";
import {setRefreshSkill} from "../../../../redux/actions/skill/SkillActions";
import {connect} from "react-redux";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

const ViewStateEnum = Object.freeze({
    BATCHES_LISTING: 1,
    BATCH_DETAIL_VIEW: 2,
    BATCH_CREATION_VIEW: 3
});

const ClassroomBatchesView = React.createClass({
    mixins: [SkilltronUI.mixin.ExternalAuthenticationMixin,SkilltronUI.mixin.ProgressExportMixinForMicroService],
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        moduleData: React.PropTypes.object,
        canEdit: React.PropTypes.bool,
        onStatusUpdate: React.PropTypes.func,
        updateState: React.PropTypes.func,
        onInvite: React.PropTypes.func,
        updateModuleBatches: React.PropTypes.func,
        toggleBackDatedBatchInviteToast: React.PropTypes.func,
        updateSelectedBatchToEdit: React.PropTypes.func,
        programCategoryId: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            canEdit: false,
            onStatusUpdate: Utils.emptyFn,
            updateState: Utils.emptyFn,
            onInvite: Utils.emptyFn,
            updateModuleBatches: Utils.emptyFn,
            toggleBackDatedBatchInviteToast: Utils.emptyFn,
            updateSelectedBatchToEdit: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            viewState: ViewStateEnum.BATCHES_LISTING,
            moduleBatches: [],
            updateKey: new Date().valueOf(),
            batchToEdit: null,
            selectedBatchType: 0,
            selectedBatches: [],
            showImportBatchDetails: false,
            searchText: "",
            cancellationReason: "",
            showBatchActionOverlay: false,
            currentAction: 0,
            isProcessing: false,
            showNotifyOptions: false,
            batchesAndSessionsToImport: [],
            updateBatchKey: new Date().valueOf(),
            showSearchBox: false,
            filterKey: new Date().valueOf(),
            searchPayload: {
                userName: "",
                email: "",
                authorName: "",
                status: "",
                startDate: "",
                endDate: "",
                sessionName: ""
            },
            moduleAllBatches:[],
            uiUpdateSessionKey: new Date().valueOf()
        };
    },

    renderBatchCreation: function () {
        var toReturn = "";
        if (this.props.moduleData.canUserEditThisModule(this.props.user.userId)) {
            toReturn = <div className={"col-xs-12 classroom-creation invite"}>
                <div className={"col-xs-6 col-xs-offset-3 batches-type-selection"}>
                    <div className={"batches-type-selection-heading"}>
                        {S.getLocaleText("courseManagementView.batchDetails.emptyBatchesMsg")}
                    </div>
                    <div className={"batches-options"}>
                        <SkilltronUI.util.RadioGroup options={this.getBatchTypeOptions()}
                                                     onChange={this.updateSelectedBatch} ctrCls={"batch-type-setting"}
                                                     value={this.state.selectedBatchType}/>
                    </div>
                    <div className={"button-container"}>
                        <AppButton buttonLabel="common.createButton" buttonCls="classroom-main-btn "
                                   disabled={this.state.selectedBatchType === 0}
                                   buttonIconCls="icon-okay" clickHandler={this.createBatchWithSelectedBatchType}/>
                    </div>
                </div>
            </div>
        } else {
            toReturn = (<div
                className={"col-xs-12 col-md-8 col-md-offset-2 data-input-form classroom-creation classroom-survey-container"}>
                <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 class-room-view classroom-engage-container"
                                                iconCls="icon-module2"
                                                displayMsg={S.getLocaleText("courseManagementView.batchDetails.noBatchesLabel")}
                                                displayAddBtn={false}/>
            </div>);
        }
        return toReturn;
    },

    getBatchTypeOptions: function () {
        var options = [
            {
                value: 1,
                label: (<div className="invite-preference-description">
                    <div className={"option-heading"}>
                        {S.getLocaleText("courseManagementView.batchDetails.batchDefinedDetails")}
                    </div>
                    <div className={"option-desc"}>
                        {S.getLocaleText("courseManagementView.batchDetails.batchDefinedTrainerDetails")}
                    </div>
                </div>)
            }
        ];
        if (this.props.user.canAddClassroomModules()) {
            options.push({
                value: 2,
                label: (<div className="invite-preference-description">
                    <div className={"option-heading"}>
                        {S.getLocaleText("courseManagementView.batchDetails.nominationBatchLabel")}
                    </div>
                    <div className={"option-desc"}>
                        {S.getLocaleText("courseManagementView.batchDetails.batchFewDetails")}
                    </div>
                </div>)
            });
        }
        var iltFeatureCheck = this.props.user.getPlatformModuleConfiguration();
        if (iltFeatureCheck.toEnableMultiBatchesImport()) {
            var isSesssionsEnabled = iltFeatureCheck.toEnableSessionsForBatches();
            var importBtnTxt = isSesssionsEnabled ? S.getLocaleText("courseManagementView.batchDetails.importBatchandSessionLabel") : S.getLocaleText("courseManagementView.batchDetails.importBatchLabel");
            options.push({
                value: 3,
                className: "import-option",
                label: (<div className=" invite-preference-description">
                    <div className={"option-heading"}>
                        {importBtnTxt}
                    </div>
                    <div className={"option-desc"}>
                        {S.getLocaleText("courseManagementView.batchDetails.importBatchDefinedTrainerDetails")}
                        <span
                            className=" download-tip">{"Download the template from "}
                            <a onClick={this.downloadMultiBatchImportTemplate}>
                                {S.getLocaleText("common.downloadHere")}
                                </a>.
                        </span>
                    </div>
                </div>)
            });
        }
        return options;
    },

    updateSelectedBatch: function (selectedOption) {
        if (selectedOption.value === 3) {
            this.promptForImportExcelFileSelection();
        } else {
            this.setState({
                selectedBatchType: selectedOption.value
            });
        }
    },

    renderImportMultiBatchesButton: function () {
        var toRender = null;
        if (this.hasImportBatchAccess()) {
            var iltFeatureCheck = this.props.user.getPlatformModuleConfiguration();
            var isSesssionsEnabled = iltFeatureCheck.toEnableSessionsForBatches();
            var importBtnTxt = isSesssionsEnabled ? S.getLocaleText("courseManagementView.batchDetails.importBatchandSessionLabel") : S.getLocaleText("courseManagementView.batchDetails.importBatchLabel");
            toRender = !iltFeatureCheck.toEnableMultiBatchesImport() ? null : (
                <SkilltronUI.util.UserImportButton
                    key="importBtn"
                    ctrCls={"import-multi-batches-btn secondary-button "}
                    buttonLabel={importBtnTxt}
                    toolTipLabel={S.getLocaleText("courseManagementView.batchDetails.downloadTemplateFrom")}
                    clickHandler={this.promptForImportExcelFileSelection}
                    onTemplateImport={this.downloadMultiBatchImportTemplate}
                    isCustomImport
                />
            );
        }
        return toRender;
    },

    downloadMultiBatchImportTemplate: function (e) {
        e.stopPropagation();
        Skilltron.app.AppHelper.showLoadingMask();
        var exportFileName = "Batches_Import_template";
        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/account/downloadBatchesAndSessionsImportTemplate"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}.xlsx".format(exportFileName);
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        exportRequest.submitRequest({responseType: "arraybuffer"});
    },

    promptForImportExcelFileSelection: function () {
        if (!this.state.localFileSelector) {
            var allowedFileTypes = ["xls", "xlsx"];
            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelectedForMultiBatch,
                onFileSelectionFailed: this.onFileSelectionFailed
            });
            this.setState({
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
    onLocalFileSelectedForMultiBatch: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("common.processingExcel")
        });
        var parseListOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/importBatchesAndSessionsForModule?moduleId={0}".format(this.props.moduleData.moduleId)),
            fileObj: this.state.localFileSelector.getFile(),
            callback: function (parseResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                var parsedResult = JSON.parse(result); // parsedResult contains a stringified object
                if (parsedResult.message !== "[]") { //parsedResult.message is not available
                    var importedData = JSON.parse(parsedResult), batchesAndSessionsToImport = [];
                    if (importedData.errorCode) {
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"present-user-overlay" +
                                " full-app-overlay"}>
                                <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"add-team-alert"}
                                                                                 messageText={<div
                                                                                     className={"present-user-list"}>
                                                                                     <div className={"error-message"}>
                                                                                         {S.getLocaleText("courseManagementView.batchDetails.batchExcelErrorMsgTitle")}
                                                                                     </div>
                                                                                     <div className={"user-list"}>
                                                                                         <div className={"error-line"}>
                                                                                             {S.getLocaleText("courseManagementView.batchDetails.batchDateinCorrectFormat")}
                                                                                         </div>
                                                                                         <div className={"error-line"}>
                                                                                             {S.getLocaleText("courseManagementView.batchDetails.sessionTimeSpecified")}
                                                                                         </div>
                                                                                     </div>
                                                                                 </div>} displayNoButton={false}
                                                                                 yesButtonText={S.getLocaleText("common.okayButton")}
                                                                                 onSubmit={function () {
                                                                                     Skilltron.app.AppHelper.hideUserAlert();
                                                                                 }}/>
                            </SkilltronUI.util.LocalizedOverlay>)
                        });
                    } else {
                        var dateConflictedBatches = importedData.filter(function (data) {
                            return data.isDateConflicted === true;
                        });
                        if (dateConflictedBatches.length > 0) {
                            var errorMessage = S.getLocaleText("courseManagementView.batchDetails.batchDateConflictGeneric");
                            if (dateConflictedBatches.length === 1) {
                                errorMessage = S.getLocaleText("courseManagementView.batchDetails.batchDateConflictSpecific").format(dateConflictedBatches[0].batchName);
                            }
                            Skilltron.app.AppHelper.showUserAlert({
                                messageText: errorMessage
                            });
                        } else {
                            importedData.forEach(function (data, index) {
                                data.batchId = index;
                                var meta = JSON.parse(data.batchMetaData);
                                meta.costperlearner = meta.costPerLearner;
                                data.batchMetaData = JSON.stringify(meta);
                                data = new Skilltron.model.skill.ModuleBatch(data);
                                batchesAndSessionsToImport.push(data);
                            });
                            me.setState({
                                viewState: ViewStateEnum.BATCHES_LISTING,
                                batchesAndSessionsToImport: batchesAndSessionsToImport,
                                showImportBatchDetails: true
                            });
                        }
                    }
                } else {
                    Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("skillDetailedView.creation.batchImportEmptyError")});
                }
            }
        });
        parseListOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                if (status === 406) // NOT acceptable
                {
                    var responseObject = JSON.parse(responseText);
                    var errorMessage = "";
                    if (responseObject.duplicatesInInput) {
                        errorMessage = S.getLocaleText("courseManagementView.batchCreation.duplicateBatchNamesExcel");
                    } else {
                        if (responseObject.duplicateBatchNames.length === 1) {
                            errorMessage = S.getLocaleText("courseManagementView.batchCreation.duplicateBatchNameExcel").format(responseObject.duplicateBatchNames[0])
                        } else {
                            errorMessage = S.getLocaleText("courseManagementView.batchCreation.excelDuplicatesModuleBatches")
                        }
                    }
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: errorMessage
                    });
                    return;
                }
                var response = JSON.parse(responseText);
                errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
            }
        });
    },

    hideBatchImportList: function () {
        this.setState({
            showImportBatchDetails: false
        });
    },

    checkAndRenderImportedBatchesAndUsers: function () {
        var toRender = "";
        var columns = [
            {
                key: "batchName",
                name: S.getLocaleText("common.batch"),
                cls: "",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "venue",
                name: S.getLocaleText("skillDetailedView.creation.classRoomModuleVenueField"),
                cls: "",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "batchStartDate",
                name: S.getLocaleText("courseManagementView.batchDetails.batchStartDateLabel"),
                cls: "date-column",
                sortable: true,
                type: Skilltron.model.ColumnType.DATE_TIME,
                renderer: function (data) {
                    return moment(data.batchStartDate).format("Do MMM, Y hh:mm a")
                }
            },
            {
                key: "batchEndDate",
                name: S.getLocaleText("courseManagementView.batchDetails.batchEndDateLabel"),
                cls: "date-column",
                sortable: true,
                type: Skilltron.model.ColumnType.DATE_TIME,
                renderer: function (data) {
                    return moment(data.batchEndDate).format("Do MMM, Y hh:mm a")
                }
            },
            {
                key: "capacity",
                name: S.getLocaleText("courseManagementView.batchDetails.capacityLabel"),
                cls: "",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,

            },
            {
                key: "costperlearner",
                name: S.getLocaleText("courseManagementView.batchDetails.costperlearnerLabel"),
                cls: "small-column",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,

            },
            {
                key: "allowedEnrollmentType",
                name: S.getLocaleText("courseManagementView.batchDetails.allowedEnrollmentTypeLabel"),
                cls: "",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return data.allowedEnrollmentType === Skilltron.model.skill.ClassRoomModule.moduleEnrollmentTypes.ENROLL_AGAINST_CAPACITY ? S.getLocaleText("courseManagementView.batchDetails.enrollCapacityAvailable") : S.getLocaleText("courseManagementView.batchDetails.alwaysWaitlist");
                }
            },
            {
                key: "registrationClosingDate",
                name: S.getLocaleText("courseManagementView.batchDetails.registrationClosingDateLabel"),
                cls: "date-column",
                sortable: true,
                type: Skilltron.model.ColumnType.DATE_TIME,
                renderer: function (data) {
                    return data.registrationClosingDate ? moment(data.registrationClosingDate).format("Do MMM, Y hh:mm" +
                        " a") : "-";
                }
            }
        ];

        var iltFeatureCheck = this.props.user.getPlatformModuleConfiguration();
        if (iltFeatureCheck.toEnableSessionsForBatches()) {
            columns = columns.concat([{
                key: "sessionsCount",
                name: S.getLocaleText("courseManagementView.batchDetails.sessionsCountLabel"),
                cls: "small-column",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function ({iltBatchSessionsCount}) {
                    return iltBatchSessionsCount;
                }
            }]);
        }
        const newBatchRecords = this.state.batchesAndSessionsToImport.map(record => {
            let newRecord = Object.assign({},record);
            newRecord.sessionsCount = record.iltBatchSessions.length;
            return newRecord;
        });
        if (this.state.showImportBatchDetails) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                    <SkilltronUI.util.SearchWidget ctrCls={"col-xs-12 import-batch-session-details"}
                                                   title={S.getLocaleText("courseManagementView.batchDetails.selectBatchToImport")}
                                                   onCancel={this.closeImportBatchDetails}
                                                   onProcessSelection={this.onProceedBatchImport}
                                                   rowsData={newBatchRecords}
                                                   needHorizontalScroll={true}
                                                   isPagingNeeded={false}
                                                   identifierColumn="batchId"
                                                   columns={columns}
                                                   searchable={false}
                                                   proceedButtonLabel={S.getLocaleText("common.proceed")}
                    />
                </SkilltronUI.util.LocalizedOverlay>
            )
        }
        return toRender;
    },

    onProceedBatchImport: function (selectedBatches) {
        var me = this;
        this.setState({
            showImportBatchDetails: false
        }, function () {
            var batchesToCreate = selectedBatches.map(function (batchRecord) {
                delete batchRecord.data.sessionsCount;
                return batchRecord.data;
            });
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("courseManagementView.batchDetails.savingBatchesToClassRoomModule")});
            var addBatchesOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/createModuleBatches?isBulkUpload=true"),
                parameterString: JSON.stringify(batchesToCreate),
                callback: function (response) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.setState({
                        updateKey: new Date().valueOf(),
                        viewState: ViewStateEnum.BATCHES_LISTING,
                        isProcessing: true
                    });
                }
            });
            addBatchesOperation.submitRequest();
        });

    },

    closeImportBatchDetails: function () {
        this.setState({
            viewState: this.state.moduleBatches.length > 0 ? ViewStateEnum.BATCHES_LISTING : ViewStateEnum.BATCH_CREATION_VIEW,
            showImportBatchDetails: false
        });
    },

    onFileSelectionFailed: function (fileformat) {
        this.setState({
            fileSelectionFailureMessage: S.getLocaleText("splashView.documentSelectionSplashView.invalidFileSelectionMessage").format(fileformat.toUpperCase())
        });
    },

    render: function () {
        var toRender = "";
        switch (this.state.viewState) {
            case ViewStateEnum.BATCHES_LISTING:
                toRender = this.renderBatchesList();
                break;
            case ViewStateEnum.BATCH_DETAIL_VIEW:
                const moduleBatches = this.state.moduleBatches.length > 1
                    ? this.state.moduleBatches : this.state.moduleAllBatches
                toRender = <SkilltronUI.view.skilldetail.ClassroomBatchDetailView
                    uiUpdateSessionKey={this.state.uiUpdateSessionKey}
                    canEdit={this.props.canEdit} //canEdit has add classroom module permission
                    user={this.props.user}
                    onInvite={this.props.onInvite}
                    onBack={this.closeBatch}
                    onBatchUpdate={this.onBatchCreationOrUpdate}
                    onStatusUpdate={this.onStatusUpdate}
                    userContext={this.props.userContext}
                    moduleData={this.props.moduleData}
                    batchData={this.state.batchToEdit}
                    onBatchReload={this.reloadBatch}
                    onSaveBatch={this.updateBatchToEdit}
                    updateBatchKey={this.state.updateBatchKey}
                    moduleBatches= {moduleBatches}
                    toggleBackDatedBatchInviteToast={this.props.toggleBackDatedBatchInviteToast}
                    programCategoryId={this.props.programCategoryId}/>;
                break;
            case ViewStateEnum.BATCH_CREATION_VIEW:
                toRender = this.renderBatchCreation();
                break;
        }
        return toRender;
    },

    reportDataFetch: function (batches, isEmpty) {
        var me = this;
        if (batches.length > 0) {
            batches = batches.map(function (batch) {
                batch.isAttendanceMarked = batch.batchParticipantCountDetail.isAttendanceMarked;
                return new Skilltron.model.skill.ModuleBatch(batch);
            });
        }
        var searchPayload = this.state.searchPayload;
        var appliedFilters = Object.keys(searchPayload).filter(function(key){ return searchPayload[key] && searchPayload[key].length > 0});
        me.setState({
            selectedBatches: [],
            isProcessing: false,
            showSearchBox: true,
            moduleBatches: batches,
            selectedBatchType: (batches.length > 0 || !(me.props.user.canAddClassroomModules()) || me.state.searchText !== "" || appliedFilters.length > 0) ? 1 : 2,
            viewState: (batches.length > 0 || me.state.searchText !== "" || appliedFilters.length > 0 || me.state.showImportBatchDetails) ? ViewStateEnum.BATCHES_LISTING : ViewStateEnum.BATCH_CREATION_VIEW
        }, function () {
            if (me.canShowInvite()) {
                me.props.updateState();
            }
            me.props.updateModuleBatches(batches)
        });
    },

    showMixDraftMessageAlert:function ()  {
         const sanitizedText = S.getLocaleText("skillDetailedView.creation.onlyDraftPublishBannerMessage").sanitizeForXSS();
         const bannerMsg = <div dangerouslySetInnerHTML={{ __html: sanitizedText }}></div>
         Skilltron.app.AppHelper.showUserAlert({
             messageText: <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay mix-draft-publish-alert user-alert-overlay"}>
                 <CorporateUserConfirmationAlertV2
                     ctrCls={"draft-publish-info"}
                     messageText={S.getLocaleText("skillDetailedView.creation.onlyDraftPublishMessage")}
                     yesButtonText={S.getLocaleText("common.continue")}
                     noButtonText={S.getLocaleText("common.cancelButton")}
                     onCancel={() => {
                        Skilltron.app.AppHelper.hideUserAlert();
                        this.hideBatchActionOverlay();
                    }}
                     toIncludeCloseButton={true}
                     swapButtons={true}
                     headerText={S.getLocaleText("skillDetailedView.creation.publishBatch.plural")}
                     onSubmit={() => {
                         this.publishSelectedBatches();
                         Skilltron.app.AppHelper.hideUserAlert();
                     }}
                 >
                     <Banner
                         bannerMsg={bannerMsg}
                         ctrCls={"draft-publish-info-banner"}
                     />
                 </CorporateUserConfirmationAlertV2>
             </SkilltronUI.util.LocalizedOverlay>
         })
    },

    renderExportButtons: function () {
        if (!this.hasExportAnalyticsAccess()) return null;
        return [
            <AppButton
                key="exportDetailAnalytics"
                buttonLabel={S.getLocaleText("common.exportDetailedAnalytics")}
                buttonCls="classroom-main-btn "
                buttonIconCls="icon-okay"
                clickHandler={this.exportDetailAnalytics}/>,
            <AppButton
                key="exportToExcel"
                buttonLabel="common.exportToExcel"
                buttonCls="classroom-main-btn "
                buttonIconCls="icon-okay"
                clickHandler={this.exportToExcel}/>
        ]
    },
    renderBatchesList: function () {
        var batchListingUrl = Skilltron.app.AppHelper.getServerUrl("api/module/getBatchListWithCounts");
        var queryParam = {
            moduleId: this.props.moduleData.moduleId,
            limit: 20,
            searchText: this.state.searchText,
            fetchFutureBatches: false
        };
        var queryParams = Utils.extend(queryParam,this.state.searchPayload);
        var children = [
            this.renderImportMultiBatchesButton(),
            this.renderExportButtons()
        ];
        if (this.hasCreateBatchAccess()) {
            children.push(
                <AppButton
                    key="createBatch"
                    buttonLabel={S.getLocaleText("courseManagementView.batchDetails.createBatchLabel")}
                    buttonCls={"classroom-main-btn"}
                    clickHandler={this.createBatchWithSelectedBatchType}/>);
        }

        /*this.renderImportMultiBatchesButton(),
        */
        return <div className={"col-xs-12 module-analytics batches-list"}>
            <div className={"col-xs-12 col-sm-10 col-sm-offset-1 module-analytics-container"}>
                <div className={"user-wise-analytics"}>
                    <div className={"analytics-user-search-filter"}>
                        {this.state.showSearchBox && this.renderBatchActionControls()}
                    </div>
                    <div className={"user-completion-listing"}>
                        <SkilltronUI.view.skilldetail.ClassroomBatchListingWidget
                            user={this.props.user}
                            key={this.state.updateKey}
                            queryParams={queryParams}
                            onRowChecked={this.addRecordInSelection}
                            onRowSelection={this.openBatch}
                            rowsData={this.getFilteredBatches()}
                            analyticsColumns={this.getBatchesListColumns()}
                            onReportDataFetch={this.reportDataFetch}
                            renderBatchButtons={children}
                            clearSelectedBatches={this.clearSelectedBatches}
                            url={batchListingUrl}/>
                    </div>
                </div>
                {this.renderBatchActionConfirmation()}
                {this.checkAndRenderNotifyOptions()}
                {this.checkAndRenderImportedBatchesAndUsers()}
            </div>
        </div>;
    },

    renderBatchActionControls: function () {
        var selectedDraftBatches = this.state.selectedBatches.filter(function (batch) {
            return batch.batchStatus === Skilltron.model.skill.SkillModule.States.DRAFT;
        });
        var selectedNonCancelledBatches = this.state.selectedBatches.filter(function (batch) {
            return batch.batchStatus !== Skilltron.model.skill.SkillModule.States.CANCELLED;
        });

        var selectedCompletedBatches = this.state.selectedBatches.filter(function (batch) {
            return batch.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED;
        });

        var selectedPublishedBatches = this.state.selectedBatches.filter(function (batch) {
            return batch.batchStatus === Skilltron.model.skill.SkillModule.States.PUBLISHED;
        });

        var nominationBatches = this.state.selectedBatches.filter(function (batch) {
            return batch.isNominationBatch;
        });
        const isRegClosingDateValid = nominationBatches.every(batch => {
            const batchData = batch?.batchMetaData && JSON.parse(batch?.batchMetaData);
            return !!batchData?.registrationClosingDate;
        })
        var batchesWithInvalidSessions = 0, sessionToolTip = "";
        this.state.selectedBatches.forEach(function (batch) {
            var invalidSessions = this.getInvalidSessions(batch);
            if (invalidSessions.length > 0) {
                batchesWithInvalidSessions += 1;
            }
        }, this);
        if (batchesWithInvalidSessions > 0) {
            sessionToolTip = S.getLocaleText("courseManagementView.batchDetails.batchWithInvalidSessionMsg")
        }
        var inviteBtn = "";
        if (this.props.moduleData.discoverabilityData.isSelfEnrollmentAllowed) {
            inviteBtn = <AppButton buttonLabel="Invite" buttonCls="classroom-main-btn "
                                   buttonData={4}
                                   disabled={selectedPublishedBatches.length === 0 || this.state.selectedBatches.length > 1}
                                   buttonIconCls="icon-okay" clickHandler={this.showNotifyOptions}/>;
        }


        var statusOptions = [
            {
                value: 1,
                label: S.getLocaleText("courseManagementView.batchDetails.draftLabel")
            },
            {
                value: 2,
                label: S.getLocaleText("courseManagementView.batchDetails.publishedLabel")
            },
            {
                value: 3,
                label: S.getLocaleText("courseManagementView.batchDetails.attendenceMarkedLabel")
            }];
        var additionalFilters = [{
            key: "userName",
            label: S.getLocaleText("admin.userAdministration.userManipulationScreen.userNameLabel"),
            placeHolder: S.getLocaleText("admin.userAdministration.userManipulationScreen.userNamePlaceholder"),
            type: "text",
            value: this.state.searchPayload.userName
        },
        {
            key: "batchAuthorName",
            label: S.getLocaleText("courseManagementView.batchDetails.batchAuthor"),
            placeHolder: S.getLocaleText("courseManagementView.batchDetails.batchAuthor"),
            type: "text",
            value: this.state.searchPayload.authorName
        },
        {
            type: "list",
            key: "batchStatus",
            label: S.getLocaleText("courseManagementView.batchDetails.batchStatus"),
            multiSelect: true,
            value: statusOptions.filter(function(statusOption){
                return this.state.searchPayload.status?.includes(statusOption.value)
            },this),
            options: statusOptions
        },
        {
            key: "sessionName",
            label: S.getLocaleText("courseManagementView.batchDetails.sessionNameLabel"),
            placeHolder: S.getLocaleText("courseManagementView.batchDetails.sessionNameLabel"),
            type: "text",
            value: this.state.searchPayload.sessionName
        },
        {
            key: "startDate",
            label: S.getLocaleText("courseManagementView.batchDetails.batchStartDateLabelExport"),
            placeHolder: S.getLocaleText("courseManagementView.batchDetails.batchStartDateLabelExport"),
            type: "datetime",
            value: this.state.searchPayload.startDate
        },
        {
            key: "endDate",
            label: S.getLocaleText("courseManagementView.batchDetails.batchEndDateLabelExport"),
            placeHolder: S.getLocaleText("courseManagementView.batchDetails.batchEndDateLabelExport"),
            type: "datetime",
            value: this.state.searchPayload.endDate
        }];

        if(!this.props.user.isPIIDataEncrypted()){
            additionalFilters.splice(1,0,{
                key: "email",
                label: S.getLocaleText("admin.userAdministration.userManipulationScreen.emailLabel"),
                placeHolder: S.getLocaleText("admin.userAdministration.userManipulationScreen.emailPlaceholder"),
                type: "email",
                value: this.state.searchPayload.email
            });
        }

        return <div className={"list-action-controls"}>
            <div className={"report-header"}>
                <div className="heading">
                    {S.getLocaleText("courseManagementView.batchDetails.batchAvailableLabel")}
                </div>
            </div>
            <SkilltronUI.util.ExpandingSearchBox
                value={this.state.searchText}
                isLoading={false}
                isClearable={true}
                onClear={this.clearSearch}
                onChange={this.onSearchTextChange}
                placeholder={S.getLocaleText("courseManagementView.batchDetails.searchForBatchLabel")}
                onSearchSubmit={this.onSearchSubmit}
                noCollapse={true}
                isExpanded={true}
                onKeyDown={this.handleSearchKeyDown}
            />
            <div className={"user-search-control-wrapper"} ref={"userSearchFilter"}>
                    <SkilltronUI.util.UserSearchFilter
                        onSearch={this.onSearch}
                        key={this.state.filterKey}
                        additionalUserFilters={additionalFilters}
                        hideDefaultFilters={true}
                        user={this.props.user}
                        showUserTypeFilter={true}
                    />
            </div>
            {this.props.moduleData.canUserEditThisModule(this.props.user.userId) &&
            <div className={"action-buttons"}>
                {(this.hasPublishBatchAccess()) && <AppButton
                    buttonLabel="moduleDetailedView.modulepublish.publishButton"
                    buttonCls="classroom-main-btn "
                    buttonData={this.batchActions.PUBLISH}
                    tooltipText={sessionToolTip}
                    disabled={selectedDraftBatches.length === 0 || batchesWithInvalidSessions > 0 || !isRegClosingDateValid}
                    buttonIconCls="icon-okay"
                    clickHandler={this.handleBulkPublishAction}/>}
                {(this.hasDeleteBatchAccess()) &&
                    <AppButton
                        buttonLabel="common.delete"
                        buttonCls="classroom-main-btn "
                        buttonData={this.batchActions.DELETE}
                        tooltipText={nominationBatches.length > 0 ? S.getLocaleText("courseManagementView.batchDetails.unselectNominationBatchMsg") : ""}
                        disabled={(this.state.selectedBatches.length === 0 || nominationBatches.length > 0)} // Should not delete Nomination batch, it may create confusions
                        buttonIconCls="icon-okay"
                        clickHandler={this.handleBatchAction}/>
                }
                {(this.hasCloneBatchAccess()) && <AppButton
                    buttonLabel="admin.certificatesView.cloneButtonLabel"
                    buttonCls="classroom-main-btn"
                    buttonData={this.batchActions.CLONE}
                    disabled={(this.state.selectedBatches.length !== 1 || nominationBatches.length > 0)}
                    clickHandler={this.handleBatchAction}
                />}
            </div>}
        </div>;
    },

    onSearch: function(searchData)
    {
        var searchDataState = this.state.searchPayload;
        searchDataState.userName = searchData.userName;
        searchDataState.email = searchData.email;
        searchDataState.authorName = searchData.batchAuthorName;
        searchDataState.status = searchData.batchStatus ? searchData.batchStatus.join(", "):"";
        searchDataState.startDate = searchData.startDate;
        searchDataState.endDate = searchData.endDate;
        searchDataState.sessionName = searchData.sessionName;
        this.setState({
            searchPayload: searchDataState
        }, function () {
            this.setState({
                updateKey: new Date().valueOf()
            });
        })
    },

    canShowInvite: function () {
        var publishedBatches = this.state.moduleBatches.filter(function (batch) {
            return batch.batchStatus === Skilltron.model.skill.SkillModule.States.PUBLISHED;
        });
        return publishedBatches.length > 0;
    },

    getInvalidSessions: function (batch) {
        var invalidSessions = [];
        batch.iltBatchSessions.forEach(function (session) {
            if (this.isValidSession(session) && (moment(batch.batchStartDate).isAfter(session.sessionStartDate) || moment(batch.batchEndDate).isBefore(session.sessionEndDate))) {
                invalidSessions.push(session);
            }
        }, this);
        return invalidSessions;
    },

    isValidSession: function (session) {
        return (session.sessionName !== "" && session.sessionStartDate !== "" && session.sessionEndDate !== "");
    },

    handleBatchAction: function (e, buttonAction) {
        this.setState({
            showBatchActionOverlay: true,
            currentAction: buttonAction
        });
    },

    hideBatchActionOverlay: function () {
        this.setState({
            showBatchActionOverlay: false,
            currentAction: 0
        });
    },

    renderBatchActionConfirmation: function () {
        var toRender = "", showBatchActionOverlay = this.state.showBatchActionOverlay;
        var invalidBatches = this.state.selectedBatches.filter(function (batch) {
            return (batch.batchName.trim() === "" || batch.batchStartDate === "" || batch.batchEndDate === "") && !batch.isNominationBatch;
        });
        if (showBatchActionOverlay && invalidBatches && invalidBatches.length > 0) {
            var invalidBatcheMsg = invalidBatches.length === 1 ? S.getLocaleText("courseManagementView.batchDetails.batchValidateBeforePublishMsg.singular") : S.getLocaleText("courseManagementView.batchDetails.batchValidateBeforePublishMsg.plural");
            toRender = <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    messageText={invalidBatcheMsg}
                    yesButtonText={"common.okayButton"}
                    displayNoButton={false}
                    onSubmit={this.hideBatchActionOverlay}>
                </SkilltronUI.util.CorporateUserConfirmationAlert>
            </SkilltronUI.util.LocalizedOverlay>;
        }  else if (showBatchActionOverlay) {
            var alertText = "", confirmationAction = Utils.emptyFn;
            var batchText = this.state.selectedBatches.length === 1 ? S.getLocaleText("courseManagementView.batchDetails.thisBatchLabel") : S.getLocaleText("courseManagementView.batchDetails.theseBatchesLabel");
            switch (this.state.currentAction) {
                case this.batchActions.CANCEL:
                    alertText = <div className={"cancel-operation-container"}>
                        <div className={"heading"}>
                            {S.getLocaleText("courseManagementView.batchDetails.wantToCancelBatch").format(batchText)}
                        </div>
                        <div className={"reason-container"}>
                            <div className={"heading sub-heading"}>
                                {S.getLocaleText("courseManagementView.batchDetails.giveReasonForCancel")}
                            </div>
                            <input type={"text"}
                                   className="input-item cancellation-reason"
                                   onChange={this.updateCancellationReason}
                                   value={this.state.cancellationReason}/>
                        </div>
                    </div>;
                    confirmationAction = this.cancelSelectedBatches;
                    break;
                case this.batchActions.PUBLISH:
                    alertText = S.getLocaleText("courseManagementView.batchDetails.wantToPublish").format(batchText);
                    confirmationAction = this.publishSelectedBatches;
                    break;
                case this.batchActions.DELETE:
                    alertText = S.getLocaleText("courseManagementView.batchDetails.wantToDelete").format(batchText);
                    confirmationAction = this.deleteSelectedBatches;
                    break;
                case this.batchActions.CLONE:
                    alertText = S.getLocaleText("courseManagementView.batchDetails.wantToClone").format(batchText);
                    confirmationAction = this.cloneSelectedBatches;
                    break;
            }
            toRender = <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay batch-status-update-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"batch-operation-confirmation"}
                                                                 messageText={alertText}
                                                                 noButtonText={S.getLocaleText("common.cancelButton")}
                                                                 yesButtonText={S.getLocaleText("common.proceed")}
                                                                 onCancel={this.hideBatchActionOverlay}
                                                                 onSubmit={confirmationAction}/>
            </SkilltronUI.util.LocalizedOverlay>;
        } else {
            // do nothing
        }
        return toRender;
    },

    handleError: function(error)
    {
        console.log("Error on accessing token",error);
    },

    handleRefreshToken: function(refreshTokenResponse)
    {
        if(this.state.currentAction === this.sessionActions.DELETE)
        {
            this.setState({
                optionsClicked: false
            }, function () {
                this.deleteSelectedBatches(refreshTokenResponse);
            });
        }else
        {
            this.deleteSelectedBatches();
        }
    },

    showNotifyOptions: function () {
        this.props.onInvite(new Skilltron.model.skill.ModuleBatch(this.state.selectedBatches[0]));
    },

    hideNotifyOptions: function (e) {
        if (e) {
            e.stopPropagation();
        }
        this.setState({
            selectedBatches: [],
            updateKey: new Date().valueOf(),
            showNotifyOptions: false
        });
    },

    preventClick: function (e) {
        e.stopPropagation();
        e.preventDefault();
    },

    checkAndRenderNotifyOptions: function () {
        var toRender = "";
        if (this.state.showNotifyOptions) {
            toRender = (
                <div onClick={this.preventClick}>
                    <SkilltronUI.util.LocalizedOverlay ctrCls="module-migration-view module-notify-view">
                        <SkilltronUI.view.skilldetail.ClassroomUsersNotifyView
                            skillId={this.props.moduleData.skillId}
                            moduleData={this.props.moduleData}
                            onClose={this.hideNotifyOptions}
                            user={this.props.user}
                            userContext={this.props.userContext}
                        />
                    </SkilltronUI.util.LocalizedOverlay>
                </div>
            );
        }
        return toRender;
    },

    updateCancellationReason: function (e) {
        this.setState({
            cancellationReason: e.currentTarget.value
        });
    },

    cancelSelectedBatches: function () {
        this.updateBatchStatus(Skilltron.model.skill.SkillModule.States.CANCELLED);
    },

    publishSelectedBatches: function () {
        this.updateBatchStatus(Skilltron.model.skill.SkillModule.States.PUBLISHED);
    },

    cloneSelectedBatches: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("courseManagementView.batchDetails.cloningBatch")
        });
        var cloneBatchesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/cloneModuleBatch/{0}/{1}".format(this.props.moduleData.moduleId, this.state.selectedBatches[0].batchId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var batch = JSON.parse(response);
                batch.batchParticipantCountDetail = {};
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    viewState: ViewStateEnum.BATCH_DETAIL_VIEW,
                    batchToEdit: batch
                }, function () {
                    me.hideBatchActionOverlay();
                });
            }
        });
        cloneBatchesOperation.submitRequest();
    },

    deleteSelectedBatches: function () {
        this.hideBatchActionOverlay();
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("courseManagementView.batchDetails.deletingBatch")
        });
        var me = this;
        var batchIds = this.state.selectedBatches.map(function (batch) {
            return batch.batchId;
        });
        var updateBatchStateRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/deleteModuleBatches"),
            parameterString: JSON.stringify({
                batchIds: batchIds,
                moduleId: this.props.moduleData.moduleId
            }),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    selectedBatches: [],
                    updateKey: new Date().valueOf()
                });
            }
        });
        updateBatchStateRequest.submitRequest();
    },

    updateBatchStatus: function (state) {
        this.hideBatchActionOverlay();
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("courseManagementView.batchDetails.updatingBatchStatus")
        });
        var me = this;
        var batchIds = this.state.selectedBatches.map(function (batch) {
            return batch.batchId;
        });
        const draftedBatches = [...this.state.selectedBatches]
                              .filter(batches => batches.batchStatus === Skilltron.model.skill.SkillModule.States.DRAFT)
        if (state === Skilltron.model.skill.SkillModule.States.PUBLISHED && draftedBatches.length != this.state.selectedBatches.length){
            batchIds = draftedBatches.map(batch => batch.batchId)
        }
        var updateBatchStateRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateBatchStatus"),
            parameterString: JSON.stringify({
                batchIds: batchIds,
                moduleId: this.props.moduleData.moduleId,
                cancellationReason: this.state.cancellationReason,
                state: state
            }),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.clearCacheOnSkillAndModuleListScreen();
                var moduleBatches = me.state.moduleBatches;
                moduleBatches.forEach(function (batch) {
                    var isSelectedBatch = me.state.selectedBatches.find(function (selectedBatch) {
                        return selectedBatch.batchId === batch.batchId;
                    });
                    const wasInDraftState = draftedBatches?.some(batches => batches.batchId === batch.batchId);
                    if (isSelectedBatch) {
                        batch.batchStatus = state;
                        if (batch.iltBatchSessionsCount === 0 && state === Skilltron.model.skill.SkillModule.States.PUBLISHED && !batch?.isBatchIsNominationBatch() && wasInDraftState) {
                            batch.iltBatchSessionsCount = 1; // By Default one session will be created
                        }
                    }
                });
                me.setState({
                    selectedBatches: [],
                    moduleBatches: moduleBatches,
                    updateKey: new Date().valueOf()
                }, function () {
                    if (state === Skilltron.model.skill.SkillModule.States.PUBLISHED) {
                        me.props.onStatusUpdate(state);
                    }
                });
            }
        });
        updateBatchStateRequest.submitRequest();
    },

    handleSearchKeyDown: function (e) {
        if (e.keyCode === 13) {
            this.onSearchSubmit();
        }
    },

    onSearchSubmit: function () {
        var isValidSearch = this.state.searchText.trim().length > 0;
        if (isValidSearch) {
            this.setState({
                updateKey: new Date().valueOf()
            });
        }
    },

    clearSearch: function () {
        this.setState({
            searchText: "",
            updateKey: new Date().valueOf()
        });
    },

    onSearchTextChange: function (e) {
        var me = this;
        me.setState({
            searchText: e.target.value.toLowerCase()
        }, function () {
            if (me.state.searchText === "") {
                me.setState({
                    updateKey: new Date().valueOf()
                });
            }
        });
    },

    getFilteredBatches: function () {
        var batches = this.state.moduleBatches;
        batches = batches.map(function (batch) {
            var batchObject = Object.assign({}, batch);
            // For sorting Purpose
            batchObject.batchStartDate = batchObject.batchStartDate.toString();
            batchObject.batchEndDate = batchObject.batchEndDate.toString();
            return batchObject;
        });
        return batches;
    },

    addRecordInSelection: function (selectedBatches) {
        selectedBatches = selectedBatches.map(function (batch) {
            return batch.data;
        });
        this.setState({
            selectedBatches: selectedBatches
        });
    },

    setProcessingStatus: function () {
        this.setState({
            updateKey: new Date().valueOf(),
            isProcessing: true
        });
    },

    closeBatch: function () {
        this.setState({
            selectedBatches: [],
            moduleBatches: [],
            showSearchBox: false,
            updateKey: new Date().valueOf(),
            filterKey: new Date().valueOf(),
            viewState: ViewStateEnum.BATCHES_LISTING,
            isProcessing: true
        }, () => this.props.updateSelectedBatchToEdit());
    },

    clearSelectedBatches: function () {
        this.setState({
            selectedBatches: []
        });
    },

    reloadBatch: function () {
        var me = this;
        var selectedBatch = me.state.moduleBatches.find(function (batch) {
            return batch.batchId === me.state.batchToEdit.batchId
        })
        me.setState({
            batchToEdit: selectedBatch,
            updateBatchKey: new Date().valueOf()
        }, () => this.props.updateSelectedBatchToEdit(selectedBatch));
    },

    updateBatchToEdit: function (updatedBatch, previousBatchId) {
        let moduleBatches = this.updateModuleBatchesByBatchId(updatedBatch, previousBatchId);
        this.setState({
            batchToEdit: updatedBatch,
            moduleBatches
        }, () => this.props.updateSelectedBatchToEdit(updatedBatch))
    },

    onStatusUpdate (updatedBatch) {
        let moduleBatches = this.updateModuleBatchesByBatchId(updatedBatch, updatedBatch?.batchId);
        this.setState({
            batchToEdit: updatedBatch,
            moduleBatches,
            uiUpdateSessionKey: new Date().valueOf()
        }, () => this.props.onStatusUpdate(Skilltron.model.skill.SkillModule.States.PUBLISHED))
    },

    updateModuleBatchesByBatchId (updatedBatch, batchId) {
        let moduleBatches = [...this.state.moduleBatches];
        const editedBatchIndex = moduleBatches.findIndex(batch => batch.batchId === batchId);
        if (editedBatchIndex !== -1) {
            const batch = new Skilltron.model.skill.ModuleBatch(updatedBatch);
            moduleBatches[editedBatchIndex] = batch;
        }
        return moduleBatches;
    },

    openBatch: function (clickedBatch) {
        if(!this.hasViewBatchDetailsAccess()) return;
        const selectedBatch = this.state.moduleBatches.find(batch => batch.batchId == clickedBatch.batchId) || clickedBatch;
        this.setState({
            selectedBatches: [],
            viewState: ViewStateEnum.BATCH_DETAIL_VIEW,
            batchToEdit: selectedBatch
        }, () => this.props.updateSelectedBatchToEdit(selectedBatch));
    },

    exportToExcel: function () {
        this.prepareAndExportToExcel(false);
    },

    exportDetailAnalytics: function () {
        this.prepareAndExportToExcelV2();
    },
    prepareAndExportToExcelV2 : function(){
        var summary = {};
        summary[S.getLocaleText("courseManagementView.batchDetails.classRoomModuleTypeName")] = this.props.moduleData.name;
        summary[S.getLocaleText("courseManagementView.batchDetails.trainingTypeLabel")] = this.props.moduleData.trainingType === Skilltron.model.skill.ClassRoomModule.trainingTypes.EXTERNAL ? S.getLocaleText("courseManagementView.batchDetails.externalLabel") : S.getLocaleText("courseManagementView.batchDetails.internalLabel");
        summary["Report"] = S.getLocaleText("courseManagementView.batchDetails.detailedAnalyticsLabel");
        summary["empty"] = ""; // added for adding empty row in excel sheet.
        var fileName = "{0}-{1}.xlsx".format("{0}-Batches-Report".format(this.props.moduleData.name), moment().format('YYYY-MM-DD'));
        var queryParam = {
        moduleId: this.props.moduleData.moduleId,
        searchText: this.state.searchText,
        fetchFutureBatches: false,
        ignoreFetchCount : true,
        timezoneOffsetInMins : new Date().getTimezoneOffset(),
        excelInfo : {
            FileName: fileName,
            summary: summary
        }
     };
        var formBodyParam = Utils.extend(queryParam,this.state.searchPayload);
        var request = Utils.extend({})
        if(!formBodyParam.startDate)
            delete formBodyParam.startDate;
        else
             formBodyParam.startDate =moment(formBodyParam.startDate).utc(true).format();

        if(!formBodyParam.endDate)
            delete formBodyParam.endDate;
        else
            formBodyParam.endDate = moment(formBodyParam.endDate).utc(true).format();

        request.urlWithParams = Skilltron.app.AppHelper.getClassroomMicroServiceApiUrl("api/classroom/export/batch-sessions/detailed");
        request.bodyParams = formBodyParam;

        this.getExcelExport(request,null,null,null,Skilltron.app.AppHelper.getClassroomMicroServiceApiUrl("api/import/bulk/status"));
    },

    //This method is deprecated and left for reference
    prepareAndExportToExcel: function (isDetaildAnalytics) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("courseManagementView.batchDetails.exportingBatch")
        });
        var summary = {};
        summary[S.getLocaleText("courseManagementView.batchDetails.classRoomModuleTypeName")] = this.props.moduleData.name;
        summary[S.getLocaleText("courseManagementView.batchDetails.trainingTypeLabel")] = this.props.moduleData.trainingType === Skilltron.model.skill.ClassRoomModule.trainingTypes.EXTERNAL ? S.getLocaleText("courseManagementView.batchDetails.externalLabel") : S.getLocaleText("courseManagementView.batchDetails.internalLabel");
        if (isDetaildAnalytics) {
            summary["Report"] = S.getLocaleText("courseManagementView.batchDetails.detailedAnalyticsLabel");
        }
        var columns = this.getExcelColumns(isDetaildAnalytics);
        var excelData = this.prepareExcelData(isDetaildAnalytics);
        var batchesData = {
            excelFields: columns,
            data: excelData,
            summary: summary,
            workSheetName: S.getLocaleText("common.batches")
        };
        var me = this;
        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(batchesData)),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format("{0}-Batches-Report".format(me.props.moduleData.name), moment().format('YYYY-MM-DD'));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});
    },

    getBatchesListColumns: function () {
        var me = this;
        var nominationBatch = this.state.moduleBatches.find(function (batch) {
            return batch.isBatchIsNominationBatch();
        });
        var columns = [
            {
                key: "batchName",
                name: S.getLocaleText("courseManagementView.batchCreation.batchNameField"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "batchStatus",
                name: S.getLocaleText("courseManagementView.batchDetails.batchStatus"),
                cls: "break-long-text  half-string-column one-third-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return me.getBatchStatusText(data);
                }
            },
            {
                key: "batchAuthorName",
                name: S.getLocaleText("courseManagementView.batchDetails.batchAuthor"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "batchStartDate",
                name: S.getLocaleText("courseManagementView.batchDetails.batchStardDate"),
                cls: "break-long-text",
                sortable: true,
                type: Skilltron.model.ColumnType.DATE,
                renderer: function (data) {
                    var batchDatesString = "-";

                    if (data.batchStartDate !== "" && data.batchEndDate !== "") {
                        var startDate = moment(data.batchStartDate);
                        var endDate = moment(data.batchEndDate);
                        var numberOfDays = endDate.diff(startDate, 'days') + 1;
                        var daysText = numberOfDays === 1 ? S.getLocaleText("common.dayText") : S.getLocaleText("common.daysText");
                        batchDatesString = "{0} to {1} ({2} {3})".format(startDate.format("DD MMM, Y hh:mm a"),
                            endDate.format("DD MMM, Y hh:mm a"), numberOfDays, daysText);
                    }
                    return batchDatesString;
                }
            },
            {
                key: "venue",
                name: S.getLocaleText("skillDetailedView.creation.classRoomModuleVenueField"),
                cls: "break-long-text half-string-column ",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return (data.venue !== "") ? data.venue : "-";
                }
            },
            {
                key: "confirmed",
                name: (nominationBatch) ? S.getLocaleText("courseManagementView.batchDetails.confirmornominatedLabel") : S.getLocaleText("courseManagementView.batchDetails.confirmedLabel"),
                cls: "break-long-text  half-string-column one-third-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    if (data.isNominationBatch) {
                        return (data.batchNominationCounts && data.batchNominationCounts.confirmed > 0) ? "{0}".format(data.batchNominationCounts.confirmed) : "-";
                    } else {
                        data = new Skilltron.model.skill.ModuleBatch(data);
                        return (data.batchParticipantCountDetail && data.batchParticipantCountDetail.confirmed > 0) ? data.batchParticipantCountDetail.confirmed : "-";
                    }
                }
            },
            {
                key: "waitListed",
                name: S.getLocaleText("courseManagementView.batchDetails.waitlistedLabel"),
                cls: "break-long-text  half-string-column one-third-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    var waitListedParticipants = "-";
                    if (!data.isNominationBatch) {
                        data = new Skilltron.model.skill.ModuleBatch(data);
                        waitListedParticipants = (data.batchParticipantCountDetail && data.batchParticipantCountDetail.waitListed > 0) ? data.batchParticipantCountDetail.waitListed : "-";
                    }
                    return waitListedParticipants;
                }
            }
        ];

        var iltFeatureCheck = this.props.user.getPlatformModuleConfiguration();
        if (iltFeatureCheck.toEnableSessionsForBatches()) {
            columns.splice(5, 0, {
                key: "sessionsCount",
                name: S.getLocaleText("courseManagementView.batchDetails.batchSessionsCountLabel"),
                cls: "break-long-text  half-string-column one-third-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function ({iltBatchSessionsCount}) {
                    var sessionCount = "-";
                    if (iltBatchSessionsCount > 0) {
                        if(iltBatchSessionsCount === 1)
                            sessionCount = S.getLocaleText("courseManagementView.batchDetails.sessionsWithCount.singular").format(iltBatchSessionsCount);
                        else
                            sessionCount = S.getLocaleText("courseManagementView.batchDetails.sessionsWithCount.plural").format(iltBatchSessionsCount);
                    }
                    return sessionCount;
                }
            });
        }

        columns = columns.concat([{
            key: "ignored",
            name: S.getLocaleText("courseManagementView.batchDetails.ignoredLabel"),
            cls: "break-long-text  half-string-column one-third-string-column",
            sortable: false,
            type: Skilltron.model.ColumnType.NUMBER,
            renderer: function (data) {
                return (data.batchNominationCounts && data.batchNominationCounts.ignored > 0) ? data.batchNominationCounts.ignored : "-";
            }
        },
            {
                key: "declined",
                name: S.getLocaleText("courseManagementView.batchDetails.declinedLabel"),
                cls: "break-long-text  half-string-column one-third-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (data.batchNominationCounts && data.batchNominationCounts.declined > 0) ? data.batchNominationCounts.declined : "-";
                }
            }]);
        return columns;
    },

    getBatchStatusText: function (batch) {
        var batchStatusText = "";
        if (batch.isAttendanceMarked) {
            batchStatusText = S.getLocaleText("courseManagementView.batchDetails.attendenceMarkedLabel");
        } else {
            switch (batch.batchStatus) {
                case Skilltron.model.skill.SkillModule.States.DRAFT:
                    batchStatusText = S.getLocaleText("courseManagementView.batchDetails.draftLabel");
                    break;
                case Skilltron.model.skill.SkillModule.States.PUBLISHED:
                    batchStatusText = S.getLocaleText("courseManagementView.batchDetails.publishedLabel");
                    break;
                case Skilltron.model.skill.SkillModule.States.COMPLETED:
                    batchStatusText = S.getLocaleText("courseManagementView.batchDetails.completedLabel");
                    break;
                case Skilltron.model.skill.SkillModule.States.CANCELLED:
                    batchStatusText = S.getLocaleText("courseManagementView.batchDetails.cancelledLabel");
                    break;
            }
        }
        return batchStatusText;
    },

    createBatchWithSelectedBatchType: function () {
        const { moduleData, user } = this.props;
        const { selectedBatchType } = this.state;
        const moduleBatchesData = this.state.moduleBatches;
        const isNominationBatch = selectedBatchType === 2;
        const batchMeta = {
            // Allow wait list should be true for nomination batch
            allowWaitList: isNominationBatch,
            isNominationBatch: isNominationBatch,
            allowedEnrollmentType: isNominationBatch
                ? Skilltron.model.skill.ClassRoomModule.moduleEnrollmentTypes.ALWAYS_WAITLIST
                : Skilltron.model.skill.ClassRoomModule.moduleEnrollmentTypes.ENROLL_AGAINST_CAPACITY
        };
        const platformConfig = user.getPlatformModuleConfiguration();
        const isAutoBatchNameRuleEnabled = platformConfig.isAutoBatchNameRuleEnabled();
        var batch = new Skilltron.model.skill.ModuleBatch({
            batchName: "",
            isNew: true,
            batchAuthorId: user.userId,
            batchMetaData: JSON.stringify(batchMeta),
            batchAuthorId: user.userId,
            batchNominationCounts: {},
            batchParticipantCountDetail: {},
            moduleId: moduleData.moduleId
        });

        if (isNominationBatch) {
            batchMeta.capacity = 0;
            batchMeta.waitlistCapacity = 0;
            batch.batchMetaData = JSON.stringify(batchMeta);
            if(!isAutoBatchNameRuleEnabled) {
                batch.batchName = S.getLocaleText("courseManagementView.batchDetails.nominationBatchLabel");
            }
        }
        batch.setIsNominationBatch(isNominationBatch);
        this.setState({
            moduleBatches: [batch],
            batchToEdit: batch,
            viewState: ViewStateEnum.BATCH_DETAIL_VIEW,
            moduleAllBatches: moduleBatchesData
        });
    },

    onBatchCreationOrUpdate: function (batchDetailToUpdate) {
        var moduleBatches = this.state.moduleBatches;
        var batchToUpdate = moduleBatches.find(function (batch) {
            return batch.batchId === batchDetailToUpdate.batchId;
        });
        if (batchToUpdate) {
            batchToUpdate = batchDetailToUpdate;
        } else {
            moduleBatches.push(batchDetailToUpdate);
        }
        this.setState({
            moduleBatches: moduleBatches
        });
    },

    getExcelColumns: function (isDetailed) {
        var nominationBatch = this.state.moduleBatches.find(function (batch) {
            return batch.isBatchIsNominationBatch();
        });

        var isAnyBatchWithSessions = this.state.moduleBatches.find(function (batch) {
            return batch.iltBatchSessions.length > 0;
        });

        var excelColumns = [
            {
                fieldName: "batchName",
                fieldDisplayName: S.getLocaleText("courseManagementView.batchDetails.batchNameLabelExport")
            },
            {
                fieldName: "batchStatus",
                fieldDisplayName: S.getLocaleText("courseManagementView.batchDetails.batchStatus")
            },
            {
                fieldName: "batchStartDate",
                fieldDisplayName: S.getLocaleText("courseManagementView.batchDetails.batchStartDateLabelExport")
            },
            {
                fieldName: "batchEndDate",
                fieldDisplayName: S.getLocaleText("courseManagementView.batchDetails.batchEndDateLabelExport")
            },
            {
                fieldName: "venue",
                fieldDisplayName: S.getLocaleText("skillDetailedView.creation.classRoomModuleVenueField")
            },
            {
                fieldName: "confirmed",
                fieldDisplayName: (nominationBatch) ? S.getLocaleText("courseManagementView.batchDetails.confirmornominatedLabel") : S.getLocaleText("courseManagementView.batchDetails.confirmedLabel")
            },
            {
                fieldName: "waitListed",
                fieldDisplayName: S.getLocaleText("courseManagementView.batchDetails.waitlistedLabel")
            }];

        excelColumns = excelColumns.concat([{
            fieldName: "ignoredUsers",
            fieldDisplayName: S.getLocaleText("courseManagementView.batchDetails.ignoredLabel")
        },
            {
                fieldName: "declinedUsers",
                fieldDisplayName: S.getLocaleText("courseManagementView.batchDetails.declinedLabel")
            }
        ]);

        if (!isDetailed) {
            excelColumns.splice(5, 0, {
                fieldName: "sessionsCount",
                fieldDisplayName: S.getLocaleText("courseManagementView.batchDetails.batchSessionsCountLabel")
            });
        } else if (isAnyBatchWithSessions) {
            excelColumns = excelColumns.concat([
                {
                    fieldName: "sessionName",
                    fieldDisplayName: S.getLocaleText("courseManagementView.batchDetails.sessionNameLabel")
                },
                {
                    fieldName: "sessionStartDate",
                    fieldDisplayName: S.getLocaleText("courseManagementView.batchDetails.sessionStartDateLabel")
                },
                {
                    fieldName: "sessionEndDate",
                    fieldDisplayName: S.getLocaleText("courseManagementView.batchDetails.sessionEndDateLabel")
                },
                {
                    fieldName: "additionalNote",
                    fieldDisplayName: S.getLocaleText("courseManagementView.batchDetails.additionalNoteLabel")
                }
            ]);
        }
        return excelColumns;
    },

    prepareExcelData: function (isDetailedAnalytics) {
        var reportDateFormat = Skilltron.model.skill.ClassRoomModule.getILTReportDateFormat();
        var anyNominationBatch = this.state.moduleBatches.find(function (batch) {
            return batch.isBatchIsNominationBatch();
        });
        var isAnyBatchWithSessions = this.state.moduleBatches.find(function (batch) {
            return batch.iltBatchSessions.length > 0;
        });

        var excelData = [];
        this.state.moduleBatches.forEach(function (batch) {
            var confirmedParticipantCount = 0, waitListParticipantCount = 0;
            if (batch.isNominationBatch) {
                confirmedParticipantCount = (batch.batchNominationCounts && batch.batchNominationCounts.confirmed > 0) ? "{0}".format(batch.batchNominationCounts.confirmed) : "NA";
                waitListParticipantCount = "NA";
            } else {
                waitListParticipantCount = batch.batchParticipantCountDetail.waitListed > 0 ? "{0}".format(batch.batchParticipantCountDetail.waitListed) : "NA";
                confirmedParticipantCount = batch.batchParticipantCountDetail.confirmed ? batch.batchParticipantCountDetail.confirmed : "NA";
            }

            var batchData = {
                batchName: batch.batchName,
                batchStatus: this.getBatchStatusText(batch),
                batchStartDate: batch.batchStartDate !== "" ? moment(batch.batchStartDate).format(reportDateFormat) : "NA",
                batchEndDate: batch.batchEndDate !== "" ? moment(batch.batchEndDate).format(reportDateFormat) : "NA",
                venue: batch.venue,
                confirmed: confirmedParticipantCount,
                waitListed: waitListParticipantCount
            };

            batchData["ignoredUsers"] = (batch.batchNominationCounts && batch.batchNominationCounts.ignored > 0) ? batch.batchNominationCounts.ignored : "NA";
            batchData["declinedUsers"] = (batch.batchNominationCounts && batch.batchNominationCounts.declined > 0) ? batch.batchNominationCounts.declined : "NA";

            if (isDetailedAnalytics && isAnyBatchWithSessions) {
                if (batch.iltBatchSessions.length > 0) {
                    batch.iltBatchSessions.forEach(function (session) {
                        var batchSessionRecord = Object.assign({}, batchData);
                        batchSessionRecord["sessionName"] = session.sessionName;
                        batchSessionRecord["sessionStartDate"] = moment(session.sessionStartDate).format(reportDateFormat);
                        batchSessionRecord["sessionEndDate"] = moment(session.sessionEndDate).format(reportDateFormat);
                        batchSessionRecord["additionalNote"] = session.additionalNote;
                        excelData.push(batchSessionRecord);
                    });
                } else {
                    batchData["sessionName"] = "NA";
                    batchData["sessionStartDate"] = "NA";
                    batchData["sessionEndDate"] = "NA";
                    batchData["additionalNote"] = "NA";
                    excelData.push(batchData);
                }
            } else {
                batchData["sessionsCount"] = batch.iltBatchSessionsCount > 0 ? batch.iltBatchSessionsCount : "NA";
                excelData.push(batchData);
            }
        }, this);
        return excelData;
    },

    clearCacheOnSkillAndModuleListScreen() {
        this.props.setRefreshModule({
            refreshModule: true
        })
        this.props.setRefreshSkill({
            refreshSkill: true
        })
    },

    handleBulkPublishAction (e, buttonAction) {
        const isSessionNotAdded = this.state.selectedBatches?.some(batch => batch.batchStatus === Skilltron.model.skill.SkillModule.States.DRAFT && batch.iltBatchSessionsCount === 0 && !batch?.isNominationBatch);
        const draftedBatches = [...this.state.selectedBatches]
            .filter(batches => batches.batchStatus === Skilltron.model.skill.SkillModule.States.DRAFT)
        if (draftedBatches.length != this.state.selectedBatches.length)
        {
            this.showMixDraftMessageAlert();
        }
        else if (isSessionNotAdded) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay batch-status-update-overlay user-alert-overlay"}>
                    <CorporateUserConfirmationAlertV2
                        ctrCls={"multi-line-texts"}
                        messageText={S.getLocaleText("skillDetailedView.creation.bulkPublishAlertWithoutSession")}
                        yesButtonText={S.getLocaleText("common.continue")}
                        noButtonText={S.getLocaleText("common.cancelButton")}
                        onCancel={Skilltron.app.AppHelper.hideUserAlert}
                        toIncludeCloseButton={true}
                        swapButtons={true}
                        headerText={S.getLocaleText(`skillDetailedView.creation.publishBatch.${this.state.selectedBatches.length === 1 ? "singular" : "plural"}`)}
                        onSubmit={() => {
                            this.publishSelectedBatches();
                            Skilltron.app.AppHelper.hideUserAlert();
                        }}
                    />
                </SkilltronUI.util.LocalizedOverlay>
            });
        } else {
            this.handleBatchAction(e, buttonAction);
        }
    },

    batchActions: {
        CANCEL: 1,
        PUBLISH: 2,
        DELETE: 3,
        CLONE: 4
    },
    //ILT Access control
    hasDeleteBatchAccess: function () {
        return this.props.user.canDeleteClassroomBatches();
    },

    hasCloneBatchAccess: function () {
        return  this.props.moduleData.canUserEditThisModule(this.props.user.userId) && (this.props.user.canAddClassroomModules() || this.props.user.canAddClassroomBatch() || this.props.user.canDeliverClassroomModules())
    },

    hasCreateBatchAccess: function () {
        return  this.props.moduleData.canUserEditThisModule(this.props.user.userId) && (this.props.user.canAddClassroomModules() || this.props.user.canAddClassroomBatch())
    },

    hasPublishBatchAccess: function () {
        return  this.props.moduleData.canUserEditThisModule(this.props.user.userId) && (this.props.user.canAddClassroomModules() || this.props.user.canAddClassroomBatch())
    },

    hasImportBatchAccess: function () {
        return  this.props.moduleData.canUserEditThisModule(this.props.user.userId) && (this.props.user.canAddClassroomModules() || this.props.user.canAddClassroomBatch())
    },

    hasExportAnalyticsAccess: function () {
        return  this.props.moduleData.canUserEditThisModule(this.props.user.userId) && (this.props.user.canAddClassroomModules() || this.props.user.canAddClassroomBatch() || this.props.user.canDeliverClassroomModules() || this.props.user.canViewClassroomModules())
    },

    hasViewBatchDetailsAccess: function () {
        return  this.props.moduleData.canUserEditThisModule(this.props.user.userId) && (this.props.user.canAddClassroomModules() || this.props.user.canAddClassroomBatch()  || this.props.user.canViewClassroomModules() || this.props.user.canDeliverClassroomModules())
    },
});

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshModule: (data) => dispatch(setRefreshModule(data)),
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data)),
})

SkilltronUI.view.skilldetail.ClassroomBatchesView = connect(null, mapDispatchToProps)(ClassroomBatchesView);
