Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.StudentHomeActivityAnalyticsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        batchId: React.PropTypes.number.isRequired,
        courseId: React.PropTypes.number.isRequired,
        title: React.PropTypes.string,
        userId: React.PropTypes.number,
        userFullName:React.PropTypes.string,
        ctrCls: React.PropTypes.string,
        onBack: React.PropTypes.func,
        isExportRequired:React.PropTypes.bool,
        batchName:React.PropTypes.string,
        courseName:React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            userId:0,
            isExportRequired:false,
            onBack:Utils.emptyFn()
        };
    },

    componentDidMount: function () {
        var me = this;
        var getSubjectHomeActivity = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/studentanalytics/getHomeActivityAnalytics/{0}/{1}/{2}").format(me.props.batchId,me.props.courseId,me.props.userId),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var resp = JSON.parse(data);
                resp.forEach(function(item,index){
                    var completed = item.completedOn;
                    if(completed) {
                        item.completedOn = moment(item.completedOn).format("MMM Do, YYYY");
                    }
                    item.identifier = index;
                });
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    homeActivity:resp
                });
            }
        });
        getSubjectHomeActivity.submitRequest();
    },

    showFetchingMessage: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls="module-empty-view"
                                               iconCls="icon-user"
                                               displayMsg={S.getLocaleText("studentProgressView.fetchHomeActivitiesMsg")} />;
    },

    showEmptyData: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls="module-empty-view"
                                               iconCls="icon-user"
                                               displayMsg={S.getLocaleText("widgets.common.noDataFound")} />;
    },

    showData: function () {
        var toRender;
        var columns = this.getColumns();
        var backBtnLabel="<{0}".format(S.getLocaleText("common.goBack"));
        if(this.props.isExportRequired){
            var exportName="{0}-{1}-{2}".format(this.props.userFullName,this.props.courseName,this.props.batchName);
            var fileName="{0}-{1}.xlsx".format(exportName, moment().format('MM-DD-YYYY HH:MM'));
        }
        toRender =(<div className={"student-activity-grid-ctr {0}".format(this.props.ctrCls)}>
            <div className={"student-activity-grid-header col-xs-12"}>
                <a className={"pull-left back-btn"} onClick={this.props.onBack}>
                    {backBtnLabel}
                </a>
                <div className={"student-activity-grid-title col-xs-12 text-center"} >{this.props.title}</div>
            </div>
            {this.props.isExportRequired ? <SkilltronUI.util.ExportButton 
            ctrCls={"live-analytics-export-btn {0}".format(this.state.homeActivity.length >0 ? "" : "invisible")}
            columns={columns} rows={this.getExcelRows()} sortColumn={"lessonName"} 
            workSheetName={exportName} fileName={fileName} />: ""}
            <SkilltronUI.util.SearchWidget key={2}
                                           nonSelectable={true}
                                           identifierColumn="identifier"
                                           rowsData={this.state.homeActivity}
                                           columns={columns}
                                           ctrCls="col-xs-12 student-learning-analytics-grid-container"
                                           editable={false}
                                           searchable={false}
                                           isPagingNeeded={true}/></div>)

        return toRender;
    },

    getColumns: function(){
        var me=this;
        var columns = [
            {
                key: "lessonName",
                name: "Lesson",
                cls: "col-sm-3 col-xs-12 break-long-text user-name",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "topicName",
                name: "Topic",
                cls: "col-sm-2 col-xs-6 break-long-text",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "activityName",
                name: "Activity Name",
                cls: "col-sm-3 col-xs-6 break-long-text",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function(data) {

                    var activityObject = new Skilltron.model.Activity({
                        activityType: data.activityTypeId
                    });
                    var activityType = activityObject.getActivityTypeDisplayMeta();

                    return  (<div>
                        {data.activityName} <span className={"activity-type-lbl"}>{activityType.typeName}</span>
                    </div>)
                }
            },
            {
                key: "hasCompleted",
                name: "Completed Status",
                cls: "col-sm-2 col-xs-6 break-long-text",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function(data){
                    return me.getCompletedStatus(data);
                } 
            },
            {
                key: "completedOn",
                name: "Completed On",
                cls: "col-sm-2 col-xs-6 break-long-text text-center attended-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            }
        ];
        return columns;
    },

    getCompletedStatus:function(data){
        if(data.hasCompleted){
            return "Completed"
        }else if(data.hasProgressed){
            return "In Progress"
        }else {
            return "Not Started"
        }
    },

    getExcelRows:function(){
        var excelRows=this.state.homeActivity.map(function(data){
         return {
             lessonName:data.lessonName,
             topicName:data.topicName,
             activityName:data.activityName,
             hasCompleted:this.getCompletedStatus(data),
             completedOn:data.completedOn
         }   
        },this);

        return excelRows;
    }

});