Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.StudentLearningAnalyticsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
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
            viewState:1, // 1 - Student Learning Progress Report, 2 - SubjectWise Home Activities, 3 - Subjectwise Live sessions
            selectedSubject:null,
            analyticsDetail:[]
        };
    },

    componentDidMount: function () {
        var me = this;
        var getStudentLearningAnalytics = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/studentanalytics/getStudentLearningAnalytics"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
               var resp=JSON.parse(data);
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    studentAnalyticsData:resp,
                    analyticsDetail:resp.analyticsDetail
                });
            }
        });
        getStudentLearningAnalytics.submitRequest();
    },

    showFetchingMessage: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls="module-empty-view"
                                               iconCls="icon-user"
                                               displayMsg={S.getLocaleText("studentProgressView.fetchDataMsg")} />;
    },

    showEmptyData: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls="module-empty-view"
                                               iconCls="icon-user"
                                               displayMsg={S.getLocaleText("widgets.common.noDataFound")} />;
    },

    showData: function () {
        var me =this;
        var ctrCls = this.props.ctrCls || "v-span-viewport-below-top-bar";

        return (
            <div className={"row student-learning-analytics include-embed-buttons " + ctrCls}>
                <div className="learning-analytics-header  col-xs-12 col-sm-12 col-md-12 text-center">
                    {S.getLocaleText("studentProgressView.progressViewHeader")}
                </div>
                    {me.getStudentprogress()}
            </div>);
    },

    getStudentAnalyticsReport:function(){
        var toRender;
        var me = this;
        var analyticsData;
        var columns = [
            {
                key: "courseName",
                name: "Subject",
                cls: "col-sm-4 col-xs-12 break-long-text user-name",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return (<div>
                        {"{0} ({1})".format(data.courseName, data.batchName)}
                    </div>)
                }
            },
            {
                key: "homeActivitiesCount",
                name: "Home Activities Count",
                cls: "col-sm-2 col-xs-6 break-long-text text-center",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (data.homeActivitiesCount === 0) ? "0" : data.homeActivitiesCount;
                },
                isClickable: function (data) {
                    return (data.homeActivitiesCount > 0);
                },
                onClick: function (data) {
                    me.getHomeActivity(data);
                }
            },
            {
                key: "homeActivitiesParticipation",
                name: "Participation",
                cls: "col-sm-2 col-xs-6 break-long-text student-analytics-progressbar-container",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    var index = me.state.studentAnalyticsData.analyticsDetail.indexOf(data);
                    return (
                        <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                 ctrCls="home-activities-progress"
                                                                 trailAccent="accent1"
                                                                 progressElementType="Line"
                                                                 strokeWidth={12}
                                                                 value={data.homeActivitiesParticipation}
                                                                 identifier={"home_activities_progressbar_{0}".format(index)}
                        />
                    );
                }
            },
            {
                key: "liveSessionCount",
                name: "Live Session Count",
                cls: "col-sm-2 col-xs-6 break-long-text text-center ",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (data.liveSessionCount === 0) ? "0" : data.liveSessionCount;
                },
                isClickable: function (data) {
                    return (data.liveSessionCount > 0);
                },
                onClick: function (data) {
                    me.getLiveSession(data);
                }
            },
            {
                key: "liveSessionParticipation",
                name: "Participation",
                cls: "col-sm-2 col-xs-6 break-long-text student-analytics-progressbar-container",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    var index = me.state.studentAnalyticsData.analyticsDetail.indexOf(data);
                    return (
                        <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                 ctrCls="live-session-progress"
                                                                 trailAccent="accent1"
                                                                 progressElementType="Line"
                                                                 strokeWidth={12}
                                                                 value={data.liveSessionParticipation}
                                                                 identifier={"live_session_progressbar_{0}".format(index)}
                        />
                    );
                }
            }
        ];
        if(this.state.analyticsDetail.length>0) {
            analyticsData= <SkilltronUI.util.SearchWidget key={1}
                                           nonSelectable={true}
                                           identifierColumn="batchId"
                                           rowsData={this.state.analyticsDetail}
                                           columns={columns}
                                           ctrCls="col-xs-12 student-learning-analytics-grid-container"
                                           editable={false}
                                           searchable={false}/>
        }else {
            analyticsData = (
                <SkilltronUI.util.EmptyDataView ctrCls="module-empty-view"
                                                iconCls="icon-user"
                                                displayMsg={S.getLocaleText("widgets.common.noDataFound")} />
            );
        }
        
        var hours= Math.floor(me.state.studentAnalyticsData.hoursOfLearning) < 1 ? "Less than 1" : Math.floor(me.state.studentAnalyticsData.hoursOfLearning);
            toRender = (
                
                <div className="learning-analytics-container">
                    <div className="learning-analytics-left-pane  col-xs-12 col-sm-10 col-md-8">
                        <div className={"learning-analytics-listing"}>
                            <div
                                className={"item-container"}>
                                <AppIcon iconCls={"icon-skills-badge"} ctrCls={"item-image show-loading-placeholder"}/>
                                <div className={"item-details-container"}>
                                        <span
                                            className={"item-value show-loading-placeholder"}>{me.state.studentAnalyticsData.analyticsDetail.length}</span>
                                    <span
                                        className={"item-description show-loading-placeholder"}>{S.getLocaleText("studentProgressView.noOfSubjects")}</span>
                                </div>
                            </div>
                            <div
                                className={"item-container"}>
                                <AppIcon iconCls={"icon-hours-of-learning"}
                                         ctrCls={"item-image show-loading-placeholder"}/>
                                {/*icon-module2 */}
                                <div className={"item-details-container"}>
                                        <span
                                            className={"item-value show-loading-placeholder"}>{hours}</span>
                                    <span className={"item-description show-loading-placeholder"}>{S.getLocaleText("studentProgressView.learningHours")}</span>
                                </div>
                            </div>
                        </div>
                    </div>
                    <div className="learning-analytics-right-pane  col-xs-12 col-sm-10 col-md-8">
                        {analyticsData}
                    </div>
                </div>);

        return toRender;
    },

    getStudentHomeActivities:function(){
        var me = this;
        return (
            <SkilltronUI.view.StudentHomeActivityAnalyticsView title={S.getLocaleText("studentProgressView.homeActivityHeader").format(me.state.selectedSubject.courseName, me.state.selectedSubject.batchName)}
                                                               onBack={me.hideDetailedView}
                                                               batchId={me.state.selectedSubject.batchId}
                                                               courseId={me.state.selectedSubject.courseId}/>
        )
    },

    getStudentLiveActivities:function(){
        var me = this;
        return (
           <SkilltronUI.view.StudentLiveAnalyticsView title={S.getLocaleText("studentProgressView.liveSessionHeader").format(me.state.selectedSubject.courseName, me.state.selectedSubject.batchName)}
                                                       onBack={me.hideDetailedView}
                                                       batchId={me.state.selectedSubject.batchId}
                                                       courseId={me.state.selectedSubject.courseId}/>
        )
    },

    getStudentprogress:function(){
        var toRender;
        var me = this;
        if(this.state.viewState === 1){
           return me.getStudentAnalyticsReport();
        }else if(this.state.viewState === 2){
            return me.getStudentHomeActivities();
        }else if(this.state.viewState === 3){
            return me.getStudentLiveActivities();
        }
        return toRender;
    },

    getHomeActivity: function(item){
        this.setState({
            viewState:2,
            selectedSubject:item
        });
    },

    getLiveSession: function(item){
        this.setState({
            viewState:3,
            selectedSubject:item
        });
    },

    hideDetailedView:function () {
        this.setState({
            viewState:1,
            selectedSubject:null
        })
    }

});
