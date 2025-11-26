Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.CorpJourneyExploreMoreSkillsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        journeyId: React.PropTypes.number.isRequired,
        trackingKey: React.PropTypes.string,
        user: React.PropTypes.object,
        ctrCls: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            trackingKey: Skilltron.app.AppHelper.getGuid()
        };
    },

    getInitialState: function () {
        return {
            allSKills:[],
            skills:[],
            programCategoryGroups: [],
            sortBy:this.getDefaultSortFromPreference(),
            showSkillDetails: false,
            selectedSkill: {}
        };
    },

    componentDidMount: function () {
        Skilltron.app.AppHelper.bind('corporateflow:onNSFWContentReport', this.onNSFWContentReport, this);

        var me = this;
        Skilltron.app.StaticDataHelper.getSkillsForLearner({
            userName: me.props.user.userName,
            loggingEnabled: me.props.user.isLoggingEnabled(),
            logSender: "ExploreJourneySkills",
            dbPointer: me.props.user.dbPointer
        }).then(function (skills) {
            me.getSkillsForView(skills);
        });

    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind('corporateflow:onNSFWContentReport', this.onNSFWContentReport, this);
    },

    showData: function () {
        var me = this;
        var tabs = [];
        var sortedCatogories = this.state.programCategoryGroups.sort(function (a,b) {
           return a.key - b.key
        });
        tabs = sortedCatogories.map(function (item) {
            return {
                ctrCls: "",
                iconCls: "",
                name: item.values[0].programCategoryName,
                active: (this.state.currentTab === item.key),
                data: item.key
            }
        },this);

        // getting skills list based on the currentTab
        var journeySkillsUnderProgramCategory = '';
        this.state.programCategoryGroups.forEach(function(item){
            if(item.key === this.state.currentTab)
                journeySkillsUnderProgramCategory = item.values;
        },this);

        var exploreSkillsListHeader = 
            <div key={"explore-skills-list"} className="explore-skills-list-item-container">
                <div className="program-name"></div> 
                <div className="skills-score explore-skills-header-text">{S.getLocaleText("skillDetailedView.journey.exploreMore.skillScore")}</div>
                <div className="learning-hours explore-skills-header-text">{S.getLocaleText("skillDetailedView.journey.exploreMore.learningHour")}</div>
                <div className="skills-continue-btn"></div>
            </div>;

        var tabContent =  [];
        tabContent.push(exploreSkillsListHeader);
        journeySkillsUnderProgramCategory = journeySkillsUnderProgramCategory.sort(function (skill1, skill2) {
            var valueB = skill1.targetLearningHours * 60 * 60 - skill1.completedLearningHours * 60 * 60;
            var valueA = skill2.targetLearningHours * 60 * 60 - skill2.completedLearningHours * 60 * 60;
            if (me.state.sortBy.value) {
                switch(me.state.sortBy.value)
                {
                    case "remaining_asc" :
                        valueA = skill1.targetLearningHours * 60 * 60 - skill1.completedLearningHours * 60 * 60;
                        valueB = skill2.targetLearningHours * 60 * 60 - skill2.completedLearningHours * 60 * 60;
                        break;
                    case "skill_name_asc" :
                        valueA = skill1.name.toLowerCase()
                        valueB = skill2.name.toLowerCase()
                        break;
                    case "skill_name_desc" :
                        valueA = skill2.name.toLowerCase()
                        valueB = skill1.name.toLowerCase()
                        break;
                    case "skill_score_asc" :
                        valueA = skill1.currentSkillScore
                        valueB = skill2.currentSkillScore
                        break;
                    case "skill_score_desc" :
                        valueA = skill2.currentSkillScore
                        valueB = skill1.currentSkillScore
                        break;

                }
            }
            if(me.state.sortBy.value === "skill_name_asc" || me.state.sortBy.value === "skill_name_desc") {
                return valueA.localeCompare(valueB);
            } else {
                return valueA - valueB;
            }
        });
        tabContent.push(journeySkillsUnderProgramCategory.map(function (journeySkill){
/*
                        var completedLearningHours = Date.formatToHumanizedText(journeySkill.completedLearningHours * 3600);
                        var targetLearningHours = Date.formatToHumanizedText(journeySkill.targetLearningHours * 3600);*/

            var learnerHoursCompletedSecs = journeySkill.completedLearningHours*60*60 - (journeySkill.completedLearningHours*60*60 % 60),
                targetLearningHoursSecs = journeySkill.targetLearningHours*60*60 - (journeySkill.targetLearningHours*60*60 % 60);

                        var presentSkillScoreTag =  <div className="present-skill-score-tag">
                                                        <span>
                                                            {"{0} ".format(Math.round(journeySkill.currentSkillScore))}
                                                        </span>
                                                        {S.getLocaleText("skillDetailedView.journey.exploreMore.now")}
                                                    </div>;
                        var beginningSkillScoreTag =    <div className="beginning-skill-score-tag">
                                                            <span>
                                                                {"{0} ".format(Math.round(journeySkill.initialSkillScore))}
                                                            </span>
                                                             {S.getLocaleText("skillDetailedView.journey.exploreMore.start")}
                                                        </div>;

                        return(
                            <div key={"explore-skills-{0}".format(journeySkill.skillId)} className="explore-skills-list-item-container" >
                                <div className="program-name">
                                    {journeySkill.name}
                                </div> 
                                <div className="skills-score" >
                                    <div className="skills-score-tooltip">
                                        <div className="beginning-skills">{S.getLocaleText("skillDetailedView.journey.exploreMore.start")} - {Math.round(journeySkill.initialSkillScore)}</div>
                                        <div className="present-skills">{S.getLocaleText("skillDetailedView.journey.exploreMore.now")} - {Math.round(journeySkill.currentSkillScore)}</div>
                                    </div>
                                    <SkilltronUI.util.ScoreMeter key={new Date().valueOf()}
                                                    value={journeySkill.currentSkillScore}
                                                    max={100}
                                                    ctrCls=""
                                                    showValueText={false}
                                                    showStartAndEnd={true}
                                                    startText={ beginningSkillScoreTag }
                                                    endText={ presentSkillScoreTag }
                                                    isProgressView = {true}/>
                                </div>
                                <div className="learning-hours">
                                    <div className="learning-hours-tooltip">
                                        <div className="present-learning-hours">{S.getLocaleText("skillDetailedView.journey.exploreMore.completed")} -  {learnerHoursCompletedSecs > 0 ? Skilltron.app.DateHelper.getFormatedToHrsMinsString(learnerHoursCompletedSecs) : "0"}</div>
                                        <div className="target-learning-hours">{S.getLocaleText("skillDetailedView.journey.exploreMore.target")} - {targetLearningHoursSecs > 0 ? Skilltron.app.DateHelper.getFormatedToHrsMinsString(targetLearningHoursSecs) : "0"}</div>
                                    </div>
                                    <SkilltronUI.util.ScoreMeter key={new Date().valueOf()}
                                                    value={journeySkill.completedLearningHours}
                                                    max={journeySkill.targetLearningHours}
                                                    ctrCls=""
                                                    showValueText={false}
                                                    showStartAndEnd={true}
                                                    startText={''}
                                                    endText={Skilltron.app.DateHelper.getFormatedToHrsMinsString(targetLearningHoursSecs - learnerHoursCompletedSecs)}
                                                    isPointerIcon={true}
                                                    isProgressView = {true}/>
                                </div>
                                <AppButton 
                                        buttonLabel="skillDetailedView.journey.continueLearning" 
                                        buttonCls={"secondary-button"}
                                            clickHandler={me.setSelectedSkillAndGetSkillDetails.bind(null,journeySkill)}
                                />
                            </div>
                        );
                    }));
            
        return  <div className={"explore-more-ctr {0}".format(this.props.ctrCls)}>

                    <div className={"full-screen-header bread-crumb"}>
                        <SkilltronUI.util.BackNavigationControl ctrCls={"init-poisitioned-backbtn"}/>
                        <div className="source current">
                            {S.getLocaleText("skillDetailedView.journey.exploreMore.exploreMoreSkills")}
                        </div>
                    </div>
                    
                    <div className={"tab-ctr"}>
                        <TabbedComponent tabs={tabs} onTabSelection={this.onTabSelection}
                                         ctrCls="top-tabbar new-tabs-container analytics-tabs"/>
                        {this.renderSortByDropdown()}
                        
                        <Scrollbars>
                            <div className={"explore-skills-listing-container"}>
                                {tabContent}
                            </div>
                        </Scrollbars>
                        
                    </div>
                    {this.renderSkillDetails()}
                </div>
    },

    onTabSelection: function (tabIndex, viewState) {
        this.setState({
            currentTab: viewState,
            sortBy: this.getDefaultSortFromPreference()
        });
    },

    showEmptyData: function () {
        return <div className={"explore-more-ctr {0}".format(this.props.ctrCls)}>
                    <div className={"full-screen-header bread-crumb"}>
                        <SkilltronUI.util.BackNavigationControl ctrCls={"init-poisitioned-backbtn"}/>
                        <div className="source current">
                            {S.getLocaleText("skillDetailedView.journey.exploreMore.exploreMoreSkills")}
                        </div>
                    </div>
                    <SkilltronUI.util.EmptyDataView ctrCls="quiz-score-report col-xs-12"
                                                        displayMsg={S.getLocaleText("skillDetailedView.journey.exploreMore.noData")}/>
                </div>
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("skillDetailedView.journey.exploreMore.fetchingSkills"),
            containerCls = " fetching-message {0}".format(this.props.ctrCls);
        return <div className={"explore-more-ctr {0}".format(this.props.ctrCls)}>
            <div className={"full-screen-header bread-crumb"}>
                <SkilltronUI.util.BackNavigationControl ctrCls={"init-poisitioned-backbtn"}/>
                <div className="source current">
                    {S.getLocaleText("skillDetailedView.journey.exploreMore.exploreMoreSkills")}
                </div>
            </div>
            {this.getCenteredMessageDisplay(containerCls, message, true)}
        </div>
    },

    getSkillsForView: function (skills) {
        var me = this;
        var getSkillsForView = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/{0}/allSkills?trackingKey={1}".format(this.props.journeyId,this.props.trackingKey)),
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            callback: function (responseText) {
                var allSkills = JSON.parse(responseText);

                if (allSkills.length > 0) {
                    var allSkillWIthDetails = allSkills.map(function (skill) {
                        var currentSkillDetails =  skills.find(function (item) {
                            return item.skillId === skill.skillId
                        })
                        if(currentSkillDetails) {
                            var skillDetails = Object.assign(JSON.parse(JSON.stringify(skill)),currentSkillDetails);
                            skillDetails.currentSkillScore = skill.currentSkillScore
                            return skillDetails
                        }
                        return skill;
                    });

                    var programCategoryGroups = allSkillWIthDetails.groupBy(function(skill) {
                        return skill.programCategoryId;
                    });

                    programCategoryGroups.sort(function(g1, g2) {
                        var programCategoryId1 = JSON.parse(g1.key), programCategoryId2 = JSON.parse(g2.key);
                        return programCategoryId1 - programCategoryId2;
                    });
                    me.setState({
                        skills:skills,
                        allSKills: allSkillWIthDetails,
                        programCategoryGroups: programCategoryGroups,
                        currentTab:programCategoryGroups[0].key,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    });
                } else {
                    me.setState({
                        allSKills: [],
                        skills:skills,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    });
                }

            }
        });

        getSkillsForView.submitRequest();
    },

    onNSFWContentReport: function () {
        this.setState({
            showSkillDetails: false,
        }, function() {
            this.getSkillDetails();
        });
    },

    setSelectedSkillAndGetSkillDetails: function (skill) {
        this.setState({
            selectedSkill: skill
        }, function() {
            this.getSkillDetails();
        });
    },

    getSkillDetails: function () {
        var me = this;
        var skill = this.state.selectedSkill;
        skillDetails = JSON.parse(JSON.stringify(skill));
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingSKill")});
        var promisesList = [];

        promisesList.push(new Promise(function(resolve, reject){
            var apiUrl = Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/{0}/nextLearning?skillId={1}&trackingKey={2}".format(me.props.journeyId,skill.skillId,me.props.trackingKey));
            var getSkillDetails = new Heuristix.AjaxCaller({
                serviceUrl: apiUrl,
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
                excludeCredentials: true,
                callback: function (responseText) {
                    resolve(JSON.parse(responseText));
                }
            });
            getSkillDetails.submitRequest();
        }));

        promisesList.push(new Promise(function(resolve, reject){
            var apiUrl = Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/{0}/skillProgress?skillId={1}".format(me.props.journeyId,skill.skillId));
            var getSkillCompletionDetails = new Heuristix.AjaxCaller({
                serviceUrl: apiUrl,
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
                excludeCredentials: true,
                callback: function (responseText) {
                    resolve(JSON.parse(responseText));
                }
            });
            getSkillCompletionDetails.submitRequest();
        }));

        Promise.all(promisesList).then(this.updateSkillDetails.bind(this,skillDetails));
    },

    updateSkillDetails: function (skillDetails,results) {
        var skillDetail = results[0];
        var skillCOmpletionDetails = results[1];
        skillCOmpletionDetails.completionPercentage = skillCOmpletionDetails.completionPercentage < 1 ? skillCOmpletionDetails.completionPercentage.toFixed(1) : Math.round(skillCOmpletionDetails.completionPercentage);
        Object.assign(skillDetails, skillDetails, skillCOmpletionDetails);
        this.manipulateModuleData(skillDetails,skillDetail);
    },

    manipulateModuleData: function (skillDetails,skillDetail) {
        var me = this;
        var artifacts = skillDetail.artifacts;
        var modules = skillDetail.modules;
        var mandatoryItemOrder = skillDetail.mandatoryLearning;
        var recommendedItemOrder = skillDetail.recommendations;
        var mandatoryLearning =[];
        var recommendedLearning = [];
        mandatoryItemOrder.forEach(function (item) {
            var currModule = null;
            var moduleToPush = null;
            if(item.learningItemType === Skilltron.model.Journey.LearningItemType.MODULE) {
                currModule  =  modules.find(function (data) {
                    return data.moduleId === parseInt(item.id);
                });
                if(currModule) {
                    moduleToPush = new Skilltron.model.skill.LearnerSkillModule(currModule);
                }
            } else if(item.learningItemType === Skilltron.model.Journey.LearningItemType.ARTIFACTS) {
                currModule  =  artifacts.find(function (data) {
                    return data.id == item.id;
                });
                if(currModule) {
                    moduleToPush = Skilltron.model.ArtifactModule.getArtifactModuleData(currModule);
                }
            }
            if(moduleToPush) {
                mandatoryLearning.push(moduleToPush);
            }
        })

        recommendedItemOrder.forEach(function (item) {
            var currModule = null;
            var moduleToPush = null;
            if(item.learningItemType === Skilltron.model.Journey.LearningItemType.MODULE) {
                currModule  =  modules.find(function (data) {
                    return data.moduleId === parseInt(item.id);
                });
                if(currModule) {
                    moduleToPush = new Skilltron.model.skill.LearnerSkillModule(currModule);
                }
            } else if(item.learningItemType === Skilltron.model.Journey.LearningItemType.ARTIFACTS) {
                currModule  =  artifacts.find(function (data) {
                    return data.id == item.id;
                });
                if(currModule) {
                    moduleToPush = Skilltron.model.ArtifactModule.getArtifactModuleData(currModule);
                }
            }
            if(moduleToPush) {
                recommendedLearning.push(moduleToPush);
            }
        })
        skillDetails.mandatoryLearning = mandatoryLearning;
        skillDetails.recommendedLearning = recommendedLearning;
        Skilltron.app.AppHelper.hideLoadingMask();
        me.setState({
            skillDetails:skillDetails,
            showSkillDetails: true
        })
    },

    renderSkillDetails: function () {
        if(this.state.showSkillDetails) {
            return <SkilltronUI.view.corporate.developmentjourney.CorpDevelopmentJourneySkillDetailedView user={this.props.user}
                                                                                                          trackingKey={this.props.trackingKey}
                                                                                                          journeyId={this.props.journeyId}
                                                                                                          onHideSkillDetailedView={this.hideSkillDetailedView}
                                                                                                          skillDetails={this.state.skillDetails}/>
        }
    },

    hideSkillDetailedView: function () {
        this.setState({
            showSkillDetails: false
        })
    },

    getDefaultSortFromPreference:function(){
        return {
            value: "remaining_desc",
            label: S.getLocaleText("skillDetailedView.journey.exploreMore.learninhHoursDesc")
        };
    },

    renderSortByDropdown: function () {
        return (
            <SelectControl className={"sort-by-filter trainer-dropdown"} placeholder={S.getLocaleText("trainerView.sortOptions.sortByLabel")}
                           value={this.state.sortBy}
                           options={this.getSortByOptions()}
                           onChange={this.selectSortBy} clearable={false} searchable={false} aria-expanded={false}/>
        )
    },

    getSortByOptions: function () {

        var dropDownOptions = [];

        var learningHourOption = this.state.sortBy.value === "remaining_asc" ?
            {label: S.getLocaleText("skillDetailedView.journey.exploreMore.learninhHoursDesc"), value: "remaining_desc" } : {label: S.getLocaleText("skillDetailedView.journey.exploreMore.learningHoursAsc"), value: "remaining_asc" }
        dropDownOptions.push(learningHourOption);
        var nameOption = this.state.sortBy.value === "skill_name_asc" ?
            {label: S.getLocaleText("skillDetailedView.journey.exploreMore.skillNameDesc"), value: "skill_name_desc" } :
            {label: S.getLocaleText("skillDetailedView.journey.exploreMore.skillNameAsc"), value: "skill_name_asc"};
        dropDownOptions.push(nameOption);

        var skillScore = this.state.sortBy.value === "skill_score_asc" ? { label:S.getLocaleText("skillDetailedView.journey.exploreMore.skillScoreDesc"),value: "skill_score_desc"}
            : {label:S.getLocaleText("skillDetailedView.journey.exploreMore.skillScoreAsc"),value: "skill_score_asc"}
        dropDownOptions.push(skillScore);

        return dropDownOptions;
    },

    selectSortBy: function (option) {
        this.setState({
            sortBy: option
        });
    },


});
