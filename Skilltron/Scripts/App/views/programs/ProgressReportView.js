Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.programs");

SkilltronUI.view.programs.ProgressReportView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        programId: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        programName: React.PropTypes.string
    },

    getInitialState: function () {
        return {
            viewState: 1, //1.Progress Report View 2.Home Activity Report 3.Live Session Report
            programData: [],
            studentAnalyticsData: [],
            subjectOptions: [],
            batchOptions: [],
            subject: null,
            batch: [],
            userId: null,
            userFullName: null,
            selectedBatch:null
        };
    },
    componentDidMount: function () {
        this.getAllBatchesAndCourses();
    },

    getAllBatchesAndCourses: function () {
        var me = this;
        var getAllBatches = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/getAllBatchesAndCoursesOfUser/{0}".format(me.props.programId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var data = JSON.parse(response);
                var subjectOptions=me.getDropDownOptions(data,"courseId", "courseName");
                me.setState({
                    programData: data,
                    subjectOptions:subjectOptions,
                    loadingState:SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    
                });
                if(me.state.subjectOptions.length===1){
                    me.setSelectedSubject(subjectOptions[0]);
                }
            }
        });
        getAllBatches.submitRequest();
    },

    showEmptyData: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"programs-empty-view "}
                iconCls={"icon-skill-loading"}
                displayMsg={S.getLocaleText("progressReportView.noReportMsg")} />);
    },

    showFetchingMessage: function () {
        var fetchingMessage= S.getLocaleText("progressReport.loadingMsg");
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"programs-empty-view "}
                iconCls={"icon-skill-loading"}
                displayMsg={fetchingMessage} />);
    },

    setSelectedSubject: function (subject) {
        var me = this;
        this.setState({
            subject: subject,
            batch:[],
            studentAnalyticsData:[]
        }, function () {
            //Filter the batches based on the subject from data
            var filterBatches = this.state.programData.filter(function (program) {
                return program.courseId === me.state.subject.value.courseId
            });
            var batchOptions = me.getDropDownOptions(filterBatches, "batchId", "batchName");
            me.setState({
                batchOptions: batchOptions
            }, function () {
                if (me.state.batchOptions.length === 1) {
                    me.setSelectedBatch(me.state.batchOptions);
                }
            })
        });
    },

    setSelectedBatch: function (batch) {
        var me = this;
        this.setState({
            batch: batch
        }, function () {
            if(this.state.batch.length>0){
                me.getAnalyticsDetails();
            }else{
                me.setState({
                    studentAnalyticsData:[]
                });
            }
                 
        });
    },


    getDropDownOptions: function (arrayData, valueKey, labelKey) {
        var dropdownOptions = [];
        arrayData.forEach(function(item){
           var index =  dropdownOptions.findIndex(function(dropdownItem){
                return item[valueKey] === dropdownItem.value[valueKey];
            })
            if(index === -1){
                dropdownOptions.push({
                    value: item,
                    label: item[labelKey]
                })
            } 
        });
        return dropdownOptions;
    },

    getAnalyticsDetails: function () {
        Skilltron.app.AppHelper.showLoadingMask({text:S.getLocaleText("progressReport.retrieveMsg")});
        this.setState({
            studentAnalyticsData: [],
        });
        var me = this;
        var course = this.state.subject.value;
        var batchIds=this.getBatchIdsFromOptions();

        var teacherAnalyticsRequest={
            courseId:course.courseId,
            batchIds: batchIds
        };
        var getAnalyticsDetailsOfProgram = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/studentanalytics/getStudentLearningAnalyticsForTeacher"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString:JSON.stringify(teacherAnalyticsRequest),
            callback: function (response) {
                var data = JSON.parse(response);
                var isDataAvailable=data.length>0;
                me.setState({
                    loadingState: isDataAvailable ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    studentAnalyticsData: data
                });
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        getAnalyticsDetailsOfProgram.submitRequest();
        
    },
    getBatchIdsFromOptions:function(){
        var batches=this.state.batch;

        var batchIds=batches.map(function(batch){
            return batch.value.batchId
        });

        return batchIds;
    },
    showProgressReport: function () {
        var me = this;

        var subjectDropDown = <SelectControl name="" searchable={false} multi={false} onChange={this.setSelectedSubject}
                                             defaultValue={""} value={this.state.subject} options={this.state.subjectOptions}
                                             placeholder={"Select a {0}...".format(S.getLocaleText("common.course"))} clearable={false}/>;
        var batchesDropDown = <SelectControl name="" disabled={!Boolean(this.state.subject)} searchable={false} multi={true}
                                             onChange={this.setSelectedBatch} defaultValue={""} value={this.state.batch}
                                             options={this.state.batchOptions} backspaceRemoves={false}
			placeholder={"Select a {0}".format(S.getLocaleText("common.batch"))} clearable={false}/>;
        var columns = [
            {
                key: "userFullName",
                name: S.getLocaleText("common.student")+" Name",
                cls: "col-sm-4 col-xs-12 break-long-text user-name",
                sortable: true,
                searchable:true,
                type: Skilltron.model.ColumnType.STRING
               
            },
            {
                key: "batchName",
                name: S.getLocaleText("common.batch"),
                cls: "col-sm-4 col-xs-12 break-long-text user-name",
                sortable: true,
                searchable:true,
                type: Skilltron.model.ColumnType.STRING
                
            },
            {
                key: "homeActivitiesParticipation",
                name: "Home Activity Participation",
                cls: "col-sm-2 col-xs-6 break-long-text student-analytics-progressbar-container",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    var homeActivityParticipation = Math.floor(data.completedActivities / data.homeActivitiesCount * 100);
                    homeActivityParticipation= !homeActivityParticipation <=0 && !isNaN(homeActivityParticipation)? homeActivityParticipation : 0;
                    var index = me.state.studentAnalyticsData.indexOf(data);
                    return (<div><SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                        ctrCls="home-activities-progress"
                        trailAccent="accent1"
                        progressElementType="Line"
                        strokeWidth={15}
                        setPercentageValue={false}
                        value={homeActivityParticipation}
                        identifier={"home_activities_progressbar_{0}".format(index)}
                    /><div className="calculation"><span className="underline">{data.completedActivities}/{data.homeActivitiesCount}</span>({homeActivityParticipation}%)</div></div>

                    );
                },
                isClickable: function (data) {
                    return (data.homeActivitiesCount > 0);
                },
                onClick: function (data) {
                    me.setState({
                        viewState: 2,
                        userId: data.userId,
                        userFullName: data.userFullName,
                        selectedBatch:{
                            batchId:data.batchId,
                            batchName:data.batchName
                        }
                    });
                }
            },
            {
                key: "liveSessionParticipation",
                name: "Live Session Participation",
                cls: "col-sm-2 col-xs-6 break-long-text student-analytics-progressbar-container",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    var index = me.state.studentAnalyticsData.indexOf(data);
                    var liveSessionParticipation = Math.floor(data.liveSessionParticipation / data.liveSessionCount * 100);
                    liveSessionParticipation= !liveSessionParticipation <=0 && !isNaN(liveSessionParticipation) ? liveSessionParticipation: 0;
                    return (
                        <div>
                            <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                ctrCls="live-session-progress"
                                trailAccent="accent1"
                                progressElementType="Line"
                                strokeWidth={15}
                                setPercentageValue={false}
                                value={liveSessionParticipation}
                                identifier={"live_session_progressbar_{0}".format(index)}
                            />
                            <div className="calculation"><span className="underline">{data.liveSessionParticipation}/{data.liveSessionCount}</span>({liveSessionParticipation}%)</div>
                        </div>

                    );
                },
                isClickable: function (data) {
                    return (data.liveSessionCount > 0);
                },
                onClick: function (data) {
                    me.setState({
                        viewState: 3,
                        userId: data.userId,
                        userFullName: data.userFullName,
                        selectedBatch:{
                            batchId:data.batchId,
                            batchName:data.batchName
                        }
                    });
                }
            },
            {
                key: "hoursOfLearning",
                name: "Hours of Learning",
                cls: "col-sm-2 col-xs-6 break-long-text text-center",
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (data.hoursOfLearning <= 0) ? Date.formatToHumanizedText(0) : Date.formatToHumanizedText(data.hoursOfLearning * 60 * 60);
                }
            },

        ];
        var dataTable;
        if (this.state.studentAnalyticsData.length>0) {
            dataTable = (
                    <SkilltronUI.util.SearchWidget
                key={"userFullName"}
                identifierColumn={"userId"}
                nonSelectable={true}
                rowsData={this.state.studentAnalyticsData}
                columns={columns}
                ctrCls={"col-xs-12 student-learning-analytics-grid-container"}
                editable={false}
                searchable={true}
            />
               
            );
            
            
            
            var exportName="{0}-{1}".format(this.state.subject.value.courseName,this.getBatchExportName());
            var fileName="{0}-{1}.xlsx".format(exportName, moment().format('MM-DD-YYYY HH:MM'));
        } 
        else{
            dataTable = "";
        }
        
    
        return (
            <div className="progress-report-scroll-container">
                <div className="container progress-report-container">
                <div className="filter-container">
                    <div className="dropdown subject-filter">
                    <div>{S.getLocaleText("common.course")} Filter:</div>  
                    <div className="select-dropdown">{subjectDropDown}</div>
                    </div>
                    <div className="dropdown batch-filter">
                    <div>{S.getLocaleText("common.batch")} Filter: </div> 
                    <div className="select-dropdown">{batchesDropDown}</div>
                    </div>
                    
                    <SkilltronUI.util.ExportButton ctrCls={this.state.studentAnalyticsData.length >0 ? "" : "invisible"} columns={this.getExportColumns()} rows={this.getExportRows()} 
                    fileName={fileName} workSheetName={exportName} />
                </div>
                <div className="container learning-analytics-container">
                    {dataTable}
                </div>
            </div>
            </div>
            

        )
    },

    getBatchExportName:function(){
        if(this.state.batch.length===1){
            return this.state.batch[0].value.batchName;
        }else{
            batchNames=this.state.batch.map(function(eachBatch){
                return eachBatch.value.batchName;
            });

            return batchNames.join('-');
        }
    },
    renderHomeActivity: function () {
        var title=S.getLocaleText("progressReport.homeActivityTitle").format(this.state.subject.value.courseName,this.state.selectedBatch.batchName,this.state.userFullName);
        return (
                <SkilltronUI.view.StudentHomeActivityAnalyticsView
                    userId={this.state.userId}
                    userFullName={this.state.userFullName}
                    batchId={this.state.selectedBatch.batchId}
                    courseId={this.state.subject.value.courseId}
                    title={title}
                    onBack={this.hideDetailedView}
                    ctrCls="student-home-activity-container"
                    isExportRequired={true}
                    batchName={this.state.selectedBatch.batchName} 
                    courseName={this.state.subject.value.courseName}
                />
        );
    },
    
    renderLiveActivity: function () {
        var title = S.getLocaleText("progressReport.liveSessionTitle").format(this.state.subject.label, this.state.selectedBatch.batchName, this.state.userFullName);
        return (
            <SkilltronUI.view.StudentLiveAnalyticsView user={this.props.user} userId={this.state.userId} userFullName={this.state.userFullName}
                batchId={this.state.selectedBatch.batchId} courseId={this.state.subject.value.courseId} onBack={this.hideDetailedView}
                title={title} isExportRequired={true} batchName={this.state.selectedBatch.batchName} courseName={this.state.subject.value.courseName}
            />
        )
    },
    showData: function () {
        switch (this.state.viewState) {
            case 1:
                return this.showProgressReport();
            case 2:
                return this.renderHomeActivity();
            case 3:
                return this.renderLiveActivity();
            default:
                return this.showProgressReport();
        }
    },

    getExportColumns:function(){
        var exportColumns = [
            {
                key: "userFullName",
                name: S.getLocaleText("common.student")+" Name",
            },
            {
                key: "batchName",
                name: S.getLocaleText("common.batch")+" Name",
            },
            {
                key: "homeActivitiesParticipation",
                name: "Home Activities Completed",
                
                
            },

            {
                key: "totalHomeActivities",
                name: "Total Home Activities",
                
                
            },
            {
                key: "liveSessionParticipation",
                name: "Live Sessions Attended",
                
            },
            {
                key: "totalLiveSessions",
                name: "Total Live Sessions",
                
            },
            {
                key: "hoursOfLearning",
                name: "Hours of Learning (in minutes)"
            },

        ];

        return exportColumns;
    },
    getExportRows:function(){
        var exportRows=this.state.studentAnalyticsData.map(function(row){
            var homeActivityParticipation = Math.floor(row.completedActivities);
            var liveSessionParticipation=Math.floor(row.liveSessionParticipation);
            var hoursOfLearning=row.hoursOfLearning >= 0 ? Math.floor(row.hoursOfLearning *60) : 0;
            return ({
                userFullName:row.userFullName,
                batchName:row.batchName,
                homeActivitiesParticipation:homeActivityParticipation || 0,
                totalHomeActivities:row.homeActivitiesCount || 0,
                liveSessionParticipation:liveSessionParticipation || 0,
                totalLiveSessions:row.liveSessionCount || 0,
                hoursOfLearning:hoursOfLearning

            });
        });

        return exportRows;
    },
    
    hideDetailedView: function () {
        this.setState({
            viewState: 1, 
            userId: null,
            userFullName: null
        })
    }

});
