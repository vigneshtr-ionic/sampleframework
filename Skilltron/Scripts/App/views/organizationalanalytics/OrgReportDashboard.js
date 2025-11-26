Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.organizationalanalytics");

SkilltronUI.view.organizationalanalytics.OrgReportDashboard = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        ctrCls: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    getInitialState: function () {
        return {
            managerTypes: [],
            currentManagerType: null,
            countChartData: {
                categories: [S.getLocaleText("common.skills"), S.getLocaleText("common.modules"), S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryTypeDefinitions.Assessments")]
            }
        }
    },

    componentDidMount: function () {
        this.getManagerTypes();
    },

    showFetchingMessage: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls={"orgreport-empty-view "}
                                               iconCls="icon-analytics"
                                               displayMsg={S.getLocaleText("orgReport.dashboard.preparingReportMsg")}/>;
    },

    showEmptyData: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls={"orgreport-empty-view "}
                                               iconCls="icon-analytics"
                                               displayMsg={S.getLocaleText("orgReport.dashboard.emptyDataMsg")}/>;
    },

    showData: function () {
        var managerTypeDropDown = this.renderManagerTypeDropDown();

        return <div className={"row orgreport-container " + this.props.ctrCls}>
            {!managerTypeDropDown ? "" :
                <div className={"col-xs-4 col-xs-offset-4 no-padding manager-types-container"}>
                    <div className={"manager-types"}>
                        <div className={"manager-type-label"}>
                            {S.getLocaleText("orgReport.dashboard.viewAsLabel")}
                        </div>
                        {managerTypeDropDown}
                    </div>
                </div>
            }
            {this.renderOJtManagerDashboardBtn()}
            <div className={"report-container"}>
                <SkilltronUI.view.organizationalanalytics.OrganizationAnalyticsView key={this.state.currentManagerType}
                                                                                    user={this.props.user}
                                                                                    userContext={this.props.userContext}
                                                                                    selectedManagerType={this.state.currentManagerType}/>
            </div>
        </div>;
    },

    renderOJtManagerDashboardBtn: function () {
        if (!this.props.user.isCustomOjtManagerDashboardEnabled()) return;
        return (<AppButton
            buttonLabel="orgReport.dashboard.custtomOjtManagerDashBoardLbl"
            buttonCls={'ojt-dashboard-container'}
            clickHandler={() => {
                Skilltron.app.AppHelper.navigateToUrl('/ojt-manager-dashboard')
            }} />)
    },

    renderManagerTypeDropDown: function () {
        var toRender = null;
        if (this.state.managerTypes.length > 1) {
            var managerTypeOptions = this.state.managerTypes.map(function (managerType) {
                return {value: managerType.managerTypeId, label: managerType.managerTypeName};
            });
            toRender =  <SelectControl name="form-field-name" className={""} value={this.state.currentManagerType}
                                  searchable={false}
                                  clearable={false} options={managerTypeOptions}
                                  onChange={this.setManagerType}/>
        }
        return toRender;
    },

    setManagerType: function (selectedManagerType) {
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.MY_PEOPLE_ANALYTICS_FILTER)
        this.setState({
            currentManagerType: selectedManagerType.value
        });
    },

    getManagerTypes: function () {
        var me = this;
        Skilltron.app.StaticDataHelper.getManagerTypeDefinitionsForMyReportingTrees().then(function(managerTypes){
            me.setState({
                managerTypes: managerTypes,
                loadingState: (managerTypes.length > 0) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                currentManagerType: managerTypes.length > 0 ? managerTypes[0].managerTypeId : null
            }, function () {
                me.getSkillCountDetail();
            })
        })
    },

    getSkillCountDetail: function () {

    }

});
