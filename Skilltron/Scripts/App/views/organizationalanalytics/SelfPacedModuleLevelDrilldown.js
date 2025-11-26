Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.organizationalanalytics");

SkilltronUI.view.organizationalanalytics.SelfPacedModuleLevelDrilldown = React.createClass({

    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        serviceUrl: React.PropTypes.string.isRequired,
        serviceParams: React.PropTypes.any,
        onAnalyticsClick: React.PropTypes.func,
        canFetchAnalytics: React.PropTypes.bool,
        selfpacedModuleData: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            serviceParams: {},
            onAnalyticsClick: null,
            canFetchAnalytics:true,
            selfpacedModuleData:{}
        }
    },

    getInitialState: function () {
      return {
        viewState: 0,
        moduleData: []
      }
    },

    componentWillReceiveProps: function (nextProps) {
        if (this.props.canFetchAnalytics !== nextProps.canFetchAnalytics) {
            if (nextProps.canFetchAnalytics) {
                this.getAnalyticsData();
            }
        }
    },

    componentDidMount: function () {
        if (this.props.canFetchAnalytics) {
            this.getAnalyticsData();
        }
    },

    getAnalyticsData: function (skillData) {
        var me = this;
        var urlWithParams = Skilltron.app.AppHelper.getServerUrl(me.props.serviceUrl);
        Logger.logInfo({
            dbPointer: me.props.user.dbPointer,
            logText: "Report loading",
            host: window.location.host,
            level: "INFO",
            logSender: "My People Analytics",
            userAgentString: navigator.userAgent,
            userName: me.props.user.userName,
            additionalData: {
                url: window.location.href,
                serviceUrl: urlWithParams,
                reportDetail: "Module Level",
                reportLevel: 3
            }
        })
        var startTime = new Date();
        var getDataForTables = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(me.props.serviceParams),
            callback: function (data) {
                const endTime = new Date();
                Logger.logInfo({
                    dbPointer: me.props.user.dbPointer,
                    logText: "Report loaded",
                    host: window.location.host,
                    level: "INFO",
                    logSender: "My People Analytics",
                    userAgentString: navigator.userAgent,
                    userName: me.props.user.userName,
                    timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                    additionalData: {
                        url: window.location.href,
                        serviceUrl: urlWithParams,
                        reportDetail: "Module Level",
                        reportLevel: 3
                    }
                })
                var result = JSON.parse(data);
                var activities = [];
                result.forEach(function (activityData) {
                    var activity = new Skilltron.model.Activity({
                        activityId: activityData.activityId,
                        mappingMetadata: activityData.mappingMetadata,
                        activityType: activityData.activityTypeId,
                        name: activityData.activityName
                    });
                    var groupIndex = activities.findIndex(function (activityToRender) {
                        return activityToRender.groupId === activity.groupId;
                    });
                    if (groupIndex === -1 || activity.groupId === 0) {
                        activity.completionCount = activityData.completionCount;
                        activity.inProgressCount = activityData.inProgressCount;
                        activity.notStartedCount = activityData.notStartedCount;
                        activity.userCount = activityData.userCount;
                        activity.volume = activityData.volume;
                        activity.isConsumed = activityData.inProgressCount + activityData.completionCount !== 0 ? true : false;
                        activities.push(activity);
                    }
                });

                me.setState({
                    moduleData: activities,
                    loadingState: result.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }
        });
        getDataForTables.submitRequest();
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("orgReport.analytics.fetchingActivityLevelDataMsg");
        return (
            <div className="full-height">
                {this.getCenteredMessageDisplay("" , message, true)}
            </div>
        );
    },

    showData: function() {
      return (
        <div className="tab-table-ctr selfpaced-module-drilldown">
            <SkilltronUI.util.SearchWidget
                nonSelectable={true}
                key={"Self-Pace-Module-Activities-listing"}
                rowsData={this.state.moduleData}
                columns={this.getColumnData()}
                identifierColumn={"activityId"}
                ctrCls={""}
                editable={false}
                needHorizontalScroll={true}
                deletable={false}
                searchable={false}
                hideBottomButtons={true} />
        </div>
      );
    },

    getColumnData: function() {
        var me = this, analyticsColumn = "";
        var mainTableColumns = [{
            key: "activity",
            name: "",
            cls: "col-sm-4 col-xs-4 row-padding name-column",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING,
            renderer: function(data){
                var displayMeta = data.getActivityTypeDisplayMeta();
                return (<div className="activity-details">
                    <AppIcon iconCls={displayMeta.iconCls} ctrCls="activity-icon"/>
                    <div className="activity-name-details-ctr">
                        <div className="activity-name">{data.name}</div>
                        <div className="activity-type-name">{"({0})".format(displayMeta.typeName)}</div>
                    </div>
                </div>)
            },
        },
        {
            key: "notStartedCount",
            name: "",
            cls: "col-sm-2 col-xs-2 row-padding half-string-column",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING,
            renderer: function (data) {
                var keyData = data.notStartedCount, ctrCls = "not-started-span";
                return me.activityResult(keyData, ctrCls, this);
            }
        },
        {
            key: "inProgressCount",
            name: "",
            cls: "col-sm-2 col-xs-2 row-padding half-string-column",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING,
            renderer: function (data) {
                var keyData = data.inProgressCount, ctrCls = "in-progress-span";
                return me.activityResult(keyData, ctrCls, this);
            }
        },
        {
            key: "completionCount",
            name: "",
            cls: "col-sm-4 col-xs-4 row-padding half-string-column",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING,
            renderer: function (data) {
                var keyData = data.completionCount, ctrCls = "completed-span";
                return me.activityResult(keyData, ctrCls, this);
            }
        }];

        analyticsColumn = [{
            key: "",
            name: "",
            cls: "col-sm-4 col-xs-4 row-padding half-string-column text-center",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING,
            renderer: function (data) {
                let activity = data;
                if(activity?.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ_V2){
                    activity = me.props?.selfpacedModuleData?.activities?.find((a)=> a?.activityId == activity?.activityId)
                }
                return me.doesActivityHaveAnalytics(activity) ? (<AppButton buttonIconCls="corp-analytics-icon-18" buttonCls={"cta-button"} buttonLabel={"common.analytics"} isNewIcon={true}
                                   clickHandler={me.navigateToAnalyticsData.bind(null, activity)} disabled = {activity.activityType === Skilltron.model.Activity.ActivityTypes.VIDEO && !data.isConsumed}/>) : "-";
            }
        }];

        return this.props.onAnalyticsClick !== null ? mainTableColumns.concat(analyticsColumn) : mainTableColumns;
    },

    doesActivityHaveAnalytics: function (data) {
        var activitiesWithoutAnalytics = [Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO, Skilltron.model.Activity.ActivityTypes.WEBLINK];
        return !activitiesWithoutAnalytics.contains(data.activityType);
    },

    navigateToAnalyticsData: function (data) {
        /*if (this.props.moduleData) {
            var param = {
            skillId: this.props.moduleData.skillId,
            skillName: this.props.moduleData.skillName,
            skillPermissions: this.props.user.skillPermissions
        };
        var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(param);
        localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.ACTIVITY_TO_OPEN, JSON.stringify(data.activityId));
        Skilltron.app.AppHelper.navigateToUrl("/selfpaced/create/{0}/{1}/1/{2}".format(this.props.moduleData.skillId, this.props.moduleData.moduleId, meta));
        }
        else {
            this.props.onAnalyticsClick(data, true);
        }*/
        this.props.onAnalyticsClick(data, true) // To do: Need to implement for ORG analytics
    },

    activityResult: function(keyData, ctrCls, data){
        var activityStatus, keyValue;
        switch (data.key) {
            case "completionCount":
                keyValue = keyData === 1 ? S.getLocaleText("orgReport.analytics.activityCompletionStatus.singular") : S.getLocaleText("orgReport.analytics.activityCompletionStatus.plural");
                break;
            case "inProgressCount":
                keyValue = keyData === 1 ? S.getLocaleText("orgReport.analytics.activityInProgressStatus.singular") : S.getLocaleText("orgReport.analytics.activityInProgressStatus.plural");
                break;
            case "notStartedCount":
                keyValue = keyData === 1 ? S.getLocaleText("orgReport.analytics.activityNotStartedStatus.singular") : S.getLocaleText("orgReport.analytics.activityNotStartedStatus.plural");
                break;
            default:
                keyValue = "";
                break;
        }
        switch (keyData) {
            case 0:
                activityStatus = '-';
                ctrCls = '';
                break;
            case 1:
                activityStatus = {
                    count: "{0} {1}".format(keyData, S.getLocaleText("common.learner")),
                    value: keyValue
                }
                break;
            default:
                activityStatus = {
                    count: "{0} {1}".format(keyData, S.getLocaleText("common.learners")),
                    value: keyValue
                }
                break;
        }
        return (
            <div className={"activity-description-details"}>
                <span className={ctrCls + " icon-definition"}></span>
                <div className="activity-status-holder">
                    <span className="count-span">{activityStatus.count ? activityStatus.count : ''}</span>
                    {activityStatus.value ? activityStatus.value : activityStatus}
                </div>
            </div>
        );
    },

    showEmptyData: function () {
        return (
            <div className="empty-data-view">
                <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("orgReport.analytics.noAnalyticsDataFoundMsg")}
                    iconCls="icon-user"
                />
            </div>
        );
    },


});
