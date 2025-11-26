Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.LessonListingView = React.createClass({
    mixins: [SortableMixin,SkilltronUI.mixin.UIStateMixin],

    sortableOptions: {
        handle: ".move-icon",
        disabled: false,
        model: "lessonCollection",
        ghostClass: 'reorder-ghost', // TODO: Not correctly done as of now
        ref: "lessonlisting",
        forceFallback: Heuristix.BrowserDetect.isFirefox()
    },

    propTypes: {
        ctrCls: React.PropTypes.string,
        courseData: React.PropTypes.object,
        onLessonSelection: React.PropTypes.func,
        onDeleteCurrentLesson: React.PropTypes.func,
        lessonCollection: React.PropTypes.array,
        lessonIdToSelect: React.PropTypes.number,
        onAddNewLesson: React.PropTypes.func,
        onLessonMoveDown: React.PropTypes.func,
        onLessonMoveUp: React.PropTypes.func,
        onCollapsibleClick: React.PropTypes.func,
        onEditLesson: React.PropTypes.func,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        onLaunchAllActivities:React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onLessonSelection: Utils.emptyFn,
            onDeleteCurrentLesson: Utils.emptyFn,
            lessonCollection: [],
            lessonIdToSelect: 1,
            deleteCurrentLesson: Utils.emptyFn,
            reorderMode: false,
            displayCompactTopicView: false,
            onAddNewLesson: Utils.emptyFn,
            onLessonMoveDown: Utils.emptyFn,
            onLessonMoveUp: Utils.emptyFn,
            onEditLesson: Utils.emptyFn,
            onLaunchAllActivities:Utils.emptyFn
        };
    },

    getInitialState: function () {
        var lessonIdForInProgressLiveClass = 0;
        var activeSession = Skilltron.app.LiveSessionsHelper.getActiveSessionForCourse(this.props.courseData.courseId);
        if (activeSession) {
            lessonIdForInProgressLiveClass = activeSession.lessonId;
        }

        return {
            isEditMode: false,
            lessonToEdit: 0,
            lessonTitleValue: "",
            isReorderMode: false,
            isLessonAdditionShown: false,
            lessonIdForInProgressLiveClass: lessonIdForInProgressLiveClass // May be re-assigned when Socket fires liveclass:started event
        };
    },
    // UIStateMixin method implementation
    getScrollState: function () {
        var listElement = this.refs.lessonlisting;
        if(typeof listElement !== 'undefined') {
            Skilltron.app.AppHelper.persistUIState(this.props.uiStateId, {
                x: listElement.scrollLeft,
                y: listElement.scrollTop
            });
        }
    },

    setScrollState: function (scrollState) {
        var listElement = this.refs.lessonlisting;
        if(typeof listElement !== 'undefined') {
            listElement.scrollTop = scrollState.y;
        }
    },

    componentDidMount: function () {
        var isStudent = Skilltron.model.User.isLearner(this.props.userContext);
        if (isStudent) {
            Skilltron.app.LiveSessionsHelper.bind("liveclass:started", this.checkAndUpdateLiveClassLessonId);
            Skilltron.app.LiveSessionsHelper.bind("liveclass:ended", this.checkAndRemoveLiveClassLessonId);
        }
    },

    componentWillUnmount: function () {
        var isStudent = Skilltron.model.User.isLearner(this.props.userContext);
        if (isStudent) {
            Skilltron.app.LiveSessionsHelper.unbind("liveclass:started", this.checkAndUpdateLiveClassLessonId);
            Skilltron.app.LiveSessionsHelper.unbind("liveclass:ended", this.checkAndRemoveLiveClassLessonId);
        }
    },

    render: function () {
        var lessonList = [], addLessonButton = "";
        var collarIconCls = this.props.isLeftPaneCollapsed ? "right-pointing" : "left-pointing";

        if (this.props.user.canCreateLessonsAndPlans()) {
            addLessonButton =
                <AppButton buttonCls={"floating-action-button hidden-xs "} buttonIconCls="icon-add2"
                           clickHandler={this.displayAddLesson}/>;
        }
        this.props.lessonCollection.forEach(function (lessonItem, i) {
            if (this.state.isEditMode && this.state.lessonToEdit == lessonItem.lessonId) {
                lessonItem = (
                    <div className="lesson-item active" key={"edit-lesson-" + lessonItem.lessonId}>
                        <div className="summary-text">
                             <span className={i < 9 ? "single-digit-sequence" : "double-digit-sequence"}>
                                {(i + 1) + "."}
                            </span>
                        </div>
                        <SkilltronUI.util.ExpandingTextArea onChange={this.textChange}
                                                            maxCharacter={200}
                                                            value={lessonItem.lessonName}
                                                            focused={true}/>
                        <div className="button-container">
                            <AppButton buttonIconCls="icon-correct" clickHandler={this.saveLessonTitle}/>
                            <AppButton buttonIconCls="icon-wrong" clickHandler={this.removeEditModeForLesson}/>
                        </div>
                    </div>
                )
            } else {
                var isStudent = Skilltron.model.User.isLearner(this.props.userContext);

                lessonItem = (
                    <SkilltronUI.view.LessonItem key={lessonItem.lessonId} seq={i}
                                                 lessonObject={lessonItem}
                                                 isSelected={this.props.lessonIdToSelect === lessonItem.lessonId}
                                                 onLessonSelection={this.props.onLessonSelection}
                                                 onDeleteCurrentLesson={this.props.onDeleteCurrentLesson}
                                                 editCurrentLessonTitle={this.editCurrentLessonTitle}
                                                 enableReorderMode={this.enableReorderMode}
                                                 isReorderMode={this.state.isReorderMode}
                                                 userContext={this.props.userContext}
                                                 isLiveNow={isStudent && this.state.lessonIdForInProgressLiveClass === lessonItem.lessonId}
                                                 onLaunchAllActivities={this.props.onLaunchAllActivities}
                                                 user={this.props.user}/>);
            }
            lessonList.push(lessonItem);
        }, this);

        var collapsableCollarIcon = "";
        if (this.props.lessonIdToSelect !== 0) {
            collapsableCollarIcon =
                <AppButton buttonCls={"collapsable-collar hidden-xs " + collarIconCls} buttonIconCls="icon-next"
                           clickHandler={this.props.onCollapsibleClick}/>;
        }



        var ctrCls = this.props.ctrCls + (this.state.isReorderMode ? " lesson-reorder-mode" : "");

        var iAmDoneButtons = "";
        if(this.state.isReorderMode){
            iAmDoneButtons = (
                <div className="done-reordering lesson-reordering">
                    <AppButton buttonCls="summary-text text-uppercase action"
                               buttonIconCls="icon-correct" buttonLabel={"lessonPlanningView.completeReorder"}
                               clickHandler={this.removeReorderMode}/>
                </div>
            );
        }
        return (
            <div className={"col-md-4 col-sm-4 lesson-listing " + ctrCls}>
                {collapsableCollarIcon}
                {iAmDoneButtons}
                <div className="lesson-heading-text">
                    <AppIcon iconCls="icon-lessons" ctrCls="lesson-icon"/>
                    <div className="summary-text text-uppercase">{S.getLocaleText("common.lessons")}</div>
                </div>

                <div className="lesson-list-container" ref="lessonlisting">
                    {lessonList}
                    {this.checkAndDisplayLessonAdditionView()}
                </div>
                {addLessonButton}
            </div>
        );
    },


    removeReorderMode: function () {
        this.setState({isReorderMode: false});
    },
    displayAddLesson: function () {
        this.setState({isLessonAdditionShown: true});
    },

    hideLessonAdditionView: function () {
        this.setState({isLessonAdditionShown: false});
    },

    checkAndDisplayLessonAdditionView: function () {
        if (!this.state.isLessonAdditionShown) {
            return null;
        }

        return (
            <div className={"lesson-item lesson-addition"}>
                <div className="summary-text">
                    <span
                        className={this.props.lessonCollection.length < 9 ? "single-digit-sequence" : "double-digit-sequence"}>
                        {(this.props.lessonCollection.length + 1) + "."}
                    </span>
                </div>
                <SkilltronUI.util.ExpandingTextArea onChange={this.textChange}
                                                    maxCharacter={200}
                                                    placeholder={S.getLocaleText("lessonPlanningView.lessonCreation.lessonNamePlaceHolder")}
                                                    focused={true}/>
                <div className="button-container">
                    <AppButton buttonIconCls="icon-correct" clickHandler={this.addLesson}/>
                    <AppButton buttonIconCls="icon-wrong" clickHandler={this.hideLessonAdditionView}/>
                </div>
            </div>);
    },

    addLesson: function () {
        if (this.state.lessonTitleValue.length === 0) {
            return;
        }
        this.setState({
            isLessonAdditionShown: false
        }, function () {
            this.props.onAddNewLesson(this.state.lessonTitleValue);
            this.removeEditModeForLesson();
        });
        this.hideLessonAdditionView(); // THis can be removed as isLessonAdditionShown: false is done above
    },

    textChange: function (textInput) {
        this.setState({lessonTitleValue: textInput});
    },

    editCurrentLessonTitle: function (lessonId) {
        this.setState({isEditMode: true, lessonToEdit: lessonId});
    },

    enableReorderMode: function () {
        this.setState({isReorderMode: true});
    },

    removeEditModeForLesson: function () {
        this.setState({isEditMode: false, lessonTitleValue: ""});
    },

    saveLessonTitle: function () {
        if (this.state.lessonTitleValue.length > 0) {
            var lessonItem = {
                lessonId:this.state.lessonToEdit,
                lessonName:this.state.lessonTitleValue
            };

            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("lessonPlanningView.lessonCreation.saveInProgress")
            });
            var me = this;
            var editLesson = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/updateLessonTitle/"),
                parameterString: JSON.stringify(lessonItem),
                callback: function (responseText) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.props.onEditLesson(me.state.lessonToEdit, me.state.lessonTitleValue);
                    me.removeEditModeForLesson();
                }
            });
            editLesson.submitRequest();
        } else {
            this.removeEditModeForLesson();
        }
    },

    handleEnd: function (e) {
        var initialPosition = e.oldIndex + 1,
            newPosition = e.newIndex + 1;

        if (initialPosition === newPosition) {
            return;
        } else if (initialPosition < newPosition) {
            this.props.onLessonMoveDown(initialPosition, newPosition);
        } else {
            this.props.onLessonMoveUp(initialPosition, newPosition);
        }
    },

    checkAndUpdateLiveClassLessonId: function (liveSessions) {
        if (!liveSessions || liveSessions.length === 0) {
            return;
        }

        var liveSessionObject = liveSessions[0]; // Showing only 1 session for now
        if (liveSessionObject && liveSessionObject.lessonId) {
            this.setState({
                lessonIdForInProgressLiveClass: liveSessionObject.lessonId
            });
        }
    },

    checkAndRemoveLiveClassLessonId: function (endedSessions) {
        if (!endedSessions || endedSessions.length === 0) {
            return;
        }

        var endedSessionObject = endedSessions[0]; // Showing only 1 session for now
        if (endedSessionObject && endedSessionObject.lessonId === this.state.lessonIdForInProgressLiveClass) {
            this.setState({
                lessonIdForInProgressLiveClass: 0
            });
        }
    }

});
