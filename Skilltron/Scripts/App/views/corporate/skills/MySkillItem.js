// TODO: This class can be removed

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.skills");

SkilltronUI.view.corporate.skills.MySkillItem = React.createClass({
    propTypes: {
        skill: React.PropTypes.object.isRequired,
        onLoad: React.PropTypes.bool.isRequired,
        onDescriptionDisplay: React.PropTypes.func,
        onCompetencyMapping: React.PropTypes.func,
        skillIndex: React.PropTypes.number
    },

    getInitialState: function () {
        return {
            progressBar: null
        };
    },

    render: function () {
        var skill = this.props.skill;
        var svgImageCls = (Skilltron.app.SimpleFileHelper.isSVGImage(skill.getPosterImage())) ? " svg-image" : "";
        var isLoaded = this.props.onLoad;
        var themeNeutralbg = "themeNeutralBg{0}".format(this.props.skillIndex % 8);
        var infoBtn = this.props.skill.description || this.props.skill.programDescription
                                      ? (
                                            <AppButton
                                                buttonIconCls={"icon-info"}
                                                clickHandler={this.showDescription}
                                                buttonLabel=""
                                                buttonCls="btn-close"
                                            />
                                      )
                                      : null;

        var proficiencyCtr=skill.competencyLevels.length !== 0?(<div className={"proficiency-container show-loading-placeholder"}>
                                                                    <span className={"proficiency-heading"}>
                                                                        Proficiency:
                                                                    </span>
                                                                    <span className={"proficiency-value item-link"} onClick={Utils.emptyFn}>
                                                                        {skill.getCompetencyLevelName() || "Not set"}
                                                                    </span>
                                                                    <AppButton
                                                                          buttonIconCls={"icon-edit"}
                                                                          clickHandler={this.showCompetencyMapper}
                                                                          buttonLabel=""
                                                                          buttonCls="btn-info btn-edit competency-mapper-on-skill-learner-listing"
                                                                      />
                                                                </div>):"";

        var emptySkillCls = skill.modulesCount === 0 ? "empty-skill" : "";
        return (
            <div className={"skill-item {0} {1}".format(!isLoaded ? "loading-view" : "", emptySkillCls)}
                onClick={this.navigateToSkill}>
                {
                    skill.imageUrl.length > 0 && isLoaded ? (
                        <div className="skill-image-enrollment-container">
                            {this.getSelfEnrolledLabel()}
                            <SkilltronUI.util.SlickImage ctrCls={"skill-image " + svgImageCls}
                                imageUrl={skill.getPosterImage()} />
                        </div>
                    ) : (
                            <div className="skill-image-enrollment-container">
                                {this.getSelfEnrolledLabel()}
                                <div className={"skill-image no-image show-loading-placeholder {0}".format(themeNeutralbg)} />
                            </div>
                        )
                }
                <div className={"skill-description"}>
                    <span className={"skill-name show-loading-placeholder"}>
                        <span title={skill.name}>{skill.name}</span>
                        <div className="btn-row">
                            {infoBtn}
                        </div>
                    </span>
                    <div className={"tag-count-container"}>
                        <SkilltronUI.util.AppTag title={skill.programName} ctrCls={"show-loading-placeholder"} />
                    </div>
                    {proficiencyCtr}
                    <div className="module-count-n-percentage-ctr show-loading-placeholder">
                      <div className={"modules-count-container"}>
                          <AppIcon ctrCls={"modules-count-icon"} iconCls={"icon-module-count"} />
                          {skill.modulesCount + " {0}".format(skill.modulesCount === 1 ? S.getLocaleText("common.module") : S.getLocaleText("common.modules"))}
                      </div>
                      <div className={"completion-percentage-container "}>
                          <span
                              className={"percentage-text show-loading-placeholder"}>{skill.completionPercentage + "% Completed"}</span>
                          <div id={"learner-completion-{0}".format(this.props.skill.skillId)}
                              className={"percentage-bar show-loading-placeholder"}>
                          </div>
                      </div>
                    </div>
                </div>
            </div>
        );
    },

    showDescription:function(e){
      e.stopPropagation();
      this.props.onDescriptionDisplay(this.props.skill)
    },

    showCompetencyMapper:function(e){
      e.stopPropagation();
      this.props.onCompetencyMapping(this.props.skill);
    },

    componentDidMount: function () {
        if (this.props.skill.skillId != 0) {
            var progressColor;

            if (this.props.skill.completionPercentage >= 80) {
                progressColor = "#33a457";
            } else if (this.props.skill.completionPercentage >= 50) {
                progressColor = "#f7941e";
            } else {
                progressColor = "#d03c3c";
            }

            var progressBar = new ProgressBar.Line("#learner-completion-{0}".format(this.props.skill.skillId), {
                trailColor: '#d9d9d9',
                color: progressColor,
                strokeWidth: 4,
                trailWidth: 4,
                duration: 500
            });

            progressBar.animate(this.props.skill.completionPercentage / 100);
            this.setState({
                progressBar: progressBar
            });
        }
    },

    navigateToSkill: function () {
        if (this.props.skill.skillId !== 0) {
            Skilltron.app.AppHelper.fire("appflow:skillchosen", new Skilltron.model.Skill({
                skillId: this.props.skill.skillId,
                name: this.props.skill.name,
                imageUrl: this.props.skill.imageUrl
            }));
            Skilltron.app.AppHelper.navigateToUrl("/skill/{0}/1/1".format(this.props.skill.skillId), true);
        }
    },

    getSelfEnrolledLabel: function () {
        if (this.props.skill.isSelfEnrolled === true) {
            return (
                <div className="skill-self-enrolled ribbon-box">
                    <div className="ribbon-text">
                        {S.getLocaleText("skillsView.listing.selfenrolledlabel")}
                    </div>
                </div>
            );
        } else {
            return "";
        }
    }
});
