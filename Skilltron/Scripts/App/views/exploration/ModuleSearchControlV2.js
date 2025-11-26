import withUniqueId from "../../components/hoc/uniqueIdForComponents/withUniqueId";
import { getArtifactDetail } from "../../helpers/ArtifactHelper";
import { logActionEvent } from "../../helpers/LogHelper";
import { Actions, AppTypes, ViewSources } from "../../model/enum/LoggerTypes";
import { setRefreshModule } from "../../redux/actions/module/ModuleActions";
import {connect} from "react-redux";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration");

const moduleSearchControlV2 = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        searchText: React.PropTypes.string,
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            searchText: "",
            currentTabId:""
        };
    },

    getInitialState: function () {
        return {
            searchText: this.props.searchText || "",
            currentTabId:'' || "1"
        };
    },

    componentDidMount: function () {
        this.refs.newSearchBar?.addEventListener("initialize", (e) => {
            e.target.token =
                Skilltron.app.StaticDataHelper.getDataFromCache("accessToken");
            e.target.baseUrl = Skilltron.app.AppHelper.getSearchServiceUrl("");
        });

        this.refs.newSearchBar?.addEventListener("on-search", this.onNewSearch);
        this.refs.newSearchBar?.addEventListener(
            "open-module",
            this.goToContent
        );
        this.refs.newSearchBar?.addEventListener(
            "suggestion-click",
            this.logSuggestion
        );
        this.refs.newSearchBar?.addEventListener(
            "open-content-folder",
            this.goToContentFolder
        );
        this.refs.newSearchBar?.addEventListener(
            "open-trainer-module",
            this.goToTrainerModule
        );
    },


    goToTrainerModule: function(e) {
        var moduleId = e.detail.id;
        if(e.detail.type == Skilltron.model.Journey.LearningItemType.ARTIFACTS) {
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingDetailLabel")});
            getArtifactDetail(moduleId,this.getArtifactData)
        } else {
            this.getModuleData(moduleId);
        }
    },

    getModuleData: function (moduleId) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("common.loading")
        });
        var getModuleDetailOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleDetailsSummaryForSkillMaster/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var responseData = JSON.parse(data);
                responseData.isEnrolledAlready = true;
                responseData.batchInfo = null;
                var moduleData = new Skilltron.model.skill.LearnerSkillModule(responseData);
                moduleData.activities = [];
                moduleData.discoverabilityData.moduleTags = moduleData.discoverabilityData.moduleTags.map(function (moduleTag) {
                    moduleTag.value = moduleTag.tagId, moduleTag.label = moduleTag.tagName;
                    return moduleTag;
                });
                me.renderModuleDetails(moduleData);
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        getModuleDetailOperation.submitRequest();
    },


    renderModuleDetails: function (module) {
        if(Skilltron.model.User.isTeacher(this.props.userContext) || (module.isAccessible)) {
            const journeyModeClass = (this.props.isJourneyMode && !this.props.includeFiltersInResponse) ? "journey-mode" : "";
            const increaseModuleHeight = this.props.toAllowActivitySelection ? "increase-overlay-height-above-scale" : ""; 
            Skilltron.app.AppHelper.storeModuleId(module.moduleId);
            var isArtifact = module.isArtifact();
            var isLearner = Skilltron.model.User.isLearner(this.props.userContext);
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay {0} {1}".format(journeyModeClass, increaseModuleHeight)}>
                        <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={module}
                                                                                    onEnrolled={this.updateModuleState}
                                                                                    onModuleOpen={isArtifact ? this.setSelectedArtifact : this.props.onModuleOpen}
                                                                                    user={this.props.user}
                                                                                    userContext={this.props.userContext}
                                                                                    toAllowActivitySelection={false}
                                                                                    includeFiltersInResponse={true}
                                                                                    hideEnrollBtn={false}
                                                                                    viewSource={Skilltron.model.Artifact.ViewSource.SEARCH}
                                                                                    isLearnerSearchView={isLearner}
                                                                                    isReadOnly={!isLearner && isArtifact ? true : false}/>
                    </SkilltronUI.util.LocalizedOverlay>
                )
            });
        }
    },

    goToContentFolder:function(e) {
        const id = e.detail.id
        Skilltron.app.AppHelper.navigateToUrl(`/t/trainerskilldetailsview/${id}/modules`);
        const isAlreadyOnTrainerDetailScreen = Skilltron.app.AppHelper.getLastPrevHistoryURL().includes('trainerskilldetailsview')
        if (!isAlreadyOnTrainerDetailScreen){
            this.props.setRefreshModule({
                refreshModule: true
            })
        }
    },

    render: function () {
        return (
            <div
                className={"recommended-module-container " + this.props.ctrCls}
            >
                <div className="new-search-view">
                    {/* {SearchBarReact("",function() {console.log("hurray")},function() {console.log("hurray")})}              
                        { <SearchBarReact /> }
                        <x /> */}
                        <search-wrapper allTerminologies={JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology())} >
                        <search-bar 
                                    id="search-bar" 
                                    ref="newSearchBar" 
                                    class="search-view" 
                                    placeHolder={ S.getLocaleText("exploreView.searchArtifactInputPlaceHolder")}
                                    searched={this.state.searchText?.trim().length > 0 && this.state.searchText!=="*"}
                                    value={this.state.searchText}
                                    userContext={this.props.userContext}
                                    token={Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}
                                    baseUrl={Skilltron.app.AppHelper.getSearchServiceUrl("")}
                                    currentPage={Skilltron.app.AppHelper.getCurrentHashPath()}
                                    isArtifactSearchEnabled={this.props?.user?.isArtifactSearchV2Enabled() && this.props.user.isArtifactSearchEnabled() ? true:null}
                                    currentTabId={this.state.currentTabId}
                                    />
                        </search-wrapper>
                    </div>
                </div>
        );
    },

    onNewSearch: function (e) {
        this.setState(
            {
                searchText: e.detail.term,
                currentTabId:e.detail.currentTabId
            },
            this.triggerSearch
        );
    },

    triggerSearch: function (e) {
        let moduleSearchReq = {
            searchText: this.state.searchText,
            currentTabId:this.state.currentTabId
        };
        this.props.onSearchComplete(moduleSearchReq, []);
    },

    getArtifactData: function (moduleData) {
        Skilltron.app.AppHelper.hideLoadingMask();
        this.showArtifact(moduleData);
    },

    goToContent: function (e) {
        var id = e.detail.id;
       
        // Logging content clicks
        logActionEvent(
            AppTypes.SEARCH,
            Actions.CONTENTCLICK,
            this.props.user.dbPointer,
            this.props.user.userId,
            { "content-id": id }
        );

        var id = e.detail.id;
        if (isNaN(id)) {
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText(
                    "skillDetailedView.journey.fetchingDetailLabel"
                ),
            });
            getArtifactDetail(id, this.getArtifactData);
        } else {
            Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(id));
        }
    },

    logSuggestion: function (e) {
        // Logging suggestion clicks
        logActionEvent(
            AppTypes.SEARCH,
            Actions.SUGGESTIONCLICK,
            this.props.user.dbPointer,
            this.props.user.userId,
            { term: e.detail.item }
        );
    },

    showArtifact: function (module) {
        this.renderModuleDetails(module);
    },
});

const mapDispatchToProps = (dispatch, componentProps) => ({
        setRefreshModule: (data) => dispatch(setRefreshModule(data)),
})
SkilltronUI.view.exploration.ModuleSearchControlV2= connect(null, mapDispatchToProps)(withUniqueId(moduleSearchControlV2, "module-search-control-v2-1743687103648"));
