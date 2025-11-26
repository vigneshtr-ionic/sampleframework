Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.courses");

SkilltronUI.view.courses.CoursesView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - Courses Listing, 2 - Add Course
            courses: []
        };
    },

    componentDidMount: function () {

        var that = this, apiToCall = "api/Courses/";
        if (this.props.userContext == Skilltron.app.AppHelper.UserContexts.TEACHER) {
            apiToCall += "getCoursesForTeacher";
        } else if (this.props.userContext == Skilltron.app.AppHelper.UserContexts.STUDENT) {
            apiToCall += "getCoursesForStudent";
        }

        var getCoursesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiToCall),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var coursesData = JSON.parse(responseText), courses = [];
                coursesData.forEach(function (courseData, i) {
                    courses.push(new Skilltron.model.Course({
                        courseId: courseData.courseId,
                        name: courseData.name,
                        imageUrl: courseData.imageUrl,
                        learnersCount: courseData.learnersCount,
                        lessonsCount: courseData.lessonsCount,
                        batchesCount: 99 //To change
                    }));
                    console.log(courseData);
                });

                that.setState({
                    loadingState: courses.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    courses: courses
                });
            }
        });
        getCoursesOperation.submitRequest();
    },

    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay("col-xs-12 v-span-viewport-below-top-bar",
            S.getLocaleText("coursesView.listing.fetchInProgress"), true);
    },

    showEmptyData: function () {
        var toRender;
        if (this.props.userContext === Skilltron.app.AppHelper.UserContexts.TEACHER) {
            if (this.state.viewState === 1) {
                toRender =
                    <SkilltronUI.util.AddYourFirst
                        typeName={S.getLocaleText("coursesView.listing.emptyMessageTypeName")}
                        onAdd={this.enterCourseAddition}/>;
            } else if (this.state.viewState === 2) {
                toRender = this.showSkillCreationScreen();
            }
        } else {
            toRender = this.getCenteredMessageDisplay("col-xs-12 v-span-viewport-below-top-bar",
                S.getLocaleText("coursesView.listing.noCoursesAssigned"));
        }
        return toRender;
    },

    showData: function () {
        var toRender;
        console.log(this.state.viewState);
        if (this.state.viewState === 1) {
            var courses = [];
            this.state.courses.forEach(function (courseData, i) {
                courses.push(<SkilltronUI.view.courses.CourseListing key={i + 1}
                                                                     courseData={courseData}
                                                                     userContext={this.props.userContext}/>
                );
            }, this);

            var addNewCourseWidget, coursePanelCtrCls = "",
                isMobileDevice = Heuristix.support.isTablet() || Heuristix.support.isMobilePhone();

            if (this.props.userContext === Skilltron.app.AppHelper.UserContexts.TEACHER) {
                if (this.props.user.canCreateCoursesAndEnrol()) {
                    addNewCourseWidget = (
                        <div className={"hidden-xs hidden-sm col-md-3 add-new-skill " + (isMobileDevice ? "hide" : "")}>
                            <SkilltronUI.util.AddNewObject
                                caption={S.getLocaleText("coursesView.listing.addNewCourseButton")}
                                onInvoke={this.enterCourseAddition}/>
                        </div>);
                }
            } else {
                coursePanelCtrCls = "full-width";
                addNewCourseWidget = ""; // do nothing for now until Self-enrol functionality is implemented
            }

            toRender = (
                <div className="row v-span-viewport-below-top-bar">
                    <div className="col-xs-12 panel-header">{S.getLocaleText("coursesView.listing.heading")}</div>
                    <ul className={"course-panel-container col-xs-12 col-md-9 " + coursePanelCtrCls }>

                       {courses}

                    </ul>
                    {addNewCourseWidget}
                </div>
            );


        } else if (this.state.viewState === 2) {
            toRender = this.showSkillCreationScreen();
        }

        return toRender;
    },

    enterCourseAddition: function () {
        Skilltron.app.AppHelper.navigateToUrl("/teacher/courses/add");
    }

});

