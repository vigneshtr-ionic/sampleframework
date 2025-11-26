Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.module");
import getErrorMessage from '../../../errors/baseErrorCode'
import { ApprovalWorkflowRequestType, ApprovalWorkflowStatus } from '../../../model/enum/ApprovalWorkflowEnum';
import { exportInvalidUserAsExcel, getColumnsForExport, getExcelDataToExport, getInactiveAndEnrolledUsers, showInValidUsersAlert } from '../../../helpers/ExportInvalidUsersWithReasonHelper';
import VersionModalViewType from '../../../model/enum/VersionModalViewType';
import { raiseRequestForUserBulk } from "../../corporate/approvalWorkflow/ApprovalWorkflowEntityMappingHelper";
import { isLearnerAdditionAllowed } from '../../versioning/helper/VersioningHelper';
import ModuleAudienceAction from '../../../model/enum/ModuleAudienceAction';
import WhatsAppNotificationHelper from '../../../helpers/Trainer/WhatsAppNotificationHelper';
import InfoIconTooltip from '../../../components/InfoIconTooltip';

SkilltronUI.view.module.ModuleAnalyticsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.SearchWidgetUdfRefreshMixin, SkilltronUI.mixin.ProgressExportMixin, SkilltronUI.mixin.ProgressOperationMixin],
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object,
        moduleData: React.PropTypes.object,
        canEdit: React.PropTypes.bool,
        pageSize: React.PropTypes.number,
        onRefresh: React.PropTypes.func,
        updateKey: React.PropTypes.number,
        onModuleProgressUpdate: React.PropTypes.func,
        isPublishInProcess: React.PropTypes.bool,
        moduleMirror: React.PropTypes.object,
        isNavigatedFromTrainerSkillsViewV2: React.PropTypes.bool,
    },

    VIEW_STATE: {
        ANALYTICS_GRID: 1,
        USER_SELECTION: 2,
        USER_IMPORT: 3,
        IMPORT_CONFIRMATION: 4,
        BULK_USER_UNENROLLMENT: 5
    },

    EMAIL_TYPE_ID: {
        MODULE_COMPLETION_REMINDER: 48
    },

    getDefaultProps: function () {
        return {
            pageSize: 25,
            ctrCls: "",
            onRefresh: Utils.emptyFn,
            updateKey: 0,
            onModuleProgressUpdate: Utils.emptyFn,
            isPublishInProcess: false,
            moduleMirror: {},
            isNavigatedFromTrainerSkillsViewV2: false,
            showAddLearnerToLatestVersionView: Utils.emptyFn
        };
    },

    componentDidMount: function () {
        this.getModuleAnalytics();
        const { user, moduleData } = this.props;
        if (user.isWhatsAppNotificationEnabled() && moduleData.isSelfPaced()) {
            WhatsAppNotificationHelper.getSelfPacedModuleWhatsAppReminderConfig().then(
                (isEnabled) => {
                    this.setState({
                        enableWhatsAppRemainderOption: isEnabled,
                    });
                }
            );
        }
        let me = this;
        var getEmailDetail = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/emailsettings/getEmailPreferenceDetail/{0}"
                .format(this.EMAIL_TYPE_ID.MODULE_COMPLETION_REMINDER)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var emailPreferenceDetail = JSON.parse(data);
                me.setState({
                    isReminderEmailEnabled: emailPreferenceDetail.isEnabled
                })
            }
        });
        getEmailDetail.submitRequest();
    },

    componentWillReceiveProps: function (nextProps) {
        var me = this;
        if (this.props.updateKey !== nextProps.updateKey) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
                viewState: this.VIEW_STATE.ANALYTICS_GRID, // 1 - Analytics grid 2 - User Selection 3 - User Import 4 - User save or import Confirmation  5 - Bulk user unenrollment view
                moduleUserProgressDetails: [],
                totalCount: 0,
                totalUserCount: 0,
                selectedRecords: {
                    ids: [],
                    completionCount: 0
                },
                updateKey: new Date().valueOf(),
                showConfirmationAlert: false,
                selectedAction: ModuleAudienceAction.NO_ACTION,
                inviteesListParsingInProgress: false,
                selectedLearners: [],
                isDataLoading: false,
                sortColumn: "",
                sortOrder: Skilltron.model.SortOrder.ASC,
                searchData: {},
                selectedView: 1,
                modifiedDueDate: null,
                completionStatus: Skilltron.model.ModuleCompletionStates.ALL,
                isDownloading: false,
                analyticsCount: {
                    completed: 0,
                    inprogress: 0,
                    notStarted: 0,
                    total: 0
                },
                drilldownComponentKey: new Date().valueOf(),
                showAdditionalNotifyOptions: false,
                showImportExportBtnOptions: false,
                inactiveUserIdsList:[],
                activeUserIdsList:[]
            }, me.getModuleAnalytics)
        }
    },

    getInitialState: function () {
        return {
            viewState: this.VIEW_STATE.ANALYTICS_GRID, // 1 - Analytics grid 2 - User Selection 3 - User Import 4 - User save or import Confirmation  5 - Bulk user unenrollment view
            moduleUserProgressDetails: [],
            userSelectedValues: [],
            totalCount: 0,
            totalUserCount: 0,
            currentPaginationIndex: 1,
            selectedRecords: {
                ids: [],
                completionCount: 0,
            },
            updateKey: new Date().valueOf(),
            showConfirmationAlert: false,
            selectedAction: ModuleAudienceAction.NO_ACTION,
            inviteesListParsingInProgress: false,
            selectedLearners: [],
            isDataLoading: false,
            sortColumn: "",
            sortOrder: Skilltron.model.SortOrder.ASC,
            searchData: {},
            selectedView: 1,
            modifiedDueDate: null,
            completionStatus: Skilltron.model.ModuleCompletionStates.ALL,
            isDownloading: false,
            analyticsCount: {
                completed: 0,
                inprogress: 0,
                notStarted: 0,
                total: 0,
            },
            drilldownComponentKey: new Date().valueOf(),
            showAdditionalNotifyOptions: false,
            showImportExportBtnOptions: false,
            canFetchAnalytics: false,
            selectedBulkView: 0, // 1 - Unenroll, 2 - Reset . Used in the Bulk unenroll/reset of Learners.
            invalidUsersToExport: [],
            inactiveUserIdsList: [],
            activeUserIdsList: [],
            enableWhatsAppRemainderOption: false,
            isReminderEmailEnabled: true
        };
    },

    showFetchingMessage: function () {
        var infoFetchMessage = S.getLocaleText("moduleDetailedView.moduleAnalytics.fetchingModuleAnalytics");
        return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 class-room-view"
                                               iconCls="icon-module2"
                                               displayMsg={infoFetchMessage}
                                               displayAddBtn={false}/>;
    },

    showEmptyData: function () {
        return this.renderModuleAnaltyicsGrid();
    },

    showData: function () {
        const viewStateRenderMap = {
            [this.VIEW_STATE.ANALYTICS_GRID]: () => this.renderModuleAnaltyicsGrid(),
            [this.VIEW_STATE.USER_SELECTION]: () => this.renderUserSelection(),
            [this.VIEW_STATE.USER_IMPORT]: () => this.renderUsersImport(),
            [this.VIEW_STATE.IMPORT_CONFIRMATION]: () => this.renderUserSaveOrImportConfirmation(),
            [this.VIEW_STATE.BULK_USER_UNENROLLMENT]: () => this.renderBulkView()
        };
        return viewStateRenderMap[this.state.viewState]();
    },


    renderUserAddFromEmptyScreen: function () {
        this.setState({
            viewState: this.VIEW_STATE.USER_SELECTION

        }, function () {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE //renderUserSelection is part of the show data method so making it available here and resetting on cancel
            });
        });
    },

    isReminderEnabled: function () {
        var enableReminderBtn = (this.isOnProgressState() && this.state.selectedRecords.ids.length > 0);
        return enableReminderBtn;
    },

    isOnProgressState: function () {
        return (this.state.completionStatus === Skilltron.model.ModuleCompletionStates.NOT_STARTED ||
            this.state.completionStatus === Skilltron.model.ModuleCompletionStates.INPROGRESS);
    },

    goToAnalyicsView: function (activity, defaultToActivityAnalytics) {
        this.props.onAnalyticsClick(activity, defaultToActivityAnalytics)
    },

    renderModuleAnaltyicsGrid: function () {
        var btnCls = (!this.props.user.canPublishSelfPacedModules()) ? " hide" : "", i = 1;
        var gridCls = (this.state.showDueChange) ? " with-selector" : "";
        var activityAnalyticsSection = "", children = "", resultCount = 0;
        var buttons = [];

        switch (this.state.selectedView) {
            case 1:
                resultCount = this.state.analyticsCount.total;
                break;
            case 2:
                resultCount = this.state.analyticsCount.notStarted;
                break;
            case 3:
                resultCount = this.state.analyticsCount.inprogress;
                break;
            case 4:
                resultCount = this.state.analyticsCount.completed;
                break;
        }

        if (this.props.moduleData.isSelfPaced()) {
            activityAnalyticsSection =
                <div className="tab-table-ctr activity-wise-analytics-ctr col-xs-12 col-sm-10 col-sm-offset-1">
                    <div className="activity-list-heading">
                        <div className="heading-ctr">
                            {S.getLocaleText("moduleDetailedView.moduleAnalytics.activitywiseCompletion")}
                            <span>
                                {S.getLocaleText("moduleDetailedView.moduleAnalytics.activityOverview")}
                            </span>
                        </div>
                        {this.state.analyticsCount.total > 0
                            ?<AppButton buttonCls="analytics-export-btn" clickHandler={this.exportModuleActivityAnalysis} buttonLabel={S.getLocaleText("moduleDetailedView.completionReportAnalysis.exportbtn")}/>
                            :""
                        }
                    </div>
                    <SkilltronUI.view.organizationalanalytics.SelfPacedModuleLevelDrilldown
                        user={this.props.user}
                        serviceUrl={"api/module/getActivityWiseCompletionAnalytics"}
                        key={this.state.drilldownComponentKey}
                        canFetchAnalytics={this.state.canFetchAnalytics}
                        onAnalyticsClick={this.goToAnalyicsView}
                        serviceParams={{moduleId: this.props.moduleData.moduleId}}
                        selfpacedModuleData={this.props.moduleData}/>
                </div>;
        }
        if (this.props.isPublishInProcess) {
            buttons = [
                <div className={"reload-btn"}
                    key={i++}
                    onClick={this.state.isDataLoading ? Utils.emptyFn : this.reloadData}>
                    <AppIcon
                        isNewIcon={true}
                        ctrCls={"{0}".format(this.state.isDataLoading ? "disabled" : "")}
                        iconCls="corp-refresh-icon"/>
                </div>,
                <div className={"publish-msg"} key={i++}>
                    <div className="loading-spinner"/>
                    {S.getLocaleText("moduleDetailedView.moduleAnalytics.processInProgress")}
                </div>
            ]
        }
        else {
            var disabledCls = this.state.selectedRecords.ids.length > 0 ? "" : "disabled";
            var overlayElement =
                (this.state.showAdditionalNotifyOptions) ? <div className={"menu-action-overlay"}/> : "";

            buttons = [
                this.getUserWiseListingDropdown(),
                <div className={"input-group reminder-btn " + disabledCls} key={i++}>
                    <div className={"action-heading"}>
                        {this.renderAdditionalNotifyOptions()}
                    </div>
                    {overlayElement}
                </div>
            ];
            if (this.props.moduleData.isSelfPaced()) {
                var reloadButton = (
                    <div
                        className={"reload-btn"}
                        key={i++}
                        onClick={this.state.isDataLoading ? Utils.emptyFn : this.reloadData}
                    >
                        <AppIcon
                            isNewIcon={true}
                            ctrCls={"{0}".format(this.state.isDataLoading ? "disabled" : "")}
                            iconCls="corp-refresh-icon"
                        />
                    </div>
                );
                buttons.unshift(reloadButton);
            }
        }

        if ((this.props.moduleData.isSelfPaced() || this.props.moduleData.isMOOCMOdule()) && !this.props.isPublishInProcess) {
            overlayElement =
                (this.state.showImportExportBtnOptions) ? <div className={"menu-action-overlay"}/> : "";
            children = (
                <div className={"input-group import-export-button"}>
                    <div className={"action-heading"}>
                        {this.renderImportExportOptions()}
                    </div>
                    {overlayElement}
                </div>
            );
        }
        var additionalUserFilters = [{
            type: "list",
            key: "userStatus",
            label: S.getLocaleText("moduleDetailedView.moduleAnalytics.userStatus"),
            multiSelect: false,
            options: Skilltron.model.User.getUserStatusOptions()
        }];

        let userRowsData = this.state.moduleUserProgressDetails;
        if(this.props.moduleData.isMOOCMOdule()){
            userRowsData = this.state.moduleUserProgressDetails.map(s=> {
                s.isSelectable = ()=> s.userStatus?.toLowerCase() === "active";
                return s
            } );
        }

        /* <AppButton buttonLabel="Notify" buttonCls={"action " + btnCls}
                               buttonData={4} key={i++}
                               buttonIconCls="icon-emailsettings" clickHandler={this.showConfirmationAlert}
                               disabled={this.state.selectedRecords.ids.length === 0 || this.state.isDataLoading}/>*/
        return (
            <div className={"col-xs-12 module-analytics " + this.props.ctrCls}>
                <Scrollbars className="activity-wise-analytics-scroll" onScroll={this.setAnalyticsFetchState}>
                <div className={"col-xs-12 col-sm-10 col-sm-offset-1 module-analytics-container"}>
                    <div className={"user-wise-analytics"}>
                        <div className={"report-header"}>
                            <div className="heading">
                                {this.getTabHeading()}
                            </div>
                            {buttons}
                        </div>
                        <div className={"analytics-user-search-filter"}>
                            <SkilltronUI.util.UserSearchFilter key="analytics-user-search-filter"
                                                               additionalUserFilters={additionalUserFilters}
                                                               isSearchInProgress={this.state.isDataLoading}
                                                               onSearch={this.onSearch}
                                                               toIncludeTeamFilter={true}
                                                               user={this.props.user}/>
                        </div>
                        <div className={"user-completion-listing"}>
                            <SkilltronUI.util.SearchWidgetV2 key={this.state.updateKey}
                                                             currentPaginationIndex={this.state.currentPaginationIndex}
                                                             rowsData={userRowsData}
                                                             nonSelectable={(this.props.moduleData.isMOOCMOdule() && !this.isOnProgressState())}
                                                             totalCount={this.state.totalCount}
                                                             columns={this.getAnalyticsColumns()}
                                                             identifierColumn="userId"
                                                             ctrCls={"col-xs-12 no-padding " + gridCls}
                                                             editable={false}
                                                             hideBottomButtons={true}
                                                             deletable={false}
                                                             onRowChecked={this.onRecordSelection}
                                                             searchable={false}
                                                             pageLoadingState={this.state.loadingState}
                                                             isPagingNeeded={true}
                                                             onPageIndexChange={this.handlePageIndexChange}
                                                             pagingType={Skilltron.model.PagingType.NUMBERED}
                                                             isProcessing={this.state.isDataLoading}
                                                             onSortChange={this.handleSortChange}
                                                             serverSideSorting={true}
                                                             serverSidePaging={true}
                                                             pageSize={this.props.pageSize}
                                                             onFetchAllRecordsForSelection={this.getAllUserIdsForSelection}
                                                             onClearAllSelection={this.onClearAllSelection}
                                                             displayTime={Skilltron.app.AppHelper.includeTimeInDateField(this.props.user.applicationSettings)}
                                                    >
                                {children}
                            </SkilltronUI.util.SearchWidgetV2>
                        </div>
                    </div>
                </div>
                {activityAnalyticsSection}
                {this.renderDueSelector()}
                {this.renderUnenrollWarning()}
                {this.renderConfirmationAlert()}
                </Scrollbars>
            </div>);
    },

    setAnalyticsFetchState: function () {
        if (!this.state.canFetchAnalytics) {
            this.setState({
                canFetchAnalytics: true
            });
        }
    },

    exportModuleActivityAnalysis: function(){
        var me = this;
        var request = Utils.extend({});

        request.displayTime = Skilltron.app.AppHelper.includeTimeInDateField(me.props.user.applicationSettings);
        request.workSheetName = S.getLocaleText("moduleDetailedView.completionReportAnalysis.workSheetName");
        request.moduleName = this.props.moduleData.name;
        request.timezoneOffsetInMins = new Date().getTimezoneOffset();
        request.contentLanguages = Skilltron.app.AppHelper.getLanguageOptions();
        request.analyticsRequest = {
            moduleId: this.props.moduleData.moduleId
        };
        request.fileName = "{0}-{1}-{2}.xlsx".format(me.props.moduleData.name, S.getLocaleText("moduleDetailedView.completionReportAnalysis.downloadReportName"), moment().format('YYYY-MM-DD'));
        this.getExcelExport("exportModuleActivityAnalytics", request);
    },

    getTabHeading: function () {
        var textToRender = "";
        switch (this.state.completionStatus) {
            case Skilltron.model.ModuleCompletionStates.ALL:
                textToRender = S.getLocaleText("moduleDetailedView.moduleAnalytics.overAllCompletionHeader").format(this.state.totalUserCount,
                    (this.state.totalUserCount === 1) ? S.getLocaleText("common.learner")
                        : S.getLocaleText("common.learners"))
                break;
            case Skilltron.model.ModuleCompletionStates.NOT_STARTED:
                textToRender = (this.state.totalUserCount === 1) ?
                    S.getLocaleText("moduleDetailedView.moduleAnalytics.notStartedHeader._singleUser").format(this.state.analyticsCount.notStarted) :
                    S.getLocaleText("moduleDetailedView.moduleAnalytics.notStartedHeader._multipleUsers").format(this.state.analyticsCount.notStarted, this.state.totalUserCount);
                break;
            case Skilltron.model.ModuleCompletionStates.INPROGRESS:
                textToRender = (this.state.totalUserCount === 1) ?
                    S.getLocaleText("moduleDetailedView.moduleAnalytics.inProgressHeader._singleUser").format(this.state.analyticsCount.inprogress) :
                    S.getLocaleText("moduleDetailedView.moduleAnalytics.inProgressHeader._multipleUsers").format(this.state.analyticsCount.inprogress, this.state.totalUserCount);
                break;
            case Skilltron.model.ModuleCompletionStates.COMPLETED:
                textToRender = (this.state.totalUserCount === 1) ?
                    S.getLocaleText("moduleDetailedView.moduleAnalytics.completedHeader._singleUser").format(this.state.analyticsCount.completed) :
                    S.getLocaleText("moduleDetailedView.moduleAnalytics.completedHeader._multipleUsers").format(this.state.analyticsCount.completed, this.state.totalUserCount);
                break;
        }
        return textToRender;
    },

    getAdditionalNotifyOptions: function () {
        let isTrainerCompletionMarkingEnabled = false;
        const isSelfpacedModule = this.props.moduleData.isSelfPaced();
        const isMoocModule = this.props.moduleData.isMOOCMOdule();
        const user = this.props.user;
        let btnCls = "";
        const { inactiveUserIdsList = [], activeUserIdsList = [] } = this.state;
        const isInactiveUserOnlySelected = isSelfpacedModule && inactiveUserIdsList.length > 0 && activeUserIdsList.length === 0;
        const {
            SEND_EMAIL_REMAINDER_NEW,
            SEND_APP_NOTIFICATION,
            SEND_SMS_REMAINDER,
            SEND_WHATSAPP_REMAINDER
        } = ModuleAudienceAction;
        const {
            enableWhatsAppRemainderOption,
            isDataLoading,
            selectedRecords
        } = this.state;

        if (isSelfpacedModule) {
            btnCls = ( !user.canAddSelfPacedModules() && !user.canPublishSelfPacedModules()) ? " hide" :"";
            isTrainerCompletionMarkingEnabled = user.getPlatformModuleConfiguration().isTrainerModuleCompletionMarkingEnabled();
        } else if (isMoocModule) {
            btnCls = (!user.canAddMoocModules()) ? " hide" :"";
            isTrainerCompletionMarkingEnabled = user.getPlatformModuleConfiguration().isTrainerMoocCompletionMarkingEnabled();
        }

        var disableToolTip = (!this.props.moduleData.isModuleHasCompletableActivities() && !isMoocModule) ? S.getLocaleText("moduleDetailedView.moduleAnalytics.completionerrortooltip") : "";
        var disableCls = (selectedRecords.ids.length === 0 || isDataLoading) ? "disable-action" : "";
        var disableNotificationsCls = (isDataLoading || !this.isReminderEnabled()) ? " disable-action" : "";
        let disableEmailNotificationCls = (isDataLoading || !this.state.isReminderEmailEnabled) ? "disable-action" : "";
        var optionsList = [];
        const disableInactiveUserCls = isInactiveUserOnlySelected ? " disable-action ": "";

        if (isSelfpacedModule) {
            optionsList = [
                <li key="3" className={"option-item list-group-item " + disableCls + btnCls + disableInactiveUserCls}
                    onClick={this.showResetProgressAlert}>
                    <AppIcon iconCls={"icon-reupload"} ctrCls="journey-planner-icon"/>
                    <span className="option-label">
                        {S.getLocaleText("moduleDetailedView.moduleAnalytics.resetModuleButton")}
                    </span>
                </li>,
                <li key="4" className={"option-item list-group-item " + disableCls + btnCls + disableInactiveUserCls}
                    onClick={this.showDueChange}>
                    <AppIcon iconCls={"icon-schedule"} ctrCls="journey-planner-icon"/>
                    <span className="option-label">
                        {S.getLocaleText("moduleDetailedView.moduleAnalytics.changeDueDateButton")}
                    </span>
                </li>,
                <li key="5" className={"option-item list-group-item " + disableCls + btnCls}
                    onClick={this.showUnenrollAlert}>
                    <AppIcon iconCls={"icon-not-allowed"} ctrCls="journey-planner-icon"/>
                    <span className="option-label">
                        {S.getLocaleText("moduleDetailedView.moduleAnalytics.unenrollButton")}
                    </span>
                </li>,
                <li key="1" className={"option-item list-group-item " + disableEmailNotificationCls + disableNotificationsCls + btnCls + disableInactiveUserCls}
                    onClick={this.showConfirmationAlert.bind(null, null, SEND_EMAIL_REMAINDER_NEW)}>
                    <AppIcon iconCls={"icon-email-new"} ctrCls="journey-planner-icon alert-icon"/>
                    <span className="option-label alert-label">
                        {S.getLocaleText("moduleDetailedView.moduleAnalytics.sendReminderEmail")}
                    </span>
                </li>,
                <li key="2" className={"option-item list-group-item " + disableNotificationsCls + btnCls + disableInactiveUserCls}
                    onClick={this.showConfirmationAlert.bind(null, null, SEND_APP_NOTIFICATION)}>
                    <AppIcon iconCls={"icon-mobile-vibrate"}
                        isNewIcon={true}
                        ctrCls="journey-planner-icon alert-icon"/>
                    <span className="option-label alert-label">
                        {S.getLocaleText("moduleDetailedView.moduleAnalytics.sendAppNotification")}
                    </span>
                </li>];
        }
        else if (isMoocModule) {
            optionsList = [<li key="1" className={"option-item list-group-item " + disableNotificationsCls + btnCls}
                               onClick={this.showConfirmationAlert.bind(null, null, SEND_EMAIL_REMAINDER_NEW)}>
                    <AppIcon iconCls={"icon-email-new"} ctrCls="journey-planner-icon alert-icon"/>
                    <span className="option-label alert-label">
                        {S.getLocaleText("moduleDetailedView.moduleAnalytics.sendReminderEmail")}
                    </span>
                </li>,
                <li key="2"
                    className={"option-item list-group-item " + disableNotificationsCls + btnCls}
                    onClick={this.showConfirmationAlert.bind(null, null, SEND_APP_NOTIFICATION)}>
                    <AppIcon iconCls={"icon-mobile-vibrate"}
                        isNewIcon={true}
                        ctrCls="journey-planner-icon alert-icon"/>
                    <span className="option-label alert-label">
                        {S.getLocaleText("moduleDetailedView.moduleAnalytics.sendAppNotification")}
                    </span>
                </li>];
        }

        if (isTrainerCompletionMarkingEnabled && this.isOnProgressState()) {
            const {
            moduleData,
            } = this.props;

            const isModuleWithoutCompletableActivities =
            !moduleData.isModuleHasCompletableActivities() && !isMoocModule;

            const hasESignatureTemplate = moduleData?.eSignatureTemplate !== null;

            const isMarkCompletionDisabled =
                isInactiveUserOnlySelected ||
                isModuleWithoutCompletableActivities ||
                !this.isReminderEnabled() ||
                this.state.isDataLoading ||
                hasESignatureTemplate;
            
            const completionFunc = !isMarkCompletionDisabled ? this.showCompletionMarkingAlert : Utils.emptyFn;

            var disableCompletionCls = isMarkCompletionDisabled ? " disable-action " : "";
            optionsList.splice(0, 0, <li key="6"
                                         className={"option-item list-group-item complete-mark-item " + disableCompletionCls + btnCls}
                                         onClick={completionFunc} title={disableToolTip}>
                <AppIcon iconCls={"icon-right-new"} ctrCls="journey-planner-icon alert-icon"/>
                <span className="option-label alert-label">
                    {S.getLocaleText("moduleDetailedView.moduleAnalytics.markascompletedlabel")}
                </span>
            </li>)
        }

        if (isSelfpacedModule) {
            if(user.isSMSNotificationsEnabled()) {
                optionsList.push(
                    <li key="7" className={"option-item list-group-item " + disableNotificationsCls + btnCls + disableInactiveUserCls}
                        onClick={this.showConfirmationAlert.bind(null, null, SEND_SMS_REMAINDER)}>
                        <AppIcon iconCls={"icon-sms-new"} ctrCls="journey-planner-icon alert-icon"/>
                        <span className="option-label alert-label">
                            {S.getLocaleText("moduleDetailedView.moduleAnalytics.sendSMSNotification")}
                        </span>
                    </li>);
            }
            if(user.isWhatsAppNotificationEnabled()) {
                const isWhatsAppOptionDisabled = (isDataLoading || isInactiveUserOnlySelected || !this.isReminderEnabled());
                const itemCls = "option-item list-group-item with-tooltip "+ btnCls + (isWhatsAppOptionDisabled ? " disable-action": enableWhatsAppRemainderOption ? "" : " disabled-option");
                const onWhatsAppOptionClick = (isWhatsAppOptionDisabled || !enableWhatsAppRemainderOption)
                                                ? Utils.emptyFn
                                                : this.showConfirmationAlert.bind(null, null, SEND_WHATSAPP_REMAINDER);
                const whatsAppTooltipCls = isWhatsAppOptionDisabled ? "":"tooltip-dark whatsapp-tooltip"
                optionsList.push(
                        <li key="8"
                            className={itemCls}
                            onClick={onWhatsAppOptionClick}
                        >
                            <AppIcon iconCls={"icon-whatsapp"}
                                isNewIcon={true}
                                ctrCls="whatsapp-icon"/>
                            <span className="option-label alert-label">
                                {S.getLocaleText("moduleDetailedView.moduleAnalytics.sendWhatsAppNotification")}
                            </span>
                            {!isWhatsAppOptionDisabled && !enableWhatsAppRemainderOption &&
                                <InfoIconTooltip
                                    tooltipCls={whatsAppTooltipCls}
                                    tooltipMessage={S.getLocaleText("moduleDetailedView.moduleAnalytics.disabledByAdmin")}
                                />
                            }
                        </li>);
            }
        }

        if (optionsList.length === 0) {
            return "";
        }

        return (
            <ul className={"options-list list-group template-options module-analytics-view"}>
                {optionsList}
            </ul>
        )
    },

    renderAdditionalNotifyOptions: function () {
        var expandedOptions = this.state.showAdditionalNotifyOptions ? this.getAdditionalNotifyOptions() : "";
        var disabledCls = this.state.selectedRecords.ids.length > 0 ? "" : "disabled";
        const isSelfpacedModule = this.props.moduleData.isSelfPaced();
        const isMoocModule = this.props.moduleData.isMOOCMOdule();
        let btnCls = "";

        if (isSelfpacedModule) {
            btnCls = ( !this.props.user.canAddSelfPacedModules() && !this.props.user.canPublishSelfPacedModules()) ? " hide" :"";
        } else if (isMoocModule) {
            btnCls = (!this.props.user.canAddMoocModules()) ? " hide" :"";
        }

        return (
            <div
                className={"options-button-container corp-template-options-container Select {0} {1} {2}".format(this.state.showAdditionalNotifyOptions ? 'is-open' : '', disabledCls, btnCls)}
                onClick={this.toggleTemplateOptions} onBlur={this.closeTemplateOptions} tabIndex={0}>
                <div className={"Select-control"}>
                    <div className={"Select-multi-value-wrapper"}>
                        <div className="Select-placeholder">
                            {S.getLocaleText("moduleDetailedView.moduleAnalytics.moduleActions")}
                        </div>
                        <div className={"Select-arrow-zone"}><span className={"Select-arrow"}/></div>
                    </div>
                </div>
                {expandedOptions}
            </div>
        )
    },

    getImportExportOptions: function () {
        let disableCls = "",btnCls = "";
        const me=this;
        const isSelfpacedModule = this.props.moduleData.isSelfPaced();
        const isMoocModule = this.props.moduleData.isMOOCMOdule();
        const isHostedModule = (this.props.moduleData.isHostedModule || this.props.moduleData.hostedModuleInfo != null)
        if (isSelfpacedModule) {
            btnCls = ( !this.props.user.canAddSelfPacedModules() && !this.props.user.canPublishSelfPacedModules()) ? " hide" :"";
        } else if (isMoocModule) {
            btnCls = (!this.props.user.canAddMoocModules()) ? " hide" :"";
        }
        const ctrCls = "option-item list-group-item " + disableCls + btnCls;
        const onBulkUnEnroll = ()=> {
            me.setState({
                selectedBulkView: 1
            }, me.promptForBulkUsersFileSelection)
        }
        const onBulkReset = () => {
            me.setState({
                selectedBulkView: 2,
                selectedRecords: {
                    ids: [],
                    completionCount: 0
                },
                inactiveUserIdsList: [],
                activeUserIdsList:[]
            }, me.promptForBulkUsersFileSelection);
        }
        const isModuleLocked = this.props.moduleMirror?.isDueLockNeeded
                                    && this.props.moduleMirror.isFixedDueDate
                                    && this.props.moduleMirror.moduleDueDate
                                    && moment().isAfter(moment(this.props.moduleMirror.moduleDueDate));
        const lockedModuleTooltipText = isModuleLocked ? S.getLocaleText("moduleDetailedView.moduleAnalytics.disableAddLearnerButton") : "";

        const optionsConfig = [{
                ctrCls,
                key: "addLearner",
                iconCls:"icon-add-learner",
                isNewIcon: true,
                label: S.getLocaleText("moduleDetailedView.moduleAnalytics.addLearnersButton"),
                disabled: isModuleLocked || isHostedModule,
                onLabelClick: this.showLearnerAddPanel,
                isDownloadable: false,
                tooltipText: lockedModuleTooltipText
            },{
                ctrCls,
                key: "importLearner",
                iconCls:"icon-add-learner",
                isNewIcon: true,
                label: S.getLocaleText("moduleDetailedView.moduleAnalytics.importLearnersButton"),
                onLabelClick: () => this.showBulkImportFileSelection(),
                disabled: isModuleLocked || isHostedModule,
                isDownloadable: true,
                onDownload: (e)=> me.downloadExcelTemplate(e),
                tooltipText: lockedModuleTooltipText
            },{
                ctrCls,
                key: "bulkUnenroll",
                iconCls:"icon-remove-learner",
                isNewIcon: true,
                label: S.getLocaleText("moduleDetailedView.moduleAnalytics.bulkUnenrollButton"),
                onLabelClick: onBulkUnEnroll,
                disabled: isMoocModule || false,
                isDownloadable: true,
                onDownload: (e)=> me.exportUserImportTemplateToExcel(e, 1),
                tooltipText: ""
            },{
                ctrCls,
                key: "bulkReset",
                iconCls:"icon-reset",
                isNewIcon: true,
                label: S.getLocaleText("moduleDetailedView.moduleAnalytics.bulkResetButton"),
                onLabelClick: onBulkReset,
                disabled: isMoocModule ||  false,
                isDownloadable: true,
                onDownload: (e)=> me.exportUserImportTemplateToExcel(e, 2),
                tooltipText: ""
            },{
                ctrCls: "option-item list-group-item " + disableCls,
                key: "exportExcel",
                iconCls:"icon-export",
                disabled: (this.state.isDownloading || this.state.analyticsCount.total === 0),
                isNewIcon: true,
                label: S.getLocaleText("common.exportToExcel"),
                onLabelClick: this.onExportClick,
                isDownloadable: false,
                tooltipText: ""
            }
        ];
        const emptyClick = (e) => e.stopPropagation();
        const renderOptions =(option)=>(
            <SkilltronUI.util.Tooltip
                key={option.key}
                message={option.tooltipText}
                ctrCls={"tooltip-dark"}
                position={Skilltron.model.PositionTypes.LEFT}
                hideTooltip={option.disabled || (!option.disabled && !option.tooltipText)}
                withoutWrapper={true}
            >
                <li key={option.key}
                    className={option.ctrCls + (option.disabled ? " disable-list-item" : " selectable-list-item")}
                    onClick={(e) => option.disabled ? emptyClick(e) : option.onLabelClick() }>
                    <AppIcon iconCls={option.iconCls}
                            ctrCls="option-icon"
                            isNewIcon={option.isNewIcon}/>
                    <div className="item-title" >
                        <span className="option-label">
                            {option.label}
                        </span>
                        {option.isDownloadable && (
                            <div className="secondary-item-title"
                                onClick={(e)=> option.disabled ? emptyClick(e) : option.onDownload(e) }>
                                    {S.getLocaleText("moduleDetailedView.moduleAnalytics.downloadTemplateMsg")}
                                    <span>{S.getLocaleText("common.downloadHere")}</span>
                            </div>
                        )}
                    </div>
                </li>
            </SkilltronUI.util.Tooltip>);

        return (
            <ul className={"options-list list-group template-options"}>
                {optionsConfig.map(option=> renderOptions(option))}
            </ul>
        )
    },

    renderImportExportOptions: function () {
        var expandedOptions = this.getImportExportOptions();
        return (
            <div
                className={"options-button-container corp-template-options-container Select {0}".format(this.state.showImportExportBtnOptions ? 'is-open' : '')}
                onClick={this.toggleImportExportBtnOptions} onBlur={this.closeImportExportBtnOptions} tabIndex={0}>
                <div className={"Select-control"}>
                    <div className={"Select-multi-value-wrapper"}>
                        <div className="Select-placeholder">
                            {S.getLocaleText("common.showMore")}
                        </div>
                        <div className={"Select-arrow-zone"}><span className={"Select-arrow"}/></div>
                    </div>
                </div>
                {this.state.showImportExportBtnOptions ? expandedOptions : ""}
            </div>
        )
    },

    promptForBulkUsersFileSelection: function () {
        var allowedFileTypes = ["xls", "xlsx"];
        this.localFileSelectorToUnenroll = new Skilltron.ui.file.LocalFileSelector({
            allowedFileTypes: allowedFileTypes,
            onFileSelectChange: this.onLocalFileSelectedInBulk,
            onFileSelectionFailed: this.onFileSelectionFailed
        });
        this.localFileSelectorToUnenroll.openFileBrowser();
    },

    onLocalFileSelectedInBulk: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.processingExcel")});
        var url = "api/module/importUsersForBulkUnenrollFromModule?moduleId={0}".format(this.props.moduleData.moduleId);

        var parseUserListOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(url),
            fileObj: this.localFileSelectorToUnenroll.getFile(),
            callback: function (parseResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                var parsedResult = JSON.parse(result);

                if (parsedResult !== "[]" && parsedResult.message !== "[]") {
                    var resultUsers = JSON.parse(parsedResult), users = [];
                    resultUsers.usersToUnenroll.forEach(function (userData,index) {
                        if( userData.userStatus === 1 ) {
                            userData.index=index;
                            users.push(userData);
                        }
                    });

                    me.setState({
                        users: users,
                        uploadedUsersCount: resultUsers.uploadedUsersCount,
                        viewState: me.VIEW_STATE.BULK_USER_UNENROLLMENT
                    });
                } else {
                    me.setState({
                        viewState: me.VIEW_STATE.ANALYTICS_GRID
                    },
                    function () {
                        Skilltron.app.AppHelper.showUserAlert({messageText:
                            S.getLocaleText("learningTeams.emptyDataMsg")})
                    });
                }
            }
        });
        parseUserListOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
            }
        });

    },


    downloadExcelTemplate: function (e) {
        e.stopPropagation();
        var excelTemplateUrl = Skilltron.app.AppHelper.getServerUrl("api/account/getModuleUserImportTemplate");
        Skilltron.app.SimpleFileHelper.downloadUrlAsFile(excelTemplateUrl);
    },

    exportUserImportTemplateToExcel: function (e,value) {
        e.stopPropagation();
        var excelColumns =  [
                                {
                                    fieldName: 'userName',
                                    fieldDisplayName: S.getLocaleText("common.userName")
                                },
                                {
                                    fieldName: 'userEmail',
                                    fieldDisplayName: S.getLocaleText("common.userEmail")
                                }
                            ];

        var excelRows = [{
            userName: "",
            userEmail: ""
        }];
        var exportRequest = {
            excelFields: excelColumns,
            data: excelRows,
            workSheetName: (value === 1) ? "Excel-Template-For-Unenroll-users-from-module" : "Excel-Template-For-Reset-users-from-module"
        };

        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(exportRequest),
            callback: function (data) {
                var fileData = [data];
                var fileName = (value === 1) ? "Excel-Template-For-Unenroll-users-from-module.xlsx" : "Excel-Template-For-Reset-users-from-module.xlsx";
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
            }
        });
        exportRequest.submitRequest({responseType: "arraybuffer"});
    },

    toggleImportExportBtnOptions: function () {
        this.setState({
            showImportExportBtnOptions: !this.state.showImportExportBtnOptions
        });
    },

    closeImportExportBtnOptions: function (e) {
        e.stopPropagation();
        this.setState({
            showImportExportBtnOptions: false
        });
    },

    toggleTemplateOptions: function () {
        this.setState({
            showAdditionalNotifyOptions: !this.state.showAdditionalNotifyOptions
        });
    },

    closeTemplateOptions: function (e) {
        e.stopPropagation();
        this.setState({
            showAdditionalNotifyOptions: false
        });
    },

    sendAppNotificationsToUsers: function () {
        this.hideConfirmationAlert();
        var userIds = this.props.moduleData.isMOOCMOdule() ? this.state.selectedRecords.ids : this.state.activeUserIdsList;
        var learnerText = userIds.length === 1 ? S.getLocaleText("common.learner") : S.getLocaleText("common.learners");
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.moduleAnalytics.triggeringMobileNotification").format(learnerText)
        });
        var moduleChangeObj = {
            moduleId: this.props.moduleData.moduleId,
            moduleType: this.props.moduleData.moduleType,
            userIds: userIds
        };
        var sendAppNotificationRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/sendReminderNotificationToUnCompletedLearners"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(moduleChangeObj),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        sendAppNotificationRequest.submitRequest();
    },

    reloadData: function () {
        this.props.onRefresh();
    },

    markModuleCompletion: function () {
        const isMoocModule = this.props.moduleData.isMOOCMOdule();
        var userIds = isMoocModule ? this.state.selectedRecords.ids : this.state.activeUserIdsList;
        this.hideConfirmationAlert();
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.moduleAnalytics.markingcompletion")
        });
        var remainingUsersCount = this.getRemainingUserCountOfCurrentState();
        var moduleChangeObj = {
            moduleId: this.props.moduleData.moduleId,
            userIds: userIds,
            skillId: this.props.moduleData.skillId
        };
        var me = this;

        var apiUrl = "api/module/markModuleCompletionForUsers";

        var activityCompletionNotes = <div className={"activity-completion-points"}>
            <div className={"alert-heading"}>
                {S.getLocaleText("moduleDetailedView.moduleAnalytics.completionalertmsghead2")}
            </div>
            <div className={"alert-points"}>
                <ul>
                    <li>{S.getLocaleText("moduleDetailedView.moduleAnalytics.completionalertmsgpoint3")}</li>
                </ul>
            </div>
            <div className={"last-note"}>
                {S.getLocaleText("moduleDetailedView.moduleAnalytics.lastnote")}
            </div>
            <div>
                {S.getLocaleText("moduleDetailedView.moduleAnalytics.addUsersInBackgroundMsg")}
            </div>
        </div>

        if (isMoocModule) {
            apiUrl = "api/module/markMoocModuleCompletionForUsers";
            activityCompletionNotes = <div className={"last-note"}>
                {S.getLocaleText("moduleDetailedView.moduleAnalytics.completionleaderboardmsg")}
            </div>;
        }

        var markingCompletionOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(moduleChangeObj),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"completion-alert full-app-overlay"}>
                        <div className={"corp-user-confirm-box"}>
                            <div className={"alert-heading"}>
                                {S.getLocaleText("moduleDetailedView.moduleAnalytics.completionalertmsghead1")}
                            </div>
                            <div className={"alert-points"}>
                                <ul>
                                    <li>{S.getLocaleText("moduleDetailedView.moduleAnalytics.completionalertmsgpoint1")}</li>
                                    <li>{S.getLocaleText("moduleDetailedView.moduleAnalytics.completionalertmsgpoint2")}</li>
                                </ul>
                            </div>
                            {activityCompletionNotes}
                            <div className="buttons-container">
                                <AppButton buttonCls="new-btn submit-btn "
                                           clickHandler={function () {
                                               Skilltron.app.AppHelper.hideUserAlert()
                                           }} buttonLabel={"common.okayButton"}/>
                            </div>
                        </div>
                    </SkilltronUI.util.LocalizedOverlay>)
                });
                me.setState({
                    selectedRecords: {
                        ids: [],
                        completionCount: 0
                    },
                    completionStatus: (remainingUsersCount === 0) ? Skilltron.model.ModuleCompletionStates.ALL : me.state.completionStatus,
                    selectedView: (remainingUsersCount === 0) ? 1 : me.state.selectedView,
                    drilldownComponentKey: new Date().valueOf(),
                    inactiveUserIdsList: [],
                    activeUserIdsList:[]
                }, function () {
                    me.getModuleAnalytics(true, true);
                    me.props.onModuleProgressUpdate();
                });
            }
        });
        markingCompletionOperation.submitRequest();
    },

    sendReminderEmailToUsers: function () {
        this.hideConfirmationAlert();
        var userIds = this.props.moduleData.isMOOCMOdule() ? this.state.selectedRecords.ids : this.state.activeUserIdsList;
        var learnerText = userIds.length === 1 ? S.getLocaleText("common.learner") : S.getLocaleText("common.learners");
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.moduleAnalytics.triggeringReminderEmail").format(learnerText)
        });
        var moduleChangeObj = {
            moduleId: this.props.moduleData.moduleId,
            userIds: userIds
        };
        var apiUrl = "api/module/sendReminderEmailToUnCompletedLearners";
        if (this.props.moduleData.isMOOCMOdule()) {
            apiUrl = "api/module/sendMoocModuleCompletionReminder";
        }

        var sendReminderEmailToUsersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(moduleChangeObj),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        sendReminderEmailToUsersOperation.submitRequest();
    },

    sendSMSNotificationsToUsers: function () {
        this.hideConfirmationAlert();
        var userIds = this.props.moduleData.isMOOCMOdule() ? this.state.selectedRecords.ids : this.state.activeUserIdsList;
        var learnerText = userIds.length === 1 ? S.getLocaleText("common.learner") : S.getLocaleText("common.learners");
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.moduleAnalytics.triggeringSMSNotification").format(learnerText)
        });
        var moduleChangeObj = {
            moduleId: this.props.moduleData.moduleId,
            userIds: userIds
        };
        var smsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/sendReminderSMSNotificationToUnCompletedLearners"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(moduleChangeObj),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        smsOperation.submitRequest();
    },

    onClearAllSelection: function () {
        this.setState({
            selectedRecords: {
                ids: [],
                completionCount: 0
            },
            inactiveUserIdsList: [],
            activeUserIdsList:[]
        });
    },

    onExportClick: function () {
        var me = this;
        var request = Utils.extend({});
        var limit = this.props.pageSize,
            offset = ((this.state.currentPaginationIndex || 1) - 1) * limit,
            searchData = this.state.searchData;
        request.displayTime = Skilltron.app.AppHelper.includeTimeInDateField(me.props.user.applicationSettings);
        request.workSheetName = S.getLocaleText("moduleDetailedView.moduleAnalytics.workSheetName");
        request.moduleName = this.props.moduleData.name;
        request.timezoneOffsetInMins = new Date().getTimezoneOffset();
        request.moduleType = this.props.moduleData.moduleType;
        request.completionStatus = this.state.completionStatus;
        request.excelColumns = this.getExcelColumns();
        request.analyticsRequest = {
            limit: -1,
            offset: 0,
            sortBy: this.state.sortColumn.split("_") || [],
            order: this.state.sortOrder || Skilltron.model.SortOrder.ASC,
            completionStatus: this.state.completionStatus,
            moduleType: this.props.moduleData.moduleType,
            moduleId: this.props.moduleData.moduleId
        };
        request.userSearchRequest = {
            firstName: searchData.firstName,
            lastName: searchData.lastName,
            userId: searchData.userId,
            email: searchData.email,
            searchString: searchData.searchString,
            userStatus : searchData.userStatus,
            userFieldFilters: searchData.userFieldFilters
        }
        request.fileName = "{0}-{1}.xlsx".format(me.props.moduleData.name, moment().format('YYYY-MM-DD'));
        this.getExcelExport("exportModuleAnalytics", request);
    },

    getAllUserIdsForSelection: function (cb) {
        var me = this;
        cb = cb || Utils.emptyFn;
        this.setState({
            isDataLoading: true
        })
        const { searchData = {}} = this.state;
        const isMoocModule = this.props.moduleData.isMOOCMOdule();
        const canIncludeInactiveUsers =  isMoocModule ? false : true;
        const userStatusToInclude = isMoocModule ? 1 : (searchData ? searchData.userStatus : null);
        var getModuleDetailsCompletionReport = new Heuristix.AjaxCaller({
            serviceUrl: this.getModuleAnalyticsUrl({ fetchCount: null, offset: 0, details: false,userStatus : userStatusToInclude, includeInActiveUsers : canIncludeInactiveUsers }),
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var users = JSON.parse(data) || [];
                let activeUserIdsList = [];
                let inactiveUserIdsList = [];
                var totalCount = users && users.length
                var userIds = users.map(function (user) {
                    if(user.user_Status === me.userStatus.ACTIVE){
                        activeUserIdsList.push(user.user_Id)
                    }else{
                        inactiveUserIdsList.push(user.user_Id)
                    }
                   return user.user_Id;
                });
                var selectedRecords = {
                    ids: userIds,
                    completionCount: 0
                };
                if (me.state.completionStatus === Skilltron.model.ModuleCompletionStates.ALL
                    || me.state.completionStatus === Skilltron.model.ModuleCompletionStates.COMPLETED) {
                    selectedRecords.completionCount = me.state.analyticsCount.completed;
                }
                me.setState({
                    isDataLoading: false,
                    selectedRecords: selectedRecords,
                    activeUserIdsList: activeUserIdsList,
                    inactiveUserIdsList: inactiveUserIdsList,
                    totalCount: totalCount
                }, function () {
                    cb(userIds, true);
                });
            }
        });
        getModuleDetailsCompletionReport.submitRequest();
    },

    onSearch: function (searchData) {
        if(searchData?.teamFilters?.length){
            searchData.teamFilterIds = searchData.teamFilters;
            delete searchData.teamFilters;
        }
        if (this.state.isDataLoading) {
            return;
        }
        var userSelectedValues = Skilltron.app.AppHelper.getFilterValues(searchData);
        var me = this;
        this.setState({
            userSelectedValues: userSelectedValues,
            searchData: searchData,
            currentPaginationIndex: 1,
            totalCount: 0
        }, function () {
            me.getModuleAnalytics();
        });
    },

    handlePageIndexChange: function (index) {
        if (this.state.isDataLoading) {
            return;
        }
        var me = this;
        this.setState({
            currentPaginationIndex: index || 1
        }, function () {
            me.getModuleAnalytics();
        });
    },

    handleSortChange: function (column, sortOrder) {
        var me = this;
        this.setState({
            sortColumn: column.key,
            sortOrder: sortOrder,
        }, function () {
            me.getModuleAnalytics();
        });
    },

    renderUserSelection: function () {
        return (
            <div className="col-xs-10 col-xs-offset-1 learner-selection">
                <SkilltronUI.util.UserSelectionWidget
                    key={this.props.moduleData.skillId}
                    ctrCls=""
                    onProcessSelection={this.selectLearners}
                    user={this.props.user}
                    moduleId={this.props.moduleData.moduleId}
                    userIdsToExclude={this.props.moduleData.getAssignmentEvaluatorsToExclude()}
                    proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                    onCancel={this.backToAnalyticsView}
                    toIncludeTeamFilter={true}
                    excludeLockedUsers={true}
                    extraQueryParams={{
                        restrictToMyUsers: this.props.user.isRestrictedAdminUser(),
                        userContexts: [Skilltron.app.AppHelper.UserContexts.LEARNER]
                    }}/>
            </div>
        );
    },

    renderUserSaveOrImportConfirmation: function () {
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    onCancel={this.backToAnalyticsView}
                    onSubmit={this.addSelectedLearnerstoModule}
                    messageText={S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToAddSelectedLearners")}/>
            </SkilltronUI.util.LocalizedOverlay>
        )
    },

    isWorkflowMappedToModule: function() {
        let { approvalWorkflowId, approvalWorkflowRequestType, approvalWorkflowStatus } = this.props.moduleData;
        return approvalWorkflowId
            && approvalWorkflowStatus === ApprovalWorkflowStatus.ACTIVE
            && (approvalWorkflowRequestType === ApprovalWorkflowRequestType.PUSH || approvalWorkflowRequestType === ApprovalWorkflowRequestType.BOTH)
    },

    checkAndAddSelectedLearnerstoModule: function () {
        if(this.isWorkflowMappedToModule()){
            this.addUsersForApproval();
        }
        else {
            this.addSelectedLearnerstoModule();
        }
    },

    addUsersForApproval: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.modulepublish.updatinglearners")
        });

        let { approvalWorkflowId, moduleId, name, moduleCost } = this.props.moduleData;
        let selectedUserIds = this.state.selectedLearners.map(function (learner) {
            return parseInt(learner.userId);
        });
        var payload = {
            workflowId: approvalWorkflowId,
            userIds: selectedUserIds,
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
    },

    addSelectedLearnerstoModule: function () {
        this.setState({
            viewState: this.VIEW_STATE.ANALYTICS_GRID
        }, function () {
            var me = this, selectedUserIds = this.state.selectedLearners.map(function (learner) {
                return parseInt(learner.userId);
            });

            var newPublishConfig = {
                moduleId: this.props.moduleData.moduleId,
                toAllLearnersUnderSkill: false,
                additionalLearnerIds: [],
                selectedLearnerIds: selectedUserIds,
                prerequisiteModuleIds: [],
                moduleDueDate: moment(this.state.modifiedDueDate)
            };
            var apiUrl = "";
            if (selectedUserIds.length > 500) {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("moduleDetailedView.modulepublish.backgroundPublishMsg")
                });
                apiUrl = "addNewLearnersToModuleInThread";
                if (this.props.moduleData.isMOOCMOdule()) {
                    apiUrl = "addNewLearnersToMoocModuleInThread";
                }
                this.addLearnersToModuleAsync(apiUrl, newPublishConfig);
            } else {
                Skilltron.app.AppHelper.showLoadingMask({
                    text: S.getLocaleText("moduleDetailedView.modulepublish.updatinglearners")
                });
                apiUrl = "api/module/addNewLearnersToModule";
                if (this.props.moduleData.isMOOCMOdule()) {
                    apiUrl = "api/module/addNewLearnersToMoocModule";
                }
                this.addLearnersToModule(apiUrl, newPublishConfig);
            }
        });
    },

    addLearnersToModule: function (apiUrl, newPublishConfig) {
        var me = this;
        var publishModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiUrl),
            parameterString: JSON.stringify(newPublishConfig),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.onLearnerAddition(newPublishConfig);
            }
        });
        publishModuleOperation.submitRequest();
    },

    addLearnersToModuleAsync: function (apiUrl, newPublishConfig) {
        this.initiateGenericProcess(newPublishConfig, "ModulePublish-{0}".format(newPublishConfig.moduleId), apiUrl, this.onLearnerAddition.bind(this, newPublishConfig))
    },

    onLearnerAddition: function (newPublishConfig) {
        this.setState({
            completionStatus: Skilltron.model.ModuleCompletionStates.ALL,
            modifiedDueDate: null,
            selectedView: 1,
            drilldownComponentKey: new Date().valueOf()
        }, function () {
            this.getModuleAnalytics(true);
        });
    },


    selectLearners: function (selectedLearners) {
        var selectedLearnersList = [];
        if (this.state.viewState === this.VIEW_STATE.USER_SELECTION) {
            selectedLearnersList = selectedLearners.map(function (learner) {
                return learner;
            });
        } else {
            selectedLearnersList = selectedLearners.map(function (learner) {
                return learner;
            }, this);
        }
        this.setState({
            selectedLearners: selectedLearnersList,
            viewState: this.VIEW_STATE.ANALYTICS_GRID
        }, function () {
            if (!this.isWorkflowMappedToModule() && this.props.moduleData.isSelfPaced()) {
                this.setState({
                    showDueChange: true
                });
            } else {
                this.checkAndAddSelectedLearnerstoModule();
            }
        });
    },

    getSearchWidgetTitleProceedButtonLabel: function (selectedLearnerCount) {
        return S.getLocaleText("common.proceed");
    },

    renderUsersImport: function () {
        var usersForImport = this.state.usersForImport;
        var defaultUsers = this.state.selectedLearners.map(function (learner) {
            return parseInt(learner.userId);
        }), me = this;
        var usersToExclude = this.state.moduleUserProgressDetails.map(function (audience) {
            return audience.userId;
        });
        var evaluatorsToExclude = this.props.moduleData.getAssignmentEvaluatorsToExclude();
        if (usersForImport.length > 0) {
            usersForImport.forEach(function (user) {
                user.isSelectable = function (data) {
                    return (me.props.moduleData.authorUserId !== data.userId) && !usersToExclude.contains(data.userId) && !evaluatorsToExclude.contains(data.userId);
                };

                user.notSelectableReason = function (data) {
                    if (data.userStatus === 2) {
                        return me.props.isNavigatedFromTrainerSkillsViewV2 ? S.getLocaleText("skillDetailedView.creation.pureSkillSelfPacedImportMessage")  : S.getLocaleText("skillDetailedView.creation.selfpacedimportMessage");
                    }
                    if (data.userName.length === 0) {
                        return S.getLocaleText("admin.userAdministration.columnsEmptyAlert");
                    }
                    if (defaultUsers.contains(data.userId) || usersToExclude.contains(data.userId)) {
                        return S.getLocaleText("skillDetailedView.creation.existsWaring");
                    }
                    if (me.props.moduleData.authorUserId === data.userId) {
                        return S.getLocaleText("moduleDetailedView.moduleAnalytics.authorOfModule");
                    }
                    if (evaluatorsToExclude.contains(data.userId)) {
                        return S.getLocaleText("assignmentView.assignmentSettings.evaluatorwarning");
                    }
                    return "";
                };
            });
            var children = [<AppButton buttonLabel={"common.proceed"} buttonCls="action use-btn"
                                       key={2} clickHandler={this.selectLearners.bind(null, this.state.usersForImport)}
            />]
            return (<div
                className={"col-xs-12  col-sm-offset-1 col-lg-10 module-analytics  user-import"}>
                <SkilltronUI.util.SearchWidget ctrCls={"user-import-listing static-widget"}
                                               rowsData={this.state.usersForImport}
                                               identifierColumn="userId"
                                               needHorizontalScroll={true}
                                               onRecordSetRendered={this.fetchAndUpdateUDFValuesForUsers}
                                               isPagingNeeded={true}
                                               allowMultiSelect={false}
                                               nonSelectable={true}
                                               searchable={false}
                                               serverSidePaging={false}
                                               totalCount={this.state.usersForImport.length}
                                               pageSize={25}
                                               children={children}
                                               includeUseButttonInMyChildren={false}
                                               title={S.getLocaleText("moduleDetailedView.modulepublish.importUsersHeader")}
                                               onCancel={this.backToAnalyticsView}
                                               columns={Skilltron.model.User.getUserSearchWidgetConfig()}/>
            </div>);
        }
    },

    showLearnerAddPanel: function () {
        const { moduleData, showAddLearnerToLatestVersionView } = this.props;
        const canAddLearners = isLearnerAdditionAllowed(moduleData);

        //Navigates trainer to latest version module only if module is versioned and trainer is in old version
        if(!canAddLearners){
            showAddLearnerToLatestVersionView(VersionModalViewType.ADD_LEARNER_TO_NEW_VERSION);
        }else{
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                viewState: this.VIEW_STATE.USER_SELECTION
            });
        }
    },

    backToAnalyticsView: function () {
        this.setState({
            loadingState: this.getLoadingStateFromData(),
            viewState: this.VIEW_STATE.ANALYTICS_GRID,
            inactiveUserIdsList: [],
            showAdditionalNotifyOptions: false,
            selectedRecords: {
                ids: [],
                completionCount: 0
            },
            activeUserIdsList:[]
        });
    },

    getLoadingStateFromData: function () {
        if (this.state.moduleUserProgressDetails.length > 0) {
            return SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE;
        } else {
            return SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY;
        }
    },

    /**
     * Show error message if file selection failed.
     * @param {*} fileformat - File type
     */
    onFileSelectionFailed: function (fileformat) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: S.getLocaleText("splashView.documentSelectionSplashView.invalidFileSelectionMessage").format(fileformat)
        });
    },

    /**
     * Navigates trainer to latest version module only if module is versioned and trainer is in old version
     */
    showBulkImportFileSelection(){
        const { moduleData, showAddLearnerToLatestVersionView } = this.props;
        const canAddLearners = isLearnerAdditionAllowed(moduleData);

        if (!canAddLearners) {
            showAddLearnerToLatestVersionView(VersionModalViewType.ADD_LEARNER_TO_NEW_VERSION);
        } else {
            this.promptForUserImportExcelFileSelection();
        }
    },

    promptForUserImportExcelFileSelection: function () {
        if (!this.state.localFileSelector) {
            var allowedFileTypes = ["xls", "xlsx"];
            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelected,
                onFileSelectionFailed: this.onFileSelectionFailed,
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

    onLocalFileSelected: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("common.processingExcel")
        });
        var parseUserListOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/{0}/skill/{1}/mooc-import-users".format(this.props.moduleData.moduleId, this.props.moduleData.skillId)),
            fileObj: this.state.localFileSelector.getFile(),
            callback: function (parseResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                parseResponse = JSON.parse(parseResponse);
                const { validUsers, inactiveUsers, invalidUsers } = getInactiveAndEnrolledUsers(parseResponse?.users || [])
                if (parseResponse.users?.length > 0) {
                    if (!validUsers.length || inactiveUsers.length > 0) {
                        me.setState({
                            inviteesListParsingInProgress: false,
                            viewState: me.VIEW_STATE.ANALYTICS_GRID,
                            invalidUsersToExport: invalidUsers
                        }, () => {
                            showInValidUsersAlert(invalidUsers, me.exportInvalidUsersToExcel);
                        });
                    } else {
                        me.setState({
                            usersForImport: validUsers,
                            viewState: me.VIEW_STATE.USER_IMPORT,
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE, //renderUserImport is part of the show data method so making it available here and resetting on cancel
                            inviteesListParsingInProgress: false
                        });
                    }
                } else {
                    me.setState({
                        inviteesListParsingInProgress: false,
                        viewState: me.VIEW_STATE.ANALYTICS_GRID
                    }, () => Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("skillDetailedView.exportInvalidLearners.invalidUsersLabel")}));
                }

                if (parseResponse?.error?.errorCode && !inactiveUsers.length) {
                    Skilltron.app.AppHelper.showUserAlert({messageText: getErrorMessage(parseResponse?.error?.errorCode) || parseResponse?.error?.message});
                }
            }
        });
        parseUserListOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                me.setState({
                    inviteesListParsingInProgress: false,
                    viewState: me.VIEW_STATE.ANALYTICS_GRID
                }, function () {
                    Skilltron.app.AppHelper.showUserAlert({messageText: getErrorMessage(response?.errorCode, S.getLocaleText("common.tryAgain")) || response?.message});
                });
            }
        });
    },

    exportInvalidUsersToExcel: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.exportingInProgress")
        });

        exportInvalidUserAsExcel({
            excelFields: getColumnsForExport(),
            data: getExcelDataToExport(this.state.invalidUsersToExport),
            workSheetName: "Invalid-Users"
        })
    },

    getExcelRows: function () {
        var completionDetail = [];
        this.state.moduleUserProgressDetails.forEach(function (detail) {
            detail = JSON.parse(JSON.stringify(detail));
            delete detail['userDefinedFields']
            var completionObject = Object.assign({}, detail);
            var enrollmentType = "";
            if (completionObject.enrollmentType === 1) {
                enrollmentType = "PUSH";
            } else if (completionObject.enrollmentType === 2) {
                enrollmentType = "SELF";
            } else if (completionObject.enrollmentType === 3) {
                enrollmentType = "MANAGER";
            }
            completionObject.enrolledOn = moment(completionObject.enrolledOn).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
            completionObject.moduleDueDate = moment(completionObject.moduleDueDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
            completionObject.startedOn = moment(completionObject.startedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
            completionObject.completedOn = moment(completionObject.completedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
            completionObject.enrollmentType = enrollmentType;
            if (completionObject.startTime === null) {
                completionObject.startedOn = "-";
                completionObject.completedOn = "-";
            }
            completionDetail.push(completionObject);
        });
        return completionDetail;
    },

    renderBulkView: function () {
        var users = this.state.users,uploadedUsersCount = this.state.uploadedUsersCount;
        var columns = Skilltron.model.User.getUserSearchWidgetConfig();
        columns.forEach(function(column){
            column.cls += " half-string-column";
        });
        var headerText = "";
        if (this.state.selectedBulkView === 1) {
            if (users.length === 0 && uploadedUsersCount === 1) {
                headerText = S.getLocaleText("moduleDetailedView.moduleAnalytics.noUserToUnenrollLabel");
            }
            else if (users.length === 1 && uploadedUsersCount === 1) {
                headerText = S.getLocaleText("moduleDetailedView.moduleAnalytics.unenrollUserLabel");
            }
            else if (users.length === 0 && uploadedUsersCount > 1) {
                headerText = S.getLocaleText("moduleDetailedView.moduleAnalytics.noUsersToUnenrollLabel").format(uploadedUsersCount);
            }
            else if (users.length === uploadedUsersCount) {
                headerText = S.getLocaleText("moduleDetailedView.moduleAnalytics.unenrollAllUsersLabel").format(uploadedUsersCount);
            }
            else {
                headerText = S.getLocaleText("moduleDetailedView.moduleAnalytics.unenrollUsersLabel").format(users.length, uploadedUsersCount);
            }
        }
        else {
                if (users.length === 0 && uploadedUsersCount === 1) {
                    headerText = S.getLocaleText("moduleDetailedView.moduleAnalytics.noUserToResetLabel");
                }
                else if (users.length === 1 && uploadedUsersCount === 1) {
                    headerText = S.getLocaleText("moduleDetailedView.moduleAnalytics.resetUserLabel");
                }
                else if (users.length === 0 && uploadedUsersCount > 1) {
                    headerText = S.getLocaleText("moduleDetailedView.moduleAnalytics.noUsersToResetLabel").format(uploadedUsersCount);
                }
                else if (users.length === uploadedUsersCount) {
                    headerText = S.getLocaleText("moduleDetailedView.moduleAnalytics.resetAllUsersLabel").format(uploadedUsersCount);
                }
                else {
                    headerText = S.getLocaleText("moduleDetailedView.moduleAnalytics.resetUsersLabel").format(users.length, uploadedUsersCount);
                }
        }
        return (
            <div className={"module-analytics user-unenrollment-view"}>
                <div className={"header"}>
                    {headerText}
                </div>
                <SkilltronUI.util.SearchWidget
                    ctrCls={"col-xs-12 half-string-column user-unenrollment-widget"}
                    rowsData={users}
                    defaultSelectedList={users}
                    isPagingNeeded={true}
                    serverSidePaging={false}
                    pageSize={25}
                    onRecordSetRendered={this.fetchAndUpdateUDFValuesForUsers}
                    identifierColumn="index"
                    nonSelectable={true}
                    searchable={false}
                    proceedButtonLabel={(this.state.selectedBulkView === 1 )? S.getLocaleText("moduleDetailedView.moduleAnalytics.unenrollButton") : S.getLocaleText("common.reset")}
                    onProcessSelection={this.onUsersSelection}
                    onCancel={this.hideUsersSelection}
                    columns={columns}/>
            </div>);
    },

    onUsersSelection: function () {
        const { UN_ENROLL_BULK, RESET_ANALYTICS_USING_EXCEL } = ModuleAudienceAction;
        this.setState({
            viewState: this.VIEW_STATE.ANALYTICS_GRID
        }, (this.state.selectedBulkView === 1) ? this.showConfirmationAlert(null, UN_ENROLL_BULK) : this.showConfirmationAlert(null, RESET_ANALYTICS_USING_EXCEL));
    },

    hideUsersSelection: function () {
        this.setState({
            viewState: this.VIEW_STATE.ANALYTICS_GRID,
            users: [],
            inactiveUserIdsList: [],
            showAdditionalNotifyOptions: false,
            selectedRecords: {
                ids: [],
                completionCount: 0
            },
            activeUserIdsList:[]
        });
    },

    renderDueSelector: function () {
        var toRender = "";
        if (this.state.showDueChange) {
            var me = this;

            return (
                <SkilltronUI.util.LocalizedOverlay ctrCls="module-migration-view">
                    <div className="view-container">
                        <div className="journey-planner-header">
                            <AppIcon iconCls={"icon-schedule"} ctrCls="journey-planner-icon"/>
                            <div
                                className="title">{S.getLocaleText("moduleDetailedView.modulepublish.dueDateLabel")}</div>
                        </div>
                        <AppButton buttonCls="close-popup secondary-button"
                                   clickHandler={this.hideDueChange}
                                   buttonData={true}
                                   buttonIconCls="icon-close-delete"/>
                        <div className={"date-picker-container"}>
                            <div
                                className="col-xs-5 noleft-padding label-text">{S.getLocaleText("moduleDetailedView.modulepublish.dueByText")}</div>
                            <div className={"col-xs-7 no-padding picker"}>
                                <SkilltronUI.util.DateTimePicker ctrCls="col-xs-7 no-padding"
                                                                 value={this.state.modifiedDueDate}
                                                                 initialValue={this.state.modifiedDueDate}
                                                                 includeTimeSelection={true}
                                                                 timeInterval={(15 * 60)}
                                                                 disallowPastDateSelection={true}
                                                                 onDateChange={this.onDueDateChange}
                                                                 autoOpenOnValidation={false}
                                                                 placeholder={S.getLocaleText("moduleDetailedView.moduleAnalytics.selectDate")}/>
                            </div>
                        </div>
                        <AppButton buttonCls="action apply-button"
                                   buttonIconCls="icon-correct" buttonLabel={"common.apply"}
                                   clickHandler={function () {
                                       me.hideDueChange(null, false);
                                       if (me.state.selectedAction === ModuleAudienceAction.CHANGE_DUE_DATE) {
                                           me.showConfirmationAlert(null, ModuleAudienceAction.CHANGE_DUE_DATE);
                                       } else {
                                           me.checkAndAddSelectedLearnerstoModule();
                                       }
                                   }}
                                   disabled={this.state.modifiedDueDate === null}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    getDueByMessage: function () {
        var dueDate = moment(this.state.modifiedDueDate);
        var now = moment().format("Y-MM-D");
        var moduleDate = moment(dueDate.format("Y-MM-D"));
        var moduleDueText = "({0})".format(S.getLocaleText("common.pastDue"));
        if (moduleDate.isSame(now)) {
            if (dueDate.isAfter(moment())) {
                moduleDueText = "({0})".format(S.getLocaleText("widgets.dueDateStatusDisplay.dueToday").format(dueDate.format("HH:mm")));
            }
        } else if (moduleDate.isAfter(now)) {
            if (moduleDate.diff(now, 'days') === 1) {
                moduleDueText = S.getLocaleText("moduleDetailedView.moduleAnalytics.dueText").format(dueDate.fromNow());
            } else {
                moduleDueText = S.getLocaleText("moduleDetailedView.moduleAnalytics.dueText").format(moduleDate.fromNow());
            }
        }
        return moduleDueText;
    },

    getExcelColumns: function () {
        var excelColumns = [
            {
                fieldName: "userFullName",
                fieldDisplayName: S.getLocaleText("common.userFullName"),
                dataType: "string"
            },
            {
                fieldName: "userName",
                fieldDisplayName: S.getLocaleText("common.userName"),
                dataType: "string"
            },
            {
                fieldName: "userStatus",
                fieldDisplayName: S.getLocaleText("moduleDetailedView.moduleAnalytics.userStatus"),
                dataType: "string"
            },
            {
                fieldName: "moduleName",
                fieldDisplayName: S.getLocaleText("common.module"),
                dataType: "string"
            },
            {
                fieldName: "enrolledOn",
                fieldDisplayName: S.getLocaleText("moduleDetailedView.moduleAnalytics.enrolledOn")
            },
            {
                fieldName: "enrollmentType",
                fieldDisplayName: S.getLocaleText("moduleDetailedView.moduleAnalytics.enrollmentType"),
                dataType: "string"
            },
            {
                fieldName: "moduleDueDate",
                fieldDisplayName: S.getLocaleText("moduleDetailedView.moduleAnalytics.moduleDueDate")
            },
            {
                fieldName: "startedOn",
                fieldDisplayName: S.getLocaleText("moduleDetailedView.moduleAnalytics.startedOn")
            },
            {
                fieldName: "completedOn",
                fieldDisplayName: S.getLocaleText("moduleDetailedView.moduleAnalytics.completedOn")
            },
            {
                fieldName: "moduleStatus",
                fieldDisplayName: S.getLocaleText("common.Analytics.moduleStatus")
            }
        ];
        if (this.props.user.organizationalMetaDataFields && this.props.user.organizationalMetaDataFields.length > 0) {
            this.props.user.organizationalMetaDataFields.forEach(function (field) {
                excelColumns.push({
                    fieldName: field.fieldName,
                    fieldDisplayName: field.fieldName,
                    dataType: "string"
                });
            });
        }
        this.props.moduleData.discoverabilityData.moduleAttributeValues.forEach(function(attribute){
            if(attribute.attributeValue){
                excelColumns.push({
                    fieldName: attribute.attributeName,
                    fieldDisplayName: attribute.attributeName,
                    dataType: "string"
                });
            }
        });

        return excelColumns;
    },

    showDueChange: function (e) {
        this.setState({
            showDueChange: true,
            selectedAction: ModuleAudienceAction.CHANGE_DUE_DATE
        });
    },

    hideDueChange: function (e, buttonData) {
        const { NO_ACTION, CHANGE_DUE_DATE } = ModuleAudienceAction;
        let selectedRecords = {
            ids: [],
            completionCount: 0
        };
        let inactiveUserIdsList = []
        let activeUserIdsList = []

        if(this.state.selectedAction === CHANGE_DUE_DATE){
            inactiveUserIdsList = this.state.inactiveUserIdsList;
            selectedRecords= this.state.selectedRecords
            activeUserIdsList = this.state.activeUserIdsList
        }
        this.setState({
            showDueChange: false,
            selectedAction: NO_ACTION,
            inactiveUserIdsList: inactiveUserIdsList,
            showAdditionalNotifyOptions: false,
            selectedRecords: selectedRecords,
            activeUserIdsList: activeUserIdsList
        }, function () {
            if (buttonData) {
                this.setState({
                    modifiedDueDate: null
                });
            }
        });
    },

    renderConfirmationAlert: function () {
        var toRender = "";
        if (this.state.showConfirmationAlert) {
            var messageText = "", action = Utils.emptyFn;
            var yesButtonText = "common.yesButton"; var noButtonText = "common.noButton";
            var buttonSetting = false;
            var completedLearnersCount = this.state.selectedRecords.completionCount;
            var dateChangeConfirmationText = S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToChangeDueDate");
            let customCtrCls = '';
            if (completedLearnersCount > 0) {
                dateChangeConfirmationText += S.getLocaleText("moduleDetailedView.moduleAnalytics.selectionNote").format(completedLearnersCount,
                    (completedLearnersCount === 1) ? S.getLocaleText("common.learner") : S.getLocaleText("common.learners"),
                    S.getLocaleText("skillDetailedView.moduletypes.selfpaced"));
            }

            const {
                CHANGE_DUE_DATE,
                RESET_ANALYTICS,
                UN_ENROLL,
                SEND_EMAIL_REMAINDER,
                SEND_EMAIL_REMAINDER_NEW,
                SEND_APP_NOTIFICATION,
                SEND_SMS_REMAINDER,
                MARK_AS_COMPLETE,
                UN_ENROLL_BULK,
                RESET_ANALYTICS_USING_EXCEL,
                SEND_WHATSAPP_REMAINDER,
            } = ModuleAudienceAction;

            switch (this.state.selectedAction) {
                case RESET_ANALYTICS:
                    messageText = (
                        <div className='reset-message'>
                            <div>
                                {S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToResetProgress.tryToText")}
                                <span className='alert-text'>{S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToResetProgress", true, this.state.selectedRecords.ids.length).format(this.state.selectedRecords.ids.length)}</span>
                            </div>
                            <div>{S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToResetProgress.eraseNotification")}</div>
                            <div>{S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToResetProgress.receiveNotification")}</div>
                        </div>
                    );
                    action = this.resetModuleProgressOfSelectedUsers;
                    noButtonText = S.getLocaleText("common.cancelButton");
                    yesButtonText = S.getLocaleText("common.reset");
                    customCtrCls = 'reset-warning-popup';
                    break;
                case CHANGE_DUE_DATE:
                    messageText = dateChangeConfirmationText;
                    action = this.changeDueDateOfSelectedUsers;
                    break;
                case UN_ENROLL:
                    var messageText = (
                        <div>
                            <div>
                                {
                                    S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToUnEnroll.text1")
                                }
                                <span className="alert-text"> {this.state.selectedRecords.ids.length ==1 ? S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToUnEnroll.text5").format(this.state.selectedRecords.ids.length) : S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToUnEnroll.text2").format(this.state.selectedRecords.ids.length)}</span>
                            </div>
                            <div className='unenroll-msg-text'>
                                {
                                     S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToUnEnroll.text3")
                                }
                            </div>
                         </div>
                    );
                    action = this.unenrollSelectedUsers
                     yesButtonText = S.getLocaleText("skillDetailedView.journey.unEnrollBtn");
                     noButtonText = S.getLocaleText("common.cancelButton");
                    buttonSetting = true;
                    break;
                case SEND_EMAIL_REMAINDER:
                    messageText = S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToNotify");
                    action = this.sendPublishedEmailToSelectedUsers;
                    break;
                case SEND_EMAIL_REMAINDER_NEW:
                    messageText = S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToTriggerReminderEmail");
                    action = this.sendReminderEmailToUsers;
                    break;
                case SEND_APP_NOTIFICATION:
                    messageText = S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToTriggerAppNotification");
                    action = this.sendAppNotificationsToUsers;
                    break;
                case SEND_SMS_REMAINDER:
                    messageText = S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToTriggerSMSNotification");
                    action = this.sendSMSNotificationsToUsers;
                    break;
                case MARK_AS_COMPLETE:
                    messageText = S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToMarkCompletion");
                    action = this.markModuleCompletion;
                    break;
                case UN_ENROLL_BULK:
                    var messageText = (
                        <div>
                            <div>
                                {
                                    S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToUnEnroll.text1")
                                }
                                <span className="alert-text"> {this.state.users.length ==1 ?S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToUnEnroll.text5").format(this.state.users.length): S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToUnEnroll.text2").format(this.state.users.length)}</span>
                            </div>
                            <div className='unenroll-msg-text'>
                                {
                                     S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToUnEnroll.text3")
                                }
                            </div>
                            <div>{
                                     S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToUnEnroll.text4")
                                }
                            </div>
                         </div>
                    );
                    action = this.unenrollUsersInBulk;
                     yesButtonText = S.getLocaleText("skillDetailedView.journey.unEnrollBtn");
                     noButtonText = S.getLocaleText("common.cancelButton");
                    buttonSetting = true;
                    break;
                case RESET_ANALYTICS_USING_EXCEL:
                    messageText = (
                        <div className='reset-message'>
                            <div>
                                {S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToResetProgress.tryToText")}
                                <span className='alert-text'>{S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToResetProgress", true, this.state.users.length).format(this.state.users.length)}</span>
                            </div>
                            <div>{S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToResetProgress.eraseNotification")}</div>
                            <div>{S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToResetProgress.wontReceiveNotification")}</div>
                        </div>
                    );
                    action = this.resetUsersInBulk;
                    noButtonText = S.getLocaleText("common.cancelButton");
                    yesButtonText = S.getLocaleText("common.reset");
                    customCtrCls = 'reset-warning-popup';
                    break;
                case SEND_WHATSAPP_REMAINDER:
                    const userIds = this.state.activeUserIdsList;
                    const learnerText = userIds.length === 1 ? S.getLocaleText("common.learner") : S.getLocaleText("common.learners");
                    messageText = S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToTriggerWhatsAppNotification").format(learnerText);
                    action = this.sendWhatsAppNotificationsToUsers;
                    break;
                default:
                    break;
            }
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert messageText={messageText} onSubmit= {action} ctrCls={customCtrCls}
                                                                     onCancel= {this.hideConfirmationAlert}
                                                                     yesButtonText={yesButtonText} noButtonText={noButtonText}
                                                                     buttonSetting={buttonSetting}/>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    onDueDateChange: function (selectedDate) {
        this.setState({
            modifiedDueDate: moment(selectedDate)
        });
    },

    showConfirmationAlert: function (e, action) {
        this.setState({
            showConfirmationAlert: true,
            selectedAction: action
        });
    },

    hideConfirmationAlert: function () {
        this.setState({
            showConfirmationAlert: false,
            modifiedDueDate: null
        });
    },

    showUnenrollWarning: function (msg) {
        this.setState({
            showUnenrollWarning: true,
            unenrollWarningMsg: msg
        });
    },
    hideUnenrollWarning: function () {
        this.setState({
            showUnenrollWarning: false,
            unenrollWarningMsg: ""
        });
    },

    showUnenrollAlert: function () {
        if (this.state.selectedRecords.ids.length > 50) {
            this.showUnenrollWarning(S.getLocaleText("moduleDetailedView.moduleAnalytics.maxUnenrollMsg"));
        } else {
            this.showConfirmationAlert(null, ModuleAudienceAction.UN_ENROLL);
        }
    },

    showResetProgressAlert: function () {
        if (this.state.activeUserIdsList.length > 50) {
            this.showUnenrollWarning(S.getLocaleText("moduleDetailedView.moduleAnalytics.maxProgressMsg"));
        } else {
            this.showConfirmationAlert(null, ModuleAudienceAction.RESET_ANALYTICS);
        }
    },

    showCompletionMarkingAlert: function () {
        const { moduleData = {} } = this.props;
        const { selectedRecords = {}, activeUserIdsList = []} = this.state;
        if (!moduleData.isModuleHasCompletableActivities() || moduleData?.eSignatureTemplate !== null) {
            return;
        }
        const userIds = moduleData.isMOOCMOdule() ? selectedRecords.ids : activeUserIdsList
        if (userIds.length > 50) {
            this.showUnenrollWarning(S.getLocaleText("moduleDetailedView.moduleAnalytics.maxcompletionMsg"));
        } else {
            this.showConfirmationAlert(null, ModuleAudienceAction.MARK_AS_COMPLETE);
        }
    },

    renderUnenrollWarning: function () {
        var toRender = "";
        if (!!this.state.showUnenrollWarning) {
            toRender =
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={this.state.unenrollWarningMsg}
                        yesButtonText={"common.okayButton"}
                        onSubmit={this.hideUnenrollWarning}
                        displayNoButton={false}
                        iconCls={"icon-alert"}/>
                </SkilltronUI.util.LocalizedOverlay>;
        }
        return toRender;
    },

    getRemainingUserCountOfCurrentState: function () {
        var remainingUsersCount = 0;
        var userIds = this.state.selectedRecords.ids;
        switch (this.state.selectedView) {
            case 1:
                remainingUsersCount = this.state.analyticsCount.total;
                break;
            case 2:
                remainingUsersCount = (this.state.analyticsCount.notStarted - userIds.length);
                break;
            case 3:
                remainingUsersCount = (this.state.analyticsCount.inprogress - userIds.length);
                break;
            case 4:
                remainingUsersCount = (this.state.analyticsCount.completed - userIds.length);
                break;
        }
        return remainingUsersCount;
    },

    resetModuleProgressOfSelectedUsers: function () {
        var userIds = this.state.activeUserIdsList;
        this.hideConfirmationAlert();
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.moduleAnalytics.resettingProgress")
        });
        var remainingUsersCount = this.getRemainingUserCountOfCurrentState();
        var moduleChangeObj = {moduleId: this.props.moduleData.moduleId, userIds: userIds};
        var me = this;
        var getModuleDetailsCompletionReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/resetUsersModuleProgress"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(moduleChangeObj),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    selectedRecords: {
                        ids: [],
                        completionCount: 0
                    },
                    completionStatus: (remainingUsersCount === 0) ? Skilltron.model.ModuleCompletionStates.ALL : me.state.completionStatus,
                    selectedView: (remainingUsersCount === 0) ? 1 : me.state.selectedView,
                    drilldownComponentKey: new Date().valueOf(),
                    inactiveUserIdsList: [],
                    activeUserIdsList:[]
                }, function () {
                    if (me.props.moduleData.evaluationId > 0) {
                        me.deleteEvaluationResponses(userIds);
                    }
                    me.getModuleAnalytics(true, true);
                    me.props.onModuleProgressUpdate();
                });
            }
        });
        getModuleDetailsCompletionReport.submitRequest();
    },

    changeDueDateOfSelectedUsers: function () {
        var userIds = this.state.activeUserIdsList;
        this.hideConfirmationAlert();
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.moduleAnalytics.changingDueDate")
        });
        var moduleChangeObj = {
            moduleId: this.props.moduleData.moduleId,
            userIds: userIds,
            modifiedDueDate: this.state.modifiedDueDate
        };
        var me = this;
        var getModuleDetailsCompletionReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/changeModuleDueDate"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(moduleChangeObj),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    selectedRecords: {
                        ids: [],
                        completionCount: 0
                    },
                    selectedView: 1,
                    selectedAction: ModuleAudienceAction.NO_ACTION,
                    completionStatus: Skilltron.model.ModuleCompletionStates.ALL,
                    drilldownComponentKey: new Date().valueOf(),
                    inactiveUserIdsList: [],
                    activeUserIdsList:[]
                }, function () {
                    me.getModuleAnalytics(true, true);
                });
            }
        });
        getModuleDetailsCompletionReport.submitRequest();
    },

    unenrollSelectedUsers: function () {
        var userIds = this.state.selectedRecords.ids;
        this.hideConfirmationAlert();
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.moduleAnalytics.unEnrollingMsg")
        });
        var moduleChangeObj = {moduleId: this.props.moduleData.moduleId, userIds: userIds};
        var me = this;
        var remainingUsersCount = this.getRemainingUserCountOfCurrentState();
        var getModuleDetailsCompletionReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/unenrollUsersFromModule"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(moduleChangeObj),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var currentPaginationIndex = 1;
                if (me.state.totalUserCount !== 0) {
                    var unEnrolledRecords = me.state.selectedRecords.ids.length;
                    var remainingRecords = me.state.totalUserCount - unEnrolledRecords;
                    var totalPages = Math.ceil(remainingRecords / me.props.pageSize);
                    if (me.state.currentPaginationIndex <= totalPages) {
                        currentPaginationIndex = me.state.currentPaginationIndex;
                    }
                    else if (me.state.currentPaginationIndex > totalPages) {
                        currentPaginationIndex = totalPages; // Prev page
                    }
                    else {
                        // do nothing
                    }
                }

                me.setState({
                    selectedRecords: {
                        ids: [],
                        completionCount: 0
                    },
                    completionStatus: (remainingUsersCount === 0) ? Skilltron.model.ModuleCompletionStates.ALL : me.state.completionStatus,
                    selectedView: (remainingUsersCount === 0) ? 1 : me.state.selectedView,
                    currentPaginationIndex: currentPaginationIndex,
                    drilldownComponentKey: new Date().valueOf(),
                    inactiveUserIdsList: [],
                    activeUserIdsList:[]
                }, function () {
                    var selectedUsers = userIds.length;
                    var alerttext = selectedUsers ==1 ? S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToUnEnroll.SingularOkayButtonText").format(selectedUsers) : S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToUnEnroll.PluralOkayButtonText").format(selectedUsers);
                Skilltron.app.AppHelper.showUserAlert({messageText: alerttext});

                    if (me.props.moduleData.evaluationId > 0) {
                        me.deleteEvaluationResponses(userIds);
                    }
                    me.getModuleAnalytics(true, true);
                    me.props.onModuleProgressUpdate();
                });


            }
        });
        getModuleDetailsCompletionReport.submitRequest();

    },

    unenrollUsersInBulk: function() {
        var usersToUnenroll = this.state.users.map(function (userItem) {
            return userItem.userId;
        });
        this.hideConfirmationAlert();
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.moduleAnalytics.unEnrollingMsg")
        });

        var moduleObj = {moduleId: this.props.moduleData.moduleId, userIds: usersToUnenroll};
        var me = this;
        var getModuleDetailsCompletionReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/unenrollUsersFromModuleAsynch"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(moduleObj),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    currentPaginationIndex: 1,
                }, function () {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("moduleDetailedView.moduleAnalytics.addUsersInBackgroundMsg"),
                        okButtonClickHandler: function () {
                            var selectedUsers = this.state.users.length;
                            var alerttext = selectedUsers ==1 ? S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToUnEnroll.SingularOkayButtonText").format(selectedUsers) : S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToUnEnroll.PluralOkayButtonText").format(selectedUsers);
                            setTimeout(() => {
                                Skilltron.app.AppHelper.showUserAlert({
                                    messageText: alerttext
                                });
                            }, 100);
                        }.bind(this)
                    });
                });
                    if (me.props.moduleData.evaluationId > 0) {
                        me.deleteEvaluationResponses(usersToUnenroll);
                    }
                    me.getModuleAnalytics(true, true);
                    me.props.onModuleProgressUpdate();
            }
        });
        getModuleDetailsCompletionReport.submitRequest();

    },

    resetUsersInBulk: function () {
        var usersToReset = this.state.users.map(function (userItem) {
            return userItem.userId;
        });
        this.hideConfirmationAlert();
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.moduleAnalytics.resettingMsg")
        });

        var moduleObj = { moduleId: this.props.moduleData.moduleId, userIds: usersToReset };
        var me = this;
        var getModuleDetailsCompletionReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/resetUserModuleProgressAsynch"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(moduleObj),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    currentPaginationIndex: 1,
                }, function () {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("moduleDetailedView.moduleAnalytics.addUsersInBackgroundMsg")
                    });
                    if (me.props.moduleData.evaluationId > 0) {
                        me.deleteEvaluationResponses(usersToReset);
                    }
                    me.getModuleAnalytics(true, true);
                    me.props.onModuleProgressUpdate();
                });
            }
        });
        getModuleDetailsCompletionReport.submitRequest();
    },

    resetUsersInBulk: function () {
        var usersToReset = this.state.users.map(function (userItem) {
            return userItem.userId;
        });
        this.hideConfirmationAlert();
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.moduleAnalytics.resettingMsg")
        });

        var moduleObj = { moduleId: this.props.moduleData.moduleId, userIds: usersToReset };
        var me = this;
        var getModuleDetailsCompletionReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/resetUserModuleProgressAsynch"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(moduleObj),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    currentPaginationIndex: 1,
                }, function () {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("moduleDetailedView.moduleAnalytics.addUsersInBackgroundMsg")
                    });
                    if (me.props.moduleData.evaluationId > 0) {
                        me.deleteEvaluationResponses(usersToReset);
                    }
                    me.getModuleAnalytics(true, true);
                    me.props.onModuleProgressUpdate();
                });
            }
        });
        getModuleDetailsCompletionReport.submitRequest();
    },

    deleteEvaluationResponses: function (userIds) {
        var deleteEvaluationResponsesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/deleteEvaluationResponses"),
            headers: [
                {
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                },
                {
                    name: "Content-type",
                    value: "application/json;charset=UTF-8"
                }],
            parameterString: JSON.stringify({
                evaluationId: this.props.moduleData.evaluationId,
                evaluationRunId: 0,
                evaluationAudiences: userIds
            }),
            callType: "DELETE",
            callback: function (data) {

            }
        });
        deleteEvaluationResponsesOperation.submitRequest();
    },

    sendPublishedEmailToSelectedUsers: function () {
        var userIds = this.props.moduleData.isMOOCMOdule() ? this.state.selectedRecords.ids : this.state.activeUserIdsList;
        this.hideConfirmationAlert();
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.moduleAnalytics.triggeringEmailMsg")
        });
        var moduleChangeObj = {moduleId: this.props.moduleData.moduleId, userIds: userIds};
        var me = this;
        var sendReminderEmailRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/sendPublishEmail"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(moduleChangeObj),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    updateKey: new Date().valueOf(),
                    selectedRecords: {
                        ids: [],
                        completionCount: 0
                    },
                    inactiveUserIdsList: [],
                    activeUserIdsList:[]
                });
            }
        });
        sendReminderEmailRequest.submitRequest();
    },

    onRecordSelection: function (selectedRecords, affectedRecords, isChecked) {
        var selectedRecords = this.state.selectedRecords;
        let inactiveUserIdsList = this.state.inactiveUserIdsList;
        let activeUserIdsList = this.state.activeUserIdsList;
        var completionCount = [].concat(affectedRecords).filter(function (row) {
            return row.data.completedOn > 0;
        }).length;
        selectedRecords.completionCount += (completionCount * (isChecked ? 1 : -1));
        [].concat(affectedRecords).forEach(function (row) {
            if (!isChecked) {
                var index = selectedRecords.ids.indexOf(row.identifier);
                if (index !== -1) {
                    selectedRecords.ids.splice(index, 1);
                    inactiveUserIdsList = inactiveUserIdsList.filter(userId => userId !== row.identifier);
                    activeUserIdsList = activeUserIdsList.filter(userId=>userId != row.identifier);
                }
            } else {
                if (selectedRecords.ids.indexOf(row.identifier) === -1) {
                    selectedRecords.ids.push(row.identifier);
                    if(row.data?.userStatus?.toLowerCase() === "inactive" || row.data?.userStatus?.toLowerCase() === "locked"){
                        inactiveUserIdsList.push(row.identifier);
                    }else{
                        activeUserIdsList.push(row.identifier);
                    }
                }
            }
        })
        this.setState({
            selectedRecords: selectedRecords,
            inactiveUserIdsList: inactiveUserIdsList,
            activeUserIdsList:activeUserIdsList
        });
    },

    getAnalyticsColumns: function () {
        var me = this;
        const {moduleUserProgressDetails =[]} = me.state;
        const { organizationalMetaDataFields = []} = me.props.user;
        var columns = [
            {
                key: "userDisplayName",
                name: S.getLocaleText("common.userFullName"),
                cls: "break-long-text",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return Skilltron.app.AppHelper.toTitleCase(data.userDisplayName)
                }
            },
            {
                key: "userName",
                name: S.getLocaleText("common.userName"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "userStatus",
                name: S.getLocaleText("moduleDetailedView.moduleAnalytics.userStatus"),
                cls: "break-long-text user-name half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function ({userStatus}) {
                    return <div className='user-status'>{userStatus}</div>;
                }
            },
            {
                key: "publishedOn",
                name: S.getLocaleText("moduleDetailedView.moduleAnalytics.enrolledOn"),
                cls: "break-long-text half-string-column ",
                sortable: true,
                type: Skilltron.model.ColumnType.DATE,
                renderer: function (data) {
                    return Skilltron.app.AppHelper.includeTimeInDateField(me.props.user.applicationSettings)
                                ? moment(data.publishedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormat())
                                : moment(data.publishedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormatWithoutTime());
                }
            },
            {
                key: "enrollmentType",
                name: S.getLocaleText("moduleDetailedView.moduleAnalytics.enrollmentType"),
                cls: "break-long-text half-string-column one-third-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    var enrollmentType = "";
                    if (data.enrollmentType === 1) {
                        enrollmentType = "PUSH";
                    } else if (data.enrollmentType === 2) {
                        enrollmentType = "SELF";
                    } else if (data.enrollmentType === 3) {
                        enrollmentType = "MANAGER";
                    }
                    return enrollmentType;
                }
            }];

        if (this.props.moduleData.isSelfPaced()) {
            columns = columns.concat([{
                    key: "moduleDueDate",
                    name: S.getLocaleText("moduleDetailedView.moduleAnalytics.moduleDueDate"),
                    cls: "break-long-text half-string-column",
                    sortable: true,
                    type: Skilltron.model.ColumnType.DATE,
                    renderer: function (data) {
                        return Skilltron.app.AppHelper.includeTimeInDateField(me.props.user.applicationSettings)
                                ? moment(data.moduleDueDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat())
                                : moment(data.moduleDueDate).format(Skilltron.app.StaticDataHelper.getReportDateFormatWithoutTime());
                    }
                },
                {
                    key: "startedOn",
                    name: S.getLocaleText("moduleDetailedView.moduleAnalytics.startedOn"),
                    cls: "break-long-text half-string-column",
                    sortable: true,
                    type: Skilltron.model.ColumnType.DATE,
                    renderer: function (data) {
                        if (!!data.startedOn) {
                            return Skilltron.app.AppHelper.includeTimeInDateField(me.props.user.applicationSettings)
                                    ? moment(data.startedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormat())
                                    : moment(data.startedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormatWithoutTime());
                        } else {
                            return "-";
                        }
                    }
                }]);
        }


        columns = columns.concat([{
            key: "completedOn",
            name: S.getLocaleText("moduleDetailedView.moduleAnalytics.completedOnStatus"),
            cls: "col-sm-2 col-xs-5 break-long-text",
            sortable: true,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.COMPLETION_INDICATOR,
            assessCompletionStatus: function (data) {
                if (data.isComplete && data.completedOn) {
                    return 1;
                } else if ((me.props.moduleData.isSelfPaced() && data.startedOn !== null) || (data.completionPercentage > 0)) {
                    return -1;
                } else {
                    return 0;
                }
            }
        }]);

        if ((organizationalMetaDataFields && organizationalMetaDataFields.length > 0) && moduleUserProgressDetails.length > 0) {
            const udfColumns = Skilltron.app.UserDefinedFieldHelper.getUdfs(moduleUserProgressDetails[0], organizationalMetaDataFields)
            columns = columns.concat(udfColumns)
        }

        return columns;
    },

    getModuleAnalyticsUrl: function (overrides) {
        overrides = overrides || {};
        var limit = this.props.pageSize,
            offset = ((this.state.currentPaginationIndex || 1) - 1) * limit,
            searchData = this.state.searchData,
            params = {
                fetchCount: limit,
                offset: offset,
                orderBy: this.state.sortColumn || "",
                orderByType: this.state.sortOrder || Skilltron.model.SortOrder.ASC,
                userName: searchData.userName,
                userId: searchData.userId,
                email: searchData.email,
                userStatus: searchData.userStatus,
                searchText: searchData.searchString,
                isComplete: this.state.completionStatus === Skilltron.model.ModuleCompletionStates.COMPLETED ? true : null,
                inProgress: this.state.completionStatus === Skilltron.model.ModuleCompletionStates.INPROGRESS ? true : null,
                notStarted: this.state.completionStatus === Skilltron.model.ModuleCompletionStates.NOT_STARTED ? true : null,
                moduleType: this.props.moduleData.moduleType,
                moduleId: this.props.moduleData.moduleId,
                fetchUdfDetails: true,
                fetchCountByStatus: true,
                timezoneOffsetInMins: new Date().getTimezoneOffset(),
                fetchTotalCount: this.state.currentPaginationIndex === 1,
                fetchModuleSpecificDetails: true,
                includeInActiveUsers : true
            };
        Utils.extend(params, overrides);
        var url = Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getLearnerModuleAnalytics".format(this.props.moduleData.moduleId));
        return "{0}?{1}".format(url, Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.state.userSelectedValues));
    },

    getModuleAnalytics: function (updateSearchWidget, keepSearchWidgetInCurrentView) {
        var me = this;
        this.setState({
            isDataLoading: true,
            currentPaginationIndex: updateSearchWidget && !keepSearchWidgetInCurrentView ? 1 : this.state.currentPaginationIndex
        }, function () {
            Logger.logInfo({
                dbPointer: me.props.user.dbPointer,
                logText: "Report loading",
                host: window.location.host,
                level: "INFO",
                logSender: "Self Paced Module Analytics Report",
                userAgentString: navigator.userAgent,
                userName: me.props.user.userName,
                additionalData: {
                    serviceUrl: me.getModuleAnalyticsUrl(),
                    url: window.location.href,
                    reportLevel: "",
                    reportPage: 1
                }
            })
            var startTime = new Date();
            var getModuleDetailsCompletionReport = new Heuristix.AjaxCaller({
                serviceUrl: this.getModuleAnalyticsUrl(),
                headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var endTime = new Date();
                    Logger.logInfo({
                        dbPointer: me.props.user.dbPointer,
                        logText: "Report loaded",
                        host: window.location.host,
                        level: "INFO",
                        logSender: "Self Paced Module Analytics Report",
                        userAgentString: navigator.userAgent,
                        userName: me.props.user.userName,
                        timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                        additionalData: {
                            serviceUrl: me.getModuleAnalyticsUrl(),
                            url: window.location.href,
                            reportLevel: "",
                            reportPage: 1
                        }
                    })
                    var report = [], totalCount = me.state.totalCount,totalUserCount = me.state.totalUserCount;

                    if (typeof me.props.resultFormatter === "function") {
                        report = me.props.resultFormatter(JSON.parse(data));
                    }
                    else {
                        report = JSON.parse(data);
                    }

                    var data = [];
                    data = report.list ? report.list : report;
                    if (data.length > 0) {
                        if (me.state.currentPaginationIndex === 1) {
                            totalCount = data.totalUserCount ? data.totalUserCount : data[0].totalCount ? data[0].totalCount : totalCount;;
                        }
                        totalUserCount = data[0].totalUserCount ? data[0].totalUserCount : totalUserCount;
                    } else {
                        totalUserCount = 0;
                    }
                    var updateKey = me.state.updateKey;
                    var selectedRecords = me.state.selectedRecords;
                    let inactiveUserIdsList = me.state.inactiveUserIdsList;
                    let activeUserIdsList = me.state.activeUserIdsList;
                    if (!!updateSearchWidget) {
                        updateKey = new Date().valueOf();
                        selectedRecords = {
                            ids: [],
                            completionCount: 0
                        };
                        inactiveUserIdsList = [],
                        activeUserIdsList = []
                    }

                    var countDetail = data[0] || {};
                    me.setState({
                        updateKey: updateKey,
                        moduleUserProgressDetails: data,
                        selectedRecords: selectedRecords,
                        totalCount: totalCount,
                        totalUserCount: totalUserCount,
                        analyticsCount: {
                            total: countDetail.totalCount || 0,
                            inprogress: countDetail.inProgressCount || 0,
                            completed: countDetail.completedCount || 0,
                            notStarted: countDetail.notStartedCount || 0,
                        },
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        isDataLoading: false,
                        inactiveUserIdsList: inactiveUserIdsList,
                        activeUserIdsList:activeUserIdsList
                        });
                }
            });
            getModuleDetailsCompletionReport.submitRequest();
        });
    },

    showUserProgress: function (selectedItem) {
        if (this.state.isDataLoading) {
            return;
        }
        var completionStatus = Skilltron.model.ModuleCompletionStates.ALL;
        var me = this;
        switch (selectedItem.value) {
            case 1:
                completionStatus = Skilltron.model.ModuleCompletionStates.ALL;
                break;
            case 2:
                completionStatus = Skilltron.model.ModuleCompletionStates.NOT_STARTED;
                break;
            case 3:
                completionStatus = Skilltron.model.ModuleCompletionStates.INPROGRESS;
                break;
            case 4:
                completionStatus = Skilltron.model.ModuleCompletionStates.COMPLETED;
                break;
            default:
                completionStatus = Skilltron.model.ModuleCompletionStates.ALL;
                break;
        }

        this.setState({
            completionStatus: completionStatus,
            selectedView: selectedItem.value,
            currentPaginationIndex: 1
        }, function () {
            me.getModuleAnalytics(true);
        });
    },

    getUserWiseListingDropdown: function () {
        var options = [
            {
                label: S.getLocaleText("moduleDetailedView.moduleAnalytics.allUsersLabel"),
                value: 1
            }
        ];
        if (this.state.analyticsCount.notStarted > 0) {
            var label = (this.state.analyticsCount.notStarted === 1) ? S.getLocaleText("moduleDetailedView.moduleAnalytics.singleUserNotStarted").format(this.state.analyticsCount.notStarted) : (S.getLocaleText("moduleDetailedView.moduleAnalytics.usersHavenotStarted").format(this.state.analyticsCount.notStarted));
            options.push({
                label: label,
                value: 2
            })
        }
        if (this.state.analyticsCount.inprogress > 0) {
            label = this.state.analyticsCount.inprogress === 1 ? S.getLocaleText("moduleDetailedView.moduleAnalytics.singleInprogress").format(this.state.analyticsCount.inprogress) : (S.getLocaleText("moduleDetailedView.moduleAnalytics.usersAreInProgress").format(this.state.analyticsCount.inprogress));
            options.push({
                label: label,
                value: 3
            })
        }
        if (this.state.analyticsCount.completed > 0) {
            label = this.state.analyticsCount.completed === 1 ? S.getLocaleText("moduleDetailedView.moduleAnalytics.singleUserCompleted").format(this.state.analyticsCount.completed) : (S.getLocaleText("moduleDetailedView.moduleAnalytics.usersHaveCompleted").format(this.state.analyticsCount.completed));
            options.push({
                label: label,
                value: 4
            })
        }
        return (
            <div className="learner-sort-ctr " key="user-Wise-Listing-ctr">
                <SelectControl className="learner-sort-dropdown"
                               key={"user-Wise-Listing"}
                               clearable={false}
                               searchable={false}
                               value={this.state.selectedView}
                               options={options}
                               onChange={this.showUserProgress}/>
            </div>

        );
    },

    sendWhatsAppNotificationsToUsers: function () {
        this.hideConfirmationAlert();
        const { activeUserIdsList } = this.state;
        const { moduleData } = this.props;
        WhatsAppNotificationHelper.sendRemainderToLearnerForAModule(moduleData.moduleId, moduleData.moduleType, activeUserIdsList);
    },

    userStatus:{
        ACTIVE:1,
        INACTIVE:2,
        LOCKED:3
    }
});
