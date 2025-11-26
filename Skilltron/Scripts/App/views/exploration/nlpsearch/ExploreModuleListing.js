Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.explore.nlpsearch");

SkilltronUI.view.explore.nlpsearch.ExploreModuleListing = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        showSkillInfo: React.PropTypes.bool,
        skillName: React.PropTypes.string,
        modules: React.PropTypes.array.isRequired,
        isInResultsMode: React.PropTypes.bool,
        listHeading: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        totalRecordsCount: React.PropTypes.number,
        recordsShownCount: React.PropTypes.number,
        loadingState: React.PropTypes.number,
        onEnrollment: React.PropTypes.func,
        onModuleOpen: React.PropTypes.func,
        onModuleSelection:React.PropTypes.func,
        isJourneyMode: React.PropTypes.bool,
        toBeAddedButtonLabel: React.PropTypes.string,
        alreadyAddedButtonLabel: React.PropTypes.string,
        addedModuleIdCollection: React.PropTypes.array,
        toAllowActivitySelection: React.PropTypes.bool,
        includeFiltersInResponse: React.PropTypes.bool,
        openArtifactViewDirectly: React.PropTypes.bool,
        toAllowModuleSelection: React.PropTypes.bool,
        canMapArtifactsToSkillId: React.PropTypes.bool,
        selectedFilters: React.PropTypes.array,
        isLearnerSearchView: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            skillName: "",
            ctrCls: "",
            listHeading: "",
            showSkillInfo: false,
            isInResultsMode: false,
            totalRecordsCount: 0,
            recordsShownCount: 0,
            onEnrollment: Utils.emptyFn,
            onModuleOpen: Utils.emptyFn,
            onModuleSelection:Utils.emptyFn,
            isJourneyMode:false,
            toBeAddedButtonLabel:"",
            alreadyAddedButtonLabel:"",
            addedModuleIdCollection:[],
            toAllowActivitySelection: false,
            includeFiltersInResponse: false,
            openArtifactViewDirectly: false,
            toAllowModuleSelection: false,
            canMapArtifactsToSkillId: false,
            selectedFilters: [],
            isLearnerSearchView: false
        };
    },

    getInitialState: function () {
        return {
            itemCountPerRow: 0,
            recordsShownCount: this.props.recordsToShow,
            artifactModuleId: null,
            selectedArtifact: null,
            artifactViewSource: Skilltron.model.Artifact.ViewSource.SEARCH
        };
    },

    componentDidMount: function () {
        if (this.props.recordsShownCount) {
            return;
        }

        var moduleListingEl = ReactDOM.findDOMNode(this.refs.moduleListing);
        if (moduleListingEl) {
            var availableWidth = moduleListingEl.getBoundingClientRect().width, itemWidth = 320; // hard-coded
            var itemCount = Math.floor(availableWidth / itemWidth);
            this.setState({
                itemCountPerRow: itemCount
            });
        }
    },

    getModuleDetails:function(moduleId){
        var moduleData=this.props.modules.find(function(module){
            return module.moduleId===moduleId;
        });
        if(moduleData){
            this.renderModuleDetails(moduleData);
        }
        else{
            Skilltron.app.AppHelper.removeModuleId();
        }
    },

    render: function () {  
        if (this.props.modules.length === 0) {
            return (
                <div className={"module-category empty-modules " + this.props.ctrCls}>
                    <SkilltronUI.view.exploration.ExplorableItemsGroupHeader
                        headingText={this.props.listHeading}
                        groupName={this.props.skillName}/>

                    <div className="module-category-text">
                        {this.props.isInResultsMode ?
                            S.getLocaleText("exploreView.recommendations.noMatchingResultsText") :
                            S.getLocaleText("exploreView.recommendations.comingSoonText")}
                    </div>
                </div>);
        }

        var toRender = [];
        var parseModuleObject = function(moduleData){
            if(moduleData.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.ARTIFACT){
                return new Skilltron.model.ArtifactModule(moduleData);
            }
            return new Skilltron.model.skill.LearnerSkillModule(moduleData);
        }
        this.props.modules.forEach(function (moduleObject, i) {
			var module = parseModuleObject(moduleObject);
			module.isEnrolledInSkill = moduleObject.isEnrolledInSkill;
			if (moduleObject.moduleId === this.state.artifactModuleId) {
                moduleObject.isEnrolledAlready = true
            }
            switch (module.moduleType) {
                case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                case Skilltron.model.skill.SkillModule.ModuleTypes.ARTIFACT:
                    let onModuleSelection = this.props.toAllowActivitySelection ? this.props.onModuleSelection : Utils.emptyFn;
                    toRender.push(
                        // NLP search sometimes returns the same module twice in subsequent result page
                        // Assuming few sets of module duplication is acceptable, the key is generated uniquely based
                        // on the item index which includes duplicate modules as well.
                        <SkilltronUI.view.exploration.ModuleExplorationItemView key={"{0}-{1}".format(module.moduleId, i)}
                                                                                user={this.props.user}
                                                                                userContext={this.props.userContext}
                                                                                includeFiltersInResponse={this.props.includeFiltersInResponse}
                                                                                moduleData={module}
                                                                                toAllowActivitySelection={this.props.toAllowActivitySelection}
                                                                                isJourneyMode={this.props.isJourneyMode}
                                                                                showSkillInfo={this.props.showSkillInfo}
                                                                                toBeAddedButtonLabel = {this.props.toBeAddedButtonLabel}
                                                                                alreadyAddedButtonLabel = {this.props.alreadyAddedButtonLabel}
                                                                                isSelected={this.props.addedModuleIdCollection.contains(module.moduleId) || this.isAnyActivitySelected(module.moduleId)}
                                                                                onModuleItemClick={this.onModuleItemClick}
                                                                                getModuleDetails={this.getModuleDetails}
                                                                                isLearnerJourney={this.props.toAllowModuleSelection}
                                                                                isPersonalizedSkillsView={this.props.isPersonalizedSkillsView}
                                                                                onModuleSelection={onModuleSelection}/>
                    );
                    break;
            }
        }, this);

        var groupItemName = this.props.modules.length === 1 ? S.getLocaleText("common.module") : S.getLocaleText("common.modules");

        return (
            <div className={"module-category " + this.props.ctrCls}>
                <SkilltronUI.view.exploration.ExplorableItemsGroupHeader
                    headingText={this.props.listHeading}
                    groupName={this.props.skillName}
                    groupItemIconCls="icon-modules"

                    groupItemCount={this.props.modules.length}
                    groupItemName={groupItemName}/>
                <ul className="module-listing" ref="moduleListing">
                    {toRender}
                </ul>
            </div>);
    },

    onModuleItemClick: function (module) {
        if(!this.props.toAllowActivitySelection){
            this.props.onModuleSelection(module)
        }
        if(this.props.loadingState === 0) {
        } else if (this.props.openArtifactViewDirectly) {
            this.setSelectedArtifact(module,Skilltron.model.Artifact.ViewSource.SEARCH);
        }
        else {
            this.renderModuleDetails(module);
        }
    },

    isAnyActivitySelected: function (moduleId) {
        var selectedActivityCollection = Skilltron.app.StaticDataHelper.getDataFromCache("selectedActivityCollection") || [];
        var isAnyActivitySelected = selectedActivityCollection.find(function(data){
            return data.moduleId === moduleId
        });
        return !!isAnyActivitySelected;
    },

    closeArtifact: function(){
        this.setState({
            selectedArtifact: null,
            viewSource: Skilltron.model.Artifact.ViewSource.SEARCH
        });
    },

    renderModuleDetails: function (module) {
        if(Skilltron.model.User.isLearner(this.props.userContext) || this.props.toAllowActivitySelection || (this.props.includeFiltersInResponse && module.isAccessible)) {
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
                                                                                    toAllowActivitySelection={this.props.toAllowActivitySelection}
                                                                                    includeFiltersInResponse={this.props.includeFiltersInResponse}
                                                                                    hideEnrollBtn={this.props.hideEnrollBtn}
                                                                                    viewSource={Skilltron.model.Artifact.ViewSource.SEARCH}
                                                                                    isLearnerSearchView={this.props.isLearnerSearchView}/>
                    </SkilltronUI.util.LocalizedOverlay>
                )
            });
        }
    },

    setSelectedArtifact: function(artifact, viewSource){
        this.setState({
            selectedArtifact: artifact,
            artifactViewSource: viewSource
        }, function () {
            var disprzSkillIdFilterObj = this.props.selectedFilters.find(function(filter) {
                return filter.fieldName === "disprz_skill_ids";
            });
            var appliedDisprzSkillIdsFilter = ((disprzSkillIdFilterObj || {}).options || []).map(function(skillFilter) {
                return parseInt(skillFilter.value);
            });
            Skilltron.app.AppHelper.openArtifact(artifact, viewSource, false, this.props.canMapArtifactsToSkillId, appliedDisprzSkillIdsFilter.contains(artifact.disprzSkillId));
        });
    },

    updateModuleState: function (module) {
        if(module.isArtifact()){
            this.setState({
                artifactModuleId: module.moduleId
            });
            return;
        }
        this.props.onEnrollment(module);
    }

});
