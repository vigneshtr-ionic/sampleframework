Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.pendingCourses");

SkilltronUI.view.corporate.pendingCourses.PendingCourseItem = React.createClass({

    propTypes: {
        courseItem: React.PropTypes.object.isRequired
    },

    getDefaultProps: function () {
        return null;
    },

    getInitialState: function () {
        return null;
    },

    componentDidMount: function () {
        var course = this.props.courseItem;
        if (course.activityCount !== 0 && course.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED) {
            var completionPercentage = (course.completedActivitiesCount / course.activityCount) * 100;
            console.log("The completionPercentage is ", completionPercentage);
            if (course.id != 0) {
                var progressColor;

                if (completionPercentage >= 80) {
                    progressColor = "#33a457";
                } else if (completionPercentage >= 50) {
                    progressColor = "#f7941e";
                } else {
                    progressColor = "#d03c3c";
                }

                var progressBar = new ProgressBar.Line("#module-progress-{0}".format(course.id), {
                    trailColor: '#d9d9d9',
                    color: progressColor,
                    strokeWidth: 1,
                    trailWidth: 1,
                    duration: 500
                });

                progressBar.animate(completionPercentage / 100);
                this.setState({
                    progressBar: progressBar
                });
            }
        }
    },

    render: function () {
        return this.getPendingCourseItem(this.props.courseItem);
    },

    getPendingCourseItem: function (course) {
        var remainingDaysText = "";
        if (course.remainingDays === 1)
            remainingDaysText = "{0} day remaining".format(course.remainingDays);
        else
            remainingDaysText = "{0} days remaining".format(course.remainingDays);
        return (
            <div className={"pending-course-item {0}".format(course.isMandatory ? "mandatory" : "")}
                 key={course.moduleId} onClick={this.openModule}>
                {
                    course.moduleImageUrl ?
                        <SkilltronUI.util.SlickImage ctrCls="course-thumbnail" imageUrl={course.moduleImageUrl}/> :
                        <img
                            src="https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/ModuleCourseTypes/module-placeholder.png"
                            className={"course-thumbnail"}/>
                }
                <div className={"course-details"}>
                    <span className={"name"}>{course.name}</span>
                    <div className={"tags-container full-width"}>
                        <SkilltronUI.util.AppTag title={course.skillName}
                                                 ctrCls={"skill-name"}/>
                        {
                            course.isMandatory && (
                                <SkilltronUI.util.AppTag title={"Compulsory"}
                                                         ctrCls={"mandatory"}/>
                            )
                        }
                    </div>
                </div>
                {
                    course.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED && (
                        <div className={"course-dates"}>
                            <span className={"due-date-title"}>Due Date</span>
                            <span className={"due-date"}>{moment(course.moduleDueDate).format("Do MMM, YYYY")}</span>
                            <span
                                className={"remaining-dates"}>{remainingDaysText}</span>
                        </div>
                    )
                }
                {
                    course.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED && (
                        <div id={"module-progress-{0}".format(course.id)}
                             className={"module-progress-percentage-bar"}>
                        </div>)
                }
                <AppIcon ctrCls={"icon-right-arrow"} iconCls={"icon-right-arrow"}/>
            </div>
        );
    },

    viewClass: function (lessonId, liveClassConfig) {
        var learntronWindow = Skilltron.ui.skilldetail.LiveModuleOperationsHelper.joinLiveClass(
            lessonId, this.props.user, liveClassConfig);
        return learntronWindow;
    },

    openModule: function (e) {
        var module = this.props.courseItem;
        switch (module.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                this.viewClass(parseInt(module.moduleId), module.liveClassConfig);
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(module.id));
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                if (module.moocCourseUrl) {
                    Skilltron.app.AppHelper.openClassUrl(module.moocCourseUrl);
                }
                break;
        }
    }
});