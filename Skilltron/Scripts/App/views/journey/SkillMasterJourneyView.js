import {JourneyCreatedByFilter} from "./components/JourneyCreatedByFilter";
import ListType from "../../model/searchAndFilter/ListType";
import {JourneyFilterType} from "../../model/Journey/JourneyFilterType";
import {
    canChangeCreatedByFilter,
    getSearchResultText,
    getTotalCountByFilter,
    journeyTypeOptions,
    replaceOthersWithAllIfNoPermission
} from "../../helpers/JourneyHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");
SkilltronUI.view.SkillMasterJourneyView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.OptimizedListingMixin],

    propTypes: {
        user: React.PropTypes.object,
        ctrCls: React.PropTypes.string,
        userContext: React.PropTypes.number,
        onJourneyOpen: React.PropTypes.func,
        onJourneyClose: React.PropTypes.func,
        breadCrumbRenderer: React.PropTypes.func,
        viewState: React.PropTypes.number,
        currentJourneyId: React.PropTypes.number,
        openViewState: React.PropTypes.number,
        isCurrentJourneyReadOnly: React.PropTypes.bool
    },


    getInitialState: function () {

        var sortBy = journeyTypeOptions()[0];

        return {
            viewState: this.props.viewState || 1, // 1 - Listing View 2 - Detailed View
            journeyList: [],
            currentJourneyId: this.props.currentJourneyId || 0,
            ctrCls: "",
            openViewState: this.props.openViewState || Skilltron.model.Journey.Tabs.STANDARD_CONFIG,
            searchText: "",
            searchFieldText: "",
            sortBy: sortBy,
            tags: [],
            showTag: false,
            offset: 0,
            pageSize: 25,
            isInititalCall: true,
            isAllRecordsLoaded: true,
            selectedDefaultFilters: [],
            isFilterAndSearched: false,
            totalCount: 0,
            fetchingNewJourneys: false,
            isSearchExpanded: false,
            isIntiallyLoadedWithRecord: false,
            createdBy: ListType.ONLY_ME,
            onlyMeCount: 0,
            othersCount: 0,
            searchCount: 0
        };
    },

    getDefaultProps: function () {
        return {
            breadCrumbRenderer: Utils.emptyFn,
            onJourneyOpen: Utils.emptyFn,
            onJourneyClose: Utils.emptyFn,
            isCurrentJourneyReadOnly: false
        };
    },
    getEssentialListDims: function () {
        return {
            listItemWidth: 250 + 16,
            listItemHeight: 360 + 20,
            listTop: 90
        };
    },

    onListingContainerReady: function () {
        if (this.state.viewState === 1) {
            this.getJourneyList();
        } else if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            })
        }

    },


    getContainerRef: function () {
        return this.refs.panelCtr;
    },

    getMockJourneys: function () {
        var mockJourneys = [];
        for (var i = 1; i < 20; i++) {
            mockJourneys.push(new Skilltron.model.Journey({
                journeyId: i,
                journeyName: "mock journey name"
            }));
        }
        return mockJourneys;
    },

    showFetchingMessage: function () {
        return this.renderJourneyListing(true);
    },

    showEmptyData: function () {
        if (this.state.viewState === 2) {
            return this.renderJourneyDetail();
        }
        return this.renderJourneyListing(false);
    },

    showData: function () {
        var toRender = "";
        if (this.state.viewState === 1) {
            return this.renderJourneyListing(false);
        } else if (this.state.viewState === 2) {
            toRender = this.renderJourneyDetail();
        }
        return toRender;
    },

    renderJourneyListing: function (isLoading) {
        var style = {};
        var sidePadding = {};
        var journeyList = isLoading ? this.getMockJourneys() : this.state.journeyList;
        journeyList.sort(function (j1, j2) {  // Order journeys alphabetically before rendering
            var name1 = j1.name.toLowerCase().trim(), name2 = j2.name.toLowerCase().trim();
            return name1.toLowerCase() < name2.toLowerCase() ? -1 : (name1.toLowerCase() > name2.toLowerCase() ? 1 : 0);
        });
        if (this.state.sidePadding) {
            style.width = "calc(100% - {0}px)".format(this.state.sidePadding * 2);
            style.margin = "0 {0}px".format(this.state.sidePadding);
            sidePadding.padding = "0 {0}px".format(this.state.sidePadding);
        }
        return (
            <div className={" master-journeys-list"} ref={"panelCtr"}>
                <div className="panel-header" style={style}>
                    {this.props.breadCrumbRenderer()}
                </div>
                <div className={"corp-panel-header"} style={style}>
                    {this.renderSearchForm()}
                    <div className="journey-header-right-view">
                        {this.renderCreatedByFilter()}
                        {this.props.user.isAdaptiveJourneyEnabled() && this.renderSortBy()}
                        {this.canCreateJourney() &&
                            <AppButton buttonLabel={S.getLocaleText("skillDetailedView.journey.createJourneyMsg")}
                                       buttonCls="action create-journey-btn"
                                       clickHandler={this.showJourneyCreation}/>}
                    </div>
                </div>
                {this.renderSearchResultsMessage(sidePadding)}
                {this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY ?
                    <div className={"empty-parent-container"}>
                        {this.renderEmptyView(sidePadding)}
                    </div> :
                    this.renderJourneysList(journeyList, sidePadding)}
            </div>
        );
    },

    countSummary: function () {
        const {onlyMeCount, othersCount, totalCount, searchCount} = this.state;
        return {onlyMeCount, othersCount, totalCount, searchCount};
    },

    selectSortBy: function (option) {
        const createdBy = replaceOthersWithAllIfNoPermission(this.state.createdBy, this.props.user, option.value)
        this.setState({
            sortBy: option,
            createdBy,
            offset: 0
        }, this.getJourneyData.bind(null, false));
    },

    renderSortBy: function () {
        var dropDownOptions = journeyTypeOptions();
        return (
            <SelectControl
                className={"sort-by-filter journey-dropdown"}
                placeholder={S.getLocaleText("trainerView.sortOptions.allJourneys")}
                value={this.state.sortBy}
                options={dropDownOptions}
                onChange={this.selectSortBy}
                clearable={false}
                searchable={false}
                aria-expanded={false}
            />
        );
    },

    onChangeFilter: function (option) {
        this.setState({
            createdBy: option.value
        }, () => this.getJourneyData(false));
    },

    renderCreatedByFilter: function () {
        const {loadingState, createdBy, sortBy} = this.state;
        const {user} = this.props;
        const isLoading = loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        const journeyType = sortBy?.value || JourneyFilterType.ALL;
        return (
            <JourneyCreatedByFilter
                isLoading={isLoading}
                user={user}
                createdBy={createdBy}
                countSummary={this.countSummary()}
                onChangeFilter={this.onChangeFilter}
                journeyType={journeyType}
            />
        )
    },

    hideTags: function (e) {
        e.stopPropagation();
        this.setState({
            isSearchExpanded: false,
            showTag: false
        })
    },

    viewTags: function (e) {
        e.stopPropagation();
        this.setState({
            isSearchExpanded: true,
            showTag: true
        })
    },

    renderSearchForm: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        return <div className="search-filter-container learner-search-widget" onBlur={this.hideTags}
                    onFocus={this.viewTags}>
            <SkilltronUI.util.ExpandingSearchBox
                key={"journey"}
                value={this.state.searchFieldText}
                isLoading={isLoading}
                onChange={this.onSearchTextChange}
                placeholder={S.getLocaleText("skillDetailedView.journey.searchJourneys")}
                onSearchSubmit={this.triggerSearch.bind(null, false)}
                isExpanded={this.state.isSearchExpanded}
                noCollapse={!isLoading}
                onKeyDown={this.handleSearchKeyDown}
            />
            {this.renderJourneyTagFilter()}
        </div>
    },

    handleSearchKeyDown: function (e) {
        if (e.keyCode === 13) {
            this.triggerSearch(false);
        }
    },

    renderSearchFilterEmptyView: function (sidePadding) {
        return (<div style={sidePadding} className={"empty-container"}>
            <SkilltronUI.util.SlickImage ctrCls="journey-noresults-image"
                                         imageUrl={"Images/NoResultsFound.svg"}/>
            <div
                className="journey-noresults-msg">{S.getLocaleText("skillDetailedView.journey.searchEmpty")}</div>
        </div>);
    },

    renderJourneyNotCreatedView: function () {
        return (<SkilltronUI.util.EmptyDataView ctrCls={"position-relative " + this.props.ctrCls}
                                                iconCls="icon-buzz-bubbles"
                                                displayType={S.getLocaleText("common.journey")}
                                                displayAddBtn={true}
                                                helpVideoLink={Skilltron.model.PlatformHelpVideoLinks.TRAINER_JOURNEYS}
                                                onAdd={this.showJourneyCreation}/>)
    },

    renderEmptyView: function (sidePadding) {
        const {isIntiallyLoadedWithRecord} = this.state;
        if (isIntiallyLoadedWithRecord) {
            return this.renderSearchFilterEmptyView(sidePadding);
        }
        return this.renderJourneyNotCreatedView();
    },

    renderSearchResultsMessage: function (sidePadding) {
        const {searchCount, searchText, tags, showTag, createdBy} = this.state;
        const resultText = searchCount === 1 ? S.getLocaleText("common.result") : S.getLocaleText("common.results");
        const searchResultText = getSearchResultText(createdBy);
        if (this.state.searchText !== "") {
            return (
                <div style={sidePadding}>
                    <div
                        className={"search-results-message {0}".format(tags.length > 0 && showTag ? "align-left" : "")}>
                    <span
                        className="bold-content">"{searchCount}"</span> {resultText} {S.getLocaleText("common.foundForLbl")}
                        <span
                            className="bold-content">{` "${searchText}"`}</span> {S.getLocaleText("common.in")} {searchResultText}
                        <span className={"clear-search"}
                              onClick={this.handleSearchClear}
                              onMouseDown={this.stayDefaultFilterView}>{S.getLocaleText("common.clear")}</span>
                    </div>
                </div>
            );
        }
    },

    showHideTags: function (state) {
        this.setState({
            showTag: state
        })
    },

    onSearchTextChange: function (e) {
        e.preventDefault();
        e.stopPropagation();

        this.setState({
            searchFieldText: e.target.value,
            isSearchExpanded: true
        });
    },

    renderJourneyTagFilter: function () {
        if (this.state.showTag) {

            var defaultFilterContainer = [], tagFilters = [];
            if (this.state.tags.length > 0) {
                this.state.tags.forEach(function (tag, index) {
                    var isSelectedFilterContainsCurrentOption = false;
                    if (this.state.selectedDefaultFilters.length > 0) {
                        isSelectedFilterContainsCurrentOption = this.state.selectedDefaultFilters.find(function (filterOption) {
                            return filterOption.tagId === tag.tagId
                        });
                    }
                    var tagStatusCls = !!isSelectedFilterContainsCurrentOption ? " selected" : "";

                    var currentFilter = (
                        <span key={"{0}-{1}".format(tag.tagId, index)}
                              onClick={this.updateDefaultFilter.bind(this, tag)}
                              className={"option-label tag-type" + tagStatusCls}
                              title={tag.tagName}>
                        <span className="option-txt">{tag.tagName}</span>
                    </span>
                    );
                    tagFilters.push(currentFilter);
                }, this);
                defaultFilterContainer.push(
                    <div className={"filter {0}".format(tagFilters.length > 4 ? "multi-filter" : "")} key={1}>
                        <div className="filter-title">
                            {S.getLocaleText("skillDetailedView.journey.tags.filterByTags")}
                        </div>
                        <Scrollbars>
                            <div className="filter-options">
                                {tagFilters}
                            </div>
                        </Scrollbars>
                    </div>
                );
            }

            return (this.state.tags.length > 0) ?
                <div className="default-filter-container journey-tag-filter" onMouseDown={this.stayDefaultFilterView}>
                    {defaultFilterContainer}
                    <ul className="button-ctr">
                        <li className="app-button cta-button reset-btn"
                            onClick={this.resetSelectedDefaultFilters}>{S.getLocaleText("common.reset")}</li>
                        <li className="app-button search-btn"
                            onClick={this.searchWithFilters}>{S.getLocaleText("common.search")}</li>
                    </ul>
                </div> : "";
        }
    },

    stayDefaultFilterView: function (e) {
        e.preventDefault();
        e.stopPropagation();
    },

    updateDefaultFilter: function (tag, e) {
        e.preventDefault();
        e.stopPropagation();
        var selectedDefaultFilters = this.state.selectedDefaultFilters;
        var existingFilter = selectedDefaultFilters.find(function (filter) {
            return filter.tagId === tag.tagId
        });

        if (existingFilter) {
            selectedDefaultFilters.findAndRemove(function (filter) {
                return filter.tagId === tag.tagId
            });
        } else {
            selectedDefaultFilters.push(tag);
        }
        this.setState({
            selectedDefaultFilters: selectedDefaultFilters
        })

    },

    resetSelectedDefaultFilters: function () {
        if (this.state.selectedDefaultFilters.length > 0) {
            this.setState({
                selectedDefaultFilters: []
            }, function () {
                if (this.state.isFilterAndSearched) {
                    this.getJourneyData(false)
                    this.setState({
                        isFilterAndSearched: false,
                        isSearchExpanded: false
                    })
                }
            })
        }
    },

    searchWithFilters: function () {
        this.setState({
            isFilterAndSearched: this.state.selectedDefaultFilters.length > 0
        }, function () {
            this.triggerSearch(true)
        })
    },

    triggerSearch: function (isTriggerWithBTn, e) {
        if (e) {
            e.preventDefault();
            e.stopPropagation();
        }

        if (this.state.searchText != this.state.searchFieldText || isTriggerWithBTn) {
            this.setState({
                searchText: this.state.searchFieldText,
                isSearchExpanded: false
            })
            this.getJourneyData(null, false)
        }
    },

    showJourneyCreation: function () {
        this.setState({
            viewState: 2,
            openViewState: Skilltron.model.Journey.Tabs.STANDARD_CONFIG
        }, function () {
            this.props.onJourneyOpen(0, this.state.openViewState);
        });
    },

    backToJourneyList: function () {
        this.setState({
            viewState: 1,
            currentJourneyId: 0
        }, function () {
            this.props.onJourneyClose();
            this.getJourneyData(false);
            Skilltron.app.AppHelper.replaceUrl("/t/trainerprogramsview/journeys", true);
        });
    },

    getJourneyData: function (fromScroll) {
        if (!fromScroll) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
                isInititalCall: true,
                showTag: false,
                offset: 0
            }, this.getJourneyList);
        }
    },

    getJourneyList: function () {
        var me = this;
        var filterIds = "";
        filterIds = this.state.selectedDefaultFilters.map(function (item) {
            return item.tagId
        }).join(",");
        var param = {
            pageSize: 25,
            offset: this.state.offset,
            filterTagIds: filterIds,
            searchString: this.state.searchText.trim(),
            filter: this.state.sortBy ? this.state.sortBy.value : JourneyFilterType.ALL,
            createdBy: this.state.createdBy
        }
        var getJourneyDetailsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/trainer/journeys"),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(param),
            excludeCredentials: true,
            callback: function (responseText) {
                var journeyListing = JSON.parse(responseText);
                var journeyList = journeyListing.items.map(function (journeyItem) {
                    return new Skilltron.model.Journey(journeyItem);
                })
                const {totalCount, onlyMeCount, othersCount, searchCount} = journeyListing;
                const countSummary = {totalCount, onlyMeCount, othersCount, searchCount};
                const totalCountByFilter = getTotalCountByFilter(me.state.createdBy, countSummary, me.state.searchText);
                if (canChangeCreatedByFilter(me.state.createdBy, countSummary, me.state.searchText)) {
                    me.onChangeFilter({value: ListType.ALL})
                } else if (journeyListing.items.length > 0) {
                    if (me.state.isInititalCall) {
                        me.setState({
                            totalCount,
                            onlyMeCount,
                            othersCount,
                            searchCount
                        }, function () {
                            me.getTagsForJourney(journeyList);
                        })
                    } else {
                        if (me.state.offset == 0) {
                            var updatedOffset = me.state.offset + me.state.pageSize
                            me.setState({
                                journeyList: journeyList,
                                offset: updatedOffset,
                                isAllRecordsLoaded: totalCountByFilter <= updatedOffset,
                                fetchingNewJourneys: false,
                                showTag: false,
                                totalCount,
                                onlyMeCount,
                                othersCount,
                                searchCount,
                                isIntiallyLoadedWithRecord: true,
                                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                            });
                        } else {
                            journeyList = me.state.journeyList.concat(journeyList);
                            me.setState({
                                journeyList: journeyList,
                                offset: me.state.offset + me.state.pageSize,
                                isAllRecordsLoaded: totalCountByFilter <= me.state.offset,
                                fetchingNewJourneys: false,
                                showTag: false,
                                totalCount,
                                onlyMeCount,
                                othersCount,
                                searchCount,
                                isIntiallyLoadedWithRecord: true,
                                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                            });
                        }
                    }
                } else {
                    me.setState({
                        journeyList: journeyList,
                        isAllRecordsLoaded: true,
                        fetchingNewJourneys: false,
                        showTag: false,
                        totalCount,
                        onlyMeCount,
                        othersCount,
                        searchCount,
                        isIntiallyLoadedWithRecord: !(me.state.offset === 0 && me.state.sortBy.value === JourneyFilterType.ALL && me.state.createdBy === ListType.ONLY_ME && me.state.searchText === "" && me.state.selectedDefaultFilters.length === 0),
                        loadingState: me.state.offset == 0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    }, me.navigateToProgramPage);
                }

            }
        });
        getJourneyDetailsOperation.submitRequest();
    },

    getTagsForJourney: function (journeyList, fetchOnlyTags) {
        var me = this;
        var getAllTagsBasedonType = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journey/tags-mapping"),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var allTags = JSON.parse(data);
                var tagIds = [];
                allTags.forEach(function (tag) {
                    if (!tagIds.find(function (id) {
                        return id === tag.tagId
                    })) {
                        tagIds.push(tag.tagId)
                    }
                })
                var distinctTags = tagIds.map(function (tagId) {
                    return allTags.find(function (tag) {
                        return tag.tagId === tagId
                    })
                });
                if (fetchOnlyTags) {
                    var selectedDefaultFilters = me.state.selectedDefaultFilters;
                    var updatedDefaultFilter = selectedDefaultFilters.filter(function (filter) {
                        return distinctTags.some(function (tag) {
                            return tag.tagName === filter.tagName
                        })
                    })
                    if (me.state.selectedDefaultFilters.length > 0 && updatedDefaultFilter.length === 0) {
                        me.setState({
                            offset: 0,
                            tags: distinctTags,
                            selectedDefaultFilters: updatedDefaultFilter
                        }, function () {
                            me.getJourneyList()
                        })
                    } else {
                        me.setState({
                            tags: distinctTags,
                            selectedDefaultFilters: updatedDefaultFilter
                        })
                    }
                } else {
                    me.setState({
                        tags: distinctTags,
                        journeyList: journeyList,
                        offset: me.state.offset + me.state.pageSize,
                        isInititalCall: false,
                        isIntiallyLoadedWithRecord: true,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    });
                }
            }
        });
        getAllTagsBasedonType.submitRequest();
    },

    renderScrollLoadingSpinner: function () {
        var toRender = "";
        if (!this.state.isAllRecordsLoaded) {
            toRender = <SkilltronUI.util.LoadingMore/>;
        }

        return toRender;
    },

    onJourneyScroll: function (e) {
        const countSummary = this.countSummary()
        const totalCountByFilter = getTotalCountByFilter(this.state.createdBy, countSummary, this.state.searchText);
        if (!this.state.fetchingNewJourneys) {
            if (totalCountByFilter > this.state.offset) {
                this.setState({
                    fetchingNewJourneys: true
                }, function () {
                    this.getJourneyList();
                })
            } else {
                this.setState({
                    isAllRecordsLoaded: totalCountByFilter <= this.state.offset
                })
            }
        }
    },

    updateJourneyList: function (journeyData) {
        var journeyList = this.state.journeyList;
        var existingIndex = journeyList.findIndex(function (journey) {
            return journey.journeyId === journeyData.journeyId;
        });
        if (existingIndex !== -1) {
            journeyList[existingIndex] = journeyData;
        } else if (this.state.sortBy.value === JourneyFilterType.ALL || journeyData.journeyType === this.state.sortBy.value) {
            journeyList.push(journeyData);
        }
        this.setState({
            loadingState: journeyList.length > 0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
            isIntiallyLoadedWithRecord: true,
            journeyList: journeyList
        });
    },

    renderJourneyDetail: function () {
        return <SkilltronUI.view.JourneyView user={this.props.user} userContext={this.props.userContext}
                                             journeyId={this.state.currentJourneyId}
                                             journeyView={this.state.openViewState}
                                             isReadOnly={this.props.isCurrentJourneyReadOnly}
                                             key={this.state.currentJourneyId}
                                             onCancel={this.backToJourneyList}
                                             onJourneyCreation={this.updateJourneyList}
                                             showCreateSurvey={true}
                                             isMasterView={true}
                                             ctrCls={"v-span-viewport-below-top-bar gr-full-width " + this.props.ctrCls}

        />
    },

    renderJourneysList: function (journeyList, style) {
        var journeyListToRender = journeyList.map(function (journeyItem) {
            return (<SkilltronUI.view.JourneyItem key={journeyItem.journeyId}
                                                  user={this.props.user}
                                                  userContext={this.props.userContext} onEdit={this.openJourney}
                                                  journeyData={journeyItem}
                                                  getOptionsList={this.getOptionsForJourney}
                                                  isLoading={this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING}
            />);
        }, this);

        return (
            <Scrollbars onScroll={this.onJourneyScroll}>
                <div className="journey-listing-container full-height full-width" style={style}>
                    <ul className="master-journeys journey-list">
                        {journeyListToRender}
                    </ul>
                    {this.renderScrollLoadingSpinner()}
                </div>
            </Scrollbars>
        );
    },

    openJourney: function (journeyId, viewState) {
        var journeyToOpen = this.state.journeyList.find(function (journey) {
            return journey.journeyId === journeyId;
        });

        if (journeyToOpen) {
            var openViewState = Skilltron.model.Journey.Tabs.STANDARD_SEQUENCE;
            if (viewState) {
                openViewState = viewState;
            } else if (journeyToOpen.createdBy === this.props.user.userId) {
                var isCurrentJourneyReadOnly = journeyToOpen.isReadOnly;

                if (journeyToOpen.isReadOnly || (!journeyToOpen.isDraft() && journeyToOpen.moduleCount > 0)) {
                    openViewState = Skilltron.model.Journey.Tabs.STANDARD_AUDIENCE;
                } else if (journeyToOpen.moduleCount === 0) {
                    openViewState = Skilltron.model.Journey.Tabs.STANDARD_SEQUENCE;
                }
            } else {
                if (this.props.user.canViewAnalyticsOfOtherStandardJourneys() && (!this.props.user.canManageLearnersInOtherStandardJourneys() && !this.props.user.canEditOtherStandardJourneys())) {
                    openViewState = Skilltron.model.Journey.Tabs.STANDARD_ANALYTICS;
                } else if (this.props.user.canManageLearnersInOtherStandardJourneys() && (journeyToOpen.moduleCount > 0 || !this.props.user.canEditOtherStandardJourneys())) {
                    openViewState = Skilltron.model.Journey.Tabs.STANDARD_AUDIENCE;
                } else if (this.props.user.canEditOtherStandardJourneys()) {
                    openViewState = Skilltron.model.Journey.Tabs.STANDARD_SEQUENCE
                }
            }

            this.setState({
                currentJourneyId: journeyId,
                viewState: 2,
                openViewState: openViewState
            }, function () {
                this.props.onJourneyOpen(journeyId, openViewState, isCurrentJourneyReadOnly);
                Skilltron.app.AppHelper.replaceUrl(`/t/trainerprogramsview/journeys/${journeyId}`, true);
            });
        }
    },

    cloneJourney: function (journey) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.journeyCloning")});
        var param = {
            journeyId: journey.journeyId,
            trainerId: this.props.user.userId
        }
        var cloningJourneyOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journey/clone"),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(param),
            callback: function (responseText) {
                var clonedJourneyId = JSON.parse(responseText)
                Skilltron.app.AppHelper.hideLoadingMask();
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("skillDetailedView.journey.journeyClonedSuccessMsg").format(journey.name),
                    okButtonClickHandler: function () {
                        me.setState({
                            currentJourneyId: clonedJourneyId,
                            viewState: 2,
                            openViewState: Skilltron.model.Journey.Tabs.STANDARD_CONFIG
                        }, function () {
                            me.props.onJourneyOpen(clonedJourneyId, Skilltron.model.Journey.Tabs.STANDARD_CONFIG, false);
                            Skilltron.app.AppHelper.replaceUrl(`/t/trainerprogramsview/journeys/${clonedJourneyId}`, true);
                        });
                    }
                })

            }
        });
        cloningJourneyOperation.submitRequest();
    },

    canEditJourney: function (journey) {
        return journey.isAdaptiveJourney() || journey.createdBy === this.props.user.userId || this.props.user.canEditOtherStandardJourneys()
    },

    canDeletJourney: function (journey) {
        return journey.isAdaptiveJourney() || journey.createdBy === this.props.user.userId || this.props.user.canDeleteOtherStandardJourneys()
    },

    canCreateJourney: function () {
        return this.props.user.isAdaptiveJourneyEnabled() || this.props.user.canCreateStandardJourneys()
    },

    isCloneOptionDisabled: function (journey) {
        return journey.createdBy !== this.props.user.userId && this.props.user.allowedContexts.includes(Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR) && this.props.user.isRestrictedAdminUser();
    },


    getOptionsForJourney: function (currentJourney) {
        var optionsList = [];

        if (this.canEditJourney(currentJourney)) {
            optionsList.push(<li key="1" className="option-item list-group-item"
                                 onClick={this.openJourney.bind(null, currentJourney.journeyId, Skilltron.model.Journey.Tabs.STANDARD_CONFIG)}>{S.getLocaleText("common.edit")}</li>);
        }
        if (this.canDeletJourney(currentJourney)) {
            optionsList.push(<li key="2" className="option-item list-group-item"
                                 onClick={this.onDeletejourneyConfirmation.bind(null, currentJourney)}>{S.getLocaleText("common.delete")}</li>);
        }
        if (!currentJourney.isAdaptiveJourney() && this.props.user.canCreateStandardJourneys() && !this.isCloneOptionDisabled(currentJourney)) {
            optionsList.push(<li key="3" className="option-item list-group-item"
                                 onClick={this.cloneJourney.bind(null, currentJourney)}>{S.getLocaleText("skillDetailedView.listing.cloneText")}</li>);
        }

        return (
            <ul className={"options-list list-group"} ref="optionsList">
                {optionsList}
            </ul>
        )
    },

    onDeletejourneyConfirmation: function (journeyItemToDelete) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"new-delete-box delete-confirm-box"}
                                                                     messageText={S.getLocaleText("skillDetailedView.journey.journeyDeletionWarning")}
                                                                     noButtonText={"common.cancelButton"}
                                                                     yesButtonText={"common.delete"}
                                                                     onCancel={function () {
                                                                         Skilltron.app.AppHelper.hideUserAlert()
                                                                     }}
                                                                     onSubmit={this.onDeleteJourney.bind(null, journeyItemToDelete)}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        })
    },

    onDeleteJourney: function (journeyItemToDelete) {
        Skilltron.app.AppHelper.hideUserAlert();
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("personalisedJourney.deletingJourney")});
        var me = this;
        if (!journeyItemToDelete.isAdaptiveJourney()) {
            var deleteJourneyOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/deleteJourney/{0}".format(journeyItemToDelete.journeyId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function () {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.onDeleteJourneyUpdate(journeyItemToDelete.journeyId);
                }
            });
            deleteJourneyOperation.submitRequest();

        } else {
            var deleteJourneyOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/{0}".format(journeyItemToDelete.journeyId)),
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callType: Heuristix.AjaxCaller.MethodTypes.DELETE,
                callback: function () {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.onDeleteJourneyUpdate(journeyItemToDelete.journeyId);
                }
            });
            deleteJourneyOperation.submitRequest();
        }
    },

    onDeleteJourneyUpdate: function (journeyId) {
        var me = this;
        var journeyList = this.state.journeyList;
        journeyList.findAndRemove(function (journey) {
            return journey.journeyId === journeyId;
        });
        this.setState({
            journeyList: journeyList,
            isIntiallyLoadedWithRecord: (journeyList.length > 0) || me.state.selectedDefaultFilters.length > 0 || me.state.searchText !== "" || this.state.sortBy.value !== JourneyFilterType.ALL || this.state.createdBy !== ListType.ONLY_ME,
            loadingState: (journeyList.length > 0) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
        }, function () {
            me.getTagsForJourney([], true);
            me.navigateToProgramPage();
        });
    },

    navigateToProgramPage: function () {
        if (this.state.journeyList.length === 0 && !this.canCreateJourney()) {
            Skilltron.app.AppHelper.navigateToUrl("/t/trainerprogramsview/programs");
        }
    },

    handleSearchClear: function () {
        this.setState({
            searchFieldText: "",
            isSearchExpanded: false
        }, function () {
            if (this.state.searchText !== this.state.searchFieldText) {
                this.setState({
                    searchText: this.state.searchFieldText
                }, this.getJourneyData.bind(null, false))

            }
        });
    }
});
