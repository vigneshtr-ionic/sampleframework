Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.module");

SkilltronUI.view.module.EducationActivityPicker = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        onCancel: React.PropTypes.func,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        onActivityCloned:React.PropTypes.func,
        onBackToSelector:React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onCancel: Utils.emptyFn,
            onBackToSelector: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            selectedProgramId : 0,
            selectedCourseId:0,
            selectedLessonId:0,
            programCourseCollection : [],
            lessonCollection:[],
            fromTopicId : 0,
            fromTopicItem: null
        }
    },
    componentDidMount: function(){
        this.getProgramDetails();
    },


    getProgramDetails:function(){
        var me = this;
        var getProgramDetail = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/getCourseExplorationDataForLearner"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var programsData = JSON.parse(responseText);
                var groups = programsData.groupBy(function (item) {
                    return {programId:item.programId, programName : item.programName};
                });
                me.setState({
                    programCourseCollection: groups
                });
            }
        });
        getProgramDetail.submitRequest();
    },

    getLessonListing:function(selectedCourseId){
        var me = this;
        var getProgramDetail = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/getLessonsForTeacher/{0}"
                .format(selectedCourseId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var lessonsResponse = JSON.parse(responseText),
                    lessonData = lessonsResponse.lessons,lessonCollection = [];

                lessonCollection = lessonData.map(function (lessonItem) {
                    return new Skilltron.model.Lesson(lessonItem);
                });
                var toSelectLessonId = 0;
                if(lessonCollection.length === 1){
                    toSelectLessonId = lessonCollection[0].lessonId;
                }
                me.setState({
                    lessonCollection: lessonCollection,
                    selectedLessonId: toSelectLessonId,
                    selectedCourseId: selectedCourseId
                });
            }
        });
        getProgramDetail.submitRequest();
    },

    getProgramDropdown:function(){
        var programOptions = this.state.programCourseCollection.map(function(programItem){
            var programInfo = JSON.parse(programItem.key);
            return {
                label:programInfo.programName,
                value:programInfo.programId
            };
        });

        var selectedProgram = programOptions.find(function(programItem){
            return programItem.value === this.state.selectedProgramId;
        },this);
        return (
            <div className="dropdown-input input-item ">
                <div className="input-label-item text-uppercase">{S.getLocaleText("common.program")}</div>
                <SelectControl onChange={this.selectProgram}
                    backspaceToRemoveMessage=""
                    placeholder={S.getLocaleText("lessonPlanningView.lessonDetails.activityPicker.selectProgram")}
                    value = {selectedProgram}
                    options={programOptions}/>
            </div>
        );
    },

    getCourseDropdown:function(){
        var courseOptions = [],selectedCourse = {};
        var currentProgram = this.state.programCourseCollection.find(function(programItem){
            return JSON.parse(programItem.key).programId === this.state.selectedProgramId;
        },this);

        if (currentProgram) {
            courseOptions = currentProgram.values.map(function(courseItem){
                return {
                    value : courseItem.courseId,
                    label : courseItem.name
                };
            });
            selectedCourse = courseOptions.find(function(courseItem){
                return courseItem.value === this.state.selectedCourseId;
            },this);
        }

        return (
            <div className="dropdown-input input-item ">
                <div className="input-label-item text-uppercase">{S.getLocaleText("common.course")}</div>
                <SelectControl onChange={this.selectCourse}
                    placeholder={S.getLocaleText("lessonPlanningView.lessonDetails.activityPicker.selectCourse")}
                    value = {selectedCourse}
                    options={courseOptions}/>
            </div>
        );
    },

    getLessonDropdown:function(){
        var lessonOptions = this.state.lessonCollection.map(function(lessonItem){
            return {
                value : lessonItem.lessonId,
                label : lessonItem.lessonName
            };
        });
        var selectedLesson = lessonOptions.find(function(lessonItem){
            return lessonItem.value === this.state.selectedLessonId;
        },this);
        return (
            <div className="dropdown-input input-item lesson-dropdown">
                <div className="input-label-item text-uppercase">{S.getLocaleText("common.lesson")}</div>
                <SelectControl
                    onChange={this.selectLesson}
                    placeholder={S.getLocaleText("lessonPlanningView.lessonDetails.activityPicker.selectLesson")}
                    value = {selectedLesson}
                    options={lessonOptions}/>
            </div>
        );
    },

    selectLesson:function(toSelect){
        if(toSelect && toSelect.value === this.state.selectedLessonId){
            return;
        }
        var newLessonId = 0;
        if(toSelect){
            newLessonId = toSelect.value;
        }
        this.setState({selectedLessonId:newLessonId});
    },

    selectCourse:function(toSelect){
        if(toSelect && toSelect.value === this.state.selectedCourseId){
            return;
        }
        if(toSelect){
            this.setState({
                selectedCourseId:toSelect.value,
                selectedLessonId:0
            },function(){
                this.getLessonListing(toSelect.value);
            });
        }else{
            this.setState({
                selectedCourseId:0,
                selectedLessonId:0
            });
        }
    },

    selectProgram:function(toSelect){
        if(toSelect && toSelect.value === this.state.selectedProgramId){
            return ;
        }
        var newProgramId = 0;
        if(toSelect){
            newProgramId = toSelect.value;
                var selectedProgram = this.state.programCourseCollection.find(function(programItem){
                return JSON.parse(programItem.key).programId === newProgramId;
            },this);

            if(selectedProgram.values.length === 1){
                // if this program contains one course then auto select that course
                var toSelectCourseId = selectedProgram.values[0].courseId;
                this.setState({
                    selectedProgramId:newProgramId,
                    selectedCourseId:toSelectCourseId,
                    selectedLessonId:0
                },function(){
                    this.getLessonListing(toSelectCourseId);
                });
                return;
            }

        }

        this.setState({
            selectedProgramId:newProgramId,
            selectedCourseId:0,
            selectedLessonId:0
        });
    },

    render:function(){
        var importActivityHeading = "";
        if(this.state.selectedLessonId !== 0){
            importActivityHeading = (
                <div className="input-label-item text-uppercase ">
                    {S.getLocaleText("lessonPlanningView.lessonDetails.activityPicker.selectActivityLabel")}
                </div>);
        }
        return (
            <div className={this.props.ctrCls || "row v-span-viewport-below-top-bar"}>
                <div className="col-xs-12 col-md-offset-1 col-md-10 activity-type-selector data-input-form">
                    <div className="add-activity text-uppercase">
                        {S.getLocaleText("lessonPlanningView.lessonDetails.activityPicker.heading")}
                    </div>
                    <div className="input-container">
                        {this.getProgramDropdown()}
                        {this.getCourseDropdown()}
                    </div>
                    {this.getLessonDropdown()}
                    {importActivityHeading}
                    {this.renderLessonDetail()}
                    <div className="cancel-button-ctr text-center">
                        <AppButton buttonLabel={"lessonPlanningView.lessonDetails.activityPicker.buttons.backToSelector"}
                                   buttonIconCls="icon-back"
                                   clickHandler={this.props.onBackToSelector}/>
                       <AppButton buttonLabel={"lessonPlanningView.lessonDetails.activityPicker.buttons.clone"}
                                  buttonCls="action"
                                  buttonIconCls="icon-okay"
                                  disabled = {(this.state.fromTopicItem === null)}
                                  clickHandler={this.cloneActivity}/>
                       <AppButton buttonLabel="common.cancelButton" buttonCls="secondary-button"
                                 buttonIconCls="icon-close-delete"
                                 clickHandler={this.props.onCancel}/>
                    </div>
                </div>
            </div>
        );
    },

    renderLessonDetail:function(){
        if(this.state.selectedLessonId === 0){
            return ;
        }
        var currentProgram = this.state.programCourseCollection.find(function(programItem){
            return JSON.parse(programItem.key).programId === this.state.selectedProgramId;
        },this);

        var currentCourse = currentProgram.values.find(function(courseItem){
            return courseItem.courseId === this.state.selectedCourseId;
        },this);


        var selectedLesson = this.state.lessonCollection.find(function(lessonItem) {
            return lessonItem.lessonId === this.state.selectedLessonId;
        },this);
        return (
            <SkilltronUI.view.LessonDetailedView key={this.state.selectedLessonId}
                                                 courseData={currentCourse}
                                                 program={JSON.parse(currentProgram.key)}
                                                 lessonObject={selectedLesson}
                                                 ctrCls=""
                                                 isSelectionMode={true}
                                                 onActivitySelection={this.setActivityDetails}
                                                 userContext={this.props.userContext}
                                                 user={this.props.user}
                                                 isCompactView={true}
                                                 selectedActivityId = {this.state.fromTopicItem && this.state.fromTopicItem.activityId}
                                                 />
        );
    },

    setActivityDetails:function (topicId,topicItem) {
        this.setState({
            fromTopicId:topicId,
            fromTopicItem:topicItem
        });
    },

    cloneActivity: function(){
        var me = this;
        var topicItem = this.state.fromTopicItem;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("lessonPlanningView.lessonDetails.activityPicker.cloneInProgress")
        });
        var getActivityDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/cloneActivity/{0}".format(topicItem.activityId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var activityId = JSON.parse(responseText);
                me.props.onActivityCloned(activityId,me.state.fromTopicItem);
            }
        });
        getActivityDetails.submitRequest();
    }

});
