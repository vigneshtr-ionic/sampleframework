Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.StudentLiveAnalyticsView = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        userId: React.PropTypes.number,
        userFullName: React.PropTypes.string,
        batchId: React.PropTypes.number,
        courseId: React.PropTypes.number,
        onBack: React.PropTypes.func,
        title: React.PropTypes.string,
        isExportRequired:React.PropTypes.bool,
        batchName:React.PropTypes.string,
        courseName:React.PropTypes.string
    },

    getInitialState: function () {
        return {
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            subjectLiveSession: [],
            selectedSubject: null,

        };
    },

    getDefaultProps: function () {
        return {
            userId: 0,
            onBack:Utils.emptyFn()
        }
    },


    componentDidMount: function () {
        this.getLiveSession();
    },

    getColumns:function () {
        var me=this;
        var columns = [
            {
                key: "lessonName",
                name: "Lesson",
                cls: "col-sm-2 col-md-2 col-xs-12 break-long-text user-name",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "topicName",
                name: "Topic",
                cls: "col-sm-2 col-md-2 col-xs-6 break-long-text ",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "className",
                name: "Live Session Name",
                cls: "col-sm-2 col-md-2 col-xs-6 break-long-text",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "completionStatus",
                name: "Completion Status",
                cls: "col-sm-2 col-md-2 col-xs-6 break-long-text",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return me.getCompletedStatus(data.completionStatus);
                }
            },
            {
                key: "completionPercent",
                name: "Completion Percent",
                cls: "col-sm-2 col-md-2 col-xs-6 break-long-text student-analytics-progressbar-container",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    var index = me.state.subjectLiveSession.indexOf(data);
                    return (
                        <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                            ctrCls="live-session-progress"
                            trailAccent="accent1"
                            progressElementType="Line"
                            strokeWidth={12}
                            value={data.completionPercentage}
                            identifier={"live_session_progressbar_{0}".format(index)}
                        />
                    );
                }
            },
            {
                key: "attendedOn",
                name: "Attended On",
                cls: "col-sm-2 col-md-2 col-xs-6 break-long-text text-center attended-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            }
        ];

        return columns;
    },

    getExcelRows:function(){
        var me=this;
        var excelRows=this.state.subjectLiveSession.map(function(row){
            return ({
                lessonName:row.lessonName,
                topicName: row.topicName,
                className: row.className,
                completionStatus:me.getCompletedStatus(row.completionStatus),
                completionPercent:row.completionPercentage,
                attendedOn:row.attendedOn
            });
        });

        return excelRows;
    },
    getLiveSession: function () {
        this.setState({
            selectedStudent: this.props.userFullName
        });
        var me = this;
        // Skilltron.app.AppHelper.showLoadingMask({
        //     text: S.getLocaleText("studentProgressView.fetchLiveData")
        // });
        var courseId = this.props.courseId;
        var batchId = this.props.batchId;
        var getSubjectLiveSession = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/studentanalytics/getLiveSessionAnalyticsDetail/{0}/{1}/{2}").format(batchId, courseId, me.props.userId),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var resp = JSON.parse(data);
                resp.forEach(function (item, index) {
                    var attendedOn = item.attendedOn;
                    if (attendedOn) {
                        item.attendedOn = moment(item.attendedOn).format("MMM Do, YYYY")
                    }
                    item.identifier = index;
                });
                me.setState({
                    subjectLiveSession: resp
                });
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        getSubjectLiveSession.submitRequest();
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
        })
    },

    getCompletedStatus: function (completionStatus){
        if (completionStatus === Skilltron.model.LiveSessionCompletionStatus.ATTENEDEDLIVE) {
            return "Attended Live"
        } else if (completionStatus === Skilltron.model.LiveSessionCompletionStatus.WATCHEDREPLAY) {
            return "Watched Replay"
        } else if (completionStatus === Skilltron.model.LiveSessionCompletionStatus.ATTENEDEDLIVEANDWATCHEDREPLAY) {
            return "Attended live and watched replay"
        } else {
            return "Not Attended"
        }
    },

    render: function () {
        var columns=this.getColumns();
        var toRender;
        var fetchingMessage = "Loading Live Sessions Data"
        if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING || this.state.subjectLiveSession.length < 1) {
            toRender = (
                <SkilltronUI.util.EmptyDataView ctrCls={"programs-empty-view "}
                    iconCls={"icon-skill-loading"}
                    displayMsg={fetchingMessage} />);

        } else {
            var backBtnLabel = "<{0}".format(S.getLocaleText("common.goBack"));
            if(this.props.isExportRequired){
                var exportName="{0}-{1}-{2}".format(this.props.userFullName,this.props.courseName,this.props.batchName);
                var fileName="{0}-{1}.xlsx".format(exportName, moment().format('MM-DD-YYYY HH:MM'));
            }
            toRender = (
                <div className="student-activity-grid-ctr ">
                    <div className={"student-activity-grid-header col-xs-12 col-sm-10 col-md-12"}>
                        <a className={"back-btn pull-left"} onClick={this.props.onBack}>
                            {backBtnLabel}
                        </a>
                        <div className={"student-activity-grid-title col-xs-12 text-center"} >
                            {this.props.title}
                        </div>
                    </div>
                    {this.props.isExportRequired ? 
                    <SkilltronUI.util.ExportButton ctrCls={"live-analytics-export-btn {0}".format(this.state.subjectLiveSession.length >0 ? "" : "invisible")} 
                    columns={columns} rows={this.getExcelRows()} 
                    workSheetName={exportName} fileName={fileName} /> : ""}
                    <SkilltronUI.util.SearchWidget key={3}
                        nonSelectable={true}
                        identifierColumn="identifier"
                        rowsData={this.state.subjectLiveSession}
                        columns={columns}
                        ctrCls="col-xs-12 student-learning-analytics-grid-container   col-xs-12 col-sm-10 col-md-12"
                        editable={false}
                        searchable={false}
                        isPagingNeeded={true} />
                </div>)

        }



        return toRender;


    }

});