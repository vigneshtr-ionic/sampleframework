import React from "react";
import {
    toggleIsLiveModuleV1Enabled,
    setRefreshModule
} from "../../redux/actions/module/ModuleActions";
import {connect} from "react-redux";
import withSearchAndFilter from "../../components/hoc/searchAndFilter/withSearchAndFilter";
import TRAINER_LIST_SCREEN_TYPE from "../../model/searchAndFilter/TrainerListScreenType";
import LIST_TYPE from "../../model/searchAndFilter/ListType";
import {LearningItemTypes} from "../../model/enum/LearningItemTypes";
import { TrainerSearchTabsV2 } from "../../model/enum/TrainerSearchTabsV2";
import {getArtifactDetail} from "../../helpers/ArtifactHelper";

const CorpArtefactsView = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        programName: React.PropTypes.string,
        skillId: React.PropTypes.number.isRequired,
        skillName: React.PropTypes.string,
        breadCrumbRenderer: React.PropTypes.func,
        isSkillEditable: React.PropTypes.bool,
        programId: React.PropTypes.number,
        changeListType: React.PropTypes.func,
        showReportOption: React.PropTypes.bool,
        setRefreshModule: React.PropTypes.func
    },

    getDefaultProps: function() {
        return {
            ctrCls: "",
            skillName: "",
            breadCrumbRender: Utils.emptyFn,
            isSkillEditable: false,
            showReportOption: false
        };
    },

    getInitialState: function() {
        return {
            isGameinarEnabled: false,
            inputSearchtext: '',
            currentTabId: TrainerSearchTabsV2.LEARNING_ITEM,
            showProgramPicker: false,
            skillId: null,
            programId: null,
            toFetchSkillFamilies: false
        };
    },

    componentDidMount: function() {
        window.addEventListener('on-search', this.triggerNewSearch);
        window.addEventListener('journeyContentHandler', this.handleModuleSelection);

        if (this.refs.newSearchWidget) {
            window.addEventListener("initialize-search-widget", this.initializeSearchWidget);
            window.addEventListener("open-card-details", this.onCardClick);
            window.addEventListener("move-content-folder", this.onMoveSkill);
            window.addEventListener("open-content-folder-card", this.onContentFolderCardClick);
        }
    },

    componentWillUnmount: function() {
        window.removeEventListener("journeyContentHandler", this.handleModuleSelection);
        window.removeEventListener("on-search", this.triggerNewSearch);
        
        if (this.refs.newSearchWidget) {
            window.removeEventListener("initialize-search-widget", this.initializeSearchWidget);
            window.removeEventListener("open-card-details", this.onCardClick);
            window.removeEventListener("move-content-folder", this.onMoveSkill);
            window.removeEventListener("open-content-folder-card", this.onContentFolderCardClick);
        }
    },

    initializeSearchWidget: function(e) {
        e.target.token = Skilltron.app.StaticDataHelper.getDataFromCache("accessToken");
        e.target.baseUrl = Skilltron.app.AppHelper.getSearchServiceUrl("");
    },

    triggerNewSearch: function(e) {
        this.setState({
            inputSearchtext: e.detail.term
        });
    },

    handleModuleSelection: function(e) {
        // Implementation based on requirements
        console.log("Module selection handler", e);
    },
    
    onContentFolderCardClick: function(e) {
        const id = e.detail.id;
        this.props.setRefreshModule({
            refreshModule: true
        });
        Skilltron.app.AppHelper.navigateToUrl(`/t/trainerskilldetailsview/${id}/modules`);
    },

    onMoveSkill: function(e) {
        const {skillId, programId, toFetchSkillFamilies} = e.detail || {};
        this.setState({
            showProgramPicker: true,
            skillId: skillId,
            programId: programId,
            toFetchSkillFamilies: toFetchSkillFamilies
        });
    },

    preventClick: function(event) {
        event.preventDefault();
        event.stopPropagation();
    },

    onCardClick: function(e) {
        var moduleId = e.detail.id;
        if (e.detail.type == Skilltron.model.Journey.LearningItemType.ARTIFACTS) {
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingDetailLabel")});
            getArtifactDetail(moduleId, this.getArtifactData);
        }
    },
    
    getArtifactData: function(moduleData) {
        Skilltron.app.AppHelper.hideLoadingMask();
        this.showContentDetails(moduleData);
    },

    showContentDetails: function(moduleData) {
        var me = this;
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay module-detail-overlay"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView 
                        moduleData={moduleData}
                        enrolledBatchId={(moduleData.batchInfo) ? moduleData.batchInfo.batchId : 0}
                        onModuleOpen={me.openModule.bind(null, moduleData)}
                        isJourneyMode={false}
                        user={me.props.user}
                        isReadOnly={true}
                        userContext={this.props.userContext}
                    />
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    openModule: function(moduleData) {
        // Implementation for opening the module
        console.log("Opening module", moduleData);
    },

    onViewAllClick: function(e) {
        e.preventDefault();
        e.stopPropagation();
        this.props.changeListType({
            listType: {
                value: LIST_TYPE.ALL,
                label: S.getLocaleText("common.all")
            },
            searchText: ''
        });
    },

    render: function() {
        return (
            <div className={"full-width full-height"}
                 style={{padding:"4px 32px"}}>
                 <div style={{position:"absolute",right:"12px",top:"10px"}}>
                    <search-bar 
                            id="search-bar" 
                            ref="newSearchBar" 
                            class="search-view" 
                            searched={this.state.inputSearchtext?.trim().length > 0 && this.state.inputSearchtext!=="*"}
                            value={this.state.inputSearchtext}
                            userContext={this.props.userContext}
                            token={Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}
                            baseUrl={Skilltron.app.AppHelper.getSearchServiceUrl("")}
                            currentPage={Skilltron.app.AppHelper.getCurrentHashPath()}
                            isArtifactSearchEnabled={this.props?.user?.isArtifactSearchV2Enabled() && this.props.user.isArtifactSearchEnabled() ? true : null}
                            currentTabId={this.state.currentTabId}
                            excludeContentSuggestions={true}
                            placeholder={S.getLocaleText("exploreView.searchArtifacts")}
                        />
                 </div>
                 <trainer-search-widget   
                        id="new-search-widget"
                        ref="newSearchWidget"
                        term={this.state.inputSearchtext}
                        hideTabs={true}
                        key={this.state.inputSearchtext}
                        token={Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}
                        baseUrl={Skilltron.app.AppHelper.getSearchServiceUrl("")}
                        currentTabId={TrainerSearchTabsV2.LEARNING_ITEM}
                        selectedFilters={JSON.stringify([
                            {
                                "fieldName": "skill_ids",
                                "options": [
                                {
                                    "type": "normal",
                                    "value": `cs-${this.props.skillId}`
                                }
                                ],
                                "searchTerm": "",
                                "isTruncated": false
                            }
                        ])}
                        filterOptionsToBeDisabled={JSON.stringify(["Skills",'Skill Families'])}
                        modularAPIUrl={Skilltron.app.AppHelper.getModularMonolithApiUrl("")}
                        showReportOption={this.props.showReportOption}
                        learningItemTab={LearningItemTypes.ARTIFACTS}
                        showOnlySelectedLearningItemTab={true}
                        hidetabs={true}
                        selectModulesForStandardJourney={true}
                        allowedlearningtypes={JSON.stringify(["artifact"])}
                        hideCheckbox={true}
                        filterOptionsToBeRemoved = {JSON.stringify(['Skill Families'])}
                        isTrainerSkillPage = {true}
                 />
            </div>
        );
    }
});

const mapStateToProps = state => {
    return state.module;
};

const mapDispatchToProps = (dispatch) => {
    return {
        toggleIsLiveModuleV1Enabled: data => dispatch(toggleIsLiveModuleV1Enabled(data)),
        setRefreshModule: data => dispatch(setRefreshModule(data))
    };
};

export default connect(mapStateToProps, mapDispatchToProps)(withSearchAndFilter(CorpArtefactsView, TRAINER_LIST_SCREEN_TYPE.ARTEFACT));
