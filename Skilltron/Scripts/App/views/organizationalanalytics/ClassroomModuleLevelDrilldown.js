Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.organizationalanalytics");

SkilltronUI.view.organizationalanalytics.ClassroomModuleLevelDrilldown = React.createClass({

    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        managerTypeId: React.PropTypes.number,
        managerId: React.PropTypes.number,
        reporteeType: React.PropTypes.number,
        moduleId: React.PropTypes.number,
        user: React.PropTypes.object
    },

    getInitialState: function () {
        return {
            viewState: 0,
            moduleData: []
        }
    },

    componentDidMount: function () {
        this.getAnalyticsData();
    },

    getAnalyticsData: function (skillData) {
        var me = this,
            parameters = {
                managerTypeId: this.props.managerTypeId,
                managerId: this.props.managerId,
                reporteeType: this.props.reporteeType,
                moduleId: this.props.moduleId
            };

            var urlWithParams = Skilltron.app.AppHelper.getServerUrl("api/organisationalanalytics/GetOrganisationReportByBatchesForModule");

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
            parameterString: JSON.stringify(parameters),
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
                console.log(result);
                result.forEach(function (activityData) {
                    activityData["duration"] = activityData.batchStartDate && activityData.batchEndDate ? "{0} - {1}".format(moment(activityData.batchStartDate).format('MMM Do YYYY'), moment(activityData.batchEndDate).format('MMM Do YYYY')) : "-";
                });
                me.setState({
                    moduleData: result,
                    loadingState: result.length === 0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }
        });
        getDataForTables.submitRequest();
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("courseManagementView.classroom.loadingAnalytics");
        return (
            <div className="full-height">
                {this.getCenteredMessageDisplay("", message, true)}
            </div>
        );
    },

    showData: function () {
        return (
            <div className="tab-table-ctr classroom-module-drilldown">
                {this.renderUI()}
            </div>
        );
    },

    renderUI: function () {
        batchTable = (<SkilltronUI.util.SearchWidget
            nonSelectable={true}
            key={this.state.viewState}
            rowsData={this.state.moduleData}
            columns={this.getcolumnData()}
            identifierColumn={"batchId"}
            ctrCls={""}
            editable={false}
            deletable={false}
            searchable={false}
            hideBottomButtons={true}/>);

        return this.state.viewState === 0 ? batchTable : this.renderReport();
    },

    renderReport: function () {
        var selectedBatch = this.state.moduleBatches.find(function (batch) {
            return batch.batchId === this.state.selectedBatchId;
        }, this);
        var isCompleted = (selectedBatch && selectedBatch.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED);
        var batchCls = (this.state.moduleBatches.length > 1) ? "with-batch" : "";
        return (<div className={"module-completion-report " + batchCls}>
            <SkilltronUI.view.skilldetail.ClassRoomTrackingDetail isCompleted={isCompleted} batchData={selectedBatch}
                                                                  batchParticipants={this.state.sessionParticipants}
                                                                  user={this.props.user}
                                                                  isReadOnly={true} moduleData={this.state.moduleInfo}/>
            <hr/>
        </div>);
    },

    getcolumnData: function () {
        var me = this;
        return [{
            key: "batchName",
            name: S.getLocaleText("courseManagementView.batchDetails.batchNameLabelExport"),
            cls: "col-sm-3 col-xs-3 row-padding",
            sortable: true,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING
        },
            {
                key: "duration",
                name: S.getLocaleText("courseManagementView.batchDetails.batchDuration"),
                cls: "col-sm-4 col-xs-4 row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "userCount",
                name: S.getLocaleText("courseManagementView.classroom.invited"),
                cls: "col-sm-2 col-xs-2 row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.VISUAL_NUMBER,
                renderer: function (data) {
                    return "{0}".format(data.userCount);
                }
            },
            {
                key: "attendedCount",
                name: S.getLocaleText("courseManagementView.classroom.attended"),
                cls: "col-sm-2 col-xs-2 row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.VISUAL_NUMBER,
                renderer: function (data) {
                    return "{0}".format(data.attendedCount);
                }
            },
            {
                key: "",
                name: "",
                cls: "col-sm-1 col-xs-1 row-padding half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return <AppButton buttonIconCls="icon-analytics"
                                      clickHandler={me.showDrilldownforBatch.bind(null, data)}/>;
                }
            }
        ]
    },

    showDrilldownforBatch: function (data) {
        var me = this, currentBatchId = data.batchId;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("courseManagementView.classroom.fetchingAnalitics")});
        var getBatchesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleBatches/{0}".format(this.props.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var batches = JSON.parse(response), moduleBatches = [];
                console.log(batches);
                if (batches.length > 0) {
                    batches.forEach(function (batch) {
                        var batchRecord = new Skilltron.model.skill.ModuleBatch(batch);
                        batchRecord.batchInstructors = batch.batchInstructors;
                        moduleBatches.push(batchRecord);
                    });
                }
                var selectedBatch = moduleBatches.find(function (batch) {
                    return batch.batchId === currentBatchId
                });
                me.setState({
                    moduleBatches: moduleBatches
                }, function () {
                    me.setState({
                        selectedBatchId: selectedBatch ? selectedBatch.batchId : 0,
                    }, function () {
                        me.getClassRoomParticipants();
                    });
                });
            }
        });
        getBatchesOperation.submitRequest();
    },

    getClassRoomParticipants: function () {
        var me = this;
        var moduleBatches = this.state.moduleBatches;
        var getClassRoomParticipantsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getLearnerModuleCompletionReport?moduleId={0}&batchId={1}".format(this.props.moduleId, this.state.selectedBatchId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var learerModuleCompletiondata = JSON.parse(data);
                var trackingDetails = Skilltron.model.skill.ClassRoomParticipant.getTrackingDetails(learerModuleCompletiondata, moduleBatches, me.state.selectedBatchId, false);
                me.setState({
                    sessionParticipants: trackingDetails.audiences,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                }, me.getModuleData);
            }
        });
        getClassRoomParticipantsOperation.submitRequest();
    },

    getModuleData: function () {
        var me = this;
        var getModuleDetailOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleDetailsSummaryForSkillMaster/{0}".format(this.props.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var classRoomModule = new Skilltron.model.skill.ClassRoomModule(JSON.parse(data));
                me.setState({
                    moduleInfo: classRoomModule,
                    viewState: 1
                });
            }
        });
        getModuleDetailOperation.submitRequest();
    },

    showEmptyData: function () {
        return (
            <div className="empty-data-view">
                <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("courseManagementView.classroom.emptyData")}
                    iconCls="icon-user"
                />
            </div>
        );
    },


});
