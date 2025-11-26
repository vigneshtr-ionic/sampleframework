// TODO: This class can be removed

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.skills");

SkilltronUI.view.corporate.skills.MySkillsListingView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        updateWidgetTitle: React.PropTypes.func,
        updateWidgetCount: React.PropTypes.func,
        onRendered: React.PropTypes.func,
        isFullScreen:React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            updateWidgetCount: Utils.emptyFn,
            isFullScreen:false
        }
    },

    getInitialState: function () {
        var mockSkills = [];
        for (var i = 0; i < 4; i++) {
            mockSkills.push(new Skilltron.model.Skill({
                skillId:i
            }));
        }
        return {
            skills: mockSkills,
            programCategories: [],
            updateWidgetTitle: Utils.emptyFn,
            onRendered: Utils.emptyFn,
            showDescription: false,
            showCompetencyMapper: false,
            SkillDataForProficiencySelection: {
              name: "",
              competencyLevels: []
            },
            updatedProficiencyForSelectedSkill: 0,
            competencyUpdated: false,
            updatingCompetency: false,
            descriptionData: {
              skillName : '',
              programName : '',
              skillDescription: '',
              programDescription: ''
            }
        };
    },

    componentDidMount: function () {
        var me = this;
        var onFetchSkills = function (skillsData) {
            var subjects = skillsData || [];
            me.props.updateWidgetCount(subjects.length);  
            subjects = subjects.sort(function (subject1, subject2) {
                var toReturn = (subject1.programName !== subject2.programName) ? (subject1.programName > subject2.programName ? 1 : -1) : 0;
                if (toReturn !== 0) {
                    return toReturn;
                }
                else {
                    return subject1.name > subject2.name;
                }
            });
            me.setState({
                loadingState: subjects.length === 0 ?
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                skills: subjects
            });
            var onRender={
              showViewAll:false, //View All button rendered within the container.
              fullscreenAdditionalItems:[me.renderAddSkillsButton(true)]
          };
          me.props.onRendered(onRender);
        };
        
        var getAllCategoryIds = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/program/getAvailableProgramCategories"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            userName: this.props.user.userName,
            callback: function (data) {
                var allCategoryIds = JSON.parse(data);
                if (allCategoryIds.length > 0) {
                    var newCategoryList = Object.assign([], allCategoryIds);
                    me.setState({
                        programCategories: newCategoryList
                    });
                }
                /*Calling the getSkillsOperation AJAX here!*/
                Skilltron.app.StaticDataHelper.getSkillsForLearner({
                    userName: me.props.user.userName,
                    loggingEnabled: me.props.user.isLoggingEnabled(),
                    logSender: "MySkillsListing",
                    dbPointer: me.props.user.dbPointer
                }, true).then(onFetchSkills);
            }
        });
        getAllCategoryIds.submitRequest();       
    },

    showFetchingMessage: function () {
        return this.showUIWithItsState(SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING);
    },

    showEmptyData: function () {
        return this.showUIWithItsState(SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY);
    },

    showData: function () {
        return this.showUIWithItsState(SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE);
    },

    navigateToMySkillsView: function () {
        Skilltron.app.AppHelper.navigateToUrl("/l/myskillslandingpage/1");
    },

    displayDescription: function(skillData){
      this.setState({
        showDescription: true,
        descriptionData: {
          skillName: skillData.name,
          programName: skillData.programName,
          skillDescription: skillData.description ? skillData.description : '' ,
          programDescription: skillData.programDescription ? skillData.programDescription : ''
        }
      });
    },

    hideDescription: function(){
      this.setState({
        showDescription: false,
        descriptionData: {
          skillName: '',
          programName: '',
          skillDescription: '',
          programDescription: ''
        }
      });
    },

    displayCompetencyMapper: function(skill){
      this.setState({
        showCompetencyMapper: true,
        SkillDataForProficiencySelection: skill,
        updatedProficiencyForSelectedSkill: skill.competencyLevel
      },function(){
          this.refs.competencyMapperRef.scrollIntoView({behaviour:"smooth"});
      });
    },

    hideCompetencyMapper: function(){
      this.setState({
        showCompetencyMapper: false,
        competencyUpdated: false,
        updatingCompetency: false,
        SkillDataForProficiencySelection: {
          name: "",
          competencyLevels: []
        }
      });
    },

    showUIWithItsState: function (loadingState) {
        var skillsGroupedByProgramCategory = [], toRender = [], me = this, isLoaded = false,canRenderViewAll=false;

        if(loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY){
          isLoaded=true;
          toRender=<SkilltronUI.util.EmptyDataView iconCls="icon-skill-loading"
                      displayMsg={S.getLocaleText("skillsView.listing.noSkillsAssigned")}/>;
        }

        else if (loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE) {
            isLoaded = true;
            canRenderViewAll=true;
        }

        if(this.state.skills.length>0){
          skillsGroupedByProgramCategory = this.state.skills.groupBy(function (skill) {
            return skill.programCategoryId;
          })

          skillsGroupedByProgramCategory.forEach(function (skillGroup, index) {
            var currentProgramCategoryId = parseInt(skillGroup.key);
            var programCategory = me.state.programCategories.find(function (category) {
                return category.categoryId === currentProgramCategoryId
            });
            var refValue = "listingIndex{0}".format(index);

            if (programCategory && skillGroup.values.length > 0) {
                toRender.push(
                    <div className={"heading"} key={programCategory.categoryName.toString() + index.toString()}>
                        {"{0} {1} ({2})".format(programCategory.categoryName, S.getLocaleText("common.skills") , skillGroup.values.length)}
                    </div>
                );
            }

            if(this.props.isFullScreen){
                var skillCardSize={
                    height:275,
                    width:290,
                    margin:5
                }; //Refer .skill-list-item in _CorporateLandingPageView.scss
                toRender.push(
                    <SkilltronUI.util.ShowMoreWidget key={currentProgramCategoryId} tag="div" className="programs-content flex-row-with-wrap" itemSize={skillCardSize} rowsToShow={3}>
                                {this.renderSkillsList(skillGroup.values,isLoaded)}
                        </SkilltronUI.util.ShowMoreWidget>
                        );
                
            }else{
                toRender.push(
                    <SkilltronUI.view.corporate.skills.ScrollableSkillListing 
                    skills={skillGroup.values} 
                    displayCompetencyMapper={this.displayCompetencyMapper}
                    displayDescription={this.displayDescription}
                    isLoaded={isLoaded}
                    refValue={refValue}
                    categoryId={index}
                    key={index}
                    />
                );
            }
            
           

          },this);
        }        
        var viewAllBtn=!this.props.isFullScreen && canRenderViewAll ? this.renderViewAllButton("skillsView") :"";
        var addSkillsBtn = !this.props.isFullScreen && this.props.user.toDisplayExploreTab()
                            ? this.renderAddSkillsButton(isLoaded) : "";
        
         var buttonsContainer=(
             <div className="skills-btn-container widget-btn-container">
                 {addSkillsBtn}
                 {viewAllBtn}
             </div>
         )
         var overlay = this.state.showDescription
                            ? (<div className="overlay" onClick={this.hideDescription}></div>)
                            : null;
                            overlay="";
        return (
            <div className="My-Skills-Listing-View-ctr">
              {this.renderDescriptionCtr()}
              <div className={"skill-listing-ctr {0}".format(this.state.showDescription ? 'display-description': '')}>
                {overlay}
                {buttonsContainer}
                {this.props.isFullScreen ? toRender :<Scrollbars className="my-skills-listing-scrollbar" autoHide>
                    <div className={"col-xs-12 my-skills-listing"}>
                        {toRender}
                    </div>
                </Scrollbars>}
                {this.getCompetencyMapper()}
              </div>
            </div>
        );
    },

    renderAddSkillsButton:function(isLoaded){
      return (
      <AppButton
          clickHandler={this.navigateToMySkillsView}
          buttonLabel={"Add {0}".format(S.getLocaleText("common.skills"))}
          buttonCls={"add-skill-btn {0}".format(isLoaded ? "" : "hide")}
      />
      );
      
    },

    renderViewAllButton:function(widgetKey){
        return (<AppButton  clickHandler={this.navigateToFullScreenView.bind(null,widgetKey)}
                            buttonLabel={"View All"}
                            buttonCls={"view-all-btn"}
                            buttonIconCls="icon-right-arrow"
                            />);
    },

    navigateToFullScreenView:function(widgetKey){
        Skilltron.app.AppHelper.navigateToUrl("/l/landingPage/fullscreen/{0}".format(widgetKey));
    },

    renderSkillsList:function(skillsList,isLoaded){
        return skillsList.map(function(skill, index){
            return (<SkilltronUI.view.corporate.skills.MySkillItem skill={skill}
                onCompetencyMapping={this.displayCompetencyMapper.bind(null,skill)}
                onDescriptionDisplay={this.displayDescription.bind(null,skill)}
                key={skill.skillId}
                skillIndex={index}
                onLoad={isLoaded}/>);
        },this);
    
    },

    updateProficiencyValue: function(updatedProficiency){
      this.setState({
        updatedProficiencyForSelectedSkill : updatedProficiency
      });
    },

    getCompetencyMapper: function(){
      var modalHeading = "Select Proficiency Level for {0}".format(this.state.SkillDataForProficiencySelection.name) ;
      var competencies = [];

      if(this.state.SkillDataForProficiencySelection.competencyLevels.length !== 0){
        var competencies = this.state.SkillDataForProficiencySelection.competencyLevels.map(function(competency){
          return (
            <div onClick={this.updateProficiencyValue.bind(null , competency.level)} className={"competency-element {0} {1}".format((this.state.updatedProficiencyForSelectedSkill === competency.level ? 'selected' : '') , (this.state.SkillDataForProficiencySelection.competencyLevel === competency.level ? 'active' : '') )}>
              <div className="competency-name">{competency.levelName} <AppIcon iconCls={"icon-correct"} /> </div>
              {competency.levelDescription ? <div className="competency-description">{competency.levelDescription}</div> : null}
            </div>
          )
      }, this);}
      return (
        <div ref="competencyMapperRef" className={"competency-mapper-overlay {0}".format(this.state.showCompetencyMapper ? 'visible' : "")}>
          <div className={"competency-mapper-modal-ctr {0}".format(this.state.showCompetencyMapper ? 'visible' : "")}>
          <div className="head-row">
            <div className={"heading"} title={modalHeading}>
                {modalHeading}
            </div>
            <AppButton
                buttonIconCls={"icon-close-delete"}
                clickHandler={this.hideCompetencyMapper}
                buttonLabel=""
                buttonCls="btn-close"
            />
          </div>

          <div className="competency-list">
            {competencies}
          </div>

          <div className={"updating-view {0}".format(this.state.updatingCompetency || this.state.competencyUpdated ? 'updating' : '')}>
                {!this.state.competencyUpdated ? <div className="loading-spinner"></div> : <AppIcon iconCls={"icon-correct-filled"} />}
                <div className="status-message">{this.state.competencyUpdated ? "Proficiency Updated." : "Updating Proficiency"}</div>
          </div>

          <AppButton
              clickHandler={this.setCompetency}
              buttonLabel={"Update"}
              disabled={this.state.SkillDataForProficiencySelection.competencyLevel === this.state.updatedProficiencyForSelectedSkill}
              buttonCls={"update-competency-btn"}
          />

          </div>
        </div>
      )
    },

    setCompetency: function(){
      this.setState({
        updatingCompetency: true
      });
      var me = this;
      var updateCompetency = new Heuristix.AjaxCaller({
          serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/setSkillCompetencyLevelForUser/{0}/{1}/{2}".format(this.state.SkillDataForProficiencySelection.skillId, this.state.updatedProficiencyForSelectedSkill, this.props.user.userId)),
          callType: Heuristix.AjaxCaller.MethodTypes.GET,
          callback: function (data) {
              if (data) {
                  me.setState({
                      updatingCompetency: false,
                      competencyUpdated: true
                  }, function () {
                      setTimeout(me.hideCompetencyMapper, 1000);
                  });

                  var skills = me.state.skills;
                  skills.forEach(function(skill){
                    if(skill.skillId === me.state.SkillDataForProficiencySelection.skillId){
                      skill.competencyLevel = me.state.updatedProficiencyForSelectedSkill;
                    }
                  });

                  me.setState({
                    skills : skills
                  });

              }
          }
      });
      me.setState({
          updatingCompetency: true
      })
      updateCompetency.submitRequest();
    },

    renderDescriptionCtr: function(){
      var skillDescription = this.state.descriptionData.skillDescription.length !== 0
                    ? [(<div className="heading">
                          {"About {0}".format(this.state.descriptionData.skillName)}
                      </div>),
                      (<div className="desc-text" dangerouslySetInnerHTML={{ __html: this.state.descriptionData.skillDescription.sanitizeForXSS() }} />)]
                      : null ;

      var programDescription = this.state.descriptionData.programDescription.length !== 0
                    ? [(<div className="heading">
                          {"About {0}".format(this.state.descriptionData.programName)}
                      </div>),
                      (<div className="desc-text" dangerouslySetInnerHTML={{ __html: this.state.descriptionData.programDescription.sanitizeForXSS() }} />)]
                      : null ;

      return (
        <div ref="descriptionRef" className={"description-ctr {0}".format(this.state.showDescription ? 'display-description': '')}>
        <Scrollbars autoHide>
        <div className="back-btn-ctr">
            <AppIcon iconCls="icon-right-chevron"
                     ctrCls={"icon-right-chevron"}/>
            <div className="show-loading-placeholder"
                 onClick={this.hideDescription}>{"Dismiss"}</div>
        </div>
          {skillDescription}
          {programDescription}
        </Scrollbars>
        </div>
      )
    }
});
