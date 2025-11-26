import {getArtifactDetail} from "../../helpers/ArtifactHelper"
import {setRefreshModule} from "../../redux/actions/module/ModuleActions";
import {connect} from "react-redux";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration");

const moduleTrainerSearchResultsViewV2 = React.createClass({

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        searchText: React.PropTypes.string,
        metaData: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            searchText: "",
            metaData:{},
            user:{}
        };
    },

    getInitialState: function(){
        return {
            searchText : this.props.searchText,
            user:this.props.user,
            showDeleteConfirmation:false,
            showProgramPicker:false,
            skillId:null,
            programId:null,
            toFetchSkillFamilies:false,
            currentTabId:this.props.currentTabId
        };
    },

    componentDidMount: function(){
        this.refs.newSearchWidget?.addEventListener("initialize-search-widget",(e) => {
            e.target.token = Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            e.target.baseUrl = Skilltron.app.AppHelper.getSearchServiceUrl("")
        })

        this.refs.newSearchWidget?.addEventListener("open-card-details",this.onCardClick);
        this.refs.newSearchWidget?.addEventListener("edit-content-folder",this.editSkill);
        this.refs.newSearchWidget?.addEventListener("delete-content-folder",this.onDeleteSkill);
        this.refs.newSearchWidget?.addEventListener("move-content-folder",this.onMoveSkill);
        this.refs.newSearchWidget?.addEventListener(
            "open-content-folder-card",
            this.onContentFolderCardClick
        );
        this.refs.newSearchWidget?.addEventListener(
            "update-tab",
            this.updateTab
        );
    },

    updateTab :function(e) {
        const searchText = this.state.searchText.trim() !== '' ? this.state.searchText : '*'
        var encodedSearchText = encodeURIComponent(searchText);
        Skilltron.app.AppHelper.replaceUrl("/t/searchV2/{1}/{2}".format(encodedSearchText ,e.detail), false) 
    },

    onContentFolderCardClick:function(e) {
        const id = e.detail.id
        this.props.setRefreshModule({
            refreshModule: true
        })
        Skilltron.app.AppHelper.navigateToUrl(`/t/trainerskilldetailsview/${id}/modules`);
    },

    onDeleteSkill:function (e) {
      this.setState({skillId:e.detail.skillId})
      this.setState({showDeleteConfirmation:true})
    },

    onMoveSkill:function(e) {
        const {skillId,programId,toFetchSkillFamilies} = e.detail || {};
        this.setState({
            showProgramPicker:true,
            skillId:skillId,
            programId:programId,
            toFetchSkillFamilies:toFetchSkillFamilies})
    },

    editSkill: function (e) {
         e.stopPropagation();
         let programId =  e.detail.programId
         let skillId =  e.detail.skillId
         Skilltron.app.AppHelper.navigateToUrl("/programs/{0}/skill/edit/{1}"
            .format(programId, skillId));
    },

    preventClick: function(event) {
        event.preventDefault();
        event.stopPropagation();
    },

    renderDeleteConfirmationModal: function() {
        return (
            <div className="overlay-container" onClick={this.preventClick} onBlur={this.preventClick}>
                <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        ctrCls={"new-delete-box delete-confirm-box"}
                        displayNoButton={true}
                        yesButtonText={S.getLocaleText("common.delete")}
                        noButtonText={S.getLocaleText("common.cancelButton")}
                        onSubmit={this.deleteSkill}
                        onCancel={this.hideDeleteConfirmation}
                        messageText={S.getLocaleText("skillsView.listing.wanttoDeleteSkill")}/>
                </SkilltronUI.util.LocalizedOverlay>
            </div>
        )
    },

    deleteSkill:function (event) {
        event.stopPropagation();
        Skilltron.app.AppHelper.showLoadingMask();
        const deleteSkillOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/skill/deleteSkill/${this.state.skillId}`),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: responseText => {
                this.setState({showDeleteConfirmation:false},()=>{
                    this.refs.newSearchWidget?.refreshWidget()
                })
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        deleteSkillOperation.submitRequest();
    },

    preventClick: function (e) {
        e.stopPropagation();
        e.preventDefault();
    },

    cancelMove: function () {
        this.setState({
            showProgramPicker: false
        })
      },

      onMigrationSuccess:function () {
        this.cancelMove()
        this.refs.newSearchWidget?.refreshWidget()
      },

      renderSkillMigrationView:function(){
		return (
			<div className={`corp-skill-transition-card-container corp-card-transition-container position-relative}`}>
                {this.checkAndDisplaySkillMigrationScreen()}
			</div>
		);
    },

    checkAndDisplaySkillMigrationScreen: function () {
        if (this.state.showProgramPicker) {
            return (
                <div onClick={this.preventClick}>
                    <SkilltronUI.view.skills.SkillMigrationView
                        skillId={this.state.skillId}
                        user={this.state.user}
                        userContext={0}
                        onCancel={this.cancelMove}
                        onSuccess={this.onMigrationSuccess}
                        toFetchSkillFamilies={this.state.toFetchSkillFamilies}
                        skillData={{programId:this.state.programId}}/>
                </div>
            );
        }
        return "";
    },


    hideDeleteConfirmation:function (event) {
        event.nativeEvent.stopImmediatePropagation();
        event.preventDefault();
        event.stopPropagation();
        this.setState({showDeleteConfirmation:false})
    },

    render: function() {
        var backToButton = 
            <SkilltronUI.util.BackNavigationControl key="bk-btn"
                                                    ref="navBackButton"
                                                    onBack={this.backToLandingPage}
                                                    ctrCls={" back-btn module-search-back"} />
        var selectedFilter =  Object.keys(this.props.metaData).length > 0 ? Object.keys(this.props.metaData).map((a) => {
            return {
                        fieldName:a,
                        options: this.props.metaData[a].map((b) => {
                            return {
                                value: b
                            }
                        })
                   };
        }):[];
        return (
            <div className={" new-trainer-search-view-ctr v-span-viewport-below-top-bar "+this.props.ctrCls}>
                <div className = {"back-button-shadow search-result-back-btn"}>{backToButton}</div>
                <search-wrapper allTerminologies={JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology())} >
                <trainer-search-widget 
                                id="new-search-widget"
                                ref="newSearchWidget"
                                term={this.state.searchText ? this.state.searchText  : "*"}
                                key={this.state.searchText}
                                token={Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}
                                baseUrl={Skilltron.app.AppHelper.getSearchServiceUrl("")}
                                selectedFilters={JSON.stringify(selectedFilter)}
                                modularAPIUrl={Skilltron.app.AppHelper.getModularMonolithApiUrl("")}
                                user={JSON.stringify(this.state.user)}
                                canAddSubjects={this.state.user.canAddSubjects()}
                                currentTabId={this.state.currentTabId}
                                />
                </search-wrapper>
                                {this.state.showDeleteConfirmation && this.renderDeleteConfirmationModal()}
                                {this.renderSkillMigrationView()}
            </div>
        )
    },

    backToLandingPage: function () {
        this.refs.navBackButton.goBack(null, null,false);
    },

    renderModuleDetails: function (module) {
        if(Skilltron.model.User.isTeacher(this.props.userContext) || (module.isAccessible)) {
            const journeyModeClass = (this.props.isJourneyMode && !this.props.includeFiltersInResponse) ? "journey-mode" : "";
            const increaseModuleHeight = this.props.toAllowActivitySelection ? "increase-overlay-height-above-scale" : ""; 
            Skilltron.app.AppHelper.storeModuleId(module.moduleId);
            var isArtifact = module.isArtifact();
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
                                                                                    viewSource={Skilltron.model.Artifact.ViewSource.SEARCH}/>
                    </SkilltronUI.util.LocalizedOverlay>
                )
            });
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

    onCardClick: function(e) {
        var moduleId = e.detail.id;
        if(e.detail.type == Skilltron.model.Journey.LearningItemType.ARTIFACTS) {
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingDetailLabel")});
            getArtifactDetail(moduleId,this.getArtifactData)
        } else {
            this.getModuleData(moduleId);
        }
        
        
    },

    openModule: function (module) {
        if (module.isMOOCMOdule()) {
            LearnerNavigationHelper.getMoocModuleUrlForJourney(module).then((partnerRedirectUrl)=>{
                module.partnerRedirectUrl = partnerRedirectUrl;
                this.checkAndSetProgressForMOOCModule(module);
                window.open(partnerRedirectUrl);
            }).catch(error=> console.error(error));
        } else if (module.isLiveModule()) {
            this.viewClass(module, this.props.liveConfig);
        } else if(module.isArtifact()) {
            Skilltron.app.AppHelper.openArtifact(module, Skilltron.model.Artifact.ViewSource.CEREBRO_SEARCH, true);
        }
        else{
            Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(module.moduleId));
        }
    },

    getArtifactData: function(moduleData){
        Skilltron.app.AppHelper.hideLoadingMask();
        this.showContentDetails(moduleData);
    },

    showContentDetails: function(moduleData) {
        var me = this;
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay module-detail-overlay"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={moduleData}
                                                                                enrolledBatchId={(moduleData.batchInfo) ? moduleData.batchInfo.batchId : 0}
                                                                                onModuleOpen={me.openModule.bind(null,moduleData)}
                                                                                isJourneyMode={false}
                                                                                user={me.props.user}
                                                                                isReadOnly={true}
                                                                                userContext={this.props.userContext}
                                                                                />
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    }

});

const mapDispatchToProps = (dispatch, componentProps) => ({
        setRefreshModule: (data) => dispatch(setRefreshModule(data))
})
SkilltronUI.view.exploration.ModuleTrainerSearchResultsViewV2= connect(null, mapDispatchToProps)(moduleTrainerSearchResultsViewV2);