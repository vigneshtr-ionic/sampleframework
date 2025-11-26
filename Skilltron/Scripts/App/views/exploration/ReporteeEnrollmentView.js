import Toast from "../../components/Toast";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration");

SkilltronUI.view.exploration.ReporteeEnrollmentView = React.createClass({
    propTypes: {
        moduleData: React.PropTypes.object,
        user: React.PropTypes.object,
        onCancel: React.PropTypes.func,
        onEnroll: React.PropTypes.func,
        canEnroll: React.PropTypes.bool
    },

    getInitialState: function () {
        return {
            selectedManagerTypeId: -1,
            availableManagerTypes: [],
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            managerTypeDefinitions: [],
            reportees: [],
            moduleDiscouverability: {},
            selectedReportees: [],
            selectedReporteesCount: null,
        }
    },

    componentDidMount: function () {
        this.initialiseData();
    },

    getAvailableManagerTypes: function() {
        const url ="/v1/api/users/currentuser/get-available-managertypes";
        return new Promise( resolve =>new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getModularMonolithApiUrl(url),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: (response)=> resolve(JSON.parse(response))
        }).submitRequest());
    },

    getOrganizationMetaFields: function () {
        return new Promise( resolve => new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getOrganizationMetaFields"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: (response)=> resolve(JSON.parse(response))
        }).submitRequest())
    },

    initialiseData: function() {
        Promise.all([this.getAvailableManagerTypes(), this.getOrganizationMetaFields()])
        .then(([managers, orgMeta]) => {
            const { udfValues} = this.props.moduleData.discoverabilityData;
            const moduleUdfObj = {};
            udfValues.forEach(moduleUdf=> {
                const udf = orgMeta.find(u => u.fieldId === moduleUdf.fieldId);
                const fieldName = udf.fieldName;
                const fieldValue = udf.allowedValues.find(val => val.listItemId === moduleUdf.listItemId).listItemValue;
                moduleUdfObj[fieldName] = moduleUdfObj[fieldName]
                    ? [...moduleUdfObj[fieldName],fieldValue]
                    : [fieldValue];
            });
            const selectedManagerTypeId = managers ? managers[0]?.managerTypeId ?? -1 : -1;
            this.setState({
                availableManagerTypes: managers.map(manager => ({
                    value: manager.managerTypeId,
                    label: manager.managerTypeName
                })),
                selectedManagerTypeId : selectedManagerTypeId,
                moduleDiscouverability: moduleUdfObj,
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            })
        });
    },

    enrollReporteesToModule: function () {
        const enrollableReportees = this.state.selectedReportees.filter(rep => rep.canEnroll);
        this.props.onEnroll(enrollableReportees);
    },

    unenrollReporteesToModule: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("exploreView.moduleDetailedPopup.unenrollingReportees").format(this.props.moduleData.name)});
        const unenrollableReporteeIds = this.state.selectedReportees
            .filter(rep => rep.canUnEnroll)
            .map(r=> ({UserId: r.userId}));

        const payload = {
            moduleId: this.props.moduleData.moduleId,
            batchId: this.props.moduleData?.currentBatchId,
            classRoomAudiences: unenrollableReporteeIds
        };

        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/removeClassroomModuleAudiences"),
            parameterString: JSON.stringify(payload),
            callback: () => {
                Skilltron.app.AppHelper.showToast({
                    toastText: S.getLocaleText(`exploreView.moduleDetailedPopup.unenrollReportees.successMsg_${unenrollableReporteeIds.length > 1 ? 'n' : '1'}`)
                        .format(unenrollableReporteeIds.length),
                    toastType: Toast.Type.SUCCESS
                });
                this.props.onCancel(true);
            }
        }).submitRequest();
    },

    getReporteesByManagerType: function () {
        const {reportees, selectedManagerTypeId} = this.state;
        return reportees.filter(reportee => parseInt(reportee.managerType) === selectedManagerTypeId);
    },

    onChangeManagerType: function (selectedManagerType) {
        this.setState({
            selectedManagerTypeId: selectedManagerType.value
        });
    },

    getButtonLabel: function (isEnroll = true) {
        const prefix = isEnroll ? "enroll" : "unenroll";
        const { enroll = 0, unEnroll = 0 } = this.state.selectedReporteesCount || {};
        const selectedLearnerCount = (isEnroll ? enroll : unEnroll) || 0
        const stringKey = selectedLearnerCount === 1 ? 'singleLearner' : 'multipleLearner';
        const localeText = S.getLocaleText(`exploreView.moduleDetailedPopup.${prefix}Reportees.${stringKey}`);
        return localeText.format(selectedLearnerCount);
    },

    getAdditionalBtns: function() {
        const { enroll = 0, unEnroll = 0 } = this.state.selectedReporteesCount || {};
        const canEnroll = this.props.canEnroll && enroll !== 0;
        const btns = [
            <AppButton
                key="enroll"
                buttonIconCls="icon-correct"
                buttonCls="enroll-btn"
                disabled={!canEnroll}
                buttonLabel={this.getButtonLabel()}
                clickHandler={this.enrollReporteesToModule}/>
            ];
        if(this.props.moduleData.moduleType == Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM) {
            btns.push(
                <AppButton
                    key="unenroll"
                    buttonIconCls="icon-correct"
                    buttonCls="enroll-btn"
                    disabled={unEnroll===0}
                    buttonLabel={this.getButtonLabel(false)}
                    clickHandler={this.unenrollReporteesToModule}/>);
        }
        return btns;
    },

    onReporteeSelect: function (reportees) {
        let enroll = 0, unEnroll = 0;
        reportees?.forEach(reportee =>{
            if(reportee.canEnroll){
                enroll +=1;
            }
            else if(reportee.canUnEnroll){
                unEnroll +=1;
            }
        })
        this.setState({
            selectedReportees: reportees,
            selectedReporteesCount: {
                enroll: enroll,
                unEnroll: unEnroll
            }
        })
    },

    renderWithTitle: function (renderCallback) {
        return <div className={"manager-type-selector"} key={new Date().valueOf()}>
            <div className={"manager-type col-sx-4"}>
                {S.getLocaleText("exploreView.moduleDetailedPopup.enrollReportees.myReporteeLabel")}
            </div>
            <div className={"manager-type-name"}>{renderCallback}</div>
        </div>;
    },

    renderManagerTypeFilter: function () {
        const { availableManagerTypes } = this.state;
        return (
            <SelectControl
                name="form-field-name"
                className={"manager-type-dropdown"}
                searchable={false}
                clearable={false}
                options={availableManagerTypes}
                value={this.state.selectedManagerTypeId}
                onChange={this.onChangeManagerType}/>
        )
    },

    renderManagerTypeTitle: function () {
        return this.state.availableManagerTypes[0]?.label || "";
    },

    renderHeader: function () {
        const { availableManagerTypes } = this.state;
        if (availableManagerTypes.length > 1) {
            return this.renderWithTitle(this.renderManagerTypeFilter());
        } else {
            return this.renderWithTitle(this.renderManagerTypeTitle());
        }
    },

    renderLoadingView: function () {
        return <p>{S.getLocaleText("exploreView.moduleDetailedPopup.enrollReportees.fetchInProgress")}</p>;
    },

    renderReportees: function () {
        const { selectedManagerTypeId, moduleDiscouverability: moduleUdfObj } = this.state;
        const { user, onCancel, moduleData, } = this.props;
        const { moduleId, moduleType, currentBatchId = 0 } = moduleData;
        const isClassRoomModule = moduleType == Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
        const moduleConfig = user.getPlatformModuleConfiguration();
        const hasMultiBatchSupport = moduleConfig.toEnableMultiBatchSupportForLearners();
        const {
            CAN_ENROLL,
            ENROLLED,
            BATCH_INSTRUCTOR,
            ACTIVE_IN_SINGLE_BATCH,
            ACTIVE_IN_MULTI_BATCH,
            EVALUATOR
        } = EnrollmentStatusCode;

        const responseParser = (response) => {
            response.userDetails = response.userDetails.map(reportee =>{
                const { enrollmentStatusCode, enrolledStatusMessage } = reportee.enrollmentDetail;
                let haveEnrollAccess = true;
                if(moduleUdfObj && Object.keys(moduleUdfObj).length > 0){
                    const userUdf = reportee.userFields.reduce((acc, cur) => ({...acc, [cur.fieldName]: cur.fieldValue}), {})
                    haveEnrollAccess = Object.keys(moduleUdfObj).every(key => moduleUdfObj[key].includes(userUdf[key]));
                }
                const validStatusCodes = hasMultiBatchSupport ? [CAN_ENROLL, ACTIVE_IN_SINGLE_BATCH, ACTIVE_IN_MULTI_BATCH] : [CAN_ENROLL];
                const isEnrolled = enrollmentStatusCode === ENROLLED;
                const canEnroll = validStatusCodes.includes(enrollmentStatusCode);

                reportee.canEnroll = haveEnrollAccess && canEnroll;
                reportee.canUnEnroll = isClassRoomModule && isEnrolled;
                reportee.canSelect = reportee.canEnroll || reportee.canUnEnroll;
                reportee.alertMessage = "";

                if(!haveEnrollAccess && !isEnrolled) {
                    reportee.alertMessage = S.getLocaleText("exploreView.moduleDetailedPopup.enrollReportees.noAccess");
                    return reportee;
                }

                switch(enrollmentStatusCode) {
                    case ENROLLED:
                        reportee.alertMessage = isClassRoomModule
                            ? S.getLocaleText("exploreView.moduleDetailedPopup.enrollReportees.alreadyEnrolledBatch")
                            : S.getLocaleText("exploreView.moduleDetailedPopup.enrollReportees.noAccess");
                        break;
                    case BATCH_INSTRUCTOR:
                        reportee.alertMessage = S.getLocaleText("skillDetailedView.creation.instructorOfBatch");
                        break;
                    case ACTIVE_IN_SINGLE_BATCH:
                        reportee.alertMessage = S.getLocaleText("exploreView.moduleDetailedPopup.enrollReportees.alreadyEnrolledOtherBatch")
                            .format(enrolledStatusMessage);
                        break;
                    case ACTIVE_IN_MULTI_BATCH:
                        reportee.alertMessage = S.getLocaleText("exploreView.moduleDetailedPopup.enrollReportees.alreadyEnrolledMultiBatch");
                        break;
                    case EVALUATOR:
                        alertMessage = S.getLocaleText("exploreView.moduleDetailedPopup.enrollReportees.evaluator");
                        break;
                    default:
                        break;
                }
                return reportee;
            });
            return response;
        }

        const rowAlert = (reportee) => reportee.alertMessage;
        const onBeforeRowSelect = (reportee) => reportee.canEnroll || reportee.canUnEnroll;

        return (
        <div className="reportees-selection-screen">
            <SkilltronUI.util.UserSelectionWidget
                key={selectedManagerTypeId}
                user={user}
                rowSelectable={true}
                toIncludeTeamFilter={true}
                fetchOnlyActiveUsers={true}
                allowSelectAllPageUsers={false}
                extraQueryParams={{
                    FetchReportees: true,
                    ManagerTypeId: selectedManagerTypeId,
                }}
                apiUrl={`api/user/searchReporteesForModuleEnrollment/${moduleId}?batchId=${currentBatchId}`}
                proceedButtonLabel={this.getButtonLabel}
                onRowChecked={this.onReporteeSelect}
                onProcessSelection={()=>{}}
                onCancel={() => onCancel()}
                windowHeading={this.renderHeader()}
                onResponseParser={responseParser}
                rowAlert={rowAlert}
                onBeforeRowSelect={onBeforeRowSelect}
                additionalButtons={this.getAdditionalBtns()}
                />
        </div>);
    },

    render: function () {
        if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return this.renderLoadingView();
        }
        return this.renderReportees();
    }
});


const EnrollmentStatusCode = {
    CAN_ENROLL: 0,
    ENROLLED: 1,
    BATCH_INSTRUCTOR: 2,
    ACTIVE_IN_SINGLE_BATCH: 3,
    ACTIVE_IN_MULTI_BATCH: 4,
    EVALUATOR: 5
};