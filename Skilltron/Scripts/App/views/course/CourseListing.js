Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.courses");

SkilltronUI.view.courses.CourseListing = React.createClass({
    propTypes: {
        courseData: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        listClassName: React.PropTypes.string,
        editable: React.PropTypes.bool,
        programId: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            listClassName: "",
            editable: false
        };
    },

    render: function () {
        if (!this.props.courseData.courseId) {
            return (
                <li className={"skill-container list-item empty-skill " + this.props.listClassName}>
                    <div className="skill-title text-uppercase">
                        {S.getLocaleText("coursesView.listing.newCourseHere")}
                    </div>
                </li>);
        }

        var editBtn = "", skillsCompletion = "", subjectName = "";
        subjectName = this.props.courseData.name;
        if (this.props.userContext === Skilltron.app.AppHelper.UserContexts.TEACHER) {
            var isMobileOrTablet = Heuristix.support.isMobilePhone() || Heuristix.support.isTablet();
            if (this.props.editable && !isMobileOrTablet) {
                editBtn = <AppButton buttonCls="skill-edit-button course-edit-button" buttonIconCls="icon-edit"
                                     clickHandler={this.editCourse}/>;
            }
        } else if (this.props.userContext === Skilltron.app.AppHelper.UserContexts.STUDENT) {
            skillsCompletion = (
                <div className="learner-completion-container">
                    <span className="learner-completion-text">
                        {"{0}% complete".format(this.props.courseData.completionPercentage)}
                    </span>
                    <span id={"learner-completion-{0}".format(this.props.courseData.courseId)}
                          className="learner-completion-bar"> </span>
                </div>);
            subjectName = this.props.courseData.name + " - " + this.props.courseData.batchName;
        }
        var isRestricted = Skilltron.model.User.isLearner(this.props.userContext) && this.props.courseData.isRestrictedForStudent();
        var batchEndDate = "", courseItemCls = "", navigateToCourseHandler = this.navigateToCourse;
        if (isRestricted) {
            batchEndDate =  moment(this.props.courseData.getEndDate()).format("MMM Do, YYYY");
            courseItemCls = " disabled ";
            navigateToCourseHandler = Utils.emptyFn;
        }
        return (
            <li className={"skill-container list-item course-item translate-with-shadow-on-hover " + courseItemCls + this.props.listClassName}
                onClick={navigateToCourseHandler}>
                <SkilltronUI.util.SlickImage ctrCls="skill-image" imageUrl={this.props.courseData.getPosterImage()} />
                {/*<span className="skill-title-overlay" />*/}
                {editBtn}
                <div className="course-info position-relative">
                {skillsCompletion}
                <div className="course-title">{subjectName} </div>
                    <div className="courses-scalars-container">
                        {this.getLearnerCount()}
                        {this.getBatchCount()}
                        {this.getLessonCount()}
                    </div>
                </div>
                {
                    isRestricted &&
                    <div className="ribbon-box">
                        <div className="ribbon-text">
                            {S.getLocaleText("coursesView.listing.batchEndDateMessage").format(batchEndDate)}
                        </div>
                    </div>
                }
            </li>);

            /*return (
                <li className={"skill-container list-item course-item " + courseItemCls + this.props.listClassName}
                    onClick={navigateToCourseHandler}>
                    <SkilltronUI.util.SlickImage ctrCls="skill-image" imageUrl={this.props.courseData.getPosterImage()} />
                    <div className="course-info position-relative">
                        <div className="course-title">{this.props.courseData.name}</div>
                        <div className="courses-scalars-container">
                            {this.getLearnerCount()}
                            {this.getBatchCount()}
                            {this.getLessonCount()}
                        </div>
                        {editBtn}
                    </div>
                    {skillsCompletion}
                    {
                        isRestricted &&
                        <div className="ribbon-box">
                            <div className="ribbon-text">
                                {S.getLocaleText("coursesView.listing.batchEndDateMessage").format(batchEndDate)}
                            </div>
                        </div>
                    }
                </li>);*/



        /*return (
            <ReactCSSTransitionGroup transitionName="course-animation" transitionAppear={true}
                                     transitionAppearTimeout={700} transitionEnterTimeout={700}
                                     transitionLeaveTimeout={700}>
                <li className="course-container list-item">
                    <div className="course-image"
                         style={{ backgroundImage: "url('{0}')".format(this.props.courseData.imageUrl) }}></div>
                    <div className="course-title">{this.props.courseData.name}</div>
                    <div className="courses-scalars-container">
                        {scalarsHTML1}
                        {scalarsHTML2}
                        {scalarsHTML3}
                    </div>

                </li>
            </ReactCSSTransitionGroup>
        );*/

    },

    getLearnerCount: function () {
        var ctrCls = Skilltron.model.User.isLearner(this.props.userContext) ? "is-student" : "";
        return (
            <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.students")}
                                            displayValue={this.props.courseData.learnersCount}
                                            clsName="icon-learner"
                                            ctrCls={"courses-scalar learner-count " + ctrCls}/>);
    },

    getBatchCount: function () {
        var toReturn = "";
        if (this.props.userContext === Skilltron.app.AppHelper.UserContexts.TEACHER) {
            toReturn = (
                <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.batches")}
                                                displayValue={this.props.courseData.batchesCount}
                                                clsName="icon-modules"
                                                ctrCls="courses-scalar"/>);
        }
        return toReturn;
    },

    getLessonCount: function () {
        return (
            <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.lessons")}
                                            displayValue={this.props.courseData.lessonsCount}
                                            clsName="icon-modules"
                                            ctrCls="courses-scalar"/>);
    },

    navigateToCourse: function () {
        Skilltron.app.AppHelper.navigateToUrl("/course/{0}".format(this.props.courseData.courseId), true);
    },

    editCourse: function (e) {
        e.stopPropagation();
        Skilltron.app.AppHelper.navigateToUrl("/course/users/{0}".format(this.props.courseData.courseId));
    }

});
