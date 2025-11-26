import CorpProgramsView from "../programs/CorpProgramsView";
import CorpSkillsView from "../skills/CorpSkillsView";
import {setRefreshProgram} from "../../redux/actions/program/ProgramActions";
import {setRefreshSkill} from "../../redux/actions/skill/SkillActions";
import {setRefreshModule} from "../../redux/actions/module/ModuleActions";
import {connect} from "react-redux";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration");

const TrainerSearchResultsView = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        searchText: React.PropTypes.string,
        //promise object
        moduleSearchPromise: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            searchText: ""
        };
    },

    getInitialState: function () {
        return {
            isSearchPerformed: false,
            searchResult: {},
            viewType: {
                value: "all",
                label: S.getLocaleText("trainerView.sortOptions.allResultsLabel")
            },
            viewMode: 1,
            showOverlay: false,
            permissionDenied: false,
            selectedFilters: {}
        }
    },

    componentDidMount: function () {
        const filterValues = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_SEARCH_RESULT_FILTERS);
        const parsedFilters = filterValues ? JSON.parse(filterValues) : {};
        const sessionSearchText = parsedFilters?.searchText || "";
        const filters = (sessionSearchText !== "" && sessionSearchText == this.props.searchText) ? parsedFilters : {};
        this.setState({
            selectedFilters: filters || {}
        })
        this.props.moduleSearchPromise.then(this.updateSearchResult).catch(function (err) {
            console.error(err)
        });
    },

    componentWillUnmount () {
        const filters = {
            ...this.state.selectedFilters,
            searchText: this.props.searchText
        };
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_SEARCH_RESULT_FILTERS, JSON.stringify(filters));
    },

    updateSelectedFilter (value) {
        const viewMode = this.state.viewMode;
        this.setState({
            selectedFilters: {
                ...this.state.selectedFilters, 
                [viewMode] : {
                    ...this.state.selectedFilters[viewMode],
                    ...value
                }
            }
        })
    },

    renderTabs: function () {
        var searchResult = this.state.searchResult;
        var tabs = [{
            iconCls: "-",
            name: "{0} ({1})".format(S.getLocaleText("common.modules"), searchResult.moduleSearchCount),
            ctrCls: "self-paced-tab",
            active: this.state.viewMode === 1,
            disabled: searchResult.moduleSearchCount === 0,
            data: 1
        }, {
            iconCls: "-",
            name: "{0} ({1})".format(S.getLocaleText("trainerView.searchResultView.modulesWithActivityMatchLabel"), searchResult.moduleWithActivitySearchCount),
            ctrCls: "self-paced-tab",
            active: this.state.viewMode === 2,
            disabled: searchResult.moduleWithActivitySearchCount === 0,
            data: 2
        }, {
            iconCls: "-",
            ctrCls: "self-paced-tab",
            name: "{0} ({1})".format(S.getLocaleText("common.conditionalSkills"), searchResult.skillSearchCount),
            active: this.state.viewMode === 3,
            disabled: searchResult.skillSearchCount === 0,
            data: 3
        }, {
            iconCls: "-",
            ctrCls: "self-paced-tab",
            name: "{0} ({1})".format(S.getLocaleText("common.programs"), searchResult.programSearchCount),
            active: this.state.viewMode === 4,
            disabled: searchResult.programSearchCount === 0,
            data: 4
        }];
        return (
            <TabbedComponent
                ctrCls="col-xs-12 new-tabs-container"
                tabs={tabs} onTabSelection={this.changeTab}/>);
    },

    changeTab: function (tabIndex, viewMode) {
        let me = this;
        this.setState({
            viewMode: viewMode,
        }, function () {
            me.refreshDataWhenTabChange(viewMode);
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_SEARCH_RESULT_VIEW_MODE, viewMode);
        });
    },

    refreshDataWhenTabChange(viewMode) {
        if (viewMode === 3) {
            this.refreshSkillsTab();
        } else if (viewMode === 4) {
            this.refreshProgramTab();
        }
    },

    refreshProgramTab() {
        this.props.setRefreshProgram({
            refreshProgram: true
        })
    },

    refreshSkillsTab() {
        this.props.setRefreshSkill({
            refreshSkill: true
        })
    },

    clearCacheOnSkillMasterListScreens() {
        Skilltron.app.AppHelper.clearTrainerSearchSession();
        this.props.setRefreshProgram({
            refreshProgram: true
        })
        this.props.setRefreshSkill({
            refreshSkill: true
        })
        this.props.setRefreshModule({
            refreshModule: true
        })
    },

    render: function () {
        var toRender = "";
        var searchResult = this.state.searchResult;
        var noMatchingResult = searchResult.moduleSearchCount === 0 && searchResult.skillSearchCount === 0 && searchResult.skillSearchCount === 0;
        if (this.state.isSearchPerformed && !noMatchingResult) {
            toRender = (
                <div className="trainer-search-view v-span-viewport-below-top-bar ">
                    <SkilltronUI.util.BackNavigationControl ctrCls={"hierarchy-back-button back-btn"}
                                                            onGoBackCallback={this.clearCacheOnSkillMasterListScreens}/>
                    <Scrollbars>
                        <div className="results-container">
                            <div className="search-title">
                                <div
                                    className="text">{S.getLocaleText("trainerView.searchResultView.showingSearchResultForText")}
                                    <span
                                        className="search-text">"{this.props.searchText}" ({this.getCountOfSearchResults()})</span>
                                </div>
                            </div>
                            <div className="search-results-content">
                                {this.renderTabs()}
                                {this.state.viewMode === 1 && this.renderModules()}
                                {this.state.viewMode === 2 && this.renderModulesWithActivityMatch()}
                                {this.state.viewMode === 3 && this.renderSkills()}
                                {this.state.viewMode === 4 && this.renderPrograms()}
                            </div>
                        </div>
                    </Scrollbars>
                </div>);
        } else if (noMatchingResult) {
            toRender = this.renderNoMatchingResults();
        } else {
            toRender = (<SkilltronUI.util.EmptyDataView ctrCls={"programs-empty-view " + this.props.ctrCls}
                                                        iconCls={"icon-skill-loading"}
                                                        displayMsg={S.getLocaleText("trainerView.searchResultView.fetchingMsg")}/>);
        }
        return toRender;
    },

    updateSearchResult: function (searchResult) {
        let me = this;
        var viewMode = 1;
        var trainerSearchResultViewMode = JSON.parse(sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_SEARCH_RESULT_VIEW_MODE));
        if (searchResult.moduleSearchCount > 0) {
            // do nothing
        } else if (searchResult.moduleWithActivitySearchCount > 0) {
            viewMode = 2;
        } else if (searchResult.skillSearchCount > 0) {
            viewMode = 3;
        } else if (searchResult.programSearchCount > 0) {
            viewMode = 4;
        } else {
            // do nothing
        }
        this.setState({
            searchResult: searchResult,
            isSearchPerformed: true,
            viewMode: trainerSearchResultViewMode === 0 ? viewMode : trainerSearchResultViewMode
        }, function () {
            me.refreshDataWhenTabChange(me.state.viewMode);
            Skilltron.app.StaticDataHelper.setDataInCache("toRefreshTrainerSearchResult", false);
        });
    },

    renderPrograms: function () {
        return (
            <CorpProgramsView
                user={this.props.user}
                userContext={this.props.userContext}
                includeFiltersInResponse={true}
                programSearchText={this.props.searchText}
                updateSelectedFilter={this.updateSelectedFilter}
                selectedFilters={this.state.selectedFilters[this.state.viewMode] || {}}
                isTrainerSearchView={true}
            />
        );
    },

    renderSkills: function () {
        return (
            <CorpSkillsView
                user={this.props.user}
                userContext={this.props.userContext}
                includeFiltersInResponse={true}
                skillSearchText={this.props.searchText}
                onSkillDelete={this.updateSkillCount}
                updateSelectedFilter={this.updateSelectedFilter}
                selectedFilters={this.state.selectedFilters[this.state.viewMode] || {}}
                isTrainerSearchView={true}
            />
        );
    },

    updateSkillCount: function () {
        var searchResult = this.state.searchResult;
        searchResult.skillSearchCount -= 1;
        this.setState({
            searchResult: searchResult
        })
    },

    renderModules: function () {
        var content = <div className={"trainer-search-container module-search-results-view"}>
            <div className="explore-preview-container below-search-header">
                <SkilltronUI.view.JourneyModuleListingView
                    user={this.props.user}
                    ctrCls="col-md-12 col-lg-12"
                    userContext={this.props.userContext}
                    moduleSearchText={this.props.searchText}
                    includeFiltersInResponse={true}
                    isTrainerSearchView={true}
                    updateSelectedFilter={this.updateSelectedFilter}
                    selectedFilters={this.state.selectedFilters[this.state.viewMode] || {}}
                />
            </div>
        </div>;
        return (
            <div className="modules-section search-result-section">
                {content}
            </div>

        );

    },

    renderModulesWithActivityMatch: function () {
        var content = <div className={"trainer-search-container module-search-results-view"}>
            <div className="explore-preview-container below-search-header">
                <SkilltronUI.view.JourneyModuleListingView
                    user={this.props.user}
                    ctrCls="col-md-12 col-lg-12"
                    userContext={this.props.userContext}
                    moduleSearchText={this.props.searchText}
                    isActivitySearch={true}
                    includeFiltersInResponse={true}
                    isTrainerSearchView={true}
                    updateSelectedFilter={this.updateSelectedFilter}
                    selectedFilters={this.state.selectedFilters[this.state.viewMode] || {}}
                />
            </div>
        </div>;
        return (
            <div className="modules-section search-result-section">
                {content}
            </div>

        );

    },

    renderNoMatchingResults: function () {
        return (
            <div className="trainer-search-view v-span-viewport-below-top-bar ">
                <SkilltronUI.util.BackNavigationControl ctrCls={"hierarchy-back-button back-btn"}/>
                <Scrollbars>
                    <div className="results-container">
                        <div className="search-title">
                            <div
                                className="text">{S.getLocaleText("trainerView.searchResultView.noResultsMatchingText")}</div>
                        </div>
                    </div>
                </Scrollbars>
            </div>
        )
    },

    isSkillMaster: function () {
        return Skilltron.model.User.isTeacher(this.props.userContext);
    },

    getCountOfSearchResults: function () {
        var searchResult = this.state.searchResult;
        return searchResult.moduleSearchCount + searchResult.moduleWithActivitySearchCount + searchResult.skillSearchCount + searchResult.programSearchCount;
    }

});

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshProgram: (data) => dispatch(setRefreshProgram(data)),
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data)),
    setRefreshModule: (data) => dispatch(setRefreshModule(data))
})

SkilltronUI.view.exploration.TrainerSearchResultsView = connect(null, mapDispatchToProps)(TrainerSearchResultsView);
