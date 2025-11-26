import {connect} from "react-redux";
import {setRefreshModule} from "../../redux/actions/module/ModuleActions";
import ProgramTypes from "../../model/enum/ProgramTypes";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

const CorporateTrainerSkillItem = React.createClass({
    propTypes: {
        skillData: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        editable: React.PropTypes.bool,
        programId: React.PropTypes.number,
        includeProgramNameOnSkills: React.PropTypes.bool,
        onSkillDeletion: React.PropTypes.func,
        isLoading:React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            editable: false,
            includeProgramNameOnSkills: false,
            onSkillDeletion: Utils.emptyFn,
            isLoading:false
        };
    },

    getInitialState: function () {
        return {
            showDeleteConfirmation: Utils.emptyFn,
            isDeleting: false,
            showOverlay: false,
            showProgramPicker: false,
            toFetchSkillFamilies: false
        };
    },

    render: function () {
        return this.props.isLoading ? this.renderNonHoverCard() : this.renderBothWithTransitionOnHover();
    },

    renderBothWithTransitionOnHover:function(){
		return (
			<div className={`corp-skill-transition-card-container corp-card-transition-container position-relative ${this.props.skillData.isPureSkillUnderWorkspace() ? 'skill-card' : ''}`}>
				<div className="flip-card-inner">
					{this.renderHoverCard()}
					{this.renderNonHoverCard()}
				</div>
                {this.checkAndDisplaySkillMigrationScreen()}
			</div>
		);
    },
    renderNonHoverCard:function(){
        var modulesText = this.getModulesText(),loadingClass="",onClickHandler=Utils.emptyFn;
        var trainerCountText = this.props.skillData.skillMastersCount === 1 ?
                S.getLocaleText("common.skillMaster") : S.getLocaleText("common.skillMasters");
        var learnerCountText = this.props.skillData.learnersCount === 1 ?
                S.getLocaleText("common.learner") : S.getLocaleText("common.learners");
        var imageUrl = this.props.skillData?.getPosterImage() || Skilltron.model.Skill.getDefaultSkillPlaceHolderImage();
        if(this.props.isLoading){
            loadingClass="show-loading-animation";
            imageUrl="";
        }
        else if (this.props.skillData.isAccessible && !(this.props.skillData.isPureSkillUnderWorkspace())) {
            onClickHandler=this.navigateToSkill
        }
        return (
            <div className={"new-corp-skill-item-container trainer-listing new-trainer-listing non-hover-card flip-card-front {0}".format(!this.props.skillData.isAccessible ? "read-only-item-container" : "")} onClick={onClickHandler}>
                <div className={"img-container {0}".format(loadingClass)}>
                    <SkilltronUI.util.SlickImage ctrCls={"new-skill-image corp-image-holder"}
                        imageUrl={imageUrl} />
                </div>
                <div className="skill-content corp-content-section">
                    <div className={"skill-title-container corp-title-container {0}".format(loadingClass)} title={this.props.skillData.name}>
                        {this.props.skillData.name}
                    </div>
                </div>
                <div className="skill-desc corp-desc">
                    {this.renderIconCountText("corp-modules-icon-18", this.props.skillData.modulesCount, modulesText,true)}
                    {this.renderIconCountText("corp-trainer-icon-18", this.props.skillData.skillMastersCount, trainerCountText,true)}
                    {this.renderIconCountText("corp-user-icon-18", this.props.skillData.learnersCount, learnerCountText,true)}
                </div>
                {this.renderReadOnlyOverlay()}
            </div>);
    },
     renderReadOnlyOverlay:function(){
        var toRender="";
        if(!this.props.fromSearchView && !this.props.skillData.isAccessible && !this.props.isLoading){
            toRender=(
                <div className="read-only-overlay">
                    <div className="overlay-content">{S.getLocaleText("trainerView.listing.readOnlyText")}</div>
                </div>
            )
        }
        return toRender;
    },
    renderHoverCard:function(){
        var loadingClass="",onClickHandler=Utils.emptyFn;
        if(this.props.isLoading){
            loadingClass="show-loading-animation";
        }
        else if (this.props.skillData.isAccessible && !this.props.skillData.isPureSkillUnderWorkspace()) {
            onClickHandler=this.navigateToSkill;
        }
        var expandedOptions = this.getExpandedOptions();
        return (
        <div className={"new-corp-skill-item-container trainer-listing new-trainer-listing hover-card flip-card-back {0}".format(!this.props.skillData.isAccessible || this.props.skillData.isPureSkillUnderWorkspace() ? "read-only-item-container" : "")} onClick={onClickHandler}>
                <div className="skill-content corp-content-section">
                    <div className={"skill-title-container corp-title-container {0}".format(loadingClass)} title={this.props.skillData.name}>
                        {this.props.skillData.name}
                    </div>
                    <div className="user-description">
                        {S.getLocaleText("skillsView.listing.byAuthor").format(this.props.skillData.authorUserName)}
                    </div>
                    <div className="skill-description" title={this.props.skillData.description}>
                            {this.props.skillData.description}
                    </div>
                    {this.renderModuleCountsIfAvailable()}
                    {this.props.skillData.isAccessible && this.props.editable ?
                        <div className="options-button-container corp-options-button-container"
                             onClick={this.expandOptions} onBlur={this.collapseOptions}
                             tabIndex={0}>
                            <AppIcon ctrCls="three-dots-icon corp-three-dots-icon" iconCls="icon-more" tabIndex={0}/>
                            {this.state.optionsClicked ? expandedOptions : ""}
                        </div>
                        : ""}
                </div>
            </div>
        );
    },
    renderModuleCountsIfAvailable:function(){
        var contentToRender=(
            <div className="skill-desc corp-desc">
                {S.getLocaleText("skillsView.listing.noModulesAvailable")}
            </div>);
        if (this.props.skillData.modulesCount > 0) {
            var moduleTypesInfo = Skilltron.model.skill.SkillModule.getModuleTypesAndNames(), toRender = [];
            moduleTypesInfo.forEach(function (moduleTypeInfo) {
                var count = this.props.skillData.getModuleCountOfType(moduleTypeInfo.moduleType);
                var text = this.getModuleTypeName(moduleTypeInfo.moduleType, count);
                if(count>0){
                    toRender.push(this.renderIconCountText(moduleTypeInfo.corpModuleTypeIcon18, count, text,true));
                }

            }, this);

           contentToRender=(
                <div className="skill-desc corp-desc">
                    {toRender}
                </div>);
        }
        return contentToRender;
    },

    renderIconCountText:function(iconClass,count,text,isNewIcon){
        isNewIcon=Boolean(isNewIcon);
        if(count==0){
            count=S.getLocaleText("common.noButton");
        }
        var contentToRender=(
            <div className={"module-count-container corp-count-container "} key={iconClass}>
                                <AppIcon iconCls={iconClass} ctrCls={"modules-icon"} isNewIcon={isNewIcon}/>
                                <div className={"module-count corp-count-text {0}"}>{count}</div>
                                <div className={"module-count corp-count-text {0}"}>{text}</div>
                            </div>);
        if(this.props.isLoading){
            contentToRender=(
                <div className="module-count-container corp-count-container">
                    <div className="show-loading-animation" />
                    <div className="show-loading-animation" />
                    <div className="show-loading-animation" />
                    <div className="show-loading-animation" />
                </div>);
        }
        return contentToRender;
    },

    getModuleTypeName:function(moduleType,moduleCount){
        var moduleDetails=Skilltron.model.skill.SkillModule.getModuleTypesAndNames();
        var currentModule=moduleDetails.find(function(module){
            return module.moduleType===moduleType
        });
        if(moduleCount===1){
            return currentModule.typeName
        }else{
            return currentModule.pluralTypeName;
        }

    },
    getModulesText:function(){
        var modulesText="";
        if (this.props.skillData.modulesCount === 1) {
            modulesText = "{0}".format(S.getLocaleText("common.module"));
        } else {
            modulesText = "{0}".format(S.getLocaleText("common.modules"));
        }
        return modulesText;
    },
    expandOptions: function (e) {
        e.stopPropagation();
        this.setState({
            optionsClicked: !this.state.optionsClicked
        })
    },

    collapseOptions: function (e) {
        e.stopPropagation();

        this.setState(function (prevState, props) {
            if (prevState.optionsClicked) {
                return {
                    optionsClicked: false
                };
            }
        });
    },

    getExpandedOptions: function () {
        var optionsList = [];

        if (this.props.editable) {
            optionsList.push(this.props.skillData.isPureSkillUnderWorkspace() ? <SkilltronUI.util.Tooltip message={S.getLocaleText("skillsView.listing.skillEditDisableInfo")} position={"bottom"} ctrCls={"skill-edit-tooltip"}>
                                                                <li key="1" className="option-item disabled">{S.getLocaleText("common.edit")}</li>
                                                            </SkilltronUI.util.Tooltip> :
                                                            <li key="1" className="option-item list-group-item" onClick={this.editSkill}>{S.getLocaleText("common.edit")}</li>);

            if (this.props.skillData.modulesCount === 0) {
                optionsList.push(<li key="2" className="option-item list-group-item"
                                     onClick={this.showDeleteConfirmation}>{S.getLocaleText("common.delete")}</li>);
            }

            if (this.props.skillData.isPureSkillUnderWorkspace()) {
                optionsList.push(<li key="3" className="option-item list-group-item" onClick={this.moveSkill.bind(null, true)}>{S.getLocaleText("skillsView.listing.moveToSkillFamily")}</li>);
            }
            else {
                optionsList.push(<li key="3" className="option-item list-group-item" onClick={this.moveSkill}>{S.getLocaleText("common.move")}</li>);
            }
        }

        return (
            <ul className={`options-list list-group ${this.props.skillData.isPureSkillUnderWorkspace() ? 'skill-item' : ''}`}>
                {optionsList}
            </ul>
        )
    },

    moveSkill: function (toFetchSkillFamilies) {
        this.displayProgramPicker(toFetchSkillFamilies);
    },

    displayProgramPicker: function (toFetchSkillFamilies) {
        this.setState({
            showProgramPicker: true,
            toFetchSkillFamilies: toFetchSkillFamilies === true
        });
    },

    showDeleteConfirmation: function (e) {
        e.stopPropagation();
        this.collapseOptions(e);
        this.props.showDeleteConfirmation(this.props.skillData.skillId);

    },

    navigateToSkill: function () {
        // if(!this.props.skillData.isAccessible){
        //     return this.showPermissionDenied();
        // }
        this.props.setRefreshModule({
            refreshModule: true
        })
        Skilltron.app.AppHelper.fire("appflow:skillchosen", new Skilltron.model.Skill({
            skillId: this.props.skillData.skillId,
            name: this.props.skillData.name,
            imageUrl: this.props.skillData.imageUrl
        }));
        if(Heuristix.support.isMobilePhone() && Skilltron.model.User.isLearner(this.props.userContext)) {
            Skilltron.app.AppHelper.navigateToUrl("/skill/{0}/1/1".format(this.props.skillData.skillId), true);
        } else {
            /*if(this.props.skillData.modulesCount > 0) {
                Skilltron.app.AppHelper.navigateToUrl("/t/trainerskilldetailsview/{0}/modules".format(this.props.skillData.skillId), true);
            } else {
                Skilltron.app.AppHelper.navigateToUrl("/t/trainerskilldetailsview/{0}/users".format(this.props.skillData.skillId), true);
            }*/
            Skilltron.app.AppHelper.navigateToUrl("/t/trainerskilldetailsview/{0}/modules".format(this.props.skillData.skillId), true); // Retaining above logic for future use if needed
        }
    },

    editSkill: function (e) {
        e.stopPropagation();
        var programId = this.props.programId || this.props.skillData.programId;
        Skilltron.app.AppHelper.navigateToUrl("/programs/{0}/skill/edit/{1}"
            .format(programId, this.props.skillData.skillId));
    },

    checkAndDisplaySkillMigrationScreen: function () {
        if (this.state.showProgramPicker) {
            return (
                <div onClick={this.preventClick}>
                    <SkilltronUI.view.skills.SkillMigrationView
                        skillId={this.props.skillData.skillId}
                        user={this.props.user}
                        userContext={this.props.userContext}
                        onCancel={this.cancelMove}
                        onSuccess={this.removeCurrentSkill}
                        toFetchSkillFamilies={this.state.toFetchSkillFamilies}
                        skillData={this.props.skillData}/>
                </div>
            );
        }
        return "";
    },

    cancelMove: function () {
      this.setState({
          showProgramPicker: false
      })
    },

    removeCurrentSkill: function () {
      this.props.onSkillDeletion();
    },
});


const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshModule: (data) => dispatch(setRefreshModule(data))
})

SkilltronUI.view.skills.CorporateTrainerSkillItem = connect(null, mapDispatchToProps)(CorporateTrainerSkillItem);

