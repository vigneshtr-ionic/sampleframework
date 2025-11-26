import { TrainerSearchTabsV2 } from "../../model/enum/TrainerSearchTabsV2";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.searchV2");


SkilltronUI.view.searchV2.TrainerSearchWidgetV2 = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        moduleSearchText: React.PropTypes.string,
        isJourneyPage: React.PropTypes.bool,
        currentItem : React.PropTypes.object,
        moduleIds : React.PropTypes.array,
        showFirst : React.PropTypes.array,
        user: React.PropTypes.object,
        selectedFilters: React.PropTypes.array,
        currentTabId: React.PropTypes.number,
        hideTabs: React.PropTypes.bool,
        showFilter: React.PropTypes.bool,
        hideCheckbox: React.PropTypes.bool,
        allowedLearningTypes: React.PropTypes.array,
        selectModulesForStandardJourney:  React.PropTypes.bool,
        selectedLearningItems: React.PropTypes.array,
        moduleIdsToExclude: React.PropTypes.array,
        filterOptionsToBeDisabled: React.PropTypes.array,
        learningItemTab: React.PropTypes.number,
        showOnlySelectedLearningItemTab: React.PropTypes.bool,
        excludeRetiredModules: React.PropTypes.bool
    },

    getDefaultProps: function() {
        return {
            ctrCls: '',
            moduleSearchText: '',
            isJourneyPage: null,
            currentItem: {},
            moduleIds: [],
            showFirst: [],
            user: {},
            selectedFilters: [],
            currentTabId: TrainerSearchTabsV2.LEARNING_ITEM,
            hideTabs: null,
            showFilter: null,
            allowedLearningTypes: [],
            selectModulesForStandardJourney: null,
            selectedLearningItems: [],
            moduleIdsToExclude: [],
            filterOptionsToBeDisabled: [],
            learningItemTab: 0,
            showOnlySelectedLearningItemTab: null,
            excludeRetiredModules: null
        };
    },

    view : function(){
        return (
            <search-wrapper allTerminologies={JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology())} >
                <trainer-search-widget  
                    ref="newSearchWidget"
                    id="new-search-widget"
                    key={this.props.moduleSearchText}
                    term={this.props.moduleSearchText || "*"}
                    baseUrl={Skilltron.app.AppHelper.getSearchServiceUrl("")}
                    modularAPIUrl={Skilltron.app.AppHelper.getModularMonolithApiUrl("")}
                    token={Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}
                    hideTabs={this.props.hideTabs}
                    showFilter={this.props.showFilter}
                    currentTabId={this.props.currentTabId}
                    isJourneyPage={this.props.isJourneyPage}
                    hideCheckbox={this.props.hideCheckbox}
                    selectModulesForStandardJourney={this.props.selectModulesForStandardJourney}
                    user={JSON.stringify(this.props.user)}
                    showFirst={JSON.stringify(this.props.showFirst)}
                    moduleIds={JSON.stringify(this.props.moduleIds)}
                    skillItem={JSON.stringify(this.props.currentItem)}
                    selectedFilters={JSON.stringify(this.props.selectedFilters)}
                    moduleIdsToExclude={JSON.stringify(this.props.moduleIdsToExclude)}
                    allowedLearningTypes={JSON.stringify(this.props.allowedLearningTypes)}
                    selectedLearningItems={JSON.stringify(this.props.selectedLearningItems)}
                    filterOptionsToBeDisabled={JSON.stringify(this.props.filterOptionsToBeDisabled)}
                    learningItemTab={this.props.learningItemTab}
                    showOnlySelectedLearningItemTab={this.props.showOnlySelectedLearningItemTab ? true : null}
                    excludeRetiredModules={this.props.excludeRetiredModules ? true : null}
                />
            </search-wrapper>
        )
    },

    render: function () {
        return this.view();
    },
})

