Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.teams");

SkilltronUI.view.teams.ReporteeHeaderRow = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        ctrCls: React.PropTypes.string,
        managerData: React.PropTypes.object,
        selectedManager: React.PropTypes.object,
        managerTypeData: React.PropTypes.array,
        headerType: React.PropTypes.number,
        isArrowNeeded: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            headerType: 1 // 1 - Reportee Header 2 - Journey Header
        };
    },

    render: function () {
        if (this.props.headerType === 1) {
            return this.renderReporteeHeadeer();
        }
        else {
            return this.renderJourneyHeader();
        }
    },

    renderReporteeHeadeer: function () {
        var managerData = this.props.managerData;
        var reportingLearners = managerData.managerDrilldownList.find(function (drillDownData) {
            return drillDownData.associatedManagerType === 1;
        });
        var hrLearners = managerData.managerDrilldownList.find(function (drillDownData) {
            return drillDownData.associatedManagerType === 2;
        });
        var directReportingType = this.props.managerTypeData.find(function (managerType) {
            return managerType.managerTypeId === 1;
        });
        var hrReportingType = this.props.managerTypeData.find(function (managerType) {
            return managerType.managerTypeId === 2;
        });

        var clickableCls = (this.props.selectedManager.managerId === managerData.managerId) ? "" : "clickable";
        var arrowCls = (this.props.isArrowNeeded) ? "arrow-element" : "";

        var skillCount = (managerData.skillsCount === 1) ? S.getLocaleText("teamsView.filterHeader.singleSkillCount").format(managerData.skillsCount) : S.getLocaleText("teamsView.filterHeader.skillCount").format(managerData.skillsCount);
        var moduleCount = (managerData.modulesCount === 1) ? S.getLocaleText("teamsView.filterHeader.singleModuleCount").format(managerData.modulesCount) : S.getLocaleText("teamsView.filterHeader.moduleCount").format(managerData.modulesCount);

        return (<div className={"col-xs-12 reportee-header-row " + arrowCls}>
            <div className={"col-xs-3 " + clickableCls} onClick={this.onManagerSelection}>
                {managerData.managerName}
            </div>
            <div className={"col-xs-2 row-item"}>
                {skillCount}
            </div>
            <div className={"col-xs-1 row-item"}>
                {moduleCount}
            </div>
            <div className={"col-xs-1 row-item"}>
                {Math.round(managerData.completionRatio)}% Completion Ratio
            </div>
            {reportingLearners && <div className={"col-xs-2 row-item"}>
                {"{0} {1} {2}".format((reportingLearners) ? reportingLearners.directLearners : "", directReportingType.managerTypeName, S.getLocaleText("common.multipleUsers"))}
            </div>}
            {reportingLearners && <div className={"col-xs-1 row-item"}>
                {Math.round((reportingLearners) ? reportingLearners.completionRatio : 0)}% Completion Ratio
            </div>}
            {hrLearners && <div className={"col-xs-1 row-item"}>
                {"{0} {1} {2}".format((hrLearners) ? hrLearners.directLearners : "", hrReportingType.managerTypeName, S.getLocaleText("common.multipleUsers"))}
            </div>}
            {hrLearners && <div className={"col-xs-2 row-item"}>
                {Math.round((hrLearners) ? hrLearners.completionRatio : 0)}% Completion Ratio
            </div>}
        </div>);
    },

    renderJourneyHeader: function () {
        var managerData = this.props.managerData;
        var reportingLearners = managerData.managerDrilldownList.find(function (drillDownData) {
            return drillDownData.associatedManagerType === 1;
        });
        var hrLearners = managerData.managerDrilldownList.find(function (drillDownData) {
            return drillDownData.associatedManagerType === 2;
        });
        var directReportingType = this.props.managerTypeData.find(function (managerType) {
            return managerType.managerTypeId === 1;
        });
        var hrReportingType = this.props.managerTypeData.find(function (managerType) {
            return managerType.managerTypeId === 2;
        });

        var clickableCls = (this.props.selectedManager.managerId === managerData.managerId) ? "" : "clickable";
        var arrowCls = (this.props.isArrowNeeded) ? "arrow-element" : "";

        var skillCount = (managerData.skillCount === 1) ? S.getLocaleText("teamsView.filterHeader.singleSkillCount").format(managerData.skillCount) : S.getLocaleText("teamsView.filterHeader.skillCount").format(managerData.skillCount);
        var moduleCount = (managerData.modulesCount === 1) ? S.getLocaleText("teamsView.filterHeader.singleModuleCount").format(managerData.modulesCount) : S.getLocaleText("teamsView.filterHeader.moduleCount").format(managerData.modulesCount);
        var journeyCount = <div
            className={"count"}>
            <span>{managerData.journeyCount}</span>{"{0} ".format((managerData.journeyCount === 1) ? " Journey" : " Journeys")}
        </div>;
        var directLearnerJourneyCount = "{0} {1}".format((reportingLearners) ? reportingLearners.journeyCount : 0, (reportingLearners.journeyCount === 1) ? " Journey" : " Journeys");
        var hrLearnerJourneyCount = "{0} {1}".format((hrLearners) ? hrLearners.journeyCount : 0, (hrLearners.journeyCount === 1) ? " Journey" : " Journeys");

        return (<div className={"col-xs-12 reportee-header-row " + arrowCls}>
            <div className={"col-xs-2 " + clickableCls} onClick={this.onManagerSelection}>
                {managerData.managerName}
            </div>
            <div className={"col-xs-1 row-item"}>
                {journeyCount}
            </div>
            <div className={"col-xs-1 row-item"}>
                {skillCount}
            </div>
            <div className={"col-xs-1 row-item"}>
                {moduleCount}
            </div>
            <div className={"col-xs-1 row-item"}>
                {Math.round(managerData.completionPercentage)}% Completion Ratio
            </div>
            {reportingLearners && <div className={"col-xs-1 row-item"}>
                {"{0} {1} {2}".format((reportingLearners) ? reportingLearners.directLearners : "", directReportingType.managerTypeName, S.getLocaleText("common.multipleUsers"))}
            </div>}
            {reportingLearners && <div className={"col-xs-1 row-item"}>
                {directLearnerJourneyCount}
            </div>}
            {reportingLearners && <div className={"col-xs-1 row-item"}>
                {Math.round((reportingLearners) ? reportingLearners.completionRatio : 0)}% Completion Ratio
            </div>}
            {hrLearners && <div className={"col-xs-1 row-item"}>
                {"{0} {1} {2}".format((hrLearners) ? hrLearners.directLearners : "", hrReportingType.managerTypeName, S.getLocaleText("common.multipleUsers"))}
            </div>}
            {hrLearners && <div className={"col-xs-1 row-item"}>
                {hrLearnerJourneyCount}
            </div>}
            {hrLearners && <div className={"col-xs-1 row-item"}>
                {Math.round((hrLearners) ? hrLearners.completionRatio : 0)}% Completion Ratio
            </div>}
        </div>);
    },

    onManagerSelection: function () {
        this.props.onManagerSelection(this.props.managerData, true);
    }
});
