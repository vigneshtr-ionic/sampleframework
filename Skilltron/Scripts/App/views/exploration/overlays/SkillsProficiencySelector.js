Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

SkilltronUI.view.skills.SkillsProficiencySelector = React.createClass({
    propTypes: {
        onSaveButtonClick: React.PropTypes.func,    // Callback function that saves the skill competency level
        skillCollection: React.PropTypes.array,
        competencyLevels: React.PropTypes.array,
        onCompetencyChange: React.PropTypes.func,
        onCompetencyProceeding: React.PropTypes.func,
        individualSkill: React.PropTypes.bool,
        onCloseButtonClick: React.PropTypes.func    // Callback function that closes the proficiency selector
    },
    getDefaultProps: function () {
        return {
            onSaveButtonClick: Utils.emptyFn,
            competencyLevels: [],
            skillCollection: [],
            onCloseButtonClick: Utils.emptyFn,
            onCompetencyProceeding: Utils.emptyFn,
            onCompetencyChange: Utils.emptyFn,
            individualSkill:false
        };
    },
    getInitialState: function () {
        var toSetViewState = 1;
        if(this.props.individualSkill){
            toSetViewState = 2;
        }
        return {
            selectedCompetencyLevel: 1, // selectedCompetencyLevel refers to arrayIndex only
            competencyLevels: this.props.competencyLevels,
            viewState: toSetViewState, // 1 - selected skill listing 2 - competency details
        };
    },

    render: function () {
        if(this.state.viewState === 2){
            return this.displayCompetencyDetails();
        }else{
            var skillRows = this.props.skillCollection.map(function (skillItem) {
                return (
                    <li key={skillItem.skillId} className="skill-row">
                        <SkilltronUI.util.SlickImage ctrCls="skill-poster-image"
                                                     imageUrl={skillItem.getPosterImage()}/>
                    <div className="skill-labels">
                        <div className="skill-name">{skillItem.name}</div>
                        <SkilltronUI.util.AppTag title={skillItem.programName} ctrCls="program-name"/>
                    </div>
                        {this.getCompetencyLevels(skillItem)}
                    </li>
                );
            },this);

            return (
                <div className="skills-proficiency-container">
                    <div className="row title-bar">
                        <span className="title">Set your Proficiency levels to get the best learning recommendations</span>
                        <AppButton buttonCls="" buttonIconCls="icon-help2" clickHandler={this.switchToDetailView} />
                        <AppButton buttonCls="proficiency-close-alert-button" buttonIconCls="icon-close-delete" clickHandler={this.closeProficiencySelector} />
                    </div>
                    <ul className="skills-proficiency-selector col-md-12 enrolled-skill-listing">
                        {skillRows}
                    </ul>
                    <div className="proceed-button-container">
                        <AppButton  buttonLabel="Skip" buttonCls="secondary-button skip-button" clickHandler={this.clearCompetencyData} />
                        <AppButton  buttonLabel="common.proceed" buttonCls="action proceed-button" clickHandler={this.props.onCompetencyProceeding} />
                    </div>
                </div>
            );
        }
    },

    clearCompetencyData:function () {
        this.props.skillCollection.forEach(function(skillItem){
            skillItem.setCompetencyLevel(0);
        });
        this.props.onCompetencyProceeding();
    },

    getCompetencyLevels:function(skillItem){
        var me = this;
        var skillListing = this.props.competencyLevels.map(function (item, i) {
            var levelClass = "proficiency-level-item";
            var currentCompetencyLevel = skillItem.getCurrentCompetencyLevel() - 1; // index-based
            if (i === currentCompetencyLevel) {
                levelClass = levelClass + " active";
            }
            return (
                <div key={i} className={levelClass} onClick={function () { skillItem.setCompetencyLevel(item.level); me.props.onCompetencyChange() }}>
                    <div className="proficiency-checkbox">
                        <input type="radio"  checked={i === currentCompetencyLevel}/>
                    </div>
                    <div className="proficiency-details">
                        <span className="proficiency-title">{item.levelName}</span>
                    </div>
                </div>
            );
        }, this);

        return skillListing;
    },

    switchToDetailView:function () {
        this.setState({viewState:2})
    },

    backToListing:function(){
        this.setState({viewState: 1});
    },

    displayCompetencyDetails: function () {
        return (
            <div className="skills-proficiency-container">
                <div className="row title-bar proficiency-detail-view">
                    <span className="title">Proficiency Level Definitions </span>
                    <AppButton buttonCls="proficiency-close-alert-button" buttonIconCls="icon-close-delete" clickHandler={this.closeProficiencySelector} />
                </div>
                <div className="row skills-proficiency-selector">
                    <div className="col-md-6">
                        {this.renderCompetencyLevelGraphic(this.state.competencyLevels[this.state.selectedCompetencyLevel].level)}
                    </div>
                    <div className="col-md-6 skill-list-column">
                        {this.renderCompetencyGraphicList()}
                        <div className="confirm-button-container">
                            <AppButton  buttonLabel="Back" clickHandler={(this.props.individualSkill)?this.saveCompetencyLevel:this.backToListing} />
                        </div>
                    </div>
                </div>
            </div>
        );
    },
    saveCompetencyLevel:function () {
        this.props.onSaveButtonClick(this.state.selectedCompetencyLevel);
    },

    renderCompetencyLevelGraphic: function (competencyLevel) {
        var iconClass = "proficiency-icon";
        switch (competencyLevel) {
            case 1:
                iconClass = iconClass + " basic";
                break;
            case 2:
                iconClass = iconClass + " intermediate";
                break;
            case 3:
                iconClass = iconClass + " expert";
                break;
            case 4:
                iconClass = iconClass + " master";
                break;
            default:
                iconClass = iconClass + " default";
        }
        return <div className={iconClass}/>;
    },
    renderCompetencyGraphicList: function () {
        var skillId = this.state.selectedCompetencyLevel;
        var updateSkill = this.updateSelectedSkill;
        var skillListing = this.state.competencyLevels.map(function (item, i) {
            var levelClass = "proficiency-level-item";
            if (i === skillId) {
                levelClass = levelClass + " active";
            }
            return (
                <div key={i} className={levelClass} onMouseOver ={function () { updateSkill(i); }}>
                    <div className="proficiency-details">
                        <span className="proficiency-title">{item.levelName}</span>
                        <span className="proficiency-description">{item.levelDescription}</span>
                    </div>
                </div>
            );
        }, this);
        return skillListing;
    },
    updateSelectedSkill: function (competencyLevelId) {
        this.setState({
            selectedCompetencyLevel: competencyLevelId
        });
    },

    closeProficiencySelector: function (e) {
        this.props.onCloseButtonClick(e);
    }
});
