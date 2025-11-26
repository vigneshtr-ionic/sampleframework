Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.buzz");

SkilltronUI.view.buzz.CorpBuzzPostListingView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.SessionPersisterMixin, SkilltronUI.mixin.LogglyMixin],
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        logInfo: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            programId: 0
        }
    },

    getInitialState: function () {
        var initialOtherFilters = this.getInitialOtherFilters();
        var sessionInitialState = this.getSessionInitialState();
        return {
            takeCount: 10,
            skipCount: 0,
            loadedAll: false,
            buzzPosts: [],
            currentBuzzType: 1,
            filterIds: [],
            initialLoad: true,
            fetchMore: false,
            isFilterPresent: false,
            selectedSortType: sessionInitialState.selectedSortType,
            isFilterApplied: initialOtherFilters.isFilterApplied,
            currentFilterIds: initialOtherFilters.currentFilterIds,
            relevanceFilters: initialOtherFilters.relevanceFilters,
            dateFilterType: initialOtherFilters.dateFilterType || 0,
            selectedFilters: sessionInitialState.selectedFilters,
            shareType: initialOtherFilters.shareType,
            filterTabs: Skilltron.model.BuzzPostItem.getBuzzPostFilterTabs(),
            buzzFilters: [],
            buzzFilterSections: [],
            filterkey: new Date().valueOf()

        }
    },

    //Mandatory method for SessionPersisterMixin
    getSessionStateVariableMap: function () {
        var map = {};
        map[Skilltron.app.StaticDataHelper.LearnerViewCachedItems.buzzWidget] = {
            "selectedSortType": {
                initialValue: {
                    value: 5,
                    label: S.getLocaleText("buzzView.sortOptions.recentlyPosted")
                }
            },
            "selectedFilters": {
                initialValue: {}
            }
        };
        return map;
    },

    onWidgetInView: function (widgetId) {
        if (widgetId === "buzzView") {
            if (!this.state.fetched) {
                this.getBuzzTypes();
            }
        }
    },

    componentDidMount: function () {
        Heuristix.appEvents.bind("corporateflow:learnerWidgetInView", this.onWidgetInView);
    },

    componentWillUnmount: function () {
        Heuristix.appEvents.unbind("corporateflow:learnerWidgetInView", this.onWidgetInView);
    },

    getBuzzTypes: function () {
        var me = this;
        this.setState({
            fetched: true
        });
        this.logInitialTime(this.props.user, this.props.logInfo);
        const serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/buzz/getBuzzPostTypes");
        var getBuzzPostTypesOperation = new Heuristix.AjaxCaller({
            serviceUrl,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                me.logLoadedTime({}, {level: 'Buzz Post Types', serviceUrl})
                data = JSON.parse(data);
                me.setState({
                    buzzTypes: data
                }, function () {
                    me.getBuzzFilters();
                });
            }
        });
        getBuzzPostTypesOperation.submitRequest();
    },

    getBuzzFilters: function () {
        var me = this;
        var params = {
            contextId: 0,
            programId: this.props.programId,
            contextIds: [],
            buzzType: 1,
            isDraftIncluded: false
        };
        me.logInitialTime(this.props.user, this.props.logInfo);
        const serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/buzz/getApplicableFiltersForBuzz");
        var getBuzzPostFilters = new Heuristix.AjaxCaller({
            serviceUrl,
            parameterString: JSON.stringify(params),
            callback: function (data) {
                me.logLoadedTime({}, {level: 'Buzz Filter', serviceUrl})
                data = JSON.parse(data);
                var buzzFilterSections = Object.assign([], me.state.buzzFilterSections);
                var buzzFilters = Object.assign([], me.state.buzzFilters);
                if (data[me.state.filterTabs[2].key3] && data[me.state.filterTabs[2].key3].length > 0) {
                    buzzFilterSections.push({
                        sectionId: me.state.filterTabs[2].sharetype,
                        title: me.state.filterTabs[2].name,
                        ctrCls: me.state.filterTabs[2].cls
                    });
                    data[me.state.filterTabs[2].key3].forEach(function (item) {
                        buzzFilters.push({
                            filterValueId: item[me.state.filterTabs[2].key1],
                            filterName: me.getFilterNameBasedOnDateType(item[me.state.filterTabs[2].key1]),
                            filterCount: item.filterCount,
                            filterSection: me.state.filterTabs[2].sharetype
                        })
                    });
                }

                if (data[me.state.filterTabs[3].key3] && data[me.state.filterTabs[3].key3].length > 0) {
                    buzzFilterSections.push({
                        sectionId: me.state.filterTabs[3].sharetype,
                        title: me.state.filterTabs[3].name,
                        ctrCls: me.state.filterTabs[3].cls
                    });
                    data[me.state.filterTabs[3].key3].forEach(function (item) {
                        buzzFilters.push({
                            filterValueId: item[me.state.filterTabs[3].key1],
                            filterName: Skilltron.model.BuzzPostItem.getRelevanceFilterLabel(item[me.state.filterTabs[3].key1]),
                            filterCount: item.filterCount,
                            filterSection: me.state.filterTabs[3].sharetype
                        })
                    });
                }

                if (data[me.state.filterTabs[0].key3] && data[me.state.filterTabs[0].key3].length > 0) {
                    buzzFilterSections.push({
                        sectionId: me.state.filterTabs[0].sharetype,
                        title: me.state.filterTabs[0].name,
                        ctrCls: me.state.filterTabs[0].cls
                    });
                    data[me.state.filterTabs[0].key3].forEach(function (item) {
                        buzzFilters.push({
                            filterValueId: item[me.state.filterTabs[0].key1],
                            filterName: item[me.state.filterTabs[0].key2],
                            filterCount: item.buzzCount,
                            filterSection: me.state.filterTabs[0].sharetype
                        })
                    })
                }

                if (data[me.state.filterTabs[1].key3] && data[me.state.filterTabs[1].key3].length > 0) {
                    buzzFilterSections.push({
                        sectionId: me.state.filterTabs[1].sharetype,
                        title: me.state.filterTabs[1].name,
                        ctrCls: me.state.filterTabs[1].cls
                    });
                    data[me.state.filterTabs[1].key3].forEach(function (item) {
                        buzzFilters.push({
                            filterValueId: item[me.state.filterTabs[1].key1],
                            filterName: item[me.state.filterTabs[1].key2],
                            filterCount: item.buzzCount,
                            filterSection: me.state.filterTabs[1].sharetype
                        })
                    })
                }
                me.setState({
                    buzzFilters: buzzFilters,
                    buzzFilterSections: buzzFilterSections
                }, function () {
                    me.getBuzzPosts();
                });
            }
        });
        getBuzzPostFilters.submitRequest();
    },

    getBuzzPosts: function (callback) {
        var me = this;
        me.logInitialTime(this.props.user, this.props.logInfo);
        var params = {
            programId: this.props.programId,
            userContext: this.props.userContext,
            contextId: 0,
            contextIds: this.state.currentFilterIds,
            relevanceFilters: this.state.relevanceFilters,
            shareType: this.state.shareType,
            takeCount: this.state.takeCount,
            skipCount: this.state.skipCount,
            latestBuzzId: 0,
            buzzType: 1,
            isDraftIncluded: false,
            dateFilterType: this.state.dateFilterType,
            sortType: this.state.selectedSortType.value
        };
        const serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/buzz/getBuzzPosts");
        const parameterString = JSON.stringify(params);
        var fetchBuzzPosts = new Heuristix.AjaxCaller({
            parameterString,
            serviceUrl,
            callback: function (data) {
                me.logLoadedTime({}, {
                    level: 'Buzz Post List',
                    serviceUrl,
                    parameterString
                })
                var response = JSON.parse(data),
                    buzzPosts = me.state.buzzPosts.map(function (item) {
                        if (!item.isMock) {
                            return item;
                        }
                    });
                if (response.userSkillRoleInfo) {
                    var skillPermissionIds = response.userSkillRoleInfo.permissions.map(function (p) {
                        return p.permissionId;
                    });
                    me.props.user.setSubjectLevelPermissions(skillPermissionIds);
                    me.props.user.setSubjectLevelPermissionsWithMeta(response.userSkillRoleInfo.permissions);
                }

                var buzzPostsData = response.buzzPosts;
                buzzPostsData.forEach(function (buzzPost) {
                    buzzPosts.push(new Skilltron.model.BuzzPostItem(buzzPost));
                });
                var newSkipCount = me.state.skipCount + me.state.takeCount;
                me.setState({
                    viewState: 1,
                    loadingState: buzzPosts.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    buzzPosts: buzzPosts,
                    isReorderRequired: true,
                    loadedAll: buzzPosts.length === response.totalBuzzCount,
                    skipCount: newSkipCount,
                    fetchMore: false
                }, function () {
                    if (me.state.initialLoad) {
                        me.setState({
                            initialLoad: false
                        });
                    }
                    me.renderBuzzView();
                });
            }
        });
        fetchBuzzPosts.submitRequest({
            scope: this,
            offlineNotAvailableHandler: function () {
                this.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.OFFLINE_NOT_AVAILABLE
                });
            }
        });
    },

    showFetchingMessage: function () {
        var buzzFeedPosts = this.getMockPosts()
        var isLoading = this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE;
        return (
            <div className={"widget-buzz-view"}>
                <div
                    className={"buzz-home-container position-relative full-height corp-buzz-posts-view" + this.props.ctrCls}>
                    <SkilltronUI.util.HorizontalScroller ctrCls="module-listing-scrolling-element" isLoading={isLoading}
                                                         callBackOnMore={this.getBuzzPosts}>
                        <ul className="buzz-feed-list-container" ref="buzzfeedlist">
                            {buzzFeedPosts}
                        </ul>
                    </SkilltronUI.util.HorizontalScroller>
                </div>
            </div>
        )
    },

    showOfflineNotAvailableMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"buzz-empty-view empty-buzz-ctr " + this.props.ctrCls}
                                            iconCls="icon-not-allowed"
                                            displayMsg={S.getLocaleText("buzzView.listing.offlineMode.unavailableMessage")}
                                            displayAddBtn={false}/>);
    },

    showEmptyData: function () {
        return (
            <div className={"widget-buzz-view"}>
                <div className="widget-empty-content-ctr">
                    <img className="widget-empty-content-image" src="Images/illustrations/buzzPostReplies.svg"/>
                    <div className={"widget-empty-content-msg"}>{S.getLocaleText("buzzView.emptyBuzzPost")}</div>
                </div>
                {this.state.showFilterOptions ? this.getFilters() : ""}
            </div>);
    },

    showData: function () {
        var toRender;
        var buzzFeedPosts = [];
        var buzzPosts = this.state.buzzPosts;
        var canSharePost = this.canSharePost();
        buzzPosts.forEach(function (buzzPost, i) {
            buzzFeedPosts.push(
                <SkilltronUI.view.corporate.buzz.CorpBuzzPostItem key={buzzPost.buzzPostId}
                                                                  buzz={buzzPost}
                                                                  buzzType={this.state.currentBuzzType}
                                                                  index={i}
                                                                  user={this.props.user}
                                                                  canShare={canSharePost}
                                                                  onShare={this.cloneBuzzAndShare}
                                                                  programId={this.props.programId}
                                                                  userContext={this.props.userContext}
                />);
        }, this);

        var mockBuzzPosts = this.state.fetchMore ? this.getMockPosts() : [];
        var isLoading = this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE;
        toRender = (
            <div className={"widget-buzz-view"}>
                <div
                    className={"buzz-home-container position-relative full-height corp-buzz-posts-view" + this.props.ctrCls}>
                    <SkilltronUI.util.HorizontalScroller ctrCls="module-listing-scrolling-element" isLoading={isLoading}
                                                         callBackOnMore={this.getMorebuzzPost}>
                        <ul className="col-sm-12 buzz-feed-list-container" ref="buzzfeedlist">
                            {buzzFeedPosts}
                            {mockBuzzPosts}
                        </ul>
                    </SkilltronUI.util.HorizontalScroller>
                </div>
                {this.state.showFilterOptions ? this.getFilters() : ""}
            </div>
        )
        return toRender;
    },

    getMockPosts: function () {
        var buzzPosts = this.getLoadingStateMockData();
        var buzzFeedPosts = [];
        buzzPosts.forEach(function (buzzPost, i) {
            buzzFeedPosts.push(
                <SkilltronUI.view.corporate.buzz.CorpBuzzPostItem key={buzzPost.buzzPostId} buzz={buzzPost}
                                                                  buzzType={this.state.currentBuzzType}
                                                                  buzzTypeCls={"mock"}
                                                                  index={i}
                                                                  isLoading={true}
                                                                  user={this.props.user}
                                                                  programId={this.props.programId}
                                                                  userContext={this.props.userContext}
                />);
        }, this);
        return buzzFeedPosts;
    },

    getMorebuzzPost: function () {
        if (!this.state.loadedAll) {
            this.setState({
                fetchMore: true
            }, this.getBuzzPosts);
        }
    },

    getLoadingStateMockData: function () {
        var buzzPosts = [];
        for (var i = 0; i < 8; i++) {
            var item = new Skilltron.model.BuzzPostItem({
                "buzzPostId": S.generateRandomNumber(5, true),
                "buzzPostContent": "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur."
            });
            buzzPosts.push(item);
        }
        return buzzPosts;
    },


    canSharePost: function () {
        var canShare = false, canAddPost = false;
        var currentBuzzType = this.state.buzzTypes.find(function (buzzType) {
            return buzzType.buzzPostTypeId === this.state.currentBuzzType;
        }, this);
        if (currentBuzzType && currentBuzzType.typeMeta) {
            var typeMeta = JSON.parse(currentBuzzType.typeMeta);
            canShare = typeMeta.creation.canShare;
        }

        if (this.props.user.dbPointer.toLowerCase() === "mnm" || this.props.user.dbPointer.toLowerCase() === "mnmqa") {
            canAddPost = this.canAddPost();
        } else {
            canAddPost = (this.state.currentBuzzType !== 1) ? this.canAddPost() : this.props.user.canAddBuzz();
        }
        // To enable share button, user should be eligible to add post and the current post should have canShare true.
        return (canAddPost && canShare);
    },

    canAddPost: function () {
        var currentBuzzType = this.state.buzzTypes.find(function (buzzType) {
            return buzzType.buzzPostTypeId === this.state.currentBuzzType;
        }, this);
        if (currentBuzzType && currentBuzzType.typeMeta) {
            var typeMeta = JSON.parse(currentBuzzType.typeMeta);
            if (typeMeta.creation.permittedUserCriteria) {
                var userUdf = this.props.user.organizationalMetaDataFields;
                var canAdd = false;
                typeMeta.creation.permittedUserCriteria.forEach(function (criteria) {
                    var criteriaUdf = userUdf.find(function (udf) {
                        return udf.fieldId === criteria.fieldId;
                    });
                    if (criteriaUdf) {
                        if (criteria.listItemIds.contains(parseInt(criteriaUdf.fieldValue))) {
                            canAdd = true;
                        }
                    }
                });
                return canAdd;
            } else {
                return true;
            }
        } else {
            return true;
        }
    },

    cloneBuzzAndShare: function (buzzPostId) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: "Preparing to share..."});
        var cloneShareRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/cloneBuzzPostForShare/{0}/{1}".format(buzzPostId, this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var response = JSON.parse(data);
                me.navigateToBuzzPostDetail({buzzPostId: response.buzzPostId});
            }
        });
        cloneShareRequest.submitRequest();
    },


    navigateToBuzzPostDetail: function (selectedBuzzPost) {
        const isLearnerView = this.props.userContext === Skilltron.app.AppHelper.UserContexts.LEARNER ||
                              this.props.userContext === Skilltron.app.AppHelper.UserContexts.STUDENT
        const url = (isLearnerView ? "/l" : "") + "/programs/{0}/buzz/{1}";
        if (!this.props.contextId) {
            Skilltron.app.AppHelper.navigateToUrl(url
                .format(this.props.programId, selectedBuzzPost.buzzPostId));
        } else {
            if (this.props.user.isK12Segment()) {
                Skilltron.app.AppHelper.navigateToUrl("/course/{0}/{1}/buzz/{2}"
                    .format(this.props.programId, this.props.contextId, selectedBuzzPost.buzzPostId));
            } else {
                Skilltron.app.AppHelper.navigateToUrl("/skillarea/{0}/{1}/buzz/{2}"
                    .format(this.props.programId, this.props.contextId, selectedBuzzPost.buzzPostId));
            }
        }
    },

    renderAddButton: function () {
        if (this.props.user.dbPointer.toLowerCase() === "mnm" || this.props.user.dbPointer.toLowerCase() === "mnmqa") {
            canAddPost = this.canAddPost();
        } else {
            canAddPost = (this.state.currentBuzzType !== 1) ? this.canAddPost() : (this.props.user.hasPermissions()) ? this.props.user.canAddBuzz() : true;
        }
        if (canAddPost) {
            return (
                <AppButton buttonLabel={S.getLocaleText("buzzView.addBuzz")} buttonCls="action-button"
                           clickHandler={this.navigateToCreation}/>
            )
        } else {
            return null;
        }
    },

    canAddPost: function () {
        var currentBuzzType = this.state.buzzTypes.find(function (buzzType) {
            return buzzType.buzzPostTypeId === this.state.currentBuzzType;
        }, this);
        if (currentBuzzType && currentBuzzType.typeMeta) {
            var typeMeta = JSON.parse(currentBuzzType.typeMeta);
            if (typeMeta.creation.permittedUserCriteria) {
                var userUdf = this.props.user.organizationalMetaDataFields;
                var canAdd = false;
                typeMeta.creation.permittedUserCriteria.forEach(function (criteria) {
                    var criteriaUdf = userUdf.find(function (udf) {
                        return udf.fieldId === criteria.fieldId;
                    });
                    if (criteriaUdf) {
                        if (criteria.listItemIds.contains(parseInt(criteriaUdf.fieldValue))) {
                            canAdd = true;
                        }
                    }
                });
                return canAdd;
            } else {
                return true;
            }
        } else {
            return true;
        }
    },

    navigateToCreation: function () {
        Skilltron.app.AppHelper.navigateToUrl("/programs/0/buzz/creation/1");
    },

    renderSort: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var sortOptions = Skilltron.model.BuzzPostItem.getSortOptionsForBuzz(this.state.selectedSortType.value);
        return (
            <div className="learner-sort-ctr buzz-sort-ctr" key={"sort-{0}".format(this.state.filterkey)}>
                <AppIcon ctrCls="sort-icon" iconCls="sort-down-icon-18" isNewIcon={true}/>
                <SelectControl className={"learner-sort-dropdown "}
                               value={this.state.selectedSortType}
                               options={sortOptions}
                               onChange={this.selectSortType}
                               clearable={false}
                               searchable={false}
                               aria-expanded={false}
                               disabled={isLoading}
                               placeholder={S.getLocaleText("common.sortByPlaceHolder")}
                />
            </div>

        );
    },

    selectSortType: function (selectedSortOption) {
        var callbackFunction = this.getBuzzPosts;
        this.setState({
            selectedSortType: selectedSortOption,
            filterkey: new Date().valueOf(),
        }, this.clearStateAndCall.bind(this, callbackFunction));
    },

    clearStateAndCall: function (callback) {
        var initialState = {
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            loadedAll: false,
            skipCount: 0,
            takeCount: 10,
            buzzPosts: [],
            fetchMore: false
        };
        this.setState(initialState, callback);
    },

    renderFilter: function () {
        // Append current filter class to disable pointer events.
        const currentFilterCls = Skilltron.app.FilterUtilHelper.getCurrentFilterCls(this.state.selectedFilters);
        if (this.state.buzzFilters.length > 0) {
            return (<SkilltronUI.util.ModalGroupedFilter
                ctrCls={"buzz-filter-ctr full-view-buzz-filter {0}".format(currentFilterCls)}
                key={"buzz-filter-{0}".format(this.state.filterkey)}
                user={this.props.user}
                userContext={this.props.userContext}
                filterOptions={this.state.buzzFilters}
                onFilterUpdate={this.onFilterUpdate}
                onFilterApply={this.onFilterApply}
                isFilterApplied={this.state.isFilterApplied}
                selectedFilters={this.state.selectedFilters}
                filterSections={this.state.buzzFilterSections}
                filterTitle={S.getLocaleText("buzzView.filterTitle")}
                sortByFieldForSection={{100: "value"}}
            />);
        } else {
            return null;
        }
    },


    onFilterUpdate: function (updatedFilterSelections) {
        this.setState({
            selectedFilters: updatedFilterSelections,
        },  this.renderBuzzView);
    },

    /**
     * Render buzz view.
     */
    renderBuzzView : function () {
        let me = this;
        var otherItemsOnWidgetTopBar = [];
        otherItemsOnWidgetTopBar.push(me.renderAddButton());
        otherItemsOnWidgetTopBar.push(me.renderFilter());
        otherItemsOnWidgetTopBar.push(me.renderSort());
        me.props.onRendered({
            showViewAll: me.state.buzzPosts.length > 0,
            additionalItemsToRender: otherItemsOnWidgetTopBar,
        });
    },

    getInitialOtherFilters: function () {
        var dateFilterType = 0;
        var filters = [];
        var relevanceFilters = [];
        var currentFilterIds = Object.assign([], this.getSessionInitialState().selectedFilters);
        var shareType = this.props.shareType;
        if (currentFilterIds["100"]) {
            currentFilterIds["100"] = currentFilterIds["100"].sort(function (a, b) {
                return b.pendingRequests - a.pendingRequests
            });
            dateFilterType = currentFilterIds["100"][currentFilterIds["100"].length - 1].value;
            shareType = this.props.shareType || 0;
        }

        if (currentFilterIds["101"]) {
            relevanceFilters = currentFilterIds["101"].map(function (filter) {
                return filter.value;
            });
            shareType = this.props.shareType || 0;
        }

        if (currentFilterIds[Skilltron.model.BuzzSharePreferenceTypes.SKILLLEVELUSER]) {
            shareType = Skilltron.model.BuzzSharePreferenceTypes.SKILLLEVELUSER;
            currentFilterIds[Skilltron.model.BuzzSharePreferenceTypes.SKILLLEVELUSER].forEach(function (item) {
                filters.push(item.value)
            });
        } else if (currentFilterIds[Skilltron.model.BuzzSharePreferenceTypes.SPECIFIC_TEAM]) {
            shareType = Skilltron.model.BuzzSharePreferenceTypes.SPECIFIC_TEAM;
            currentFilterIds[Skilltron.model.BuzzSharePreferenceTypes.SPECIFIC_TEAM].forEach(function (item) {
                filters.push(item.value)
            });
        } else {
            shareType = this.props.shareType || 0;
        }

        var isFilterApplied = filters.length > 0 || relevanceFilters.length > 0 || dateFilterType;
        return {
            isFilterApplied: isFilterApplied,
            currentFilterIds: filters,
            relevanceFilters: relevanceFilters,
            dateFilterType: dateFilterType,
            shareType: shareType
        }
    },

    onFilterApply: function () {
        var me = this;
        var dateFilterType = 0;
        var filters = [];
        var relevanceFilters = [];
        var currentFilterIds = Object.assign([], this.state.selectedFilters);
        var shareType = 0;
        if (currentFilterIds["100"]) {
            currentFilterIds["100"] = currentFilterIds["100"].sort(function (a, b) {
                return b.pendingRequests - a.pendingRequests
            });
            dateFilterType = currentFilterIds["100"][currentFilterIds["100"].length - 1].value
        }
        if (currentFilterIds["101"]) {
            relevanceFilters = currentFilterIds["101"].map(function (filter) {
                return filter.value;
            });
            shareType = this.props.shareType || 0;
        }
        if (currentFilterIds[Skilltron.model.BuzzSharePreferenceTypes.SKILLLEVELUSER]) {
            shareType = Skilltron.model.BuzzSharePreferenceTypes.SKILLLEVELUSER;
            currentFilterIds[Skilltron.model.BuzzSharePreferenceTypes.SKILLLEVELUSER].forEach(function (item) {
                filters.push(item.value)
            });
        } else if (currentFilterIds[Skilltron.model.BuzzSharePreferenceTypes.SPECIFIC_TEAM]) {
            shareType = Skilltron.model.BuzzSharePreferenceTypes.SPECIFIC_TEAM;
            currentFilterIds[Skilltron.model.BuzzSharePreferenceTypes.SPECIFIC_TEAM].forEach(function (item) {
                filters.push(item.value)
            });
        }
        var isFilterApplied = filters.length > 0 || relevanceFilters.length > 0 || dateFilterType;
        var callbackFunction = this.getBuzzPosts;
        this.setState({
            isFilterApplied: isFilterApplied,
            currentFilterIds: filters,
            relevanceFilters: relevanceFilters,
            dateFilterType: dateFilterType,
            filterkey: new Date().valueOf(),
            shareType: shareType
        }, this.clearStateAndCall.bind(this, callbackFunction));
    },


    getFilterNameBasedOnDateType: function (filter) {
        return Skilltron.model.DateFilterOptionTypesNew.getLabel(filter);
    }
});
