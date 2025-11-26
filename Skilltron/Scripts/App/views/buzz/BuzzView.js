import DisprzSort from '../../components/disprz-components/Sort/DisprzSort';
import withUniqueId from '../../components/hoc/uniqueIdForComponents/withUniqueId';
const { connect } = require('react-redux');
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.buzz");

const BuzzView = React.createClass({
    mixins: [
        SkilltronUI.mixin.DataFetchAndDisplayMixin,
        SkilltronUI.mixin.UIStateMixin,
        SkilltronUI.mixin.SessionPersisterMixin,
        SkilltronUI.mixin.LogglyMixin
    ],

    buzzRefreshTimer: null,

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        refreshInterval: React.PropTypes.number, // Interval in minutes
        viewState: React.PropTypes.number,
        incomingBuzzPostId: React.PropTypes.number,
        shareType: React.PropTypes.number,
        contextId: React.PropTypes.number,
        programId: React.PropTypes.number.isRequired,
        uiStateId: React.PropTypes.string,
        isCommonEntityFilterRequired: React.PropTypes.bool,
        isNewUI: React.PropTypes.bool,
        buzzType: React.PropTypes.number,
        breadCrumbRenderer: React.PropTypes.func,
        isFullScreen: React.PropTypes.bool,
        canAddTeamBuzz: React.PropTypes.bool,
        isUserEnrolledToTeam: React.PropTypes.bool,
        createBuzzToTeam: React.PropTypes.func,
        isModuleLevelBuzz: React.PropTypes.bool,
        toShowOnlyContentFolders: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            viewState: 1,
            incomingBuzzPostId: 0,
            ctrCls: "",
            refreshInterval: 2, // Interval in minutes
            contextId: 0,
            shareType: 0,
            buzzType: 1,
            isNewUI: false,
            isFullScreen: false,
            isCommonEntityFilterRequired: true,
            breadCrumbRenderer: Utils.emptyFn,
            createBuzzToTeam: Utils.emptyFn,
            onRendered: Utils.emptyFn,
            canAddTeamBuzz: false,
            isUserEnrolledToTeam: false,
            isModuleLevelBuzz: false,
            toShowOnlyContentFolders: false
        };
    },

    getInitialState: function () {
        var sessionBuzzType = Skilltron.app.AppHelper.getBuzzType();
        var initialOtherFilters = this.getInitialOtherFilters();
        var sessionInitialState = this.getSessionInitialState();
        return {
            viewState: this.props.viewState, // 1 - View all Buzz posts 2 - Create/Edit/View Buzz post
            creationInProgress: false,
            buzzPosts: [],
            allowedSkills: [],
            allowedBatches: [],
            allowedPrograms: [],
            availableTeams: [],
            buzzPostToOpen: null,
            takeCount: 10,
            skipCount: 0,
            loadedAll: false,
            loadingMore: false,
            currentFilterTab: 0,
            currentBuzzType: (sessionBuzzType) ? parseInt(sessionBuzzType) : this.props.buzzType,
            buzzTypes: [],
            userDefinedFields: [],
            isTeamSpecific: false,
            isSpecificUser: false,
            isReorderRequired: false,
            selectedSortType: sessionInitialState.selectedSortType,
            filterTabs: Skilltron.model.BuzzPostItem.getBuzzPostFilterTabs(),
            buzzFilters: [],
            isFilterApplied: initialOtherFilters.isFilterApplied,
            buzzFilterSections: [],
            currentFilterIds: initialOtherFilters.currentFilterIds,
            relevanceFilters: initialOtherFilters.relevanceFilters,
            dateFilterType: initialOtherFilters.dateFilterType || 0,
            shareType: initialOtherFilters.shareType,
            columnCount: window.innerWidth <= 1199 ? 1 : 2,
            reorderList: [],
            selectedFilters: sessionInitialState.selectedFilters,
            selectedSortBy: null,
            selectedSortOrder: null
        };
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
        }
        return map;
    },

    componentDidMount: function () {
        this.getBuzzTypes();
        Skilltron.app.AppHelper.removeBuzzType();
        Skilltron.app.AppHelper.bind("appflow:setPageVisibilityChange", this.setVisibilityChange, false);
        Skilltron.app.AppHelper.bind("corporateflow:onBuzzCreate", this.navigateToCreation, this);
        window.addEventListener('resize', this.handleWindowResize);
    },

    getBuzzPostDetails: function (incomingBuzzId, callBack) {
        callBack = callBack || Utils.emptyFn;
        var me = this;
        const logInfo = {
            module: "Buzz",
            logSender: 'Buzz Post Details',
            logText: "Buzz Post Details Loaded"
        }
        me.logInitialTime(this.props.user, logInfo);
        const serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/buzz/getBuzzPostDetails/{0}/{1}/{2}/{3}"
            .format(incomingBuzzId, this.props.programId, this.props.userContext, this.props.contextId));

        var fetchBuzzPostRecord = new Heuristix.AjaxCaller({
            serviceUrl,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                me.logLoadedTime({}, {serviceUrl});
                var response = JSON.parse(data), isSpecificUser = false, isTeamSpecific = false;
                var buzzPostData = new Skilltron.model.BuzzPostItem(response.buzzPost);
                var currentBuzzType = me.state.buzzTypes.find(function (buzzType) {
                    return buzzType.buzzPostTypeId === buzzPostData.buzzPostType;
                });
                if (response.userSkillRoleInfo) {
                    var skillPermissionIds = response.userSkillRoleInfo.permissions.map(function (p) {
                        return p.permissionId;
                    });
                    me.props.user.setSubjectLevelPermissions(skillPermissionIds);
                    me.props.user.setSubjectLevelPermissionsWithMeta(response.userSkillRoleInfo.permissions);
                }
                if (me.props.shareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC) {
                    buzzPostData.audiences = [me.props.contextId];
                    isSpecificUser = true;
                }

                if (me.props.shareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM) {
                    isTeamSpecific = true;
                }
                if (buzzPostData.isDraft()) {
                    if (currentBuzzType && currentBuzzType.typeMeta) {
                        var typeMeta = JSON.parse(currentBuzzType.typeMeta);
                        if (typeof typeMeta.creation.allowedShareOptions !== "undefined" && typeMeta.creation.allowedShareOptions.length > 0) {
                            if (!typeMeta.creation.allowedShareOptions.contains(buzzPostData.buzzPostShareType) && buzzPostData.buzzPostShareType !== Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE) {
                                buzzPostData.buzzPostShareType = typeMeta.creation.allowedShareOptions[0];
                            }
                        }
                    }
                    me.setState({
                        buzzPostToOpen: buzzPostData,
                        isSpecificUser: isSpecificUser,
                        isTeamSpecific: isTeamSpecific,
                    }, function () {
                        Skilltron.app.AppHelper.storeBuzzType(buzzPostData.buzzPostType);
                        callBack.call(me);
                    });
                } else {
                    if (currentBuzzType && currentBuzzType.typeMeta) {
                        var typeMeta = JSON.parse(currentBuzzType.typeMeta);
                        if (typeMeta.creation.detailType || typeMeta.creation.detailType === 2) {
                            Skilltron.app.AppHelper.storeBuzzType(buzzPostData.buzzPostType);
                            me.renderBuzzPostAsPopup(buzzPostData, typeMeta);
                        } else {
                            me.setState({
                                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                                buzzPostToOpen: buzzPostData,
                                viewState: 2,
                            }, function () {
                                Skilltron.app.AppHelper.storeBuzzType(buzzPostData.buzzPostType);
                            });
                        }
                    } else {
                        me.setState({
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            buzzPostToOpen: buzzPostData,
                            viewState: 2,
                        }, function () {
                            Skilltron.app.AppHelper.storeBuzzType(buzzPostData.buzzPostType);
                        });
                    }
                }
            }
        });
        fetchBuzzPostRecord.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage = "";
                if (response.errorCode == Skilltron.model.BuzzPostItem.BuzzErrorTypes.NOT_AVAILABLE) {
                    errorMessage = S.getLocaleText("buzzView.buzzPostView.buzzNotAvailable");
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: errorMessage, okButtonClickHandler: function () {
                            me.backToList();
                        }
                    });
                }
                if (response.errorCode == Skilltron.model.BuzzPostItem.BuzzErrorTypes.NOT_ACCESSIBLE) {
                    errorMessage = S.getLocaleText("buzzView.buzzPostView.buzzNotAccessible");
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: errorMessage, okButtonClickHandler: function () {
                            if(me.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER){
                                Skilltron.app.AppHelper.navigateToUrl("/t/trainerprogramsview/buzz");
                            }
                            else if(me.props.userContext === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR){
                                Skilltron.app.AppHelper.navigateToUrl("/admin");
                            }
                            else{
                                Skilltron.app.AppHelper.navigateToUrl("/l/landingpage/fullscreen/buzzView");
                            }
                            Skilltron.app.AppHelper.clearPrevHistory(null, true);
                        }
                    });
                }

            }
        });
    },

    renderBuzzPostAsPopup: function (buzzPostData, typeMeta) {
        var me = this;
        var authorInfoSettings = typeMeta.creation.authorUdf;
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay
                    ctrCls="live-class-alert-overlay contact-us-section  buzz-detail-alert">
                    <AppButton buttonCls="close-alert-button floating-action-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={function () {
                                   Skilltron.app.AppHelper.hideUserAlert();
                                   me.backToList();
                               }}/>
                    <div className="user-alert full-height">
                        <div className={"buzz-home-container full-height " + this.props.ctrCls}>
                            <SkilltronUI.view.buzz.BuzzDetailedView user={this.props.user}
                                                                    buzzPost={buzzPostData}
                                                                    allowRichText={typeMeta.creation.allowRichText}
                                                                    authorInfoSettings={authorInfoSettings}
                                                                    programId={this.props.programId}
                                                                    userContext={this.props.userContext}
                                                                    onNewCommentsAdded={this.updateBuzzFeedLocally}
                                                                    onBack={this.backToList}/>
                        </div>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    componentWillUnmount: function () {
        if (this.buzzRefreshTimer) {
            this.buzzRefreshTimer.kill();
        }
        Skilltron.app.AppHelper.unbind("appflow:setPageVisibilityChange", this.setVisibilityChange, false);
        Skilltron.app.AppHelper.unbind("corporateflow:onBuzzCreate", this.navigateToCreation, this);
        window.removeEventListener('resize', this.handleWindowResize);
    },

    addTimePeriodFilter: function (params) {
        const timePeriodFilter = {
            fromTimePeriod:this.props?.fromTimePeriod,
            toTimePeriod:this.props?.toTimePeriod
        }
        if(this.state.dateFilterType === 0 && !!timePeriodFilter.fromTimePeriod && !!timePeriodFilter.toTimePeriod){
            return {...params,...timePeriodFilter}
        }
        return params
    },
    getBuzzPosts: function (callback) {
        callback = callback || Utils.emptyFn;
        var me = this;
        var params = this.getBuzzPostParams(this.state.skipCount, 0);
        params = me.addTimePeriodFilter(params)      
        var fetchBuzzPosts = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/getBuzzPosts"),
            parameterString: JSON.stringify(params),
            callback: function (data) {
                var response = JSON.parse(data), buzzPosts = me.state.buzzPosts;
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
                    reorderList: [],
                    loadingMore: false,
                    loadedAll: (buzzPostsData.length < me.state.takeCount),
                    skipCount: newSkipCount,
                }, function () {
                    callback.call(me);
                });
                me.renderFullScreenBuzzView();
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

    reorderBuzzPostsForNewUI: function (buzzPosts) {
        var buzzLists = [];
        if (this.state.reorderList.length > 0) {
            //split based on order
            this.state.reorderList.forEach(function (list, i) {
                buzzLists.push([]);
                list.forEach(function (index) {
                    buzzLists[i].push(buzzPosts[index]);
                })
            })

        } else {
            buzzLists = [buzzPosts];
        }
        return (
            <div>
                {
                    buzzLists.map(function (posts, i) {
                        return (
                            <ul className={"buzz_feed_list_{0}".format(i)}>
                                {posts}
                            </ul>
                        );
                    })
                }
            </div>
        );
    },

    renderBuzzPostsForDashboard: function (buzzPosts) {
        return (<div className="buzzpost-feeds-listing">
            {
                buzzPosts.map((post)=>{
                    return (
                        <div className="buzzpost-feed-dashboard">
                            {post}
                        </div>
                    )
                })
            }
        </div>);
    },

    setAutoRefreshRoutine: function () {
        this.buzzRefreshTimer = new Heuristix.PeriodicActionTimer({
            periodicAction: this.checkForLatestBuzzPosts,
            scope: this,
            actionInterval: (this.props.refreshInterval * 60)
        });
        this.buzzRefreshTimer.start();
    },

    checkForLatestBuzzPosts: function () {
        var me = this;
        var latestBuzzPostId = (this.state.buzzPosts.length > 0) ? this.state.buzzPosts[0].buzzPostId : 0;
        var params = this.getBuzzPostParams(0, latestBuzzPostId);
        params = this.addTimePeriodFilter(params);     
        var fetchBuzzPosts = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/system/getBuzzPosts"),
            parameterString: JSON.stringify(params),
            callback: function (data) {
                var response = JSON.parse(data), buzzPosts = me.state.buzzPosts;
                if (response.userSkillRoleInfo) {
                    var skillPermissionIds = response.userSkillRoleInfo.permissions.map(function (p) {
                        return p.permissionId;
                    });
                    me.props.user.setSubjectLevelPermissions(skillPermissionIds);
                    me.props.user.setSubjectLevelPermissionsWithMeta(response.userSkillRoleInfo.permissions);
                }


                var buzzPostsData = response.buzzPosts;
                if (buzzPostsData.length > 0) {
                    buzzPostsData.forEach(function (buzzPost) {
                        buzzPosts.unshift(new Skilltron.model.BuzzPostItem(buzzPost));
                    });
                    var newSkipCount = me.state.skipCount + buzzPostsData.length;
                    me.setState({
                        viewState: 1,
                        buzzPosts: buzzPosts,
                        isReorderRequired: true,
                        reorderList: [],
                        skipCount: newSkipCount
                    });
                }
            }
        });
        fetchBuzzPosts.submitRequest();
    },

    showFetchingMessage: function () {
        var buzzTypeText = S.getLocaleText("common.buzz");
        if (this.state.currentBuzzType !== 1) { // Default Buzz
            var currentBuzzType = this.state.buzzTypes.find(function (buzzType) {
                return buzzType.buzzPostTypeId === this.state.currentBuzzType;
            }, this);
            if (currentBuzzType) {
                buzzTypeText = currentBuzzType.typeName;
            }
        }
        var fetchingMessage = S.getLocaleText("buzzView.listing.fetchingBuzzMsg").format(buzzTypeText);

        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"buzz-empty-view empty-buzz-ctr " + this.props.ctrCls}
                                            iconCls="icon-buzz-bubbles"
                                            imageUrl="Images\buzz\buzz-post.png"
                                            displayMsg={fetchingMessage}/>);
    },

    showOfflineNotAvailableMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"buzz-empty-view empty-buzz-ctr " + this.props.ctrCls}
                                            iconCls="icon-not-allowed"
                                            displayMsg={S.getLocaleText("buzzView.listing.offlineMode.unavailableMessage")}
                                            displayAddBtn={false}/>);
    },

    renderEmptyMessage: function () {
        var buzzTypeText = S.getLocaleText("common.buzz");
        if (this.state.currentBuzzType !== 1) { // Default Buzz
            var currentBuzzType = this.state.buzzTypes.find(function (buzzType) {
                return buzzType.buzzPostTypeId === this.state.currentBuzzType;
            }, this);
            if (currentBuzzType) {
                buzzTypeText = currentBuzzType.typeName;
            }
        }
        var emptyMessage = S.getLocaleText("buzzView.listing.noBuzzPostedMsg").format(buzzTypeText);

        var canAddPost = (this.state.currentBuzzType !== 1) ? this.canAddPost() : (this.props.user.hasPermissions()) ? this.props.user.canAddBuzz() : true;

        return (<div className={"buzz-home-container position-relative full-height " + this.props.ctrCls}>
            <SkilltronUI.view.corporate.buzz.BuzzTypeTabs key={new Date().valueOf()} user={this.props.user}
                                                          buzzType={this.state.currentBuzzType}
                                                          buzzTypes={this.state.buzzTypes}
                                                          userContext={this.props.userContext}
                                                          ctrCls={"left-allign"}
                                                          onTabSelection={this.updateBuzzType}/>
            <SkilltronUI.util.EmptyDataView ctrCls={"buzz-empty-view empty-buzz-ctr " + this.props.ctrCls}
                                            iconCls="icon-buzz-bubbles"
                                            imageUrl="Images\buzz\buzz-post.png"
                                            displayAddBtn={!this.props.isNewUI && canAddPost}
                                            onAdd={this.navigateToCreation}
                                            displayMsg={emptyMessage}/>
        </div>);
    },

    showEmptyData: function () {
        var toRender;
        if (this.state.viewState === 2) {
            toRender = (
                <SkilltronUI.view.buzz.BuzzPostCreationForm ctrCls={"buzz-home-container " + this.props.ctrCls}
                                                            user={this.props.user}
                                                            toShowOnlyContentFolders={this.props.toShowOnlyContentFolders}
                                                            isSpecificUser={this.state.isSpecificUser}
                                                            isTeamSpecific={this.state.isTeamSpecific}
                                                            buzzPostData={this.state.buzzPostToOpen}
                                                            allowedSkills={this.state.allowedSkills}
                                                            availableBuzzTypes={this.state.buzzTypes}
                                                            onAttachmentsInit={this.checkAndGenerateBuzzPostId}
                                                            allowedShareTypes={this.getBuzzCreationOptions()}
                                                            allowedPrograms={this.state.allowedPrograms}
                                                            availableTeams={this.state.availableTeams}
                                                            onCancel={this.backToList}
                                                            onSave={this.updateBuzzFeedLocally}
                                                            contextId={this.props.contextId}
                                                            programId={this.props.programId}
                                                            onPost={this.updateBuzzFeedLocally}/>);
        } else {
            var buzzTypeText = S.getLocaleText("common.buzz");
            if (this.state.currentBuzzType !== 1) { // Default Buzz
                var currentBuzzType = this.state.buzzTypes.find(function (buzzType) {
                    return buzzType.buzzPostTypeId === this.state.currentBuzzType;
                }, this);
                if (currentBuzzType) {
                    buzzTypeText = currentBuzzType.typeName;
                }
            }

            var canAddPost = (this.state.currentBuzzType !== 1) ? this.canAddPost() : (this.props.user.hasPermissions()) ? this.props.user.canAddBuzz() : true;
            var emptyMessage = this.props.isModuleLevelBuzz ? S.getLocaleText("buzzView.listing.noModuleBuzzPostedMsg") : S.getLocaleText("buzzView.listing.noBuzzPostedMsg").format(buzzTypeText);
            var ctrCls = this.props.isModuleLevelBuzz ? this.props.ctrCls + " module-buzz-ctr" : this.props.ctrCls;
            toRender = (
                <div className={"buzz-home-container position-relative full-height " + this.props.ctrCls}>
                    {this.state.buzzFilters.length > 0 && this.renderSort()}
                    {this.renderFilter()}
                    <SkilltronUI.view.corporate.buzz.BuzzTypeTabs user={this.props.user}
                                                                  buzzTypes={this.state.buzzTypes}
                                                                  ctrCls={"left-allign"}
                                                                  buzzType={this.state.currentBuzzType}
                                                                  userContext={this.props.userContext}
                                                                  onTabSelection={this.updateBuzzType}/>
                    <SkilltronUI.util.EmptyDataView ctrCls={"buzz-empty-view empty-buzz-ctr " + ctrCls}
                                                    iconCls="icon-buzz-bubbles"
                                                    btnCls="positive-button"
                                                    btnLabel={S.getLocaleText("buzzView.listing.createBuzzButton")}
                                                    imageUrl="Images\buzz\buzz-post.png"
                                                    displayAddBtn={canAddPost}
                                                    displayMsg={emptyMessage}
                                                    onAdd={this.navigateToCreation}/>
                </div>
            );
        }
        return toRender;
    },

    loadMoreBuzz: function () {
        this.setState({
            loadingMore: true
        });
        this.getScrollState();
        this.getBuzzPosts(Utils.emptyFn);
    },

    getBuzzCreationOptions: function () {
        var creationOptions = {},
            buzzTypeId = (this.state.buzzPostToOpen) ? this.state.buzzPostToOpen.buzzPostType : this.state.currentBuzzType;
        var currentBuzzType = this.state.buzzTypes.find(function (buzzType) {
            return buzzType.buzzPostTypeId === buzzTypeId;
        }, this);
        if (currentBuzzType && currentBuzzType.typeMeta) {
            var typeMeta = JSON.parse(currentBuzzType.typeMeta);
            creationOptions = typeMeta.creation;
        }
        return creationOptions;
    },

    showData: function () {
        var toRender;
        if (this.state.viewState === 1) {
            var currentBuzzType = this.state.buzzTypes.find(function (buzzType) {
                return buzzType.buzzPostTypeId === this.state.currentBuzzType;
            }, this);
            this.resetUIStateFlag();
            var buzzFeedPosts = [];
            var buzzPosts = this.state.buzzPosts.filter(function (buzzPost) {
                return buzzPost.buzzPostType === this.state.currentBuzzType;
            }, this);

            if (buzzPosts.length === 0) {
                return this.renderEmptyMessage();
            }
            var canSharePost = this.canSharePost();
            buzzPosts.forEach(function (buzzPost, i) {
                if (this.props.isNewUI) {
                    buzzFeedPosts.push(
                        <SkilltronUI.view.corporate.buzz.MyBuzzPostItem key={buzzPost.buzzPostId} buzz={buzzPost}
                                                                        buzzType={this.state.currentBuzzType}
                                                                        buzzTypeCls={(currentBuzzType) ? currentBuzzType.typeName.replaceAll(" ", "_") : ""}
                                                                        allowRichText={this.getBuzzCreationOptions().allowRichText}
                                                                        onDelete={this.removeBuzzPostFromList}
                                                                        canShare={canSharePost}
                                                                        index={i}
                                                                        onShare={this.cloneBuzzAndShare}
                                                                        user={this.props.user}
                                                                        userContext={this.props.userContext}
                                                                        programId={this.props.programId}
                        />
                    );
                } else {
                    buzzFeedPosts.push(<SkilltronUI.view.buzz.BuzzPostItemDisplay key={buzzPost.buzzPostId}
                                                                                  isDetailedView={false}
                                                                                  buzzType={this.state.currentBuzzType}
                                                                                  buzzTypeCls={(currentBuzzType) ? currentBuzzType.typeName.replaceAll(" ", "_") : ""}
                                                                                  programId={this.props.programId}
                                                                                  allowRichText={this.getBuzzCreationOptions().allowRichText}
                                                                                  userContext={this.props.userContext}
                                                                                  onClick={this.navigateToBuzzPostDetail}
                                                                                  buzzItem={buzzPost}
                                                                                  user={this.props.user}
                                                                                  canShare={canSharePost}
                                                                                  onShare={this.cloneBuzzAndShare}
                                                                                  onDelete={this.removeBuzzPostFromList}/>);
                }
            }, this);

            var loadMore = "";
            if (!this.state.loadedAll) {
                if (this.state.loadingMore) {
                    loadMore = <div className="load-more-container">
                        <div className="loading-spinner"></div>
                    </div>;
                } else {
                    loadMore = <div className="load-more-container">
                        <AppButton buttonCls="load-more-btn" buttonIconCls="icon-reupload"
                                   disabled={this.state.loadedAll}
                                   buttonLabel={S.getLocaleText("common.loadMore")}
                                   clickHandler={this.loadMoreBuzz}/>
                    </div>;
                }
            }

            var breadCrumb = "";
            var createBtnCls = "", createBtnLabel = "", createBtnIconCls = "", canAddPost = false;
            if (this.props.isNewUI) {
                createBtnCls = "create-new-buzz-button";
                var buzzTypeText = S.getLocaleText("common.buzz");
                if (this.state.currentBuzzType !== 1) { // Default Buzz
                    if (currentBuzzType) {
                        buzzTypeText = currentBuzzType.typeName;
                    }
                }
                createBtnLabel = S.getLocaleText("buzzView.listing.addBuzzLabel").format(buzzTypeText);
                createBtnIconCls = "";

                // Re-order these so that the buzz posts appear side-side on the tiled design
                buzzFeedPosts = (this.props.userContext === Skilltron.app.AppHelper.UserContexts.LEARNER && this.props.user.isLearnerDashboardEnabled()) ? this.renderBuzzPostsForDashboard(buzzFeedPosts)  : this.reorderBuzzPostsForNewUI(buzzFeedPosts);
                breadCrumb = this.props.breadCrumbRenderer();
            }

            var buttons;
            if (this.props.user.dbPointer.toLowerCase() === "mnm" || this.props.user.dbPointer.toLowerCase() === "mnmqa") {
                canAddPost = this.canAddPost();
            } else {
                canAddPost = (this.state.currentBuzzType !== 1) ? this.canAddPost() : (this.props.user.hasPermissions()) ? this.props.user.canAddBuzz() : true;
            }
            if ((!Skilltron.model.User.isLearner(this.props.userContext) && !this.props.isFullScreen) || this.props.isModuleLevelBuzz) {
                buttons = [this.renderAddBuzz(), this.renderSort(), this.renderFilter()];
            }
            toRender = (
                <div className={"buzz-home-container position-relative full-height " + this.props.ctrCls}>
                    {breadCrumb}
                    {buttons}
                    <SkilltronUI.view.corporate.buzz.BuzzTypeTabs user={this.props.user}
                                                                  buzzTypes={this.state.buzzTypes}
                                                                  buzzType={this.state.currentBuzzType}
                                                                  userContext={this.props.userContext}
                                                                  onTabDataSuccess={this.updateBuzzTypes}
                                                                  onTabSelection={this.updateBuzzType}/>
                    <ul className="col-sm-12 buzz-feed-list-container my-buzz-listing" ref="buzzfeedlist" onScroll={this.handleScroll}
                        /*key={new Date().getTime()}*/>
                        {buzzFeedPosts}
                        {loadMore}
                    </ul>
                </div>);
        } else if (this.state.viewState === 2) {
            if (this.state.buzzPostToOpen.isDraft()) {
                toRender = (
                    <SkilltronUI.view.buzz.BuzzPostCreationForm ref={"buzzPostCreationForm"}
                                                                ctrCls={"buzz-home-container " + this.props.ctrCls}
                                                                user={this.props.user}
                                                                userContext={this.props.userContext}
                                                                toShowOnlyContentFolders={this.props.toShowOnlyContentFolders}
                                                                isTeamSpecific={this.state.isTeamSpecific}
                                                                isSpecificUser={this.state.isSpecificUser}
                                                                buzzPostData={this.state.buzzPostToOpen}
                                                                onAttachmentsInit={this.checkAndGenerateBuzzPostId}
                                                                allowedSkills={this.state.allowedSkills}
                                                                availableBuzzTypes={this.state.buzzTypes}
                                                                currentShareType={this.getBuzzCreationOptions()}
                                                                allowedPrograms={this.state.allowedPrograms}
                                                                allowedBatches={this.state.allowedBatches}
                                                                availableTeams={this.state.availableTeams}
                                                                onCancel={this.backToList}
                                                                onSave={this.updateBuzzFeedLocally}
                                                                contextId={this.props.contextId}
                                                                programId={this.props.programId}
                                                                onPost={this.updateBuzzFeedLocally}/>);
            } else {
                var creationOption = this.getBuzzCreationOptions();
                var allowRichText = creationOption.allowRichText;
                var authorInfoSettings = creationOption.authorUdf;
                toRender = (
                    <div className={"buzz-home-container full-height " + this.props.ctrCls}>
                        <SkilltronUI.view.buzz.BuzzDetailedView user={this.props.user}
                                                                buzzPost={this.state.buzzPostToOpen}
                                                                allowRichText={allowRichText}
                                                                autherInfoSettings={authorInfoSettings}
                                                                programId={this.props.programId}
                                                                userContext={this.props.userContext}
                                                                onNewCommentsAdded={this.updateBuzzFeedLocally}
                                                                onBack={this.backToList}/>
                    </div>);
            }
        }
        return toRender;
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

    updateBuzzType: function (buzzType) {
        this.setState({
            currentBuzzType: buzzType,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            buzzPosts: [],
            skipCount: 0
        }, function () {
            Skilltron.app.AppHelper.storeBuzzType(buzzType);
            this.getBuzzPosts();
        });
    },

    handleScroll: function (e) {
        //console.log(e.currentTarget.scrollTop);
    },

    getScrollState: function () {
        var listElement = this.refs.buzzfeedlist;
        if (typeof listElement !== 'undefined')
            Skilltron.app.AppHelper.persistUIState(this.props.uiStateId, {
                x: listElement.scrollLeft,
                y: listElement.scrollTop
            });
    },

    setScrollState: function (scrollState) {
        var listElement = this.refs.buzzfeedlist;
        if (typeof listElement !== 'undefined')
            listElement.scrollTop = scrollState.y;
    },

    navigateToCreation: function () {
        var canAddPost = false;
        if (this.props.user.dbPointer.toLowerCase() === "mnm" || this.props.user.dbPointer.toLowerCase() === "mnmqa") {
            canAddPost = this.canAddPost();
        } else {
            canAddPost = (this.state.currentBuzzType !== 1) ? this.canAddPost() : this.props.user.canAddBuzz();
        }
        if (this.props.canAddTeamBuzz && this.props.user.isBuzzEnabled()) {
            canAddPost = true;
            if (!this.props.isUserEnrolledToTeam) {
                Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("buzzView.listing.addTeamPostErrormsg")});
                return;
            }
        }
        if (this.props.isModuleLevelBuzz && this.props.user.isBuzzEnabled()) {
            canAddPost = true;
        }
        if (!canAddPost) {
            Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("buzzView.listing.addPostErrormsg")});
            return;
        }
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
        if (!this.props.contextId) {
            Skilltron.app.AppHelper.navigateToUrl("/programs/{0}/buzz/creation/{1}".format(this.props.programId, this.state.currentBuzzType));
        } else {
            if (this.props.user.isK12Segment()) {
                Skilltron.app.AppHelper.navigateToUrl("/course/{0}/{1}/buzz/creation/{2}"
                    .format(this.props.programId, this.props.contextId, this.state.currentBuzzType));
            } else if (this.props.canAddTeamBuzz) {
                this.props.createBuzzToTeam();
            } else if (this.props.isModuleLevelBuzz) {
                Skilltron.app.AppHelper.navigateToUrl("/module/{0}/buzz/creation/{1}"
                    .format(this.props.contextId, this.state.currentBuzzType));
            } else {
                Skilltron.app.AppHelper.navigateToUrl("/skillarea/{0}/{1}/buzz/creation/{2}"
                    .format(this.props.programId, this.props.contextId, this.state.currentBuzzType));
            }
        }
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

    goToCreationView: function () {
        var buzzPosts = this.state.buzzPosts || [];
        var isTeamSpecific = false, isSpecificUser = false;
        var buzzPostShareType = this.getBuzzShareTypeForUser();
        // Add the created BuzzPost to state
        var newBuzzPost = new Skilltron.model.BuzzPostItem({
            createdBy: this.props.user.userId,
            authorName: this.props.user.getFullName(),
            buzzPostType: this.state.currentBuzzType,
            authorProfileImage: this.props.user.userImage,
            buzzPostShareType: buzzPostShareType,
            isNewPost: true
        });
        if (this.props.shareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM) {
            isTeamSpecific = true;
            newBuzzPost.buzzPostShareType = Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM;
            newBuzzPost.buzzPostContextId = this.props.contextId;
        }

        if (this.props.shareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC) {
            isSpecificUser = true;
            newBuzzPost.buzzPostShareType = Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC;
            newBuzzPost.audiences = [this.props.contextId];
        }

        var creationOptions = this.getBuzzCreationOptions();
        if (creationOptions.allowedShareOptions) {
            newBuzzPost.buzzPostShareType = creationOptions.allowedShareOptions[0];
        }

        if (this.props.shareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT) {
            newBuzzPost.buzzPostShareType = Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT;
            newBuzzPost.buzzPostContextId = this.props.contextId;
        }

        if (this.props.shareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE) {
            newBuzzPost.buzzPostShareType = Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE;
            newBuzzPost.buzzPostContextId = this.props.contextId;
        }

        newBuzzPost.setNew(true);
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            creationInProgress: false,
            buzzPostToOpen: newBuzzPost,
            buzzPosts: buzzPosts,
            isTeamSpecific: isTeamSpecific,
            isSpecificUser: isSpecificUser,
            viewState: 2
        }, function () {
            Skilltron.app.AppHelper.storeBuzzType(this.state.currentBuzzType);
        });
    },

    checkAndGenerateBuzzPostId: function (buzzPostToSave, callback) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("buzzView.listing.preparingUploadMsg")});
        var generateBuzzPost = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/createBuzzPost"),
            parameterString: JSON.stringify(buzzPostToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var response = JSON.parse(data);
                var buzzPostData = new Skilltron.model.BuzzPostItem(buzzPostToSave);
                buzzPostData.buzzPostId = response.buzzPostId;
                me.setState({
                    buzzPostToOpen: buzzPostData
                }, function () {
                    if (typeof callback === "function") {
                        callback();
                    }
                });
            }
        });
        generateBuzzPost.submitRequest();
    },

    createNewBuzzPost: function () {
        this.setState({
            creationInProgress: true
        }, function () {
            var me = this;
            var generateBuzzPost = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/generateBuzzPostEntry/{0}/{1}/{2}".format(this.props.programId, this.props.userContext, this.state.currentBuzzType)),
                callback: function (data) {
                    var isTeamSpecific = false, isSpecificUser = false;
                    var response = JSON.parse(data);
                    var generatedBuzzPostId = response.buzzPostId;
                    if (response.userSkillRoleInfo) {
                        var skillPermissionIds = response.userSkillRoleInfo.permissions.map(function (p) {
                            return p.permissionId;
                        });
                        me.props.user.setSubjectLevelPermissions(skillPermissionIds);
                        me.props.user.setSubjectLevelPermissionsWithMeta(response.userSkillRoleInfo.permissions);
                    }

                    var newBuzzPostId = JSON.parse(generatedBuzzPostId),
                        buzzPosts = me.state.buzzPosts || [];

                    var buzzPostShareType = me.getBuzzShareTypeForUser();
                    // Add the created BuzzPost to state
                    var newBuzzPost = new Skilltron.model.BuzzPostItem({
                        buzzPostId: newBuzzPostId,
                        createdBy: me.props.user.userId,
                        authorName: me.props.user.getFullName(),
                        buzzPostType: me.state.currentBuzzType,
                        authorProfileImage: me.props.user.userImage,
                        buzzPostShareType: buzzPostShareType
                    });

                    if (me.props.shareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM) {
                        isTeamSpecific = true;
                        newBuzzPost.buzzPostShareType = Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM;
                        newBuzzPost.buzzPostContextId = me.props.contextId;
                    }

                    if (me.props.shareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC) {
                        isSpecificUser = true;
                        newBuzzPost.buzzPostShareType = Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC;
                        newBuzzPost.audiences = [me.props.contextId];
                    }

                    var creationOptions = me.getBuzzCreationOptions();
                    if (creationOptions.allowedShareOptions) {
                        newBuzzPost.buzzPostShareType = creationOptions.allowedShareOptions[0];
                    }

                    if (me.props.shareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT) {
                        newBuzzPost.buzzPostShareType = Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT;
                        newBuzzPost.buzzPostContextId = me.props.contextId;
                    }


                    if (me.props.shareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE) {
                        newBuzzPost.buzzPostShareType = Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE;
                        newBuzzPost.audiences = [me.props.contextId];
                    }

                    newBuzzPost.setNew(true);
                    buzzPosts.splice(0, 0, newBuzzPost); // Add newBuzzPost at the beginning of the array

                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        buzzPosts: buzzPosts,
                        isReorderRequired: true,
                        reorderList: [],
                        creationInProgress: false,
                        isTeamSpecific: isTeamSpecific,
                        isSpecificUser: isSpecificUser,
                        viewState: 2,
                        buzzPostToOpen: newBuzzPost
                    }, function () {
                        Skilltron.app.AppHelper.storeBuzzType(me.state.currentBuzzType);
                    });
                }
            });
            generateBuzzPost.submitRequest();
        });
    },

    getBuzzShareTypeForUser: function () {
        var ShareTypes = Skilltron.model.BuzzPostItem.ShareTypes;
        var buzzPostShareType = ShareTypes.EVERYONE;
        var buzzPermission = this.props.user.getBuzzPermissionMetaData();
        if (buzzPermission !== null) {
            if (buzzPermission.postAt === Skilltron.model.BuzzSharePreferenceTypes.PROGRAMLEVELUSER) {
                buzzPostShareType = ShareTypes.EVERYONE;
            } else if (buzzPermission.postAt === Skilltron.model.BuzzSharePreferenceTypes.SKILLLEVELUSER) {
                buzzPostShareType = ShareTypes.SPECIFIC_CONTEXT;
            } else if (buzzPermission.postAt === Skilltron.model.BuzzSharePreferenceTypes.SPECIFICUSER) {
                buzzPostShareType = ShareTypes.SPECIFIC_AUDIENCE;
            }
        }
        return buzzPostShareType;
    },

    cloneBuzzAndShare: function (buzzPostId) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("buzzView.listing.preparingShareMsg")});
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

    removeBuzzPostFromList: function (buzzPostId) {
        var buzzPosts = this.state.buzzPosts;
        var removedItem = buzzPosts.findAndRemove(function (b) {
            return b.buzzPostId === buzzPostId;
        });

        if (removedItem) { // Means an item was found and removed
            this.setState({
                loadingState: buzzPosts.length === 0 ?
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                buzzPosts: buzzPosts,
                isReorderRequired: true,
                reorderList: [],
            });
        }
    },

    backToList: function () {
        var buzzCreationForm = this.refs.buzzPostCreationForm;
        var prevHistoryUrl = Skilltron.app.AppHelper.getLastPrevHistoryURL();
        var currentUrl = Skilltron.app.AppHelper.getCurrentHashPath();
        if (buzzCreationForm) {
            buzzCreationForm.refs.navBackButton.goBack();
        }
         else if(prevHistoryUrl!=="" && prevHistoryUrl!==currentUrl){
            Skilltron.app.AppHelper.navigateToUrl(prevHistoryUrl, false, true);
        }
        else{
            if(this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER){
                Skilltron.app.AppHelper.navigateToUrl("/t/trainerprogramsview/buzz");
            }
            else{
                Skilltron.app.AppHelper.navigateToUrl("/l/landingpage");
            }
        }
    },

    // Update the buzzPostList with newly created (posted/saved) buzzPost, without getting it from server
    updateBuzzFeedLocally: function (savedBuzzPostItem, backgroundUpdate, inCreationMode) {
        var buzzPosts = this.state.buzzPosts;
        var indexOfSavedBuzzPostItem = buzzPosts.findIndex(function (buzzPost) {
            return buzzPost.buzzPostId === savedBuzzPostItem.buzzPostId;
        });

        if (indexOfSavedBuzzPostItem === -1) {
            buzzPosts.push(savedBuzzPostItem);
        } else {
            buzzPosts[indexOfSavedBuzzPostItem] = savedBuzzPostItem;
        }

        if (!backgroundUpdate) {
            if (inCreationMode === true) {
                this.backToList();
            } else {
                this.setState({
                    viewState: 1,
                    buzzPosts: buzzPosts,
                    isReorderRequired: true,
                    reorderList: [],
                });
            }
        } else {
            this.setState({
                buzzPosts: buzzPosts,
                isReorderRequired: true,
                reorderList: [],
            });
        }
    },

    getAllowedSkills: function (onComplete) {
        onComplete = onComplete || Utils.emptyFn;
        var that = this;
        var apiToCall = "{0}/{1}".format(
                this.props.user.getSubjectsMethodName(this.props.userContext), this.props.programId),
            subjectModelClass = this.props.user.getSubjectModelClass(); // Subject represents Skills or Courses

        var getSkillsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiToCall),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (responseText) {
                var subjectsData = JSON.parse(responseText), subjects = [], programs = [];
                if (that.props.toShowOnlyContentFolders) {
                    subjectsData = subjectsData?.filter(function (subject) {
                        return !subject.isSkill
                    })
                }
                subjectsData.forEach(function (subjectData) {
                    subjects.push(new subjectModelClass(subjectData));
                    var index = programs.findIndex(function (program) {
                        return program.programId === subjectData.programId;
                    });
                    if (index === -1) {
                        programs.push({
                            programId: subjectData.programId,
                            programName: subjectData.programName
                        });
                    }
                });

                var sortedSubjects = Object.assign([], subjects);
                sortedSubjects.sort(function (s1, s2) {
                    return s1.name.toLowerCase().trim() < s2.name.toLowerCase().trim() ? -1 : (s1.name.toLowerCase().trim() > s2.name.toLowerCase().trim() ? 1 : 0);
                });

                var sortedPrograms = Object.assign([], programs);
                sortedPrograms.sort(function (p1, p2) {
                    return p1.programName.toLowerCase().trim() < p2.programName.toLowerCase().trim() ? -1 : (p1.programName.toLowerCase().trim() > p2.programName.toLowerCase().trim() ? 1 : 0);
                });

                that.setState({
                    allowedSkills: sortedSubjects,
                    allowedPrograms: sortedPrograms,
                }, function () {
                    onComplete.call(that);
                });
            }
        });
        getSkillsOperation.submitRequest();
    },

    getBatches: function (onComplete) {
        onComplete = onComplete || Utils.emptyFn;
        var me = this;
        var getBatchesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/getAllBatchesOfUser/{0}".format(this.props.programId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (responseText) {
                var batchesData = JSON.parse(responseText);
                me.setState({
                    allowedBatches: batchesData
                }, function () {
                    onComplete.call(me);
                });
            }
        });
        getBatchesOperation.submitRequest();
    },

    getMyTeams: function (onComplete) {
        var me = this;
        onComplete = onComplete || Utils.emptyFn;
        if (this.props.user.isLearningTeamsEnabled()) {
            var getTeamsOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/team/getMyTeamNames"),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                userName: this.props.user.userName,
                callback: function (responseText) {
                    var teamsData = JSON.parse(responseText);
                    var sortedTeamsData = Object.assign([], teamsData);
                    sortedTeamsData.sort(function (t1, t2) {
                        return t1.teamName.toLowerCase().trim() < t2.teamName.toLowerCase().trim() ? -1 : (t1.teamName.toLowerCase().trim() > t2.teamName.toLowerCase().trim() ? 1 : 0);
                    });
                    me.setState({
                        availableTeams: sortedTeamsData
                    }, function () {
                        var buzzPermission = me.props.user.getBuzzPermissionMetaData();
                        if (Object.keys(buzzPermission).length === 0) { // These permissions are not available when opening Add Buzz from Whatsnew.
                            me.getSkillPermissionsForUser(onComplete);
                        } else {
                            onComplete.call(me);
                        }
                    });
                }
            });
            getTeamsOperation.submitRequest();
        } else {
            var buzzPermission = me.props.user.getBuzzPermissionMetaData();
            if (Object.keys(buzzPermission).length === 0) { // These permissions are not available when opening Add Buzz from Whatsnew.
                me.getSkillPermissionsForUser(onComplete);
            } else {
                onComplete.call(me);
            }
        }
    },

    getSkillPermissionsForUser: function (onComplete) {
        var me = this;
        var getUserSkillInfo = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/getUserSkillInfo?programId=0&userContext={0}&contextId=0".format(this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var response = JSON.parse(data);
                var skillPermissionIds = response.userSkillRoleInfo.permissions.map(function (p) {
                    return p.permissionId;
                });
                me.props.user.setSubjectLevelPermissions(skillPermissionIds);
                me.props.user.setSubjectLevelPermissionsWithMeta(response.userSkillRoleInfo.permissions);
                onComplete.call(me);
            }
        });
        getUserSkillInfo.submitRequest();
    },

    getBuzzTypes: function () {
        var me = this;
        var getBuzzPostTypesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/getBuzzPostTypes"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                data = JSON.parse(data);
                me.setState({
                    buzzTypes: data
                }, function () {
                    if (me.state.viewState === 1) {
                        me.getBuzzFilters();
                    }
                    if (this.state.viewState === 2) {
                        var creationCall = function () {
                            me.goToCreationView();
                        };

                        var stateChangeCallback = function () {
                            me.setState({
                                viewState: 2,
                                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            });
                        };

                        var detailCall = function () {
                            me.getAllowedSkills(function () {
                                if (me.props.user.isK12Segment()) {
                                    me.getBatches(stateChangeCallback);
                                } else {
                                    me.getMyTeams(stateChangeCallback);
                                }
                            });
                        };

                        if (me.props.incomingBuzzPostId) {
                            me.getBuzzPostDetails(me.props.incomingBuzzPostId, detailCall);
                        } else {
                            this.getAllowedSkills(function () {
                                if (me.props.user.isK12Segment()) {
                                    me.getBatches(creationCall);
                                } else {
                                    me.getMyTeams(creationCall);
                                }
                            });
                        }
                    }
                });
            }
        });
        getBuzzPostTypesOperation.submitRequest();
    },
    renderAddBuzz: function () {
        var createBtnCls = "floating-action-button new-buzz-post-btn";
        var createBtnLabel = "";
        var createBtnIconCls = "icon-add2";
        var renderBuzz = "", breadCrumb = null;
        if (this.props.isNewUI) {
            createBtnCls = "create-new-buzz-button";
            var buzzTypeText = S.getLocaleText("common.buzz");
            if (this.state.currentBuzzType !== 1) { // Default Buzz
                const currentBuzzType = this.state.buzzTypes.find((buzzType) => buzzType.buzzPostTypeId === this.state.currentBuzzType);
                if (currentBuzzType) {
                    buzzTypeText = currentBuzzType.typeName;
                }
            }
            createBtnLabel = S.getLocaleText("buzzView.listing.addBuzzLabel").format(buzzTypeText);
            createBtnIconCls = "";

            // Re-order these so that the buzz posts appear side-side on the tiled design
            breadCrumb = this.props.breadCrumbRenderer();
        }

        var canAddPost = false;
        if (this.props.user.dbPointer.toLowerCase() === "mnm" || this.props.user.dbPointer.toLowerCase() === "mnmqa") {
            canAddPost = this.canAddPost();
        } else {
            canAddPost = (this.state.currentBuzzType !== 1) ? this.canAddPost() : (this.props.user.hasPermissions()) ? this.props.user.canAddBuzz() : true;
        }
        renderBuzz = (canAddPost) ?
            <AppButton buttonCls={createBtnCls}
                       buttonLabel={createBtnLabel}
                       buttonIconCls={createBtnIconCls}
                       key={new Date().valueOf()}
                       disabled={this.state.creationInProgress}
                       clickHandler={this.navigateToCreation}/> : ""

        return renderBuzz;
    },
    getBuzzFilters: function () {
        var me = this;
        var params = {
            contextId: this.props.contextId,
            contextIds: [],
            programId: this.props.programId,
            buzzType: this.state.currentBuzzType,
            shareType: this.props.shareType,
            isDraftIncluded: true
        };
        var getBuzzPostFilters = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/getApplicableFiltersForBuzz"),
            parameterString: JSON.stringify(params),
            callback: function (data) {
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
                if (me.props.isCommonEntityFilterRequired) {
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
                }


                me.setState({
                    buzzFilters: buzzFilters,
                    buzzFilterSections: buzzFilterSections
                }, function () {
                    me.checkAndFilterBuzz();
                });
            }
        })
        getBuzzPostFilters.submitRequest();

    },

    checkAndFilterBuzz: function () {
        var isFilterSectionPresent = false;
        var isFilterAplied = false;
        var currentFilterIds = [];
        var dateFilterType = 0;
        var shareType = this.state.shareType;
        var selectedFilters = {};
        var me = this;

        this.state.buzzFilterSections.forEach(function (item) {
            if (item.sectionId === shareType) {
                isFilterSectionPresent = true;
            }
        });

        if (isFilterSectionPresent) {
            var sectionFilters = me.state.buzzFilters.filter(function (item) {
                return item.filterSection === me.state.shareType
            });
            if (sectionFilters.length > 0) {
                me.state.currentFilterIds.forEach(function (filtervalue) {
                    var filter = sectionFilters.filter(function (item) {
                        return item.filterValueId === filtervalue
                    });
                    if (filter.length > 0) {
                        currentFilterIds.push(filtervalue);
                        var label = filter[0].filterCount ? "{0} ({1})".format(filter[0].filterName, filter[0].filterCount) : filter[0].filterName
                        if (selectedFilters[me.state.shareType] && selectedFilters[me.state.shareType].length >= 0) {
                            selectedFilters[me.state.shareType].push({
                                isSelectable: true,
                                label: label,
                                value: filter[0].filterValueId
                            });
                        } else {
                            selectedFilters[me.state.shareType] = [];
                            selectedFilters[me.state.shareType].push({
                                isSelectable: true,
                                label: label,
                                value: filter[0].filterValueId
                            });
                        }
                    }
                });
            } else {
                currentFilterIds = [];
                shareType = me.props.shareType || 0;
            }
        } else {
            currentFilterIds = [];
            shareType = me.props.shareType || 0;
        }

        if (me.state.dateFilterType) {
            var sectionFilters = me.state.buzzFilters.filter(function (item) {
                return item.filterSection == 100
            });
            if (sectionFilters.length > 0) {
                var filter = sectionFilters.filter(function (item) {
                    return item.filterValueId === me.state.dateFilterType
                });

                if (filter.length > 0) {
                    dateFilterType = me.state.dateFilterType;
                    var label = filter[0].filterCount ? "{0} ({1})".format(filter[0].filterName, filter[0].filterCount) : filter[0].filterName
                    if (selectedFilters["100"] && selectedFilters["100"].length >= 0) {
                        selectedFilters["100"].push({
                            isSelectable: true,
                            label: label,
                            value: filter[0].filterValueId
                        });
                    } else {
                        selectedFilters["100"] = [];
                        selectedFilters["100"].push({
                            isSelectable: true,
                            label: label,
                            value: filter[0].filterValueId
                        });
                    }

                }
            }
        }

        if (me.state.relevanceFilters.length > 0) {
            var sectionFilters = me.state.buzzFilters.filter(function (item) {
                return item.filterSection === 101
            });

            me.state.relevanceFilters.forEach(function (filter) {
                var relevanceFilter = sectionFilters.find(function (secFilter) {
                    return secFilter.filterValueId === filter;
                });
                if (relevanceFilter) {
                    label = relevanceFilter.filterCount ? "{0} ({1})".format(relevanceFilter.filterName, relevanceFilter.filterCount) : relevanceFilter.filterName;
                    if (selectedFilters["101"] && selectedFilters["101"].length >= 0) {
                        selectedFilters["101"].push({
                            isSelectable: true,
                            label: label,
                            value: relevanceFilter.filterValueId
                        });
                    } else {
                        selectedFilters["101"] = [];
                        selectedFilters["101"].push({
                            isSelectable: true,
                            label: label,
                            value: relevanceFilter.filterValueId
                        });
                    }

                }
            });
        }

        if (currentFilterIds.length > 0 || me.state.relevanceFilters || dateFilterType) {
            isFilterAplied = true;
        }

        me.setState({
            isFilterApplied: isFilterAplied,
            currentFilterIds: currentFilterIds,
            dateFilterType: dateFilterType,
            selectedFilters: selectedFilters,
            shareType: shareType
        }, function () {
            me.getBuzzPosts(function () {
                if (me.buzzRefreshTimer === null) {
                    me.setAutoRefreshRoutine();
                }
            });
        })

    },

    setVisibilityChange: function (data) {
        if (data.isPageInactive && this.buzzRefreshTimer) {
            this.buzzRefreshTimer.kill();
        } else if (this.buzzRefreshTimer) {
            this.buzzRefreshTimer.start();
        }

    },

    componentDidUpdate: function (prevProps) {
        if (this.props.isNewUI && this.state.isReorderRequired) {
            this.setState({
                isReorderRequired: false
            }, this.reorderBuzzPosts);
            Skilltron.app.AppHelper.fire("scrollbar:updateRootScrollbar");
        }
    },

    handleWindowResize: function () {
        if (this.state.columnCount == 2 && window.innerWidth <= 1199) {
            this.setState({
                columnCount: 1,
                isReorderRequired: true,
                reorderList: [],
            });
        } else if (this.state.columnCount == 1 && window.innerWidth > 1199) {
            this.setState({
                columnCount: 2,
                isReorderRequired: true,
                reorderList: [],
            });
        }
    },

    reorderBuzzPosts: function () {
        // get the order and corresponding elements
        // get the two ul elements
        // remove and add the items in the correct order
        var attrName = 'data-index';
        var orderedList = Array.prototype.slice.call(document.querySelectorAll('.buzz-feed-list-container .buzz-row-item'), 0)
            .sort(function (node1, node2) {
                return parseInt(node1.getAttribute(attrName)) - parseInt(node2.getAttribute(attrName));
            });
        var col1Height = 0;
        var col2Height = 0;
        var me = this;
        var getScrollParent = function (node) {
            if (!node || node.scrollTop > 0) {
                return node;
            }
            return getScrollParent(node.parentNode);
        }
        var scrollContainer = getScrollParent(document.querySelectorAll('.buzz-feed-list-container')[0]);
        var reorderList = Array.apply(null, {length: this.state.columnCount}).map(function () {
            return [];
        });
        var scrollTop = !scrollContainer ? 0 : scrollContainer.scrollTop;
        orderedList.forEach(function (node) {
            var column = 0;
            var i = parseInt(node.getAttribute(attrName));
            if (me.state.columnCount == 1) {
                column = 0;
            } else if (col1Height <= col2Height || (col1Height - col2Height) < 50) {
                col1Height += node.offsetHeight;
                column = 0;
            } else {
                col2Height += node.offsetHeight;
                column = 1
            }
            reorderList[column].push(i);
        });
        if (scrollContainer) {
            scrollContainer.scrollTop = scrollTop || 0;
        }
        this.setState({
            isReorderRequired: false,
            reorderList: reorderList
        });
    },

    renderSort: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var sortOptions = Skilltron.model.BuzzPostItem.getSortOptionsForBuzz(this.state.selectedSortType.value);
        return (
            <div className="learner-sort-ctr buzz-sort-ctr" key="pending-courses-sort">
                <AppIcon ctrCls="sort-icon" iconCls="sort-down-icon-18" isNewIcon={true}/>
                <SelectControl className={"learner-sort-dropdown "}
                               key={new Date().valueOf()}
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

    renderSortForDashboard: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var sortOptions = Skilltron.model.BuzzPostItem.getSortOptionsForDashboard();
        return (
            <div className="buzz-sort-ctr dashboard">
                <DisprzSort 
                uniqueId={1741939423231} 
                ctrCls={"dashboard-buzz-sort"}
                menuCtrCls={"dashboard-sort-menu"}
                items={sortOptions}
                by={this.state.selectedSortBy}
                order={this.state.selectedSortOrder}
                onSort={this.selectSortTypeForDashboard}/>
            </div>
        );
    },

    selectSortType: function (selectedSortOption) {
        var callbackFunction = this.getBuzzPosts;
        this.setState({
            selectedSortType: selectedSortOption
        }, this.clearStateAndCall.bind(this, callbackFunction));
    },

    selectSortTypeForDashboard: function (sortItem, sortOrder) {
        var callbackFunction = this.getBuzzPosts;
        var selectedSortTypeVal = {value:null}
        selectedSortTypeVal.value = this.getValueForSortItem(sortItem, sortOrder);
        this.setState({
            selectedSortType: selectedSortTypeVal,
            selectedSortBy: sortItem,
            selectedSortOrder: sortOrder
        }, this.clearStateAndCall.bind(this, callbackFunction));
    },

    getValueForSortItem: function(sortItem, sortOrder) {
        let val = 1;
        sortItem += (sortOrder !=null && sortOrder.length > 0) ? (sortOrder.charAt(0).toUpperCase() + sortOrder.slice(1)) : "";
        switch(sortItem){
            case "status": val = 1; break;
    
            case "recentlyUpdatedAsc": val = 3; break;
            case "recentlyUpdatedDesc": val = 2; break;

            case "recentlyPostedAsc": val = 5; break;
            case "recentlyPostedDesc": val = 4; break;

            case "mostViewedAsc": val = 7; break;
            case "mostViewedDesc": val = 6; break;

            case "mostCommentedAsc": val = 9; break;
            case "mostCommentedDesc": val = 8; break;
        }

        return val;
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

        var isFilterApplied = filters.length > 0 || dateFilterType;
        return {
            isFilterApplied: isFilterApplied,
            currentFilterIds: filters,
            relevanceFilters: relevanceFilters,
            dateFilterType: dateFilterType,
            shareType: shareType
        }
    },

    clearStateAndCall: function (callbackFunction) {
        this.setState({
            takeCount: 10,
            skipCount: 0,
            buzzPosts: [],
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
        }, callbackFunction);
    },

    renderFilter: function () {
        const currentFilterCls = Skilltron.app.FilterUtilHelper.getCurrentFilterCls(this.state.selectedFilters);
        return (<SkilltronUI.util.ModalGroupedFilter
            ctrCls={"buzz-filter-ctr {0}".format(currentFilterCls)}
            key="buzz-filter"
            user={this.props.user}
            userContext={this.props.userContext}
            filterOptions={this.state.buzzFilters}
            onFilterUpdate={this.onFilterUpdate}
            onFilterApply={this.onFilterApply}
            isFilterApplied={this.state.isFilterApplied}
            selectedFilters={this.state.selectedFilters}
            filterSections={this.state.buzzFilterSections}
            sortByFieldForSection={{100: "value"}}
            filterTitle={S.getLocaleText("common.filterButton")}
        />);
    },


    onFilterUpdate: function (updatedFilterSelections) {
        this.setState({
            selectedFilters: updatedFilterSelections,
        },this.renderFullScreenBuzzView);
    },

    /**
     * Render full screen buzz view.
     */
    renderFullScreenBuzzView : function () {
        let me = this;
        let isDashboardView = (this.props.userContext === Skilltron.app.AppHelper.UserContexts.LEARNER && this.props.user.isLearnerDashboardEnabled())
        if (Skilltron.model.User.isLearner(me.props.userContext)) {
            var commonItems = [
                me.renderFilter(),
                isDashboardView ? me.renderSortForDashboard() : me.renderSort(),
                me.renderAddBuzz()
            ];
            var toRender = { fullscreenAdditionalItems: commonItems };
            var toRenderForDashboard = { additionalItemsToRender: commonItems };
            me.props.onRendered(isDashboardView ? toRenderForDashboard : toRender);
        }
    },

    onFilterApply: function () {
        var dateFilterType = 0;
        var filters = [];
        var relevanceFilters = [];
        var currentFilterIds = Object.assign([], this.state.selectedFilters);
        var shareType = this.state.shareType;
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

        var callbackFunction = this.getBuzzPosts;
        var isFilterApplied = filters.length > 0 || relevanceFilters.length > 0 || dateFilterType;
        this.setState({
            isFilterApplied: isFilterApplied,
            currentFilterIds: filters,
            relevanceFilters: relevanceFilters,
            dateFilterType: dateFilterType,

            shareType: shareType
        }, this.clearStateAndCall.bind(this, callbackFunction));
    },

    getFilterNameBasedOnDateType: function (filter) {
        return Skilltron.model.DateFilterOptionTypesNew.getLabel(filter);
    },

    getBuzzPostParams: function (skipCount, latestBuzzPostId) {
        return {
            programId: this.props.programId,
            userContext: this.props.userContext,
            contextId: this.props.contextId,
            contextIds: this.state.currentFilterIds,
            relevanceFilters: this.state.relevanceFilters,
            shareType: this.state.shareType,
            takeCount: this.state.takeCount,
            skipCount: skipCount,
            latestBuzzId: latestBuzzPostId,
            buzzType: this.state.currentBuzzType,
            isDraftIncluded: true,
            dateFilterType: this.state.dateFilterType,
            sortType: this.state.selectedSortType.value
        };
    }


});

const mapStateToProps = (state) => {
    const { fromTimePeriod,toTimePeriod, selectedFilterValue } = state.learningProgressWidgetReducer;
    return { fromTimePeriod,toTimePeriod, selectedFilterValue }
}

SkilltronUI.view.buzz.BuzzView = connect(mapStateToProps, null)(withUniqueId(BuzzView, "buzz-view-1743665922795"))