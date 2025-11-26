import ContentTypes from "../../../model/enum/ContentTypes";
import { LearningItemTypes } from "../../../model/enum/LearningItemTypes";
import {SearchVersions} from "../../../model/enum/SearchVersions";
import { TrainerSearchTabsV2 } from "../../../model/enum/TrainerSearchTabsV2";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.developmentjourney");

SkilltronUI.view.corporate.developmentjourney.AdaptiveJourneyPlanView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object,
        journeyData: React.PropTypes.object.isRequired
    },

    getInitialState: function () {
        return {
            skillsPlan:[],
            currentItem: null,
            currItemType: null,
            selectAllSkills: false,
            showReviewData: false,
            moduleSearchText: "",
            artifactSearchText: "",
            currentTargetPosition: {},
            showSkillScorePopUp: false,
            currentSkillScore:null,
            currentReviewSkill: 0,
            reviewSearchText: "",
            showContentSelector: false,
            searchViewState: 1,
            isSavingInProgress: false,
            showBothModuleArtifactInNewSearch:false
        }
    },

    componentDidMount: function () {
        this.getJourneySkillPlans();
        Skilltron.app.AppHelper.bind("eduflow:addToJourneyHandler", this.updateMandatoryItems);
        window.addEventListener('on-search', this.triggerNewSearch);
        window.addEventListener('journeyContentHandler', this.newSearchJourneyHandler.bind(this));
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("eduflow:addToJourneyHandler", this.updateMandatoryItems);
        window.removeEventListener("journeyContentHandler",this.newSearchJourneyHandler)
        window.removeEventListener("on-search",this.triggerNewSearch)

    },

    newSearchJourneyHandler: function(e){
        const detail={
            moduleId : e.detail.type == ContentTypes.MODULE ? JSON.parse(e.detail.id) : e.detail.id,
            name : e.detail.title,
            description : e.detail.description,
            moduleImageUrl : e.detail.imageUrl,
            type : e.detail.type,
            estimatedDurationInSecs:e.detail.duration
        }
        var data;
        if(e.detail.type == ContentTypes.MODULE){
            data = new Skilltron.model.skill.LearnerSkillModule(detail)
        }else if(e.detail.type == ContentTypes.ARTIFACT){
            data = new Skilltron.model.ArtifactModule(detail)
        }
        this.updateMandatoryItems(null,data)
    },

    showEmptyData: function () {
        return   <SkilltronUI.util.EmptyDataView ctrCls={"empty-journey-analytics " + this.props.ctrCls}
                                                 displayMsg={S.getLocaleText("skillDetailedView.journey.plan.emptyMsg")}/>;
    },

    showFetchingMessage: function () {
        var loadingMsg = S.getLocaleText("skillDetailedView.journey.plan.fetchingMsg")
        return this.getCenteredMessageDisplay("development-journey-container text-center",
            loadingMsg, true);
    },

    isArtefactsAvailable: function () {
        return this.props?.user?.isArtifactSearchV2Enabled() && this.props?.user?.isArtifactSearchEnabled()
    },

    showData: function () {
        var dropDownOptions = [{
            value: true,
            label: S.getLocaleText("common.yesButton")
        },{
            value: false,
            label: S.getLocaleText("common.noButton")
        }];
        var skillSplan = this.state.skillsPlan;

        if(this.state.searchText) {
            skillSplan = skillSplan.filter(function (item) {
                return item.skillName.toLowerCase().includes(this.state.searchText.toLowerCase())
            },this)
        }

        var invalidSkills = skillSplan.filter(function (item) {
            return !(item.avgLearningHours > 0 && item.avgSkillScore > 0)
        });

        skillSplan =  skillSplan.filter(function (item) {
            return (item.avgLearningHours > 0 && item.avgSkillScore > 0)
        });

        skillSplan = skillSplan.concat(invalidSkills);

        var isSelectedCount = 0;
        var rowItems = [];
        skillSplan.forEach(function (item,index) {
            var roundedSkillScore = Math.round(item.avgSkillScore);
            var skillScoreCls = roundedSkillScore > 70 ? "text-green" : roundedSkillScore > 35 ? "text-orange" : "text-red"
            rowItems.push(<div className={"row-item"} key={item.skillId}>
                <div className={"data-item tiny-item"}>
                    <SkilltronUI.util.Checkbox         checked={item.isSelected}
                                                       disabled={!(item.avgLearningHours > 0 && item.avgSkillScore > 0) || this.state.isSavingInProgress}
                                                       cls={"select-all-checkbox"}
                                                       onCheckboxChange={this.toggleSelectItem.bind(null,item)}/>
                </div>
                <div className={"data-item large-item skill-name-cls {0}".format(item.isSelected ? "" : "disabled")} title={item.skillName}>
                    {item.skillName}
                </div>
                <div className={"data-item med-item skill-score-chart-cls {0} {1}".format(item.isSelected ? "" : "disabled", skillScoreCls)} onMouseEnter={this.setCurrentDivPosition}>
                    {roundedSkillScore}
                    {!!item.skillUserScores.length  &&
                    <SkilltronUI.view.corporate.developmentjourney.AdaptiveJourneySkillScoreView skillUserScores={item.skillUserScores} showFullScreenButton={true} onFullScreenToggle={this.showHideSkilScoreGraph} positionStyle={this.state.currentTargetPosition}/>
                    }
                </div>
                <div className={"data-item med-item {0}".format(item.isSelected ? "" : "disabled")} title={S.getLocaleText("skillDetailedView.journey.plan.hours").format(item.avgLearningHours)}>
                    {S.getLocaleText("skillDetailedView.journey.plan.hours").format(item.avgLearningHours)}
                </div>
                <div className={"data-item  med-item {0}".format(item.isSelected ? "" : "disabled")}>
                    <SelectControl className="type-selector"
                                   clearable={false}
                                   searchable={false}
                                   disabled={!item.isSelected || this.state.isSavingInProgress}
                                   onChange={this.setModulesAllowed.bind(null,item)}
                                   value={item.isModulesAllowed}
                                   options={dropDownOptions}/>
                </div>
                <div className={"data-item med-item {0}".format(item.isSelected ? "" : "disabled")}>
                    <SelectControl className="type-selector"
                                   clearable={false}
                                   disabled={!item.isSelected || this.state.isSavingInProgress}
                                   searchable={false}
                                   onChange={this.setArtefactsAllowed.bind(null,item)}
                                   value={item.isArtefactsAllowed}
                                   options={dropDownOptions}/>
                </div>
                <div className={"data-item large-item {0}".format(item.isSelected ? "" : "disabled")}>
                    {item.mandatoryModules.length === 0 ?
                        <AppButton buttonLabel={S.getLocaleText("skillDetailedView.journey.plan.selectLbl")}
                                   disabled={!item.isModulesAllowed || !item.isSelected || this.state.isSavingInProgress}
                                   clickHandler={this.showContentSelectPopup.bind(null,item,1)} 
                                   buttonCls="cta-button"/> :
                        <div className="mandatory-module" title={this.getNameOfModules(item.mandatoryModules)} onClick={this.showContentSelectPopup.bind(null,item,1)}>
                            {this.getNameOfModules(item.mandatoryModules)}
                        </div>}
                </div>
                <div className={"data-item large-item {0}".format(item.isSelected ? "" : "disabled")}>
                        {item.mandatoryArtifacts.length === 0 ?
                            <AppButton buttonLabel={S.getLocaleText("skillDetailedView.journey.plan.selectLbl")}
                                    disabled={!item.isArtefactsAllowed || !item.isSelected || this.state.isSavingInProgress || !this.isArtefactsAvailable()}
                                    clickHandler={this.showContentSelectPopup.bind(null,item,2)} 
                                    buttonCls={"cta-button  {0}".format(!this.isArtefactsAvailable() ? "disable-mandatory-artifacts" : "")}
                                    tooltipText={!this.isArtefactsAvailable() ? S.getLocaleText("skillDetailedView.journey.plan.artifactNotAccessible") : ""}
                                    /> :
                        <div className={"mandatory-artifacts {0}".format(!this.isArtefactsAvailable() ? "disable-mandatory-artifacts" : "")} title={!this.isArtefactsAvailable() ? S.getLocaleText("skillDetailedView.journey.plan.artifactNotAccessible") : this.getNameOfModules(item.mandatoryArtifacts)} onClick={this.isArtefactsAvailable() ? () => this.showContentSelectPopup(item, 2) : undefined}>
                            {this.getNameOfModules(item.mandatoryArtifacts)}
                                            </div>}
                    </div>
                <div className="tiny-item">
                    <AppButton
                        disabled={!item.isSelected || !item.isModulesAllowed || !item.isArtefactsAllowed || this.state.isSavingInProgress}
                        buttonIconCls="icon-more"
                        clickHandler={this.showContentSelectPopup.bind(null,item,3)}/> 
                </div>
            </div>)
            isSelectedCount = item.isSelected ? isSelectedCount + 1 : isSelectedCount;

        },this);

        return  <div className={"journey-skill-plan"}>
            <div className={"header-ctr"}>{S.getLocaleText("skillDetailedView.journey.plan.selectSkills")}
                <div className={"search-ctr"}>
                    <input type="text"
                           className={"search-input"}
                           placeholder={S.getLocaleText("skillDetailedView.journey.plan.searchSkills")}
                           onChange={this.setSearchText}
                           value={this.state.searchText}/>
                    <AppIcon iconCls={"icon-search"} ctrcls={"search-icon"} />
                </div>
                <div className={"skills-selected"}>
                    {this.state.skillsPlan.length == 1 ? S.getLocaleText("skillDetailedView.journey.plan.skillCount_singular").format(isSelectedCount) :S.getLocaleText("skillDetailedView.journey.plan.skillCount").format(isSelectedCount,this.state.skillsPlan.length)}
                </div>
            </div> 
            <div className={"journey-skills-ctr"}>
                <div className={"journey-skills-table"}>

                    <div className={"data-ctr"}>
                        <div className={"header-row"}>
                            <div  className={"header-row-item tiny-item"}>
                                <SkilltronUI.util.Checkbox         checked={this.state.selectAllSkills}
                                                                   cls={"select-all-checkbox"}
                                                                   disabled={this.checkIfAllSkillsAreInValid()}
                                                                   onCheckboxChange={this.toggleSelectAll}/>
                            </div>
                            <div  className={"header-row-item large-item"} title={S.getLocaleText("skillDetailedView.journey.plan.skillName")}>
                                {S.getLocaleText("skillDetailedView.journey.plan.skillName")}
                            </div>
                            <div  className={"header-row-item med-item"} title={S.getLocaleText("skillDetailedView.journey.plan.avgSkillScore")}>
                                {S.getLocaleText("skillDetailedView.journey.plan.avgSkillScore")}
                            </div>
                            <div  className={"header-row-item med-item"} >
                                {S.getLocaleText("skillDetailedView.journey.plan.avgLearningHours")}
                                <div className="tool-tip">
                                    {S.getLocaleText("skillDetailedView.journey.plan.learningHoursInfo")}
                                </div>
                            </div>
                            <div  className={"header-row-item med-item"} >
                                {S.getLocaleText("skillDetailedView.journey.plan.modulesAllowed")}
                                <div className="tool-tip">
                                    {S.getLocaleText("skillDetailedView.journey.plan.modulesAllowedInfo")}
                                </div>
                            </div>
                            <div  className={"header-row-item med-item"} >
                                {S.getLocaleText("skillDetailedView.journey.plan.artefactsAllowed")}
                                <div className="tool-tip">
                                    {S.getLocaleText("skillDetailedView.journey.plan.artefactsAllowedInfo")}
                                </div>
                            </div>
                            <div  className={"header-row-item large-item"} >
                                {S.getLocaleText("skillDetailedView.journey.plan.mandatoryModules")}
                                <div className="tool-tip">
                                    {S.getLocaleText("skillDetailedView.journey.plan.selectModulesForJourney")}
                                </div>
                            </div>
                            <div  className={"header-row-item large-item"}>
                                {S.getLocaleText("skillDetailedView.journey.plan.mandatoryArtefacts")}
                                <div className="tool-tip">
                                    {S.getLocaleText("skillDetailedView.journey.plan.artefactSelectInfo")}
                                </div>
                            </div>

                        </div>
                        <div className={"row-ctr"}>
                            <Scrollbars  ref={"data-scroll"}>
                                {rowItems}
                            </Scrollbars>
                        </div>
                    </div>
                </div>
            </div>
            <div className="button-container">
                <AppButton
                    buttonLabel={S.getLocaleText("skillDetailedView.journey.plan.reviewContent")}
                    disabled={this.getSelectedSKillsCount() === 0}
                    buttonIconCls="icon-save"
                    clickHandler={this.showReviewContent}
                    buttonCls="action "/>
                <AppButton
                    buttonLabel={S.getLocaleText("skillDetailedView.journey.plan.publish")}
                    disabled={this.checkIfPublishDisabled()}
                    buttonIconCls="icon-save"
                    clickHandler={this.publishJourney}
                    buttonCls="action "/>
            </div>
            {this.renderReviewData()}
            {this.renderSkillScorePopup()}
            {this.renderSearchView()}

        </div>
    },

    onTabSelection: function (tabIndex, viewState) {
        this.setState({searchViewState: viewState});
    },

    renderSkillScorePopup: function () {
        if(this.state.showSkillScorePopUp) {
            return <SkilltronUI.util.LocalizedOverlay ctrCls={"skill-user-addition-view module-listing"}>
                <div className={"module-search-results-container "}>
                    <SkilltronUI.view.corporate.developmentjourney.AdaptiveJourneySkillScoreView skillUserScores={this.state.currentSkillScore} showFullScreenButton={true} isFullScreen={this.state.showSkillScorePopUp} onFullScreenToggle={this.showHideSkilScoreGraph}/>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return "";
    },

    showHideSkilScoreGraph: function (scores) {
        this.setState({
            currentSkillScore: !this.state.showSkillScorePopUp ? scores : null,
            showSkillScorePopUp: !this.state.showSkillScorePopUp
        })
    },

    checkIfAllSkillsAreInValid: function () {
        var isInValid = true;
        this.state.skillsPlan.forEach(function (item) {
            if(item.avgLearningHours > 0 && item.avgSkillScore > 0) {
                isInValid = false;
            }
        });
        return isInValid;
    },

    setCurrentDivPosition: function (e) {
        var div = e.currentTarget.getBoundingClientRect();
        this.setState({
            currentTargetPosition : {left:div.x - 20,top:div.y - 200}
        })
    },

    checkIfPublishDisabled: function () {
        if(this.getSelectedSKillsCount() > 0) {
            var isDisabled = false;
            this.state.skillsPlan.forEach(function (item) {
                if(item.isSelected) {
                    if (!item.isModulesAllowed && !item.isArtefactsAllowed) {
                        isDisabled = true;
                    }
                }
            });
            return isDisabled;
        } else {
            return true;
        }
    },

    publishJourney: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.plan.publishJourney")});
        var publishJourney = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/{0}/publish?logoIdentifier={1}".format(this.props.journeyData.journeyId,LogoLoader.getLogoIdentifier())),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            excludeCredentials: true,
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.journeyData.isPublished = true;
                me.props.journeyData.setJourneyMetaData();
                me.props.onJourneySave(me.props.journeyData);
            }
        });

        publishJourney.submitRequest();
    },

    getNameOfModules: function (modules) {
        var names = modules.map(function (item) {
            return item?.name || item?.title
        })
        return names.join(",");
    },

    toggleSelectItem: function (data) {
        var skillsPlan = this.state.skillsPlan
        var index = skillsPlan.findIndex(function (item) {
            return item.skillId === data.skillId
        })
        skillsPlan[index].isSelected = !skillsPlan[index].isSelected;
        skillsPlan[index].mandatoryModules = [];
        skillsPlan[index].mandatoryArtifacts = [ ];
        this.setState({
            skillsPlan:skillsPlan
        },this.saveSKillsPlan)
    },

    setArtefactsAllowed: function (data) {
        var skillsPlan = this.state.skillsPlan
        var index = skillsPlan.findIndex(function (item) {
            return item.skillId === data.skillId
        })
        skillsPlan[index].isArtefactsAllowed = !skillsPlan[index].isArtefactsAllowed;
        if(!skillsPlan[index].isArtefactsAllowed) {
            skillsPlan[index].mandatoryArtifacts = [];
        }
        this.setState({
            skillsPlan:skillsPlan
        },this.saveSKillsPlan)
    },

    setModulesAllowed: function (data) {
        var skillsPlan = this.state.skillsPlan
        var index = skillsPlan.findIndex(function (item) {
            return item.skillId === data.skillId
        })
        skillsPlan[index].isModulesAllowed = !skillsPlan[index].isModulesAllowed;
        if(!skillsPlan[index].isModulesAllowed) {
            skillsPlan[index].mandatoryModules = [];
        }
        this.setState({
            skillsPlan:skillsPlan
        },this.saveSKillsPlan)
    },

    toggleSelectAll: function () {
        var selectAllSkills = !this.state.selectAllSkills;
        var skillsPlan = this.state.skillsPlan;

        skillsPlan.forEach(function (item) {
            if(this.state.searchText) {
                if(item.skillName.toLowerCase().includes(this.state.searchText.toLowerCase())) {
                    if (selectAllSkills && item.avgLearningHours > 0 && item.avgSkillScore > 0) {
                        item.isSelected = true;
                    } else {
                        item.isSelected = false;
                    }
                }
            } else {
                if (selectAllSkills && item.avgLearningHours > 0 && item.avgSkillScore > 0) {
                    item.isSelected = true;
                } else {
                    item.isSelected = false;
                }
            }

        },this)

        this.setState({
            selectAllSkills:selectAllSkills,
            skillsPlan: skillsPlan
        },this.saveSKillsPlan)
    },

    setSearchText: function (e) {
        var searchText = e.currentTarget.value;
        if(searchText) {

            var skillsPlan = this.state.skillsPlan.filter(function (item) {
                return item.skillName.toLowerCase().includes(searchText.toLowerCase())
            },this);

            var isAllSelected = true;
            skillsPlan.forEach(function (item) {
                if(!item.isSelected) {
                    isAllSelected = false;
                }
            })
        }

        this.setState({
            searchText:e.currentTarget.value,
            selectAllSkills:isAllSelected
        })
    },

    setModuleSearchText: function (e) {
        this.setState({
            moduleSearchText:e.currentTarget.value
        })
    },

    setArtifactSearchText: function (e) {
        this.setState({
            artifactSearchText:e.currentTarget.value
        })
    },

    getJourneySkillPlans: function () {
        var me = this;
        var getJourneySkillPlans = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/{0}/skillsPlan".format(this.props.journeyData.journeyId)),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            callback: function (responseText) {
                var journeySkills = JSON.parse(responseText);
                if (journeySkills.length > 0) {
                    var skillsPlan = [];
                    journeySkills.forEach(function (item) {
                        var skill = new Skilltron.model.JourneySkill(item);
                        skillsPlan.push(skill);
                    });

                    me.getMandatoryLearningItemDetails(skillsPlan);
                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    });
                }
            }
        });

        getJourneySkillPlans.submitRequest();
    },

    getMandatoryLearningItemDetails: function (skillsPlan) {
        var me = this;
        var moduleIds =[];
        var artifactIds = [];
        skillsPlan.forEach(function (item) {
            var mandatoryModules = item.mandatoryModules.map(function (data) {
                return data.moduleId;
            })
            var mandatoryArtifacts = item.mandatoryArtifacts.map(function (data) {
                return data.moduleId;
            })
            moduleIds = moduleIds.concat(mandatoryModules);
            artifactIds = artifactIds.concat(mandatoryArtifacts);
        })
        if(moduleIds.length > 0 || artifactIds.length > 0) {
            var getJourneyDetailsOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/getMandatoryItemDetails"),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify({moduleIds: moduleIds, artifactIds: artifactIds}),
                callback: function (responseText) {
                    var learningItems = JSON.parse(responseText);
                    skillsPlan.forEach(function (item) {
                        item.mandatoryModules.forEach(function (mod,i) {
                            var index =     learningItems.modules.findIndex(function (data) {
                                return data.moduleId  == mod.moduleId
                            })
                            item.mandatoryModules[i] = learningItems.modules[index];
                        })
                        item.mandatoryArtifacts.forEach(function (mod,i) {
                            var index = learningItems.artifacts.findIndex(function (data) {
                                return data.id  == mod.moduleId
                            })
                            item.mandatoryArtifacts[i] = learningItems.artifacts[index];
                            item.mandatoryArtifacts[i].moduleId = item.mandatoryArtifacts[i]?.id
                        })
                    })
                    me.setState({
                        loadingState: skillsPlan.length === 0 ?
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        skillsPlan: skillsPlan
                    });
                }
            });
            getJourneyDetailsOperation.submitRequest();
        } else {
            me.setState({
                loadingState: skillsPlan.length === 0 ?
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                skillsPlan: skillsPlan
            });
        }
    },

    getSelectedSKillsCount: function () {
        var skillCount = 0;
        this.state.skillsPlan.forEach(function (item) {
            if(item.isSelected) {
                skillCount =skillCount+1;
            }
        })
        return skillCount;
    },

    showReviewContent: function () {
        this.setState({
            showReviewData: true,
            reviewSearchText: "",
            currentReviewSkill: 0
        })
    },

    hideReviewContent: function () {
        this.setState({
            showReviewData: false
        })
    },

    renderReviewData: function () {
        if(this.state.showReviewData) {
            var selectedSkills = [];
            this.state.skillsPlan.forEach(function (item) {
                if (item.isSelected) {
                    selectedSkills.push(item);
                }
            });

            if(this.state.reviewSearchText) {
                selectedSkills = selectedSkills.filter(function (item) {
                    return item.skillName.toLowerCase().includes(this.state.reviewSearchText.toLowerCase())
                },this)
            }

            var renederItems = selectedSkills.map(function (item) {
                var toRender = [];
                var totalSelectedEstimatedTime = 0;
                item.mandatoryModules.forEach(function (mod,i) {
                    toRender.push(<div className={"mandatory-module-item"} key={mod.moduleId}>
                        <SkilltronUI.util.SlickImage imageUrl={mod.moduleImageUrl}
                                                     ctrCls="module-image"/>
                        <div className={"module-detail-ctr"}>
                            <div className={"module-name"} title={mod.name}>{mod.name}</div>
                            {this.getModuleDescription(mod)}
                            {this.renderModuleType(mod)}
                        </div>
                        <div className={"delete-btn-ct"}>
                            <AppButton buttonCls={"delete-user-btn deletion-icon"} buttonIconCls="corp-trash-icon" clickHandler={this.showDeleteCOnfirmationForItem.bind(this,item,1,i)} />
                        </div>
                        {this.checkAndRenderDeleteConfirmation(item,mod,1,i)}
                    </div>);

                    var estimatedDuration = mod.moduleType !== Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM ?  mod.estimatedTime : 0;

                    totalSelectedEstimatedTime = totalSelectedEstimatedTime + estimatedDuration;
                },this);

                item.mandatoryArtifacts.forEach(function (mod,i) {
                    toRender.push(<div className={"mandatory-module-item"} key={mod.id}>
                        <SkilltronUI.util.SlickImage imageUrl={mod.image_url || mod.moduleImageUrl}
                                                     ctrCls="module-image"/>
                        <div className={"module-detail-ctr"}>
                            <div className={"module-name"} title={mod.title || mod.description}>{mod.title || mod.description}</div>
                            {/*<div className={"skill-name"}>{item.skillName}</div>*/}
                            {this.getModuleDescription(mod)}
                            <div className={"module-type  noleft-padding"}>
                                <div className="module-type-name mooc-provider-logo"
                                     style={{backgroundImage: "url({0})".format(mod.sourceImageUrl || mod.moduleTypeImageUrl)}}/>
                            </div>
                        </div>
                        <div className={"delete-btn-ct"}>
                            <AppButton buttonCls={"delete-user-btn deletion-icon"} buttonIconCls="corp-trash-icon" clickHandler={this.showDeleteCOnfirmationForItem.bind(this,item,2,i)} />
                        </div>
                        {this.checkAndRenderDeleteConfirmation(item,mod,2,i)}
                    </div>);
                    totalSelectedEstimatedTime = totalSelectedEstimatedTime + (this.getArtifactDurationInMinutes(mod));
                },this);

                return <div className={"skill-item"} key={item.skillId} onClick={item.mandatoryArtifacts.length > 0 || item.mandatoryModules.length > 0 ? this.setCuurentSkill.bind(null,item.skillId) : Utils.emptyFn}>
                    <div className="skill-header">
                        <div
                            className={"skill-name"}>{S.getLocaleText("skillDetailedView.journey.plan.skillDetailName").format(item.skillName)}</div>
                        <div className={"skill-selected-time"}>
                            {S.getLocaleText("skillDetailedView.journey.plan.selectedLearningHours")}
                            <span className={"selected-hours"}> {S.getLocaleText("skillDetailedView.journey.plan.hours").format((totalSelectedEstimatedTime / 60).toFixed(2))} </span>
                            <div className="info-ctr">
                                <AppIcon isNewIcon={true} iconCls={"corp-info-icon"} ctrCls={"info-icon"}/>
                                <div className="tool-tip">
                                    {S.getLocaleText("skillDetailedView.journey.plan.selectedLearningHoursTooltip")}
                                </div>
                            </div>
                        </div>
                        <div className="total-content">
                            <div className="total-header">{S.getLocaleText("skillDetailedView.journey.plan.totalCourse")}</div>
                            <div className="total-value">{this.getSkillContentLabel(item.mandatoryArtifacts.length,item.mandatoryModules.length)}</div>
                        </div>
                        <div className={"arrow-ctr"}>
                            {item.mandatoryArtifacts.length > 0 || item.mandatoryModules.length > 0 ? <AppIcon iconCls="icon-right-chevron" ctrCls={"{0}".format(this.state.currentReviewSkill === item.skillId ? "up-arrow" : "down-arrow")} />: ""}
                        </div>
                    </div>
                    <div className={"module-details-ctr {0}".format(this.state.currentReviewSkill === item.skillId ? "is-open" : "")}>
                        {toRender}
                    </div>
                </div>
            },this)

            return <SkilltronUI.util.LocalizedOverlay ctrCls={"skill-user-addition-view module-listing review-lisring"}>
                <div className={"module-search-results-container "}>
                    <div className={"header-ctr"}>
                        <div className="review-header">{S.getLocaleText("skillDetailedView.journey.plan.reviewLearning")}</div>
                        <AppButton buttonIconCls="corp-close-icon"
                                   buttonCls="close-btn"
                                   buttonIconCtrCls="corp-close-icon"
                                   isNewIcon={true}
                                   clickHandler={this.hideReviewContent}/>
                    </div>
                    <div className="review-search-ctr">
                        <div className={"search-ctr"}>
                            <div className={"search-icon-ctr"} >
                                <AppIcon iconCls={"icon-search"} ctrcls={"search-icon"} />
                            </div>
                            <input type="text"
                                   className={"search-input"}
                                   placeholder={S.getLocaleText("skillDetailedView.journey.plan.searchSkills")}
                                   onChange={this.searchReviewSkills}
                                   value={this.state.reviewSearchText}/>
                        </div>
                        <div className="skills-count">
                            {selectedSkills.length === 1 ? S.getLocaleText("skillDetailedView.journey.plan.skillCount_1") : S.getLocaleText("skillDetailedView.journey.plan.skillCount_n").format(selectedSkills.length)}
                        </div>
                    </div>
                    <div className={"review-content-ctr"}>
                        <Scrollbars ref={"review-scroll"}>
                            {renederItems}
                        </Scrollbars>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        }
    },

    renderSearchView: function () {
        const isCerebroSearchEnabled = this.props.user.isCerebroSearchEnabled();
        const searchSkillMasterPreference = isCerebroSearchEnabled ? SearchVersions.CEREBRO : SearchVersions.OLD;
        if(this.state.showContentSelector) {
            var contentToRender = "";
            if(this.state.viewState === 1) {
                var loadingMsg = S.getLocaleText("skillDetailedView.journey.plan.fetchingContent")
                contentToRender =
                    <div className={"module-search-results-container "}>
                        <div className={"header-ctr"}>
                            <div className="artefact-header">{S.getLocaleText("skillDetailedView.journey.plan.selectContentForSkill").format(this.state.currentItem.skillName)}</div>
                            <AppButton buttonIconCls="corp-close-icon"
                                       buttonCls="close-btn"
                                       buttonIconCtrCls="corp-close-icon"
                                       isNewIcon={true}
                                       clickHandler={this.hideModuleSelectPopUp}/>
                        </div>
                        <div className="modules-container search-results">
                            {this.getCenteredMessageDisplay("development-journey-container text-center",loadingMsg, true)}
                        </div>
                    </div>
            } else {

                var tabs = 
                [
                    {
                        ctrCls: "step-text",
                        iconCls: "",
                        name: S.getLocaleText("common.modules"),
                        active: (this.state.searchViewState === 1 || this.state.searchViewState ===3),
                        disabled: !this.state.currentItem.isModulesAllowed,
                        data: 1
                    },
                    {
                        ctrCls: "step-text",
                        iconCls: "",
                        name: S.getLocaleText("common.artefacts"),
                        active: (this.state.searchViewState === 2),
                        disabled: !this.state.currentItem.isArtefactsAllowed,
                        data: 2
                    }];

                var toRender = "";
                var toRenderContentSearch = "";
                

                if (this.state.searchViewState === 1 || this.state.searchViewState === 3) {
                    var placeholder = this.state.searchViewState ==1 ? S.getLocaleText("exploreView.searchModules") : S.getLocaleText("exploreView.searchModuleArtifacts")
                    if (this.state.modules?.length > 0 || isCerebroSearchEnabled) {
                        toRenderContentSearch = <div className={(searchSkillMasterPreference === SearchVersions.CEREBRO ? " new-search-bar-position" : "search-ctr") }>
                            <div className={"search-icon-ctr"} onClick={this.searchModules}>
                                <AppIcon iconCls={"icon-search"} ctrcls={"search-icon"} />
                            </div>
                            {searchSkillMasterPreference == SearchVersions.CEREBRO 
                            
                                  ? <SkilltronUI.view.searchV2.SearchBarV2 
                                        searched={this.state.moduleSearchText?.trim().length > 0 && this.state.moduleSearchText!=="*"}
                                        inputSearchtext={this.state.moduleSearchText}
                                        userContext={this.props.userContext}
                                        excludeContentSuggestions={true}
                                        isArtifactSearchEnabled={this.isArtefactsAvailable()}
                                        placeholder={placeholder}
                                    />
                                   : 
                                   <input type="text"
                                   className={"search-input"}
                                   placeholder={S.getLocaleText("skillDetailedView.journey.plan.searchModules")}
                                   onKeyDown={this.onSearchKeyDown}
                                   onChange={this.setModuleSearchText}
                                   value={this.state.moduleSearchText}
                    />}
                        </div>;
                        var filtersForTrainer = this.getFiltersForTrainer();
                        var moduleIds = this.state.currentItem.mandatoryModules.map(function (item) {
                            return item?.moduleId;
                        });
                        toRender = searchSkillMasterPreference == SearchVersions.CEREBRO ?
                        <div className={"new-search-view-ctr v-span-viewport-below-top-bar new-journey-search"}>
                            <SkilltronUI.view.searchV2.TrainerSearchWidgetV2
                                ctrCls={"new-journey-search"}
                                moduleSearchText={this.state.moduleSearchText}
                                currentItem={this.state.currentItem}
                                moduleIds={moduleIds}
                                isJourneyPage={true}
                                showFirst={this.state.searchViewState === 3 ? [] : ['module']}
                                user={this.props.user}
                                currentTabId={TrainerSearchTabsV2.LEARNING_ITEM}
                                hideTabs={true}
                                selectedFilters={[{
                                    "fieldName": "skill_ids",
                                    "options": [
                                        {
                                            "type": "normal",
                                            "value": `cs-${this.state.currentItem.skillId}`
                                        }
                                    ],
                                    "searchTerm": "",
                                    "isTruncated": false
                                }]}
                                learningItemTab={this.state.searchViewState === 1 ? LearningItemTypes.MODULES : 0}
                                showOnlySelectedLearningItemTab={this.state.searchViewState === 1}
                            />
                         </div>
                    :
                         this.props.user.isNLPSearchEnabled() ?
                            <SkilltronUI.view.exploration.nlpsearch.ModulesExplorer viewMode={2}
                                                                                    searchText={this.state.moduleSearchText}
                                                                                    key={"search-results-1"}
                                                                                    user={this.props.user}
                                                                                    userContext={this.props.userContext}
                                                                                    searchType={3}
                                                                                    modules={this.state.modules}
                                                                                    totalRecordsCount={this.state.totalRecordsCount}
                                                                                    facets={this.state.facets}
                                                                                    isJourneyMode={true}
                                                                                    searchSkillIdFilter={this.state.currentItem.skillId}
                                                                                    addedModuleIdCollection={moduleIds}
                                                                                    defaultFilters={filtersForTrainer}
                                                                                    onModuleListLoadMore={this.getData}
                                                                                    onModuleOpen={Utils.emptyFn}/>
                            :
                            <SkilltronUI.view.exploration.ModulesExplorer viewMode={2}
                                                                          searchText={this.state.moduleSearchText}
                                                                          key={"search-results-{0}-{1}"}
                                                                          userContext={this.props.userContext}
                                                                          user={this.props.user}
                                                                          modules={this.state.modules}
                                                                          isJourneyMode={true}
                                                                          addedModuleIdCollection={this.props.addedModuleIdCollection}
                                                                          toAllowActivitySelection={this.props.toAllowActivitySelection}
                                                                          includeFiltersInResponse={this.props.includeFiltersInResponse}
                                                                          onModuleOpen={Utils.emptyFn}/>
                    } else {
                        toRender = <div className="development-journey-container text-center">
                            <div className="no-results-wrapper text-center center-message">
                                <AppIcon iconCls="icon-empty-search" ctrCls="search-icon" isNewIcon={true}/>
                                {S.getLocaleText("exploreView.recommendations.noMatchingResultsText")}
                            </div>
                        </div>
                    }
                } else if (this.state.searchViewState === 2) { 
                    const searchSkillMasterPreference = this.props.user.isCerebroSearchEnabled() ? SearchVersions.CEREBRO : SearchVersions.OLD;
                    if (this.state.artifacts?.length > 0 || isCerebroSearchEnabled) {
                        toRenderContentSearch = <div className={(searchSkillMasterPreference === SearchVersions.CEREBRO ? " new-search-bar-position" : "search-ctr")}>
                            <div className={"search-icon-ctr"} onClick={this.searchArtifacts}>
                                <AppIcon iconCls={"icon-search"} ctrcls={"search-icon"} />
                            </div>
                            { searchSkillMasterPreference == SearchVersions.OLD ? <input type="text"
                                   className={"search-input"}
                                   placeholder={S.getLocaleText("skillDetailedView.journey.plan.searchArtefact")}
                                   onKeyDown={this.onArtifactSearchKeyDown}
                                   onChange={this.setArtifactSearchText}
                                   value={this.state.artifactSearchText}/>
                                   :
                                    <SkilltronUI.view.searchV2.SearchBarV2 
                                        searched={this.state.artifactSearchText?.trim().length > 0 && this.state.artifactSearchText!=="*"}
                                        inputSearchtext={this.state.artifactSearchText}
                                        excludeContentSuggestions={true}
                                        userContext={this.props.userContext}
                                        placeholder={S.getLocaleText("exploreView.searchArtifacts")}
                                        isArtifactSearchEnabled={this.isArtefactsAvailable()}
                    />
                                    }
                        </div>;
                        var artifactIds = this.state.currentItem.mandatoryArtifacts.map(function (item) {
                            return item?.moduleId || item?.id;
                        });
                        toRender = searchSkillMasterPreference == SearchVersions.CEREBRO ?
                        <div className={"new-search-view-ctr v-span-viewport-below-top-bar new-journey-search"}>
                            <SkilltronUI.view.searchV2.TrainerSearchWidgetV2
                                ctrCls={"new-journey-search"}
                                moduleSearchText={this.state.artifactSearchText}
                                currentItem={this.state.currentItem}
                                moduleIds={moduleIds}
                                isJourneyPage={true}
                                showFirst={['artifact']}
                                user={this.props.user}
                                currentTabId={TrainerSearchTabsV2.LEARNING_ITEM}
                                hideTabs={true}
                                selectedFilters={[{
                                    "fieldName": "skill_ids",
                                    "options": [
                                        {
                                            "type": "normal",
                                            "value": `cs-${this.state.currentItem.skillId}`
                                        }
                                    ],
                                    "searchTerm": "",
                                    "isTruncated": false
                                }]}
                                learningItemTab={LearningItemTypes.ARTIFACTS}
                                showOnlySelectedLearningItemTab={true}
                            />
                        </div>
                    :                        
                        <SkilltronUI.view.exploration.nlpsearch.ModulesExplorer viewMode={2}
                                                                                           searchText={this.state.artifactSearchText}
                                                                                           key={"search-results-2"}
                                                                                           user={this.props.user}
                                                                                           userContext={this.props.userContext}
                                                                                           searchType={Skilltron.app.SearchHelper.SearchTypes.ARTIFACTS}
                                                                                           modules={this.state.artifacts}
                                                                                           totalRecordsCount={this.state.artifactTotalRecordsCount}
                                                                                           searchSkillIdFilter={this.state.currentItem.skillId}
                                                                                           facets={this.state.artifactsFacets}
                                                                                           isJourneyMode={true}
                                                                                           addedModuleIdCollection={artifactIds}
                                                                                           onModuleListLoadMore={this.getArtifactData}
                                                                                           onModuleOpen={Utils.emptyFn}/>
                    } else {
                        toRender = <div className="development-journey-container text-center">
                            <div className="no-results-wrapper text-center center-message">
                                <AppIcon iconCls="icon-empty-search" ctrCls="search-icon" isNewIcon={true}/>
                                {S.getLocaleText("exploreView.recommendations.noMatchingResultsText")}
                            </div>
                        </div>
                    }
                }
                contentToRender = <div className={"module-search-results-container "}>
                    <div className={"header-ctr"}>
                        <div className="artefact-header">{S.getLocaleText("skillDetailedView.journey.plan.selectContentForSkill").format(this.state.currentItem.skillName)}</div>
                        <AppButton buttonIconCls="corp-close-icon"
                                   buttonCls="close-btn"
                                   buttonIconCtrCls="corp-close-icon"
                                   isNewIcon={true}
                                   clickHandler={this.hideModuleSelectPopUp}/>
                    </div>
                    <div className="modules-container search-results">
                        <div className="module-search-results-container">
                            {toRenderContentSearch}
                            {searchSkillMasterPreference == SearchVersions.OLD? <TabbedComponent tabs={tabs} onTabSelection={this.onTabSelection} ctrCls="top-tabbar new-tabs-container"/> : null}
                            {toRender}
                        </div>
                    </div>
                    <div className={"button-container"}>
                        <AppButton
                            buttonLabel="common.proceed"
                            disabled={this.state.viewState !== 2}
                            buttonIconCls="icon-save"
                            clickHandler={this.setMandatoryModules}
                            buttonCls="action "/>
                    </div>
                </div>
            }

            return  <SkilltronUI.util.LocalizedOverlay ctrCls={"skill-user-addition-view module-listing"}>
                {contentToRender}
            </SkilltronUI.util.LocalizedOverlay>
        }
        return "";
    },

    getSkillContentLabel: function (artifactlemgth,modulelength) {
        if(artifactlemgth === 1) {
            if(modulelength === 1) {
                return S.getLocaleText("skillDetailedView.journey.plan.artefact_1_module_1")
            } else {
                return S.getLocaleText("skillDetailedView.journey.plan.artefact_1_module_n").format(modulelength);
            }
        } else if(modulelength === 1) {
            return S.getLocaleText("skillDetailedView.journey.plan.artefact_n_module_1").format(artifactlemgth)
        } else {
            return S.getLocaleText("skillDetailedView.journey.plan.artefact_n_module_n").format(artifactlemgth,modulelength)
        }
    },

    searchReviewSkills: function (e) {
        this.setState({
            reviewSearchText:e.currentTarget.value
        })
    },

    setCuurentSkill: function (skillId) {
        this.setState({
            currentReviewSkill : skillId === this.state.currentReviewSkill ? 0 : skillId
        })
    },

    checkAndRenderDeleteConfirmation: function (skill,mod,itemType,index) {
        if (!mod.showDeleteConfirmation) {
            return "";
        }
        var  okayButton = <AppButton buttonLabel="common.yesButton" buttonCls="action text-uppercase"
                                     buttonIconCls="icon-okay"
                                     clickHandler={this.deleteItemAndSave.bind(this,skill,mod,itemType)}/>;
        var   cancelButton = <AppButton buttonLabel="common.noButton" buttonCls="secondary-button text-uppercase"
                                        buttonIconCls="icon-close-delete"
                                        clickHandler={this.hideDeleteCOnfirmationForItem.bind(this,skill,itemType,index)}/>;
        return (
            <SkilltronUI.util.LocalizedOverlay>
                <div className="module-buttons-container confirmation-alert">
                    <div className="heading-text">
                        {S.getLocaleText("skillDetailedView.journey.plan.deleteConfirmation").format(itemType === 1 ? S.getLocaleText("common.module"):S.getLocaleText("common.artefact"))}
                    </div>
                    {okayButton}
                    {cancelButton}
                </div>
            </SkilltronUI.util.LocalizedOverlay>);
    },

    showDeleteCOnfirmationForItem: function (skill,itemType,index,e) {
        e.stopPropagation();
        var skillsPlan = this.state.skillsPlan;
        var currentSkillIndex = skillsPlan.findIndex(function (item) {
            return item.skillId === skill.skillId
        })
        if(itemType === 1) {
            var item =  skillsPlan[currentSkillIndex].mandatoryModules[index];
            item.showDeleteConfirmation = true;
        } else {
            var item = skillsPlan[currentSkillIndex].mandatoryArtifacts[index];
            item.showDeleteConfirmation = true;
        }
        this.setState(
            {
                skillsPlan:skillsPlan
            }
        )
    },

    hideDeleteCOnfirmationForItem: function (skill,itemType,index,e) {
        e.stopPropagation();
        var skillsPlan = this.state.skillsPlan;
        var currentSkillIndex = skillsPlan.findIndex(function (item) {
            return item.skillId === skill.skillId
        })
        if(itemType === 1) {
            var item =  skillsPlan[currentSkillIndex].mandatoryModules[index];
            item.showDeleteConfirmation = false;
        } else {
            var item = skillsPlan[currentSkillIndex].mandatoryArtifacts[index];
            item.showDeleteConfirmation = false;
        }
        this.setState(
            {
                skillsPlan:skillsPlan
            }
        )
    },


    deleteItemAndSave: function (skill,mod,itemType,e) {
        e.stopPropagation();
        var skillsPlan = this.state.skillsPlan;
        var currentSkillIndex = skillsPlan.findIndex(function (item) {
            return item.skillId === skill.skillId
        })
        if(itemType === 1) {
            skillsPlan[currentSkillIndex].mandatoryModules.findAndRemove(function (item) {
                return item.moduleId === mod.moduleId || item.id === mod.id
            });
        } else {
            skillsPlan[currentSkillIndex].mandatoryArtifacts.findAndRemove(function (item) {
                return item.moduleId === mod.moduleId || item.id === mod.id
            });
        }
        this.setState(
            {
                skillsPlan:skillsPlan
            }
        )
        this.saveSKillsPlan();
    },


    getArtifactDurationInMinutes: function(mod){
        if(mod.type === "article" || mod.artifactType === "article"){
            //Average Reading speed is ~ 250 Words Per Minute
            var duration = 0;
            if(mod.contentLength) {
                duration = mod.contentLength / 200;
            } else if(mod.content_length) {
                duration = mod.content_length / 200;
            }
            return duration;
        }else{
            return mod.duration/60;
        }
    },

    getModuleDescription:function(moduleData){
        var moduleDescription="",toRender="";
        moduleDescription = (moduleData.highlights || {})['module_description'] || moduleData.description;
        if (String.isRichText(moduleDescription)) {
            moduleDescription=Skilltron.model.quiz.QuizQuestion.getQuestionAsText(moduleDescription);
        }
        toRender = (<div className="module-desc" title={moduleDescription}>
            {moduleDescription}
        </div>);
        return toRender;
    },

    saveJourneySkillMapping: function () {
        this.setState({
            showReviewData: false,
            reviewSearchText: "",
            currentReviewSkill: 0
        })
    },

    getArtifactData: function () {
        var me  = this;
        Skilltron.app.SearchHelper.retrieve({
            searchText: this.state.artifactSearchText,
            user: this.props.user,
            skillId: this.state.currentItem.skillId,
            userContext: this.props.userContext,
            searchType: Skilltron.app.SearchHelper.SearchTypes.ARTIFACTS
        }).then(function(data){
            var artifacts = data.searchResults;
            var totalrecordsCount = data.totalRecordsCount;
            me.setState({
                artifacts:  artifacts,
                allArtifacts:artifacts,
                artifactsFacets: data.facets,
                artifactTotalRecordsCount: totalrecordsCount,
                viewState: 2
            })
        }).catch(function (err) {
            console.error(err)
        })
    },

    searchModules: function () {
        this.setState({
            viewState: 1
        },this.getData)
    },
    
    triggerNewSearch: function (e) {
        if(this.state.searchViewState === 2){
            this.setState({
                artifactSearchText:e.detail.term
            })

        }else{
        this.setState({
            moduleSearchText:e.detail.term 

        })}
    },

    searchArtifacts: function () {
        this.setState({
            viewState: 1
        },this.getArtifactData)
    },

    onSearchKeyDown: function (e) {
        if (e.keyCode === 13) {
            this.searchModules();
        }
    },

    onArtifactSearchKeyDown: function (e) {
        if (e.keyCode === 13) {
            this.searchArtifacts();
        }
    },

    hideModuleSelectPopUp: function () {
        var skillsPlan = this.state.skillsPlan;
        var index = skillsPlan.findIndex(function (item) {
            return item.skillId === this.state.currentItem.skillId
        },this)

        this.state.currentItemMirror.metaData = JSON.stringify({"isArtefactsAllowed":this.state.currentItemMirror.isArtefactsAllowed,"isModulesAllowed":this.state.currentItemMirror.isModulesAllowed});
        this.state.currentItemMirror.mandatoryModules = JSON.stringify(this.state.currentItemMirror.mandatoryModules);
        this.state.currentItemMirror.mandatoryArtifacts = JSON.stringify(this.state.currentItemMirror.mandatoryArtifacts);
        this.state.currentItemMirror.skillUserScores = JSON.stringify(this.state.currentItemMirror.skillUserScores);
        skillsPlan[index] = new Skilltron.model.JourneySkill(this.state.currentItemMirror)
        this.setState({
            currentItem : null,
            currItemType: null,
            currentItemMirror: null,
            skillsPlan: skillsPlan,
            viewState: 1,
            modules:[],
            allModules:[],
            facets:[],
            totalRecordsCount:0,
            showContentSelector :  false,
            searchViewState:1
        })
    },

    hideArtifactSelectPopUp: function () {
        var skillsPlan = this.state.skillsPlan;
        var index = skillsPlan.findIndex(function (item) {
            return item.skillId === this.state.currentItem.skillId
        },this)
        this.state.currentItemMirror.mandatoryModules = JSON.stringify(this.state.currentItemMirror.mandatoryModules);
        this.state.currentItemMirror.mandatoryArtifacts = JSON.stringify(this.state.currentItemMirror.mandatoryArtifacts);
        this.state.currentItemMirror.skillUserScores = JSON.stringify(this.state.currentItemMirror.skillUserScores);
        skillsPlan[index] = new Skilltron.model.JourneySkill(this.state.currentItemMirror)
        this.setState({
            currentItem : null,
            currItemType: null,
            currentItemMirror: null,
            skillsPlan: skillsPlan,
            viewState: 1,
            artifacts:  [],
            allArtifacts:[],
            artifactsFacets: [],
            artifactTotalRecordsCount: 0
        })
    },

    setMandatoryModules: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.plan.saveSkillsPlan")});
        this.saveSKillsPlan();
    },

    saveSKillsPlan: function () {
        var me = this;
        var selectedSkillsPlan = [];
        var skillSPlanCollection = JSON.parse(JSON.stringify(this.state.skillsPlan));
        skillSPlanCollection.forEach(function (currentSkill) {
            if(currentSkill.isSelected) {
                currentSkill.mandatoryModules = JSON.stringify(currentSkill.mandatoryModules.map(function (item) {
                    return {id: item?.moduleId}
                }));
                currentSkill.mandatoryArtifacts = JSON.stringify(currentSkill.mandatoryArtifacts.map(function (item) {
                    return {id: item?.moduleId,title: item.title,estimatedDuration: item.estimatedDurationInSecs}
                }));
                currentSkill.metaData = JSON.stringify({isArtefactsAllowed:currentSkill.isArtefactsAllowed,isModulesAllowed:currentSkill.isModulesAllowed});
                delete currentSkill.skillUserScores;
                selectedSkillsPlan.push(currentSkill);
            }
        })

        var param = {
            journeyId: this.props.journeyData.journeyId,
            skillDetails: selectedSkillsPlan,
            logoIdentifier: LogoLoader.getLogoIdentifier()
        }
        this.setState({
            isSavingInProgress: true
        })
        var saveSKillsPlan = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/skillsPlan"),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(param)),
            excludeCredentials: true,
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    currentItem : null,
                    currItemType: null,
                    currentItemMirror: null,
                    showContentSelector : false,
                    searchViewState: 1,
                    viewState: 1,
                    modules:[],
                    allModules:[],
                    facets:[],
                    totalRecordsCount:0,
                    artifacts:  [],
                    allArtifacts:[],
                    artifactsFacets: [],
                    isSavingInProgress: false,
                    artifactTotalRecordsCount: 0
                })
            }
        });

        saveSKillsPlan.submitRequest();
    },

    showContentSelectPopup: function (item, searchViewState) { 
        this.setState({
            currentItem : item,
            currentItemMirror: JSON.parse(JSON.stringify(item)),
            currItemType: 0,
            viewState: 1,
            showContentSelector : true,
            searchViewState: searchViewState, 
            moduleSearchText: "",
            artifactSearchText: ""
        },this.getData);

    },

    getData: function () {
        const isCerebroSearchEnabled = this.props.user.isCerebroSearchEnabled();
        if(isCerebroSearchEnabled) {
            this.setState(({
                viewState: 2,
            }))
            return true;
        }
        var me = this;
        var filtersForTrainer = this.getFiltersForTrainer();
        var moduleIdsToExclude = [];
        this.state.skillsPlan.forEach(function (item) {
            if(item.skillId !== this.state.currentItem.skillId) {
                var skillModuleIds = item.mandatoryModules.map(function (obj) {
                    return obj.moduleId
                })
                moduleIdsToExclude = moduleIdsToExclude.concat(skillModuleIds);
            }
        },this);
        var toIncludeProficiecyLevelFilter = this.props.user.toIncludeProficiecyLevelFilterForJourney();
        Skilltron.app.SearchHelper.search({
            user: this.props.user,
            skillId: 0,
            userContext: this.props.userContext,
            searchText: this.state.moduleSearchText,
            searchType:  3,
            pageSize: 50,
            defaultFilters: filtersForTrainer,
            moduleIdsToExclude: moduleIdsToExclude,
            toIncludeProficiecyLevelFilter: toIncludeProficiecyLevelFilter
        }, false).then(function(data){
            var modules = data.searchResults;
            var totalrecordsCount = data.totalRecordsCount;
            var facets = data.facets.filter(function (item) {
                return item.fieldName !== 'SKILL_ID'
            })
            me.setState({
                modules:  modules,
                allModules:modules,
                facets: facets,
                totalRecordsCount: totalrecordsCount,
                viewState: me.state.currItemType ===  0 ? 1 : 2
            },function () {
                if(me.state.currItemType ===  0) {
                    me.getArtifactData();
                }
            })
        }).catch(function (err) {
            console.error(err)
        })
    },

    getFiltersForTrainer: function () {
        var filtersForTrainer = [];
        var skillsFilter = {fieldName : "SKILL_ID"}
        skillsFilter.options = [{label:this.state.currentItem.skillName,value:this.state.currentItem.skillId}]
        filtersForTrainer.push(skillsFilter);
        return filtersForTrainer
    },

    updateMandatoryItems: function (e, data) { 
        var skillsPlan = this.state.skillsPlan;
        var index = skillsPlan.findIndex(function (item) {
            return item.skillId === this.state.currentItem.skillId  
        },this)

        var currItemType = this.state.currItemType;
        if(currItemType === 0) {
            currItemType = data.moduleType === 5 ? 2 : 1
        } 
        if(currItemType === 2) {  
            var mandatoryArtifacts = skillsPlan[index].mandatoryArtifacts; 
            var currMod = mandatoryArtifacts.find(function (item) { 
                return item.moduleId === data.moduleId
            })
            if(currMod) {
                mandatoryArtifacts.findAndRemove(function (item) { 
                    return item.moduleId === data.moduleId;
                });
            } else  {
                data.id = data.moduleId; 
                mandatoryArtifacts.push(data);
            }
            skillsPlan[index].mandatoryArtifacts = mandatoryArtifacts;
        } else { 
            
            var mandatoryModules = skillsPlan[index].mandatoryModules;

            var currMod = mandatoryModules.find(function (item) {
                return item?.moduleId === data.moduleId
            })
            if(currMod) {
                mandatoryModules.findAndRemove(function (item) {
                    return item.moduleId === data.moduleId;
                });
            } else  {
                data.id = data.moduleId;
                mandatoryModules.push(data);
            }
            skillsPlan[index].mandatoryModules = mandatoryModules;
            
        }
        this.setState({
            skillsPlan:skillsPlan,
            currentItem: skillsPlan[index] 
        })
    },

    renderModuleType: function (moduleData) {
        var moduleTypeInfo = this.getModuleTypeInfo(moduleData);
        var toRender;
        var type = moduleData.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.MOOC ? "mooc-type" : "self-type";
        if (moduleData.moduleTypeImageUrl) {
            toRender = this.renderModuleTypeImage(moduleData.moduleTypeImageUrl, type);
        } else {
            toRender = (
                <div className={"module-type noleft-padding"}>
                    <AppIcon ctrCls={"module-type-icon " + moduleTypeInfo.moduleTypeIconCls}
                             iconCls={moduleTypeInfo.moduleTypeIconCls}/>
                    <div className="module-type-label">
                        {moduleTypeInfo.moduleTypeText}
                    </div>
                </div>);
        }
        return toRender;
    },

    renderModuleTypeImage: function (imageUrl, wrapperClass) {
        return (
            <div className={"module-type {0} noleft-padding".format(wrapperClass)}>
                <div className="module-type-name mooc-provider-logo"
                     style={{backgroundImage: "url({0})".format(imageUrl)}}/>
            </div>
        )
    },

    getModuleTypeInfo: function (moduleData) {
        var moduleImageAndName = Skilltron.model.skill.SkillModule.getModuleTypesAndNames().find(function (module) {
            return module.moduleType === moduleData.moduleType;
        });

        var moduleTypeText = moduleImageAndName.typeName;
        var moduleTypeIconCls = moduleImageAndName.typeIcon;
        return {
            moduleTypeText: moduleTypeText,
            moduleTypeIconCls: moduleTypeIconCls
        };
    },
});
