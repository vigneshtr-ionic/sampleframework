Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.programs");

SkilltronUI.view.programs.BatchLevelFeedbackView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        programId: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        programName: React.PropTypes.string
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - Feedback List 2 - FeedbackAnalytics
            feedbackLaunchesDetail: [],
            selectedLaunchDate: null,
            lessonDetail:{},
            batchCollection:[],
            currentBatch:null

        };
    },

    componentDidMount: function () {
        this.getBatchLevelFeedback();
    },

    showEmptyData: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"programs-empty-view " + this.props.ctrCls}
                                            iconCls={"icon-skill-loading"}
                                            displayMsg={"No Feedback available..."}/>);
    },

    showFetchingMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"programs-empty-view " + this.props.ctrCls}
                                            iconCls={"icon-skill-loading"}
                                            displayMsg={"Fetching Feedback detail..."}/>);
    },

    showData: function () {
        var toRender = "";
        if (this.state.viewState === 1) {
            toRender = (<div className={"col-xs-12 feedbacks-launched"}>
                <div className="admin-feedback batch-level-feedback full-height">
                    <div className="student-analytics-ctr white-bg text-center feedback-ctr">
                        <SkilltronUI.util.SearchWidget
                            key={new Date().valueOf()}
                            title={""}
                            nonSelectable={true}
                            rowsData={this.state.feedbackLaunchesDetail}
                            columns={this.getColumnsFortheTable()}
                            identifierColumn="feedbackId"
                            ctrCls={"col-lg-10 col-xs-12"}
                            editable={false}
                            deletable={false}
                            searchable={false}
                            hideBottomButtons={true}
                            sortColumn="programName"
                            sortOrder="asc"
                        />
                    </div>
                </div>
            </div>);
        }
        else if (this.state.viewState === 2) {
            toRender = this.renderFeedbackAnaltyics();
        }
        return toRender;
    },

    getColumnsFortheTable:function(){
        var me = this;
        var defaultColumns = [
            {
                key: "feedbackName",
                name: "Feedback Name",
                cls: "col-sm-2 col-xs-2 student-name-ctr course-name-ctr row-padding",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 2
            },
            {
                key: "lessonName",
                name: S.getLocaleText("admin.liveClassDashboard.dashboardView.lessonNameColumnHeading"),
                cls: "col-sm-2 col-xs-2 student-name-ctr course-name-ctr row-padding",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 2
            },
            {
                key: "courseName",
                name: S.getLocaleText("admin.liveClassDashboard.dashboardView.courseNameColumnHeading"),
                cls: "col-sm-2 col-xs-2 student-name-ctr course-name-ctr row-padding",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 2
            },
            {
                key: "batchName",
                name: "Batch Name",
                cls: "col-sm-2 col-xs-2 live-classes-ctr text-center",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data)  {
                    var toReturn = "", batches = [];
                    if(data.feedbackShared.length > 0){
                        data.feedbackShared.forEach(function (sharedFeedback) {
                            batches.push(<div className={"batch-name"}>{sharedFeedback.batchName}</div>);
                        },this);
                    }
                    return(<div className={"shared-batches"}>{batches}</div> )
                }
            },
            {
                key: "launchedOn",
                name: "Launched On",
                cls: "col-sm-2 col-xs-2 live-classes-ctr text-center",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data)  {
                    var toReturn = "", batches = [];
                    if(data.feedbackShared.length > 0){
                        data.feedbackShared.forEach(function (sharedFeedback) {
                            batches.push(<div className={"launched-date"}>{moment(sharedFeedback.launchedDate).format("MM-DD-YYYY HH:mm")}</div>)
                        },this)
                    }
                    else{
                        batches.push(<div>Not launched yet...</div>)
                    }
                    return(<div className={"shared-batches"}>{batches}</div> )
                }
            },
            {
                key: "analytics",
                name: "",
                cls: "col-sm-2 col-xs-2 live-classes-ctr text-center button-container",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data)  {
                    var toReturn = null, batches = [];
                    if(data.feedbackShared.length > 0){
                        toReturn = (<AppButton buttonCls="answerAnalyticsBtn"
                                                 buttonIconCls="icon-analytics"
                                                 buttonLabel={"Analytics"}
                                                 buttonData = {data}
                                                 clickHandler={me.showAnalytics}/>)
                    }
                    return(toReturn)
                }
            }
        ];
        return defaultColumns;
    },
    getBatchLevelFeedback: function () {
        var me = this;
        var getProgramFeedBackOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/program/getbatchLevelSurveyTemplate/{0}".format(this.props.programId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var response = JSON.parse(responseText);

                me.setState({
                    loadingState: (response) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    feedbackLaunchesDetail: response
                });
            }
        });
        getProgramFeedBackOperation.submitRequest();
    },

    showAnalytics: function (e,lessonDetail) {
        var batches = [];
        if(lessonDetail.feedbackShared.length > 0){
            lessonDetail.feedbackShared.forEach(function (feedback) {
                batches.push({
                    batchId:feedback.shareEntityId,
                    batchName:feedback.batchName
                })
            })
        }
        this.setState({
            viewState: 2,
            lessonDetail:lessonDetail,
            batchCollection:batches
        });
    },

    hideAnalytics: function () {
        this.setState({
            viewState: 1,
            currentBatch:null
        });
    },
    setCurrentBatch:function(selectedBatch){
        var currentBatch = null;
        if(selectedBatch.value != 0){
            currentBatch = {
                batchId:selectedBatch.value,
                batchName:selectedBatch.label
            }
        }
        this.setState({
            currentBatch:currentBatch
        });
    },
    renderFeedbackAnaltyics: function () {
        var batchName = "", batchId ="", selectBatchDropDown = "" , dropDownOptions= [];
        if(this.state.currentBatch && Object.keys(this.state.currentBatch).length > 0){
            batchName =Skilltron.app.TerminologyHelper.curateTerms("{term_batch_1}  \"{0}\"".format(this.state.currentBatch.batchName));
            batchId = this.state.currentBatch.batchId;
        }
        else{
            batchName = Skilltron.app.TerminologyHelper.curateTerms("{term_lesson_1} \"{0}\"".format(this.state.lessonDetail.feedbackName));
            batchId = 0;
        }
        dropDownOptions.push({
            label: Skilltron.app.TerminologyHelper.curateTerms("All {term_batch_n}"),
            value:0
        })
        this.state.batchCollection.forEach(function (batch, index) {
            dropDownOptions.push({
                label:batch.batchName,
                value:batch.batchId
            })
        }, this);

        selectBatchDropDown = (<div className={"col-xs-4  batch-selector-container"}>
            <div className={"batch-title"}>{Skilltron.app.TerminologyHelper.curateTerms("{term_batch_1}")}</div>
            <SelectControl onChange={this.setCurrentBatch}
                           clearable={false}
                           searchable={false}
                           value={this.state.currentBatch ? this.state.currentBatch.batchId : 0}
                           className="user-status dropdown "
                           options={dropDownOptions}/>
        </div>);
        var batchHeading = "Responses Summary for {0}".format(batchName);
        var requestUrl = "api/lessonplanning/getSurveyResponses/{0}/{1}/{2}".format(this.state.lessonDetail.surveyId, batchId, this.state.lessonDetail.contextId);
        return (<div className={"survey-analytics-container batch-analytics-view feedback-analytics-container class-room-view"}>
            <div className={"lesson-feedback-analytics-heading text-center"}>
                <div className={"heading-panel {0}".format(!this.state.showBatchSelector ? "full-width" : "")}>
                    <div className={"title"}> {batchHeading}</div>
                    {selectBatchDropDown}
                    <AppButton buttonCls="close-alert-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.hideAnalytics}/>
                </div>
            </div>
            <SkilltronUI.view.survey.SurveyQuestionsAnalytics
                ctrCls={" lesson-feedback-analytics-container"}
                user={this.props.user}
                requestUrl={requestUrl}
                onBack={this.hideAnalytics}
                surveyId={this.state.lessonDetail.surveyId}/>
        </div>);
    }
});