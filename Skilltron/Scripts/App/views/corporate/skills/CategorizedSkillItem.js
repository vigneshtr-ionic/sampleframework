import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.skills");

const CategorizedSkillItem = React.createClass({
    displayName: "CategorizedSkillItem",

    propTypes: {
        skill: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired
    },

    getInitialState: function () {
        return {
            moduleKey: Math.floor(Math.random() * 7),
            toShowDescription: false
        };
    },

    render: function () {
        var competencyLevelName = "";
        if (this.props.skill.competencyLevels.length > 0) {
            var competency = this.props.skill.competencyLevels.find(function (competencyData) {
                return competencyData.level === this.props.skill.competencyLevel && competencyData.associatedSkillId === this.props.skill.skillId;
            }, this);
            competencyLevelName = competency ? competency.levelName : 'Not Set';
        }
        var showHideDescription = this.showDescription;
        var skillId = this.props.skill.skillId;
        var descriptionUI = (
            <div className={"skill-description-ctr {0}".format(this.state.toShowDescription ? "trigger-toggle" : "")}
                 onMouseEnter={showHideDescription} onMouseLeave={showHideDescription}>
                <div title={this.props.skill.description } className="description-ctr" data-dz-unique-id={`skill-description-ctr-1743703843510-${skillId}`}>{this.props.skill.description}</div>
            </div>);

        var ctrCls = this.props.skill.imageUrl ? "" : "themeNeutralBg{0}".format(this.state.moduleKey);
        
        var skillImage = <SkilltronUI.util.SlickImage imageUrl={this.props.skill.getPosterImage()} uniqueId={`skill-item-image-1743702753787-${skillId}`}/>;
        var completedModulesCount = Math.round((this.props.skill.completionPercentage / 100) * this.props.skill.modulesCount);

        var completionDisplay;
        if (this.props.skill.modulesCount > 0) {
            if (completedModulesCount === 0) {
                // urge user to start
                completionDisplay = (
                    <div className={"skill-completed-info text-only"} data-dz-unique-id={`skill-completed-info-1743703125829-${skillId}`}>
                        {this.props.skill.modulesCount === 1?
                            S.getLocaleText("categorizedSkillsView.moduleEnrolled").format(this.props.skill.modulesCount) :
                            S.getLocaleText("categorizedSkillsView.modulesEnrolled").format(this.props.skill.modulesCount)
                        }
                    </div>);
            } else {
                // show completion percentage
                completionDisplay = (
                    <div className={"skill-completed-info"} data-dz-unique-id={`skill-completed-info-1743703125829-${skillId}`}>
                        <div className="completion-percentage-ctr">
                            <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                     setPercentageValue={true}
                                                                     animationDuration={1400} trailAccent="accent1"
                                                                     progressElementType="Circle" height={50}
                                                                     width={50} strokeWidth={10}
                                                                     value={Math.round(this.props.skill.completionPercentage)}
                                                                     identifier={"completion-percentege-for-{0}".format(this.props.skill.skillId)}/>
                        </div>
                        <div className={"modules-count-ctr"}>
                            {this.props.skill.modulesCount === 1 ?
                                S.getLocaleText("categorizedSkillsView.moduleCompleted").format(completedModulesCount, this.props.skill.modulesCount) :
                                S.getLocaleText("categorizedSkillsView.modulesCompleted").format(completedModulesCount, this.props.skill.modulesCount)
                            }
                        </div>
                    </div>);
            }
        } else if (this.props.skill.explorableModulesCount > 0 && this.props.user.toDisplayExploreTab()) {
            // show enrol msg
            completionDisplay = (
                <div className={"skill-completed-info text-only"} data-dz-unique-id={`skill-completed-info-1743703125829-${skillId}`}>
                    {S.getLocaleText("categorizedSkillsView.explore1Module")}
                </div>);
        } else {
            // no assigned modules, no explorable modules, say modules are getting added soon
            completionDisplay = (
                <div className={"skill-completed-info text-only"} data-dz-unique-id={`skill-completed-info-1743703125829-${skillId}`}>
                    {S.getLocaleText("categorizedSkillsView.notModulesOnSkill")}
                </div>);
        }
        var feedBackScore = this.props.skill.degree360AssessmentScore, agilityScore = this.props.skill.learningAgilityScore;
        var feedBackScoreLevel = Math.floor(feedBackScore/10);
        var agilityScoreLevel = Math.floor(agilityScore/10);
        var renderFeedBackScoreProgress = this.renderScoreProgress(feedBackScoreLevel);
        var renderAgilityScoreLevelProgress = this.renderScoreProgress(agilityScoreLevel);
        var skillScore = this.props.skill.skillScore ? Math.round(this.props.skill.skillScore) : 0;
        var skillScoreLevel = Math.floor(skillScore/10) + 2;
        var renderSkillScorechart = this.renderCircleTypeProgress(skillScoreLevel);
        var renderUI = (
            <div className={"learner-new-skill-listing-element {0}".format(skillScore !== 0 && this.checkIfCardFlipAllowed() ? "allow-flip" : "")} onClick={this.navigateToSkill}>
                <div className={"flip-card-inner"}>
                    {skillScore !== 0 && <div className={"flip-card-back"}>
                        <div className={"skill-detail"}>
                            <div className={"feedback-score"}>
                                <div className={"score-label"}>{S.getLocaleText("categorizedSkillsView.assessmentScore")}</div>
                                <div className={"score-progressbar"}>
                                    {renderFeedBackScoreProgress}
                                    <div className={"score-value"}>{Math.round(feedBackScore)}</div>
                                </div>
                            </div>
                            <div className={"learning-agility-score"}>
                                <div className={"score-label"}>{S.getLocaleText("categorizedSkillsView.learningAgilityScore")}</div>
                                <div className={"score-progressbar"}>
                                    {renderAgilityScoreLevelProgress}
                                    <div className={"score-value"}>{Math.round(agilityScore)}</div>
                                </div>
                            </div>
                            <div className={"calculation-info"} onClick={this.renderCalculationInfo}>{S.getLocaleText("categorizedSkillsView.helpVideoInfoText")}</div>
                        </div>
                    </div>}
                    <div className={"flip-card-front"}>
                        <div className={"skill-image {0}".format(ctrCls)}>
                            {skillImage}
                            <div className="gradient-container" />
                        </div>
                        <div className="skill-info-ctr">
                            <div className={"skill-name"} title={this.props.skill.name}
                                data-dz-unique-id={`skill-item-name-1743702929083-${skillId}`}>{this.props.skill.name}</div>
                            {completionDisplay}
                            {this.props.skill.description ? descriptionUI : null}
                        </div>
                        {skillScore !== 0 && <div className={"skill-score-container"}>
                            <div className="chart-container">
                                {renderSkillScorechart}
                            </div>
                            <div className={"skill-score"}>{"{0}".format(skillScore < 10 ? "0{0}".format(skillScore) : skillScore > 100 ? 100 : skillScore)}</div>
                            <div className={"skill-score-label"}>{S.getLocaleText("categorizedSkillsView.skillScoreText")}</div>
                        </div>}
                    </div>
                </div>
            </div>);
        return renderUI;
    },

    renderCalculationInfo: function (e) {
        e.stopPropagation();
        var infoVideo = <video src={Skilltron.model.PlatformHelpVideoLinks.SKILL_SCORE_COMPUTATION} width="100%" height="100%" controls />
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay
                    ctrCls="live-class-alert-overlay contact-us-section survey-preview-overlay">
                    <AppButton buttonCls="close-alert-button floating-action-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={function () {
                                   Skilltron.app.AppHelper.hideUserAlert();
                               }}/>
                    {infoVideo}
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    renderScoreProgress: function (scoreLevel) {
        var renderScoreProgress = [];
        for(var i=1; i<=10; i++) {
            renderScoreProgress.push(<div className={"score-level scorebg{0}".format(i)}
                                          style={{opacity: i<= scoreLevel ? 1 : 0.2}}
                                          key={i} />);
        }
        return renderScoreProgress;
    },

    renderCircleTypeProgress: function (scoreLevel) {
        var renderScoreProgress = [];
        for(var i=1; i<=12; i++) {
            renderScoreProgress.push(<div className={"score-level half-circle scorebg{0}".format(i)}
                                          style={{opacity: i<= scoreLevel ? 1 : 0.2}}
                                          key={i} />);
        }
        return renderScoreProgress;
    },

    showDescription: function (e) {
        this.setState({
            toShowDescription: e.target.offsetHeight < e.target.scrollHeight
        })
    },

    navigateToSkill: function () {
        if (this.props.skill.skillId !== 0) {
            Skilltron.app.AppHelper.fire("appflow:skillchosen", new Skilltron.model.Skill({
                skillId: this.props.skill.skillId,
                name: this.props.skill.name,
                imageUrl: this.props.skill.imageUrl
            }));

            // setting last param to 0, so that destination page can decide an auto-behavior
            Skilltron.app.AppHelper.navigateToUrl("/skill/{0}/1/0".format(this.props.skill.skillId), true);
        }
    },

    getSelfEnrolledLabel: function () {
        if (this.props.skill.isSelfEnrolled) {
            return (
                <div className="skill-self-enrolled ribbon-box">
                    <div className="ribbon-text">
                        {S.getLocaleText("skillsView.listing.selfenrolledlabel")}
                    </div>
                </div>
            );
        }
        return null;
    },

    checkIfCardFlipAllowed: function () {
        var widgetConfig = this.props.user.getSkillsWidgetConfig();
        if(widgetConfig) {
          return  widgetConfig.preventSkillCardToggling !== true
        }
    },

    getUniqueId: function() {
        return `categorized-skill-item-${this.props.skill.skillId}`
    }
});

SkilltronUI.view.corporate.skills.CategorizedSkillItem = withUniqueId(CategorizedSkillItem)