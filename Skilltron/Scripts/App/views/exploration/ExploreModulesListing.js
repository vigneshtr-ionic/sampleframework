Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.explore");

SkilltronUI.view.explore.ExploreModuleListing = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        showSkillInfo: React.PropTypes.bool,
        skillName: React.PropTypes.string,
        modules: React.PropTypes.array.isRequired,
        isInResultsMode: React.PropTypes.bool,
        listHeading: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        rowsToShow: React.PropTypes.number,
        recordsToShow: React.PropTypes.number,
        loadingState: React.PropTypes.number,
        onEnrollment: React.PropTypes.func,
        onModuleOpen: React.PropTypes.func,
        onLoadMoreResults: React.PropTypes.func,
        isJourneyMode: React.PropTypes.bool,
        toBeAddedButtonLabel: React.PropTypes.string,
        alreadyAddedButtonLabel: React.PropTypes.string,
        addedModuleIdCollection: React.PropTypes.array,
        toAllowActivitySelection: React.PropTypes.bool,
        includeFiltersInResponse:React.PropTypes.bool,
        isLearnerSearchView: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            skillName: "",
            ctrCls: "",
            listHeading: "",
            showSkillInfo: false,
            isInResultsMode: false,
            rowsToShow: 1,
            recordsToShow: 0,
            onEnrollment: Utils.emptyFn,
            onModuleOpen: Utils.emptyFn,
            onLoadMoreResults: Utils.emptyFn,
            isJourneyMode:false,
            toBeAddedButtonLabel:"",
            alreadyAddedButtonLabel:"",
            addedModuleIdCollection:[],
            toAllowActivitySelection: false,
            includeFiltersInResponse: false,
            isLearnerSearchView: false
        };
    },

    getInitialState: function () {
        return {
            itemCountPerRow: 0,
            rowNumber: this.props.rowsToShow,
            recordsShownCount: this.props.recordsToShow
        };
    },

    componentDidMount: function () {
        if (this.state.recordsShownCount) {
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

        var toRender = [],
            itemsToShow = Math.min(this.getCountOfItemsToShow(), this.props.modules.length);
        this.props.modules.forEach(function (moduleObject, i) {
            if (i >= itemsToShow) {
                return;
            }
			var module = new Skilltron.model.skill.LearnerSkillModule(moduleObject);
			module.isEnrolledInSkill = moduleObject.isEnrolledInSkill;
            switch (module.moduleType) {
                case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                case Skilltron.model.skill.SkillModule.ModuleTypes.ARTIFACT:
                    toRender.push(
                        <SkilltronUI.view.exploration.ModuleExplorationItemView key={module.moduleId}
                                                                                user={this.props.user}
                                                                                userContext={this.props.userContext}
                                                                                moduleData={module}
                                                                                toAllowActivitySelection={this.props.toAllowActivitySelection}
                                                                                isJourneyMode={this.props.isJourneyMode}
                                                                                showSkillInfo={this.props.showSkillInfo}
                                                                                toBeAddedButtonLabel = {this.props.toBeAddedButtonLabel}
                                                                                alreadyAddedButtonLabel = {this.props.alreadyAddedButtonLabel}
                                                                                isSelected={this.props.addedModuleIdCollection.contains(module.moduleId) || this.isAnyActivitySelected(module.moduleId)}
                                                                                includeFiltersInResponse={this.props.includeFiltersInResponse}
                                                                                onModuleItemClick={this.props.loadingState === 0 ? Utils.emptyFn : this.renderModuleDetails}
                                                                                getModuleDetails={this.getModuleDetails}/>
                    );
                    break;
            }
        }, this);

        var groupItemName = this.props.modules.length === 1 ? S.getLocaleText("common.module") : S.getLocaleText("common.modules");

        return (
            <Scrollbars onScroll={this.onModulesScroll}>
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
                </div>
            </Scrollbars>);
    },

    onModulesScroll: function () {
        var wrapperEl = event.target;
        var allItemsShown = this.getCountOfItemsToShow() >= this.props.modules.length;
        if((wrapperEl.scrollTop + wrapperEl.offsetHeight + 50) >= wrapperEl.scrollHeight && !allItemsShown && !this.state.isLoadingMoreData){
            this.showMore();
        }
    },

    isAnyActivitySelected: function (moduleId) {
        var selectedActivityCollection = Skilltron.app.StaticDataHelper.getDataFromCache("selectedActivityCollection") || [];
        var isAnyActivitySelected = selectedActivityCollection.find(function(data){
            return data.moduleId === moduleId
        });
        return !!isAnyActivitySelected;
    },

    showMore: function () {
        var newState = {};
        if (this.state.recordsShownCount) {
            newState.recordsShownCount = this.state.recordsShownCount + this.props.recordsToShow;
        } else {
            newState.rowNumber = this.state.rowNumber + this.props.rowsToShow;
        }
        this.setState(newState, function () {
            var resultsShownCount = Math.min(this.getCountOfItemsToShow(), this.props.modules.length);
            this.props.onLoadMoreResults(this.state.rowNumber, resultsShownCount);
        });
    },

    getCountOfItemsToShow: function () {
        return this.state.recordsShownCount || (this.state.itemCountPerRow * this.state.rowNumber);
    },

    renderModuleDetails: function (module) {
        var extraCls = (this.props.isJourneyMode && !this.props.includeFiltersInResponse) ? "journey-mode" : "";
        Skilltron.app.AppHelper.storeModuleId(module.moduleId);
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay {0}".format(extraCls)}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={module}
                                                                                onEnrolled={this.updateModuleState}
                                                                                userContext={this.props.userContext}
                                                                                onModuleOpen={this.props.onModuleOpen}
                                                                                toAllowActivitySelection={this.props.toAllowActivitySelection}
                                                                                includeFiltersInResponse={this.props.includeFiltersInResponse}
                                                                                user={this.props.user}
                                                                                isLearnerSearchView = {this.props.isLearnerSearchView}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    updateModuleState: function () {
        this.props.onEnrollment();
    }

});
