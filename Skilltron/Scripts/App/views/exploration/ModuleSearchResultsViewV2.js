import {getArtifactDetail} from "../../helpers/ArtifactHelper"
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration");

SkilltronUI.view.exploration.ModuleSearchResultsViewV2 = React.createClass({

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
            metaData:{}
        };
    },

    getInitialState: function(){
        return {
            searchText : this.props.searchText
        };
    },

    componentDidMount: function(){
        this.refs.newSearchWidget?.addEventListener("initialize-search-widget",(e) => {
            e.target.token = Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            e.target.baseUrl = Skilltron.app.AppHelper.getSearchServiceUrl("")
        })

        this.refs.newSearchWidget?.addEventListener("open-card-details",this.onCardClick);
    },

    handleAggregatorId: function(key, metaData) {
        return [{
            field: key,
            value: metaData[key][0],
            type: "exact"
        }];
    },
    
    handleFiltersToBeDisabled: function(key, metaData) {
        return metaData[key];
    },
    
    handleDefaultField: function(key, metaData) {
        return {
            fieldName: key,
            options: metaData[key].map((val) => {
                return { value:  val };
            })
        };
    },

    render: function() {
        var backToButton = 
            <SkilltronUI.util.BackNavigationControl key="bk-btn"
                                                    ref="navBackButton"
                                                    onBack={this.backToLandingPage}
                                                    ctrCls={" back-btn module-search-back"} />
        var filtersToBeDisabled = [];
        var additionalSearchFilters = [];
        var selectedFilter =  Object.keys(this.props.metaData).length > 0 ? Object.keys(this.props.metaData).map((key) => {
            if(key === "aggregator_id"){
                additionalSearchFilters = this.handleAggregatorId(key, this.props.metaData);
                return null;
            }
            else if(key === 'filtersToBeDisabled'){
                filtersToBeDisabled = this.handleFiltersToBeDisabled(key, this.props.metaData);
                return null;
            }
            return this.handleDefaultField(key, this.props.metaData);
        }).filter(item => item !== null) : [];
        
        return (
            <div className={" new-search-view-ctr v-span-viewport-below-top-bar "+this.props.ctrCls}>
                <search-wrapper allTerminologies={JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology())} >
                <div className = {"back-button-shadow search-result-back-btn"}>{backToButton}</div>
                <search-widget  id="new-search-widget"
                                ref="newSearchWidget"
                                term={this.state.searchText ? this.state.searchText  : "*"}
                                key={this.state.searchText}
                                token={Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}
                                baseUrl={Skilltron.app.AppHelper.getSearchServiceUrl("")}
                                selectedFilters={JSON.stringify(selectedFilter)}
                                modularAPIUrl={Skilltron.app.AppHelper.getModularMonolithApiUrl("")}
                                showReportOption={this.props.user.isNSFWContentManagementEnabled()} 
                                filterOptionsToBeDisabled={JSON.stringify(filtersToBeDisabled) }
                                additionalSearchFilters={JSON.stringify(additionalSearchFilters)}
                            />
            </search-wrapper>
            </div>
        )
    },

    backToLandingPage: function () {
        this.refs.navBackButton.goBack(null, null,false);
    },

    onCardClick: function(e) {
        var moduleId = e.detail.id;

        if(e.detail.type == Skilltron.model.Journey.LearningItemType.ARTIFACTS) {
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingDetailLabel")});
            getArtifactDetail(moduleId,this.getArtifactData)
        } else {
            this.getModuleDetails(moduleId);
        }
        
        
    },

    getModuleDetails :  function (moduleId) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingDetailLabel")});
        var getSharedModule = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSharedModuleForExploration/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var moduleResponse = JSON.parse(response);
                if (moduleResponse.errorCode && moduleResponse.errorCode === Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.NOT_ACCESSIBLE) {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("teamsView.accessabilityNoPermission"),
                        okButtonClickHandler: Utils.emptyFn
                    });
                } else {
                    var moduleData = new Skilltron.model.skill.LearnerSkillModule(moduleResponse.moduleData);
                    me.showContentDetails(moduleData);
                }

            }
        });
        getSharedModule.submitRequest();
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
        const isLearner = Skilltron.model.User.isLearner(this.props.userContext);
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay module-detail-overlay"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={moduleData}
                                                                                enrolledBatchId={(moduleData.batchInfo) ? moduleData.batchInfo.batchId : 0}
                                                                                onModuleOpen={me.openModule.bind(null,moduleData)}
                                                                                isJourneyMode={false}
                                                                                user={me.props.user}
                                                                                isLearnerSearchView = {isLearner}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    }


});