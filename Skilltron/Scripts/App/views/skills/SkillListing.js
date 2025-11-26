Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

SkilltronUI.view.skills.SkillListing = React.createClass({
    propTypes: {
        skillData: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        editable: React.PropTypes.bool,
        programId: React.PropTypes.number,
        includeProgramNameOnSkills: React.PropTypes.bool,
        onSkillDeletion: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            editable: false,
            includeProgramNameOnSkills: false,
            onSkillDeletion: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            showDeleteConfirmation: false,
            isDeleting: false
        };
    },

    componentDidMount: function () {
        if (Skilltron.model.User.isLearner(this.props.userContext) && this.props.skillData.skillId !== 0) {
            var progressColor;

            if (this.props.skillData.completionPercentage >= 80) {
                progressColor = "#33a457";
            } else if (this.props.skillData.completionPercentage >= 50) {
                progressColor = "#f7941e";
            } else {
                progressColor = "#d03c3c";
            }

            var progressBar = new ProgressBar.Line("#learner-completion-{0}".format(this.props.skillData.skillId), {
                trailColor: '#d9d9d9',
                color: progressColor,
                strokeWidth: 1,
                trailWidth: 1,
                duration: 500
            });

            progressBar.animate(this.props.skillData.completionPercentage / 100);
            this.setState({
                progressBar: progressBar
            });
        }
    },

    render: function () {
        if (this.props.skillData.skillId == 0) {
            return (
                <li className={"skill-container list-item empty-skill "}>
                    <div
                        className="skill-title text-uppercase">{S.getLocaleText("skillsView.listing.newSkillHere")}</div>
                </li>);
        }

        // Vasanth: Below line is commented to indicate learner counts as is, instead of interpreting it as peer count
        // var learnersCount = isSkillMaster ? this.props.skillData.learnersCount : (this.props.skillData.learnersCount - 1);
        var learnersCount = this.props.skillData.learnersCount;
        var editBtn = "", deleteBtn = "";
        var skillsCompletion = "";
        if (Skilltron.model.User.isTeacher(this.props.userContext)) {
            var isMobileOrTablet = Heuristix.support.isMobilePhone() || Heuristix.support.isTablet();
            if (this.props.editable && !isMobileOrTablet) {
                editBtn = <AppButton buttonCls="skill-edit-button" buttonIconCls="icon-edit"
                                     clickHandler={this.editSkill}/>;
                if (this.props.skillData.modulesCount === 0) {
                    deleteBtn = <AppButton buttonCls="skill-edit-button skill-delete deletion-icon" buttonIconCls="icon-trash"
                                           clickHandler={this.showDeleteConfirmation}/>;
                }
            }
        } else if (Skilltron.model.User.isLearner(this.props.userContext)) {
            skillsCompletion = (
                <div className="learner-completion-container">
                    <span className="learner-completion-text">
                        {"{0}% complete".format(this.props.skillData.completionPercentage)}
                    </span>
                    <span id={"learner-completion-{0}".format(this.props.skillData.skillId)}
                          className="learner-completion-bar"> </span>
                </div>);
        }

        var programNameDisplay = "";
        if (this.props.includeProgramNameOnSkills && this.props.skillData.programName) {
            programNameDisplay =
                <div className="program-name-display text-uppercase">{this.props.skillData.programName}</div>;
        }
        var svgImageCls = (Skilltron.app.SimpleFileHelper.isSVGImage(this.props.skillData.getPosterImage())) ? "svg-image" : "";
        var imageElement = this.props.skillData.imageUrl.length > 0
            ? (<SkilltronUI.util.SlickImage ctrCls={"skill-image " + svgImageCls}
                                            imageUrl={this.props.skillData.getPosterImage()}/>)
            : (<span className="skill-without-image"></span>);

        var descriptionText = (this.props.skillData.description && this.props.skillData.description.length !== 0
            ? (<div className="course-desc-ctr tool-tip-icon-ctr">
                <AppIcon ctrCls="course-desc-icon" iconCls="icon-info"/>
                <div className="tool-tip-text-ctr">{this.props.skillData.description}</div>
            </div>)
            : null);
        var themeNeutralbg = "themeNeutralBg{0}".format((Math.floor(Math.random() * 8) + 1));

        return (
            <li className={"skill-container list-item course-item translate-with-shadow-on-hover " + themeNeutralbg}
                onClick={this.navigateToSkill}>
                {deleteBtn}
                {imageElement}
                {editBtn}
                <div className="course-info position-relative">
                    {skillsCompletion}
                    <div className="course-title-desc-ctr">
                        <div
                            className="course-title skill-title-fix text-center">{String.lineBreakToNewline(this.props.skillData.name)} </div>
                        {descriptionText}
                    </div>
                </div>
                {programNameDisplay}
                {this.renderDeletionConfirmation()}
            </li>);
    },

    renderDeletionConfirmation: function () {
        var overlay = "";
        if (this.state.showDeleteConfirmation) {
            var overlayContent = (<div>
                <div className="module-prereqs-message-text">
                    {S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.topicDeletionConfirmation")
                        .format(this.props.skillData.name)}
                </div>
                <div className={"buttons-container"}>
                    <AppButton buttonIconCls="icon-close-delete" buttonCls={"secondary-button"}
                               buttonLabel="common.noButton"
                               clickHandler={this.hideDeleteConfirmation}/>
                    <AppButton buttonIconCls="icon-close-delete" buttonCls={"action"} buttonLabel="common.yesButton"
                               clickHandler={this.deleteSkill}/>
                </div>
            </div>);
            if (this.state.isDeleting) {
                overlayContent = <div>
                    <div className="module-prereqs-message-text">{"Deleting..."}
                    </div>
                </div>;
            }
            overlay = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"prerequisite-message"}>
                    {overlayContent}
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return overlay;
    },

    deleteSkill: function (e) {
        e.stopPropagation();
        var me = this;
        me.setState({
            isDeleting: true
        }, function () {
            var deleteProgramOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/deleteSkill/{0}".format(this.props.skillData.skillId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    me.props.onSkillDeletion(me.props.skillData);
                    me.setState({
                        isDeleting: false,
                        showDeleteConfirmation: false
                    });
                }
            });
            deleteProgramOperation.submitRequest();
        });
    },

    showDeleteConfirmation: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmation: true
        });
    },

    hideDeleteConfirmation: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmation: false
        });
    },

    navigateToSkill: function () {
        Skilltron.app.AppHelper.fire("appflow:skillchosen", new Skilltron.model.Skill({
            skillId: this.props.skillData.skillId,
            name: this.props.skillData.name,
            imageUrl: this.props.skillData.imageUrl
        }));
        Skilltron.app.AppHelper.navigateToUrl("/skillarea/{0}".format(this.props.skillData.skillId), true);
    },

    editSkill: function (e) {
        e.stopPropagation();
        Skilltron.app.AppHelper.navigateToUrl("/programs/{0}/skill/edit/{1}"
            .format(this.props.programId, this.props.skillData.skillId));
    }

    /*navigateToSkillAnalytics: function (e) {
     e.stopPropagation();
     Skilltron.app.AppHelper.fire("appflow:skillchosen", new Skilltron.model.Skill({
     skillId: this.props.skillData.skillId,
     name: this.props.skillData.name,
     imageUrl: this.props.skillData.imageUrl
     }));
     Skilltron.app.AppHelper.navigateToUrl("/skillarea/{0}/analytics".format(this.props.skillData.skillId));
     }*/

    /* old code - changed to new analytics page
     onSkillAnalytics: function (e) {
     var me = this;
     e.stopPropagation();
     this.setState({
     isFetchingSkillAnalytics: true
     }, function () {
     var getSkillAnalyticsOperation = new Heuristix.AjaxCaller({
     serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getLearnerModuleCompletionAnalytics/{0}"
     .format(this.props.skillData.skillId)),
     callType: Heuristix.AjaxCaller.MethodTypes.GET,
     callback: function (data) {
     var records = JSON.parse(data), learnerModuleCompletionData = [];
     records.forEach(function (record) {
     learnerModuleCompletionData.push(new Skilltron.model.analytics.LearnerModuleCompletion(record));
     });
     me.setState({
     isFetchingSkillAnalytics: false
     }, function () {
     me.props.skillInfoHandler(new Skilltron.model.analytics.SkillLevelAnalytics({
     skillId: me.props.skillData.skillId,
     skillName: me.props.skillData.name,
     learnerModuleCompletionData: learnerModuleCompletionData
     }));
     });
     }
     });
     getSkillAnalyticsOperation.submitRequest();
     });
     }*/
});
