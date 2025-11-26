Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.CourseDetailedView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        courseId: React.PropTypes.number.isRequired,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        lessonId: React.PropTypes.number,
        activityId: React.PropTypes.number,
        selectedTab: React.PropTypes.number // 1 for Lesson Planning and 2 for Buz
    },

    getDefaultProps: function () {
        return {
            selectedTab: 1
        };
    },

    getInitialState: function () {
        return {
            program: null,
            courseData: null,
            isUserMappedToAtleastOneBatch: false
        };
    },

    componentDidMount: function () {
        var me = this;
        var getProgramDetailsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/getProgramDetails/{0}".format(this.props.courseId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var dataObject = JSON.parse(data);
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    program: new Skilltron.model.Program(dataObject.program),
                    courseData: new Skilltron.model.Course(dataObject.courseData)
                });
            }
        });
        getProgramDetailsOperation.submitRequest();
    },

    showEmptyData: Utils.emptyFn,

    showFetchingMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls="lesson-planning light-background"
                                            iconCls="icon-lessons"
                                            displayMsg={S.getLocaleText("lessonPlanningView.lessonListing.fetchInProgress")}/>);
    },

    showData: function () {
        var tabContent = "";
        if (this.props.selectedTab === 1) {
            tabContent = (
                <SkilltronUI.view.LessonPlanningView user={this.props.user} userContext={this.props.userContext}
                                                     courseId={this.props.courseId}
                                                     lessonId={this.props.lessonId}
                                                     activityId={this.props.activityId}
                                                     key={this.props.userContext}
                                                     onBatchCountReady={this.updateBatchCount}
                                                     ref="lessonPlanning"/>);
        } else if (this.props.selectedTab === 2) {
            tabContent = (
                <SkilltronUI.view.CourseForumView user={this.props.user} userContext={this.props.userContext}
                                                  program={this.state.program}
                                                  courseData={this.state.courseData}/>);
        } else if (this.props.selectedTab === 3) {
            var vaultConfig = Skilltron.app.SimpleFileHelper.getContentVaultConfig(this.props.user, 2, this.state.courseData.courseId);
            var contentSrc = Skilltron.app.SimpleFileHelper.getContentVaultUrl(this.props.user, vaultConfig);
            tabContent = <iframe src={contentSrc} className="content-vault-frame lesson-planning-container"/>;
        }

        // var batchControlButton = "";
        var canUserManageStudents = this.state.isUserMappedToAtleastOneBatch &&
            this.props.userContext === Skilltron.app.AppHelper.UserContexts.TEACHER;

        /*if (canUserManageStudents) {
            batchControlButton = (
                <AppButton buttonCls="summary-text text-uppercase manage-students-button hidden-sm hidden-xs"
                           buttonIconCls="icon-peers"
                           buttonLabel={S.getLocaleText("lessonPlanningView.lessonListing.manageStudentsButtonLabel")}
                           clickHandler={this.moveToBatchControl}/>);
        }*/

        var tabInTop = "", tabInBottom = "", tabCtrCls = "";
        var isMobile = Heuristix.support.isMobilePhone(),
            isOnlineEdu = this.state.program.deliveryModel === Skilltron.model.Program.DeliveryModels.ONLINE_EDU;
        var deliveryModelCls = (isMobile && isOnlineEdu) ? "online-mobile" : "";
        var tabs = [
            {
                iconCls: "icon-activities",
                ctrCls: "text-uppercase left-tab topics-tab",
                name: S.getLocaleText("lessonPlanningView.tabs.lessonsAndTopicsTabName"),
                active: (this.props.selectedTab === 1),
                url: "/course/{0}".format(this.props.courseId)
            }
        ];
        if (isOnlineEdu) {
            tabs.push(
                {
                    iconCls: "icon-buzz",
                    ctrCls: "text-uppercase buzz-tab",
                    name: S.getLocaleText("lessonPlanningView.tabs.courseForumTabName"),
                    active: (this.props.selectedTab === 2),
                    url: "/course/{0}/buzz".format(this.props.courseId)
                }
            );
        }
        // Add content vault only for teacher and in non-mobile
        if (!Skilltron.model.User.isLearner(this.props.userContext) && !isMobile) {
            tabs.push(
                {
                    iconCls: "icon-vault",
                    ctrCls: "text-uppercase buzz-tab",
                    name: "Content Vault",
                    active: (this.props.selectedTab === 3),
                    url: "/course/{0}/vault".format(this.props.courseId)
                }
            );
        }
        if (tabs.length > 1) {
            tabs[tabs.length - 1].ctrCls += " right-tab";
            tabCtrCls = "more-tabs course-detailed-view-tabs";
        }

        if ((isMobile && tabs.length > 1)) {
            tabInBottom = (<TabbedComponent ctrCls={tabCtrCls} tabs={tabs}/>);
        } else {
            tabInTop = (<TabbedComponent ctrCls={tabCtrCls} tabs={tabs}/>);
        }
        /*} else {
            tabInTop = (
                <div className="tabs-container hidden-xs">
                    <div className="tab-item single-tab active-tab">
                        <div className={"tab-item-text text-center"}>
                            <AppIcon iconCls="icon-activities" ctrCls="tab-item-icon"/>
                            <span className="text-uppercase tab-item-text">
                                {S.getLocaleText("lessonPlanningView.tabs.lessonsAndTopicsTabName")}
                            </span>
                        </div>
                    </div>
                </div>
            );
        }

        return (
            <div className={"lesson-planning v-span-viewport-below-top-bar " + deliveryModelCls}>
                <AppButton buttonCls="hierarchy-back-button" buttonIconCls="icon-back"
                           clickHandler={this.backHandler}/>
                <div className="lesson-planning-tabbar">
                    <div className="course-info col-md-4 course-info-arrow-tab">
                        <SkilltronUI.view.CourseMetaDataView courseData={this.state.courseData} canUserManageStudents={canUserManageStudents} />
                    </div>
                    <div className="col-md-8">
                      {tabInTop}
                    </div>
                    <div className="manage-students-button-container">{batchControlButton}</div>
                </div>
                {tabContent}
                {tabInBottom}
            </div>);*/

            return (
                <div className={"lesson-planning v-span-viewport-below-top-bar " + deliveryModelCls}>
                    <AppButton buttonCls="hierarchy-back-button" buttonIconCls="icon-back"
                               clickHandler={this.backHandler}/>
                    <div className="lesson-planning-tabbar">
                        <div className="course-info col-md-4 col-sm-12 course-info-arrow-tab">
                            <SkilltronUI.view.CourseMetaDataView courseData={this.state.courseData}
                                                                 isTeacher={Skilltron.model.User.isTeacher(this.props.userContext)}
                                                                 program={this.state.program}
                                                                 canUserManageStudents={canUserManageStudents} />
                        </div>
                        <div className="col-md-8 col-sm-12 no-padding">
                          {tabInTop}
                        </div>
                    </div>
                    {tabContent}
                    {tabInBottom}
                </div>);
    },

    backHandler: function () {
        var backHandlerForLessonPlanning = this.backToCourses;
        if (this.props.selectedTab === 1) {
            //back handler if lesson planning is rendered then use lessonPLanning component's backToCourses function
            if (this.refs.lessonPlanning) {
                backHandlerForLessonPlanning = this.refs.lessonPlanning.backToCourses;
            }
        }
        backHandlerForLessonPlanning();
    },

    backToCourses: function () {
        var landingUrl = this.props.user.getProgramLandingPageUrl(this.state.program.programId);
        Skilltron.app.AppHelper.navigateToUrl(landingUrl, true);
    },

    moveToBatchControl: function () {
        Skilltron.app.AppHelper.navigateToUrl("/course/batchcontrol/{0}".format(this.state.courseData.courseId));
    },


    updateBatchCount: function (count) {
        this.setState({
            isUserMappedToAtleastOneBatch: count > 0
        });
    }

});
