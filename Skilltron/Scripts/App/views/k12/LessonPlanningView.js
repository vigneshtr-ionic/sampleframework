Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.LessonPlanningView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ActivityAnalyticsCaptureMixin],

    propTypes: {
        courseId: React.PropTypes.number.isRequired,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        lessonId: React.PropTypes.number,
        activityId: React.PropTypes.number,
        batchId:React.PropTypes.number,
        onBatchCountReady: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onBatchCountReady: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            program: null, // For constructing back button
            lessonCollection: [],
            currentLessonObject: null,
            courseData: null, // Course data pertaining to this.props.courseId
            topicCollection: [], // for compact topic listing in left pane
            displayDeliverSection: false,
            isLessonAdditionShown: false,
            canShareLessonToBatches: [],
            currentActivityData: null, // for compact topic listing in left pane
            topicIdForCurrentActivity: 0,
            toTrackActivityConsumption: false, // Will be set to true when needed - Eg. when teacher launches activity in-class
            isLeftPaneCollapsed: false,
            isNeedFullScreen: false,
            analyticsViewState: 0, // 1 - student analytics 2 - teacher analytics
            lessonNumberPrefix: 1,
            planItemIdToSelect: 0,
            displayLaunchActivityPicker: false
        };
    },

    componentWillReceiveProps: function (nextProps) {
        if (this.props.lessonId && nextProps.lessonId) {
            if (nextProps.lessonId !== this.props.lessonId) {
                // lesson detail object
                var lessonObject = this.state.lessonCollection.find(function (lessonItem) {
                    return lessonItem.lessonId === nextProps.lessonId
                });
                this.setState({currentLessonObject: lessonObject});
            } else {
                // if updated component have activityId present
                if (nextProps.activityId) {
                    if (this.refs.topics && nextProps.activityId !== this.props.activityId) {
                        var activityData = this.refs.topics.searchActivityDatabyActivityId(nextProps.activityId);
                        if(activityData.topicItemObject){
                            this.renderActivityForAlreadyLoadedUrl(activityData);
                        }else{
                            console.log("reload");
                            this.refs.topics.getTopicsForLesson(this.props.lessonId);
                        }
                    }
                } else if (this.props.activityId) {
                    // back to activity listing
                    if (Heuristix.support.isMobilePhone()) {
                        this.setState({
                            isLeftPaneCollapsed: true,
                            topicIdForCurrentActivity: 0,
                            currentActivityData: null,
                            toTrackActivityConsumption: false
                        });
                    } else {
                        this.setState({
                            topicIdForCurrentActivity: 0,
                            currentActivityData: null,
                            toTrackActivityConsumption: false
                        });
                    }
                }
            }
        } else if (nextProps.lessonId === undefined) {
            // if nextprops is  null then lesson details
            if (!Heuristix.support.isMobilePhone()) {
                this.backToCourses();
            } else {
                // toggle left pane
                this.setState({
                    currentLessonObject: null,
                    isLeftPaneCollapsed: !this.state.isLeftPaneCollapsed
                });
            }
        }
    },

    componentDidMount: function () {
        var lessonId;
        Skilltron.app.AppHelper.bind("eduflow:lessonloaded", this.renderActivityForAlreadyLoadedUrl);
        if (!this.props.activityId) {
            lessonId = Skilltron.app.AppHelper.getNavState("lessonplanning-{0}-{1}".format(this.props.user.userId, this.props.courseId));
        }

        var me = this;
        var serviceMethod = "getLessonsForTeacher";
        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            serviceMethod = "getLessonsForStudent";
        }
        var getLessonsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/{0}/{1}"
                .format(serviceMethod, this.props.courseId)),
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var lessonsResponse = JSON.parse(responseText),
                    lessonData = lessonsResponse.lessons,
                    courseData = lessonsResponse.courseData;

                // Setting user's course-level permissions
                var coursePermissionIds = lessonsResponse.userRoleInfo.permissions.map(function (p) {
                    return p.permissionId;
                });
                me.props.user.setSubjectLevelPermissions(coursePermissionIds);

                if (lessonData.length > 0) {
                    var lessons = [], currentLessonObject = null,
                        selectedLessonObjectIndex = 0;
                    lessonData.forEach(function (l) {
                        lessons.push(new Skilltron.model.Lesson(l));
                    });

                    if (me.props.lessonId) { // lesson received from url then render
                        selectedLessonObjectIndex = lessons.findIndex(function (l) {
                            return l.lessonId === me.props.lessonId;
                        });
                        currentLessonObject = lessons[selectedLessonObjectIndex];
                    } else { // if not then dont render for mobile
                        if (!Heuristix.support.isMobilePhone()) {
                            currentLessonObject = lessons[0];
                            Skilltron.app.AppHelper.navigateToUrl("/course/{0}/{1}".format(me.props.courseId, lessons[0].lessonId), true);
                        }
                    }

                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        lessonCollection: lessons,
                        batchId:lessonsResponse.batchId,
                        program: new Skilltron.model.Program(lessonsResponse.program),
                        courseData: new Skilltron.model.Course(courseData),
                        currentLessonObject: currentLessonObject,
                        lessonNumberPrefix: selectedLessonObjectIndex + 1
                    }, function () {
                        if (lessonId) {
                            if (!Heuristix.support.isMobilePhone()) {
                                me.fetchAndDisplayLessonDetails(lessonId);
                            }
                        }
                    });
                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                        program: new Skilltron.model.Program(lessonsResponse.program),
                        courseData: new Skilltron.model.Course(courseData)
                    });
                }
            }
        });
        getLessonsOperation.submitRequest();
    },
    showEmptyData: function () {
        var toRender = "";
        if (this.state.isLessonAdditionShown) {
            toRender = (
                <div className="add-lesson-view">
                    <div className="lesson-heading-text">
                        <AppIcon iconCls="icon-lessons" ctrCls=""/>
                        <div className="summary-text text-uppercase">{S.getLocaleText("common.lessons")}</div>
                    </div>
                    <div className={"lesson-item lesson-addition"}>
                        <div className="summary-text">
                             <span className="single-digit-sequence">
                                {S.getLocaleText("lessonPlanningView.lessonCreation.singleDigitSequence")}
                            </span>
                        </div>
                        <SkilltronUI.util.ExpandingTextArea onChange={this.updateLessonName}
                                                            focused={true}
                                                            placeholder={S.getLocaleText("lessonPlanningView.lessonCreation.lessonNamePlaceHolder")}/>
                        <AppButton buttonIconCls="icon-correct" clickHandler={this.triggerLessonCreation}/>
                        <AppButton buttonIconCls="icon-wrong" clickHandler={this.hideLessonAdditionView}/>
                    </div>
                </div>);
        } else {
            toRender = (
                <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("lessonPlanningView.lessonListing.emptyMessage")}
                    iconCls="icon-lessons"
                    displayAddBtn={this.props.user.canCreateLessonsAndPlans()}
                    onAdd={this.displayLessonAdditionView}/>);
        }
        return (
            <div className="lesson-planning-container empty-data v-span-viewport-below-top-bar">
                <AppButton buttonCls="hierarchy-back-button" buttonIconCls="icon-back"
                           clickHandler={this.backToCourses}/>
                {toRender}
            </div>
        );
    },

    showFetchingMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls="lesson-planning light-background"
                                            iconCls="icon-lessons"
                                            displayMsg={S.getLocaleText("lessonPlanningView.lessonListing.fetchInProgress")}/>);
    },

    showData: function () {
        var topicsCtrCls = (this.state.displayDeliverSection) ? "col-md-6 col-sm-6" : "";
        var ctrCls = "lesson-planning-container";
        if (this.state.isLeftPaneCollapsed) {
            ctrCls += " collapsed";
        }
        if (this.state.isNeedFullScreen) {
            ctrCls += " floating-sidepanel";
        }
        var lessonListingCtrCls = "", isActivitySelected = false, selectedActivity = "";
        if (this.state.currentActivityData) {
            lessonListingCtrCls = "hide";
            isActivitySelected = true;
            if (this.state.toTrackActivityConsumption) {
                topicsCtrCls = "hide";
            }
            var fullScreenInClassActivityCls = (this.state.toTrackActivityConsumption) ? "full-width " : "";

                selectedActivity = (
                <div className={"activity-viewer col-md-8 col-sm-8 " + fullScreenInClassActivityCls}>
                    <SkilltronUI.view.ActivityViewHelper ctrCls="full-height"
                                                         user={this.props.user}
                                                         onDone={this.proceedToCloseActivity}
                                                         onCancel={this.closeSelectedActivity}
                                                         activityData={this.state.currentActivityData}
                                                         onAttachmentSelection={this.collapseLeftPane}
                                                         onAttachmentCancel={this.toggleLeftPane}
                                                         forceActivityTracking={this.state.toTrackActivityConsumption}
                                                         subjectId={this.props.courseId}
                                                         userContext={this.props.userContext}/>
                </div>);
        }

        if (this.state.analyticsViewState !== 0) {
            lessonListingCtrCls = "hide";
            topicsCtrCls = "analytics-container";
        }

        var isMobile = Heuristix.support.isMobilePhone();
        if (isMobile) {
            ctrCls += " is-mobile";
        }
        if (this.state.currentLessonObject && this.state.currentLessonObject.isMasterLesson) {
            ctrCls += " master-lesson-selected";
        }
        if (this.props.user.canCreateLessonsAndPlans() && !this.props.user.canCreateMasterLessonsAndPlans()) {
            ctrCls += " only-teacher-level-lessons";
        }
        if (this.state.currentActivityData && !this.state.currentActivityData.isPersonalized) {
            ctrCls += " current-topic-not-personalized";
        }
        var lessonIdToSelect = (this.state.currentLessonObject === null) ? 0 : this.state.currentLessonObject.lessonId;
        var isLearner = Skilltron.model.User.isLearner(this.props.userContext);
        var lessonDetailedViewUiStateId = "lesson-details-{0}-{1}"
            .format(this.props.courseId, this.props.lessonId);

        return (
            <div className={ctrCls}>
                <SkilltronUI.view.LessonListingView ctrCls={lessonListingCtrCls}
                                                    courseData={this.state.courseData}
                                                    lessonCollection={this.state.lessonCollection}
                                                    onLessonSelection={this.fetchAndDisplayLessonDetails}
                                                    onDeleteCurrentLesson={this.removeLessonLocally}
                                                    lessonIdToSelect={lessonIdToSelect}
                                                    onActivitySelection={this.displayActivityDetails}
                                                    user={this.props.user}
                                                    uiStateId={"lesson-listing-{0}".format(this.props.courseId)}
                                                    userContext={this.props.userContext}
                                                    isLeftPaneCollapsed={this.state.isLeftPaneCollapsed}
                                                    currentActivityData={this.state.currentActivityData}
                                                    onAddNewLesson={this.createNewLesson}
                                                    onEditLesson={this.updateLessonLocally}
                                                    onLessonMoveUp={this.moveLessonUpAndSave}
                                                    onCollapsibleClick={this.toggleLeftPane}
                                                    onLaunchAllActivities={this.launchLessonLevelDatePicker}
                                                    onLessonMoveDown={this.moveLessonDownAndSave}/>
                <SkilltronUI.view.LessonDetailedView key={"lesson-details-" + lessonIdToSelect}
                                                     ref="topics"
                                                     courseData={this.state.courseData}
                                                     program={this.state.program}
                                                     deliveryModel={this.state.program.deliveryModel}
                                                     lessonObject={this.state.currentLessonObject}
                                                     isLeftPaneCollapsed={this.state.isLeftPaneCollapsed}
                                                     ctrCls={topicsCtrCls}
                                                     userContext={this.props.userContext}
                                                     uiStateId={lessonDetailedViewUiStateId}
                                                     user={this.props.user}
                                                     onCollapsibleClick={this.toggleLeftPane}
                                                     onActivitySelection={this.displayActivityDetails}
                                                     isCompactView={isActivitySelected}
                                                     planItemIdToSelect={this.state.planItemIdToSelect}
                                                     onAnalyticsDisplayed={this.onAnalyticsDisplayed}
                                                     onAnalyticsRemoved={this.onAnalyticsRemoved}
                                                     onBatchCountReady={isMobile && !isLearner ? Utils.emptyFn : this.props.onBatchCountReady}
                                                     activityIdForLaunchingActivity={this.props.activityId}
                                                     lessonNumberPrefix={this.state.lessonNumberPrefix}
                                                     displayLessonLevelActivityLaunchPicker={this.state.displayLaunchActivityPicker}
                                                     onHideLessonLevelDatePicker={this.hideLessonLevelDatePicker}/>
                {selectedActivity}
            </div>
        );
    },
    userIsInLiveClassInsideIframe:function () {
        return (Skilltron.model.User.isLearner(this.props.userContext) &&  this.props.user.toOpenLiveClassInIframe() && Skilltron.view.LiveClassOperations.isInLiveClass())
    },

    launchLessonLevelDatePicker: function () {
        this.setState({
            displayLaunchActivityPicker: true
        });
    },
    hideLessonLevelDatePicker: function () {
        this.setState({
            displayLaunchActivityPicker: false
        });
    },
    toggleLeftPane: function () {
        this.setState({
            isLeftPaneCollapsed: !this.state.isLeftPaneCollapsed
        });
    },

    collapseLeftPane: function () {
        this.setState({
            isLeftPaneCollapsed: true
        });
    },

    backToCourses: function () {
        var landingUrl = this.props.user.getProgramLandingPageUrl(this.state.program.programId);
        this.setState({
            isNeedFullScreen: false,
            isLeftPaneCollapsed: false
        });
        if (this.state.currentActivityData) {
            // navigate to lessonlisting
            Skilltron.app.AppHelper.navigateToUrl("/course/{0}/{1}".format(this.props.courseId, this.props.lessonId), true);
        } else if (this.state.currentLessonObject) {
            // if lessonDetails is populated then back button leads to lessonlisting page
            if (Heuristix.support.isMobilePhone()) {
                // toggle collapiable view
                this.setState({
                    currentLessonObject: null,
                    isNeedFullScreen: false,
                    isLeftPaneCollapsed: false
                });
            } else {
                Skilltron.app.AppHelper.navigateToUrl(landingUrl, true);
            }
        }
        else {
            Skilltron.app.AppHelper.navigateToUrl(landingUrl, true);
        }
    },

    updateLessonName: function (textInput) {
        this.setState({lessonTitle: textInput});
    },

    triggerLessonCreation: function () {
        this.createNewLesson(this.state.lessonTitle);
    },

    createNewLesson: function (newLessonTitle) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("lessonPlanningView.lessonCreation.addInProgress")});

        var lessonObject = {
            lessonName: newLessonTitle,
            courseId: this.props.courseId,
            isMasterLesson: this.props.user.canCreateMasterLessonsAndPlans()
        };

        var me = this;
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/addLesson"),
            parameterString: JSON.stringify(lessonObject),
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var lessonId = JSON.parse(response);

                var lessons = me.state.lessonCollection;
                var newLessonObj = new Skilltron.model.Lesson({
                    lessonId: lessonId,
                    lessonName: lessonObject.lessonName,
                    isMasterLesson: me.props.user.canCreateMasterLessonsAndPlans()
                });
                lessons.push(newLessonObj);
                // navigating to new lesson url
                Skilltron.app.AppHelper.navigateToUrl("/course/{0}/{1}".format(me.props.courseId, lessonId));

                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    lessonCollection: lessons,
                    currentLessonObject: newLessonObj,
                    lessonNumberPrefix: lessons.length
                });
            }
        });
        saveOperation.submitRequest();
    },

    moveLessonUpAndSave: function (fromPosition, toPosition) {
        var lessons = this.state.lessonCollection;
        var removedElements = lessons.splice(toPosition - 1, fromPosition - toPosition);
        lessons.insertArrayAt(toPosition, removedElements);
        this.updateLessonOrderRemotely(lessons);
        this.setState({lessonNumberPrefix: toPosition});
    },

moveLessonDownAndSave: function (fromPosition, toPosition) {

        var lessons = this.state.lessonCollection;
        var removedElements = lessons.splice(fromPosition, toPosition - fromPosition);
        lessons.insertArrayAt(fromPosition - 1, removedElements);
        this.updateLessonOrderRemotely(lessons);
        this.setState({lessonNumberPrefix: toPosition});

    },

    updateLessonOrderRemotely: function (updatedLessonsListing) {
        var lessonSequenceToSave = [], me = this;
        updatedLessonsListing.map(function (item, i) {
            lessonSequenceToSave.push({
                lessonId: item.lessonId,
                seq: i + 1
            });
        });

        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("lessonPlanningView.lessonDetails.topicReorderingInProgress")
        });
        var updateLessonOrder = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/reorderLessons"),
            parameterString: JSON.stringify(lessonSequenceToSave),
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    lessonCollection: updatedLessonsListing
                });
            }
        });
        updateLessonOrder.submitRequest();
    },

    displayActivityDetails: function (topicId, activity, toTrackActivityConsumption) {
        toTrackActivityConsumption = toTrackActivityConsumption === true;
        Skilltron.app.AppHelper.navigateToUrl("/course/{0}/{1}/{2}".format(this.props.courseId,
            this.props.lessonId,
            activity.activityId
        ), true);

        this.setState({
            topicIdForCurrentActivity: topicId,
            toTrackActivityConsumption: toTrackActivityConsumption
        }, function () {
            // Checking carefully, since this flow is only for teacher and inclass activity
            if (this.props.userContext === Skilltron.app.AppHelper.UserContexts.TEACHER &&
                toTrackActivityConsumption === true) {
                this.enableAnalyticsTracking(); // Temporarily enabling this on demand for
            }
        });
    },

    onAnalyticsDisplayed: function (analyticsViewState) {
        this.setState({
            analyticsViewState: analyticsViewState
        });
    },

    onAnalyticsRemoved: function () {
        this.setState({
            analyticsViewState: 0
        });
    },

    proceedToCloseActivity: function (activityInfo) {
        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            if(this.props.user.toOpenLiveClassInIframe()){
                Skilltron.view.LiveClassOperations.checkAndOpenLiveClassWindow();
                Skilltron.app.AppHelper.fire("eduflow:activityClosed");
            }
            this.stopTracking(S.getLocaleText("lessonPlanningView.closingThisActivity"), function (savedActivityAnalyticsData) {
                if (savedActivityAnalyticsData.markComplete) {
                    var me = this;
                    if(this.props.user.toOpenLiveClassInIframe()  && this.state.currentActivityData.activityType == Skilltron.model.Activity.ActivityTypes.ASSIGNMENT){
                        Skilltron.app.LiveSessionsHelper.sendActivitySubmissionMessage({activityData:this.state.currentActivityData}, this.state.batchId);
                    }
                    this.refs.topics.setActivityCompletedForLearner(this.state.currentActivityData, function () {
                        me.closeSelectedActivity();
                    });
                } else {
                    // Set activity completed locally and on re-render
                    this.closeSelectedActivity();
                }

            });
        } else { // Teacher
            var me = this;
            this.refs.topics.updateActivityInfoOnTopic(
                this.state.topicIdForCurrentActivity, this.state.currentActivityData, activityInfo,
                function () {
                    // Checking carefully, since this flow is only for teacher and inclass activity
                    if (me.props.userContext === Skilltron.app.AppHelper.UserContexts.TEACHER &&
                        me.state.toTrackActivityConsumption === true) {
                        me.stopTracking(S.getLocaleText("lessonPlanningView.closingThisActivity"),
                            function (savedActivityAnalyticsData) {
                                me.disableAnalyticsTracking(); // Disabling what we temporarily enabled
                                // Set activity completed locally and on re-render
                                me.closeSelectedActivity();
                            },
                            true
                        );
                    } else {
                        me.closeSelectedActivity();
                    }
                }
            );
        }
    },


    closeSelectedActivity: function () {
        this.setState({
            isLeftPaneCollapsed: false,
            isNeedFullScreen: false
        }, this.backToListing);

        //to-do check once if below code which is now moved to componentWillReceiveProps
        // this.setState({
        //     topicIdForCurrentActivity: 0,
        //     currentActivityData: null,
        //     toTrackActivityConsumption: false
        // });
    },

    backToListing: function () {
        Skilltron.app.AppHelper.navigateToUrl("/course/{0}/{1}".format(this.props.courseId, this.props.lessonId), true);
    },

    updateLessonLocally: function (lessonId, updatedLessonName) {
        var lessons = this.state.lessonCollection;
        var lessonToUpdate = lessons.find(function (l) {
            return l.lessonId === lessonId;
        });
        if (lessonToUpdate) {
            lessonToUpdate.setLessonName(updatedLessonName);
            this.setState({
                lessonCollection: lessons
            });
        }
    },

    removeLessonLocally: function (lessonIdToDelete) {
        var lessons = this.state.lessonCollection;
        var lessonToDelete = lessons.findAndRemove(function (l) {
            return l.lessonId === lessonIdToDelete;
        });
        if (lessonToDelete) {

            var lessonToSelect = this.state.currentLessonObject;
            if (lessonToDelete === this.state.currentLessonObject) {
                lessonToSelect = lessons.length > 0 ? lessons[0] : null;
            }


            // Checking if currently selected is being deleted
            // var lessonToSelect = this.state.currentLessonId;
            // if (lessonIdToDelete === this.state.currentLessonId) {
            //     lessonToSelect = lessons.length > 0 ? lessons[0].lessonId : null;
            // }

            if (lessonToSelect) {
                // navigating to new url
                Skilltron.app.AppHelper.navigateToUrl("/course/{0}/{1}".format(this.props.courseId, lessonToSelect.lessonId), true);
            }

            this.setState({
                loadingState: lessons.length > 0 ?
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                currentLessonObject: lessonToSelect,
                lessonCollection: lessons,
                isLessonAdditionShown: false // incase the user just created one afresh and deleted immediately
            });
        }
    },

    displayLessonAdditionView: function () {
        this.setState({isLessonAdditionShown: true});
    },

    hideLessonAdditionView: function () {
        this.setState({isLessonAdditionShown: false});
    },

    fetchAndDisplayLessonDetails: function (id) {
        Skilltron.app.AppHelper.persistNavState("lessonplanning-{0}-{1}".format(this.props.user.userId, this.props.courseId), id);
        var selectedLessonObjectIndex = this.state.lessonCollection.findIndex(function (l) {
            return l.lessonId === id;
        });

        var selectedLessonObject = this.state.lessonCollection[selectedLessonObjectIndex];

        if (Heuristix.support.isMobilePhone()) {
            // no performance degradation by using two setstate()
            this.setState({isLeftPaneCollapsed: true});
        }

        Skilltron.app.AppHelper.navigateToUrl("/course/{0}/{1}".format(this.props.courseId, id), true);

        this.setState({
            lessonNumberPrefix: selectedLessonObjectIndex + 1,
            currentLessonObject: selectedLessonObject
        });
    },

    renderActivityForAlreadyLoadedUrl: function (activityData) {
        if (activityData && typeof(activityData.topicId) !== "undefined" && typeof(activityData.topicItemObject) !== "undefined") {
            var me = this;
            var isNeedFullScreen = (Heuristix.support.isMobilePhone() || Heuristix.support.isTablet() && (activityData.topicItemObject.activityType === Skilltron.model.Activity.ActivityTypes.WEBLINK ||
                activityData.topicItemObject.activityType === Skilltron.model.Activity.ActivityTypes.INTERACTIVE || activityData.topicItemObject.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ));
            this.setState({
                topicIdForCurrentActivity: activityData.topicId,
                currentActivityData: activityData.topicItemObject,
                planItemIdToSelect: activityData.planItemId,
                isNeedFullScreen: isNeedFullScreen
            }, function () {
                setTimeout(function () {
                    me.setState({
                        isLeftPaneCollapsed: me.state.isNeedFullScreen
                    });
                }, 800);
            });
        }
    },
    decrementActivityCompletionCount:function(batchId,topicItemId){
        if (this.refs.topics) {
            this.refs.topics.updateActivityCompletionData(batchId,topicItemId);
        }
    }

});
